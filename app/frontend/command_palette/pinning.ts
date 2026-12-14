import type { PinState } from "./types";

export interface PinLabels {
  pin: string;
  unpin: string;
}

export interface PinPaths {
  pin: string;
  unpin: string;
}

export function isPinButton(element: Element): boolean {
  return element.closest("[data-slot=pin]") !== null;
}

/** Shows the pin button of a lecture, labeled by what a click does. */
export function fillPinButton(
  button: HTMLButtonElement,
  pinned: boolean,
  labels: PinLabels,
): void {
  const label = pinned ? labels.unpin : labels.pin;
  button.hidden = false;
  button.title = `${label} (Shift+Enter)`;
  button.setAttribute("aria-label", label);
  button.dataset.pinned = String(pinned);
  button.querySelector("[data-slot=pin-icon]")
    ?.classList.add(pinned ? "bi-pin-angle-fill" : "bi-pin-angle");
}

/**
 * Pins or unpins a lecture. Resolves to whether the Turbo request succeeded.
 */
export async function submitPinToggle(pin: PinState, paths: PinPaths): Promise<boolean> {
  const form = document.createElement("form");
  form.method = "post";
  form.action = pin.pinned ? paths.unpin : paths.pin;
  form.hidden = true;
  form.append(hiddenInput("_method", "patch"));
  form.append(hiddenInput("lecture[id]", String(pin.lectureId)));
  const token = document.querySelector<HTMLMetaElement>("meta[name=csrf-token]")?.content;
  if (token) {
    form.append(hiddenInput("authenticity_token", token));
  }

  const submitted = new Promise<boolean>((resolve) => {
    form.addEventListener("turbo:submit-end", (event) => {
      resolve((event as CustomEvent<{ success: boolean }>).detail.success);
      form.remove();
    });
  });
  document.body.append(form);
  form.requestSubmit();
  return submitted;
}

function hiddenInput(name: string, value: string): HTMLInputElement {
  const input = document.createElement("input");
  input.type = "hidden";
  input.name = name;
  input.value = value;
  return input;
}
