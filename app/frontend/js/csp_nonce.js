/**
 * The nonce of the Content Security Policy the document was loaded with. The
 * scripts of later answers run under this policy, so every same-origin
 * request of Turbo, rails-ujs and jQuery asks the server for this nonce.
 */
const documentNonce = document.querySelector("meta[name=csp-nonce]")?.content;
const NONCE_HEADER = "X-CSP-Nonce";

function isSameOrigin(url) {
  return new URL(url, document.baseURI).origin === window.location.origin;
}

if (documentNonce) {
  document.addEventListener("turbo:before-fetch-request", (event) => {
    const { url, fetchOptions } = event.detail;
    if (isSameOrigin(url)) fetchOptions.headers[NONCE_HEADER] = documentNonce;
  });

  document.addEventListener("ajax:beforeSend", (event) => {
    const [xhr, options] = event.detail;
    if (!options.crossDomain) xhr.setRequestHeader(NONCE_HEADER, documentNonce);
  });

  $.ajaxPrefilter((options, _originalOptions, xhr) => {
    if (!options.crossDomain) xhr.setRequestHeader(NONCE_HEADER, documentNonce);
  });
}
