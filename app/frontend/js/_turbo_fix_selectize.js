// transfer knowledge about selected items from selectize to html options
function resetSelectized(index, select) {
  if (!select.tomselect) return;

  const selectedValue = select.tomselect.getValue();
  select.tomselect.destroy();
  $(select).find("option").attr("selected", null);
  if ($(select).prop("multiple")) {
    const values = Array.isArray(selectedValue)
      ? selectedValue
      : (selectedValue ? [selectedValue] : []);
    for (const val of values) {
      if (val === "") continue;
      $(select).find("option").filter(function () {
        return this.value === val;
      }).attr("selected", true);
    }
  }
  else {
    if (selectedValue !== "") {
      $(select).find("option[value='" + selectedValue + "']").attr("selected", true);
    }
  }
};

window.fillOptionsByAjax = function ($selectizedSelection) {
  // TODO: this function definitely needs some refactoring
  $selectizedSelection.each(function () {
    if (this.tomselect) return;

    let plugins = [];
    let send_data = false;
    let fill_path = "";
    let courseId = 0;
    let loaded = false;

    if (this.dataset.drag === "true") {
      plugins = ["remove_button", "drag_drop"];
    }
    else {
      plugins = ["remove_button"];
    }
    if (this.dataset.ajax === "true" && this.dataset.filled === "false") {
      const model_select = this;
      courseId = 0;
      const placeholder = this.dataset.placeholder;
      const no_result_msg = this.dataset.noResults;
      send_data = false;
      loaded = false;
      if (this.dataset.model === "tag") {
        fill_path = Routes.fill_tag_select_path({
          locale: this.dataset.locale,
        });
        send_data = true;
      }
      else if (this.dataset.model === "user") {
        fill_path = Routes.fill_user_select_path();
        send_data = true;
      }
      else if (this.dataset.model === "teachable") {
        fill_path = Routes.fill_teachable_select_path();
      }
      else if (this.dataset.model === "medium") {
        fill_path = Routes.fill_media_select_path();
      }
      else if (this.dataset.model === "course_tag") {
        courseId = this.dataset.course;
        fill_path = Routes.fill_course_tags_path();
      }
      (function () {
        class MinimumLengthSelect extends TomSelect {
          refreshOptions(triggerDropdown = true) {
            const query = this.inputValue();
            if (query.length < 2) {
              this.close(false);
              return;
            }

            super.refreshOptions(triggerDropdown);
          }
        }
        new MinimumLengthSelect(model_select, {
          plugins: plugins,
          valueField: "value",
          labelField: "name",
          searchField: "name",
          maxOptions: null,
          placeholder: placeholder,
          closeAfterSelect: true,
          load: function (query, callback) {
            let url;
            if (send_data || !loaded) {
              url = fill_path + "?course_id=" + courseId + "&q=" + encodeURIComponent(query);
              fetch(url).then(function (response) {
                return response.json();
              }).then(function (json) {
                loaded = true;
                return callback(json.map(function (item) {
                  return {
                    name: item.text,
                    value: item.value,
                  };
                }));
              })["catch"](function () {
                callback();
              });
            }
            callback();
          },
          render: {
            option: function (data, escape) {
              return "<div>" + '<span class="title">' + escape(data.name) + "</span>" + "</div>";
            },
            item: function (item, escape) {
              return '<div title="' + escape(item.name) + '">' + escape(item.name) + "</div>";
            },
            no_results: function (data, escape) {
              return '<div class="no-results">' + escape(no_result_msg) + "</div>";
            },
          },
        });
      })();
    }
    else {
      let renderOptions = {};

      const noResultsMessage = this.dataset.noResults;
      if (noResultsMessage) {
        renderOptions = {
          no_results: function (_data, _escape) {
            return '<div class="no-results">' + noResultsMessage + "</div>";
          },
        };
      }

      return new TomSelect(this, {
        plugins: plugins,
        maxOptions: null,
        render: renderOptions,
      });
    }
  });
};

$(document).on("turbo:before-cache", function () {
  $("select.tomselected, input.tomselected").each(resetSelectized);
});

/**
 * Initializes every selectize below root that TomSelect has not claimed yet.
 * Only form fields count: TomSelect copies the field's classes, `selectize`
 * included, onto the wrapper it builds around it.
 */
function initSelectizeIn(root) {
  fillOptionsByAjax($(root).find("select.selectize, input.selectize").filter(function () {
    return !this.tomselect;
  }));
}

$(document).on("turbo:load", function () {
  initSelectizeIn(document);
});

/**
 * Re-initializes TomSelect in updated Turbo Frames.
 */
$(document).on("turbo:frame-load", function (event) {
  initSelectizeIn(event.target);
});

/**
 * Intercepts Turbo Stream render events to re-initialize TomSelect on updated elements.
 */
document.addEventListener("turbo:before-stream-render", function (event) {
  const stream = event.target;
  const originalRender = event.detail.render;

  // Initialize immediately after render to prevent FOUC (Flash of Unstyled Content)
  // Since this happens in the same execution tick, the browser won't paint the unstyled element
  event.detail.render = function (currentElement) {
    originalRender(currentElement);

    const targetId = stream.getAttribute("target");
    if (!targetId) return;

    const target = document.getElementById(targetId);
    if (!target) return;

    initSelectizeIn(target);
  };
});
