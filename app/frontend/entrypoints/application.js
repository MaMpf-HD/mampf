import "~/entrypoints/jQueryGlobal";
import "~/js/vendor_globals";

// Bootstrap must be imported AFTER jQuery for Bootstrap-jQuery plugins to work,
// e.g. $(".modal").modal("show")
import "bootstrap";
import "~/js/bootstrapModals";
import "~/js/bootstrapPopovers";

// Rails UJS in principle not needed for Turbo anymore. We keep it in the
// transition phase.
// https://github.com/hotwired/turbo-rails/blob/main/UPGRADING.md#upgrading-from-rails-ujs--turbolinks-to-turbo
import Rails from "@rails/ujs";
import "~/js/jquery_script_nonce";
import "~/js/csp_nonce";

import "./initHotwire";

import "@rails/actiontext";
import * as ActiveStorage from "@rails/activestorage";

import "@popperjs/core";
// Before Trix: a server-rendered editor upgrades while Trix is evaluated, and
// the listeners have to be there when it does.
import "~/uploads/trix_attachments";
import "trix";

// Custom JS needed on every page
import "~/js/main.coffee";
import "~/js/pwa_windows";
import "~/js/reload";
import "~/js/thyme/attributes";

// TODO: use vite_javascript_tag at the respective files instead of importing
// everything here. This is just a temporary solution during the Vite migration.
import "~/js/mampf_routes";
import "~/js/talks";

import "~/js/administration.coffee";
import "~/js/announcements.coffee";
import "~/js/answers.coffee";
import "~/js/chapters.coffee";
import "~/js/file_upload.coffee";
import "~/js/items.coffee";
import "~/js/katex.js";
import "~/js/lessons.coffee";
import "~/js/media.coffee";
import "~/js/notifications.coffee";
import "~/js/questions.coffee";
import "~/js/quizzes.coffee";
import "~/js/referrals.coffee";
import "~/js/remarks.coffee";
import "~/js/sections.coffee";
import "~/js/tags.coffee";
import "~/js/tex_preview.coffee";
import "~/js/tutorials.coffee";
import "~/js/vertices.coffee";

import "@uppy/core/css/style.min.css";
import "@uppy/dashboard/css/style.min.css";
import "~/uploads/uppy.scss";

// Rails UJS
// https://github.com/rails/rails/issues/49499#issuecomment-1749086834
Rails.start();
ActiveStorage.start();

import "~/js/masonry_grid";
