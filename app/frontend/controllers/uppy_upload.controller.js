import { Controller } from "@hotwired/stimulus";

import {
  buildUppy,
  clearUppyFiles,
  formatBytes,
  joinErrorMessage,
} from "~/uploads/uppy_utils";

const IMAGE_TYPES = ["image/jpeg", "image/png", "image/gif"];
const CORRECTION_TYPES = [".cc", ".hh", ".m", ".txt", ".mlx", ".zip", ".pdf"];

const CONFIG = {
  "video": {
    autoProceed: true,
    allowedFileTypes: ["video/mp4"],
    onSuccess(controller, response) {
      controller.setText("#video-file", response.metadata.filename);
      controller.setText("#video-size", formatBytes(response.metadata.size));
      controller.show("#video-meta");
      controller.show("#video-preview-area");
      controller.setValue("#medium_detach_video", "false");
      controller.show(controller.warningSelectorValue || "#medium-basics-warning");
      return true;
    },
  },
  "manuscript": {
    autoProceed: true,
    allowedFileTypes: ["application/pdf"],
    onSuccess(controller, response) {
      if (response.metadata.pages == null) {
        controller.showError(controller.invalidMessageValue);
        return false;
      }

      controller.setText("#manuscript-file", response.metadata.filename);
      controller.setText("#manuscript-size", formatBytes(response.metadata.size));
      controller.setText(
        "#manuscript-pages",
        `${response.metadata.pages} ${controller.pagesLabelValue}`,
      );

      const destinations = document.getElementById("manuscript-destinations");
      const mediumDestinations = document.getElementById("medium-manuscript-destinations");

      if (destinations) {
        destinations.innerHTML = "";
        controller.hide(destinations);
      }

      if (mediumDestinations) {
        mediumDestinations.innerHTML = "";
        controller.hide(mediumDestinations);
      }

      controller.show("#manuscript-meta");
      controller.hide("#manuscript-preview");
      controller.setValue("#medium_detach_manuscript", "false");
      controller.show(controller.warningSelectorValue || "#medium-basics-warning");
      return true;
    },
  },
  "image": {
    autoProceed: true,
    allowedFileTypes: IMAGE_TYPES,
    onSuccess(controller, response, files) {
      const preview = controller.resolve(controller.previewSelectorValue);

      if (preview && files[0]) {
        controller.setPreviewSource(preview, URL.createObjectURL(files[0]));
        controller.show(preview);
      }

      controller.setText("#image-file", response.metadata.filename);
      controller.setText("#image-size", formatBytes(response.metadata.size));
      controller.setText(
        "#image-resolution",
        `${response.metadata.width}x${response.metadata.height}`,
      );
      controller.show("#image-meta");
      controller.hide("#image-none");
      controller.setValue(controller.detachSelectorValue, "false");
      controller.show(controller.warningSelectorValue);
      return true;
    },
  },
  "correction": {
    autoProceed: true,
    allowedFileTypes: CORRECTION_TYPES,
    onFileAdded(controller) {
      controller.disableSubmitButton();
    },
    onSuccess(controller, response) {
      if (Number(response.metadata.size) === 0) {
        controller.showError(controller.emptyFileMessageValue);
        return false;
      }

      controller.metadataTarget.textContent
        = `${response.metadata.filename} (${formatBytes(response.metadata.size)})`;
      controller.show(controller.metadataTarget, "inline");
      controller.enableSubmitButton();
      return true;
    },
  },
  // A tutor's upload on a student's behalf takes what the sheet takes, which
  // the form names.
  "hand-in": {
    autoProceed: true,
    onFileAdded(controller) {
      controller.disableSubmitButton();
    },
    onSuccess(controller, response) {
      if (Number(response.metadata.size) === 0) {
        controller.showError(controller.emptyFileMessageValue);
        return false;
      }

      controller.metadataTarget.textContent
        = `${response.metadata.filename} (${formatBytes(response.metadata.size)})`;
      controller.show(controller.metadataTarget, "inline");
      controller.enableSubmitButton();
      return true;
    },
  },
  "bulk-correction": {
    autoProceed: true,
    allowMultipleFiles: true,
    allowedFileTypes: CORRECTION_TYPES,
    onFileAdded(controller) {
      controller.disableSubmitButton();
      controller.metadataTarget.textContent = "";
    },
    onSuccess(controller, responses) {
      const emptyFile = responses.find(response => Number(response.metadata.size) === 0);

      if (emptyFile) {
        controller.showError(
          `${emptyFile.metadata.filename} ${controller.emptyFileMessageValue}`.trim(),
        );
        controller.metadataTarget.textContent = "";
        return false;
      }

      controller.metadataTarget.textContent
        = `${responses.length} ${controller.metadataTarget.dataset.trUploads || ""}`.trim();
      controller.enableSubmitButton();
      return true;
    },
  },
};

export default class extends Controller {
  static targets = ["dashboard", "hiddenInput", "metadata", "submitButton"];

  static values = {
    kind: String,
    endpoint: String,
    failureMessage: String,
    invalidMessage: String,
    emptyFileMessage: String,
    hiddenInputSelector: String,
    previewSelector: String,
    warningSelector: String,
    detachSelector: String,
    note: String,
    pagesLabel: String,
    maxFileSize: Number,
    intent: String,
    fileTypes: Array,
  };

  connect() {
    this.config = CONFIG[this.kindValue];
    this.autoUpload = Boolean(this.config?.autoProceed);
    this.uploadPending = false;
    this.hiddenInputElement = this.hasHiddenInputTarget
      ? this.hiddenInputTarget
      : this.resolve(this.hiddenInputSelectorValue);

    if (!this.config || !this.hasDashboardTarget || !this.hiddenInputElement) {
      return;
    }

    this.uppy = buildUppy({
      target: this.dashboardTarget,
      endpoint: this.endpointValue,
      autoProceed: false,
      hideUploadButton: this.autoUpload,
      allowMultipleFiles: this.config.allowMultipleFiles,
      allowedFileTypes: this.fileTypesValue.length
        ? this.fileTypesValue
        : this.config.allowedFileTypes,
      maxFileSize: this.maxFileSizeValue,
      intent: this.intentValue,
      note: this.noteValue || null,
    });

    this.uppy.on("file-added", (_file) => {
      this.hiddenInputElement.value = "";
      this.config.onFileAdded?.(this);
    });

    this.uppy.on("files-added", (_files) => {
      if (this.autoUpload) {
        this.startUpload("files-added");
      }
    });

    this.uppy.on("restriction-failed", (_file, error) => {
      this.showError(error.message || error);
    });

    this.uppy.on("upload-error", (_file, error, _response) => {
      this.showError(error);
    });

    this.uppy.on("complete", (result) => {
      this.uploadPending = false;

      // A failure has already been reported by upload-error, in the words the
      // server used; here it only has to be cleaned up.
      if (result.failed.length) {
        clearUppyFiles(this.uppy);
        return;
      }

      const responses = result.successful
        .map(file => file.response?.body)
        .filter(Boolean);

      if (!responses.length) {
        this.showError(this.failureMessageValue);
        clearUppyFiles(this.uppy);
        return;
      }

      if (responses.some(response => !response.metadata)) {
        this.showError(this.failureMessageValue);
        clearUppyFiles(this.uppy);
        return;
      }

      const payload = this.config.allowMultipleFiles ? responses : responses.at(-1);
      const files = result.successful.map(file => file.data);
      const success = this.config.onSuccess?.(this, payload, files);

      if (success === false) {
        clearUppyFiles(this.uppy);
        return;
      }

      this.hiddenInputElement.value = JSON.stringify(payload);
      this.notifyFieldChanged(this.hiddenInputElement);
      clearUppyFiles(this.uppy);
    });
  }

  disconnect() {
    this.releasePreviewUrl();
    this.uppy?.destroy();
  }

  /**
   * Gives up the queued files and an upload that is still running, so that a
   * form the user cancelled cannot come back with files a moment later.
   */
  reset() {
    this.uppy?.cancelAll();
    this.uploadPending = false;
  }

  setPreviewSource(preview, url) {
    this.releasePreviewUrl();
    this.previewUrl = url;
    preview.src = url;
  }

  /** Replaced images would otherwise keep their file data for the whole page. */
  releasePreviewUrl() {
    if (this.previewUrl) {
      URL.revokeObjectURL(this.previewUrl);
      this.previewUrl = null;
    }
  }

  startUpload(_reason) {
    if (this.uploadPending) {
      return;
    }

    this.uploadPending = true;

    this.uppy.upload().catch((error) => {
      this.uploadPending = false;
      this.showError(error);
    });
  }

  notifyFieldChanged(element) {
    if (!element) {
      return;
    }

    element.dispatchEvent(new Event("change", { bubbles: true }));
  }

  disableSubmitButton() {
    if (this.hasSubmitButtonTarget) {
      this.submitButtonTarget.disabled = true;
      this.submitButtonTarget.classList.add("disabled");
    }
  }

  enableSubmitButton() {
    if (this.hasSubmitButtonTarget) {
      this.submitButtonTarget.disabled = false;
      this.submitButtonTarget.classList.remove("disabled");
    }
  }

  resolve(reference) {
    if (!reference) {
      return null;
    }

    if (reference instanceof Element) {
      return reference;
    }

    return document.querySelector(reference);
  }

  show(reference, display = "") {
    const element = this.resolve(reference);

    if (element) {
      element.style.display = display;
    }
  }

  hide(reference) {
    const element = this.resolve(reference);

    if (element) {
      element.style.display = "none";
    }
  }

  setText(reference, text) {
    const element = this.resolve(reference);

    if (element) {
      element.textContent = text || "";
    }
  }

  setValue(reference, value) {
    const element = this.resolve(reference);

    if (element) {
      element.value = value;
    }
  }

  showError(error) {
    this.uploadPending = false;
    alert(joinErrorMessage(this.failureMessageValue, error));
  }
}
