/* ===== Modulhandbuch mockups — login + rights =====
 * Shared by all mockup pages (load after the shared script, before the page script).
 * 1. "Log in as" (header) picks a user from users.json; the choice is kept in
 *    localStorage, so it stays when you click to another page.
 * 2. The user's role (dean / lecturer / other / public) and permissions.json give
 *    the rule for this screen: none = no access, "all" = full screen.
 * 3. `scope` filters the page's data (inScope), `denied_actions` / `edit_when`
 *    are checked by the page (can, canEdit).
 * Links to screens the user cannot open are shown as plain text.
 */
const MOCK_LOGIN_DIR = "../../mock_data/modulhandbuch/";
const SCREEN_FILE = location.pathname.split("/").pop() || "index.html";
const KIND_LABEL = { dean: "Dean of Studies", lecturer: "assigned lecturer", other: "logged in, no role", public: "not logged in" };
let MOCK_LOGIN = null; // { users, editions, perms, user }; user null = not logged in
let PERM = { kind: "dean", rule: { role: "dean", allowed_actions: "all" } };

/** "1 module", "3 modules"; irregular plural as third argument. */
function plural(n, one, many) {
  return `${n} ${n === 1 ? one : (many || one + "s")}`;
}

function currentUser() {
  return MOCK_LOGIN ? MOCK_LOGIN.user : null;
}
/** dean / lecturer (assigned to a description, no role) / other / public */
function userKind(u) {
  if (!MOCK_LOGIN) return "dean";
  if (!u) return "public";
  if (u.roles.includes("dean_of_studies")) return "dean";
  return MOCK_LOGIN.editions.some(e => e.responsible_user_id === u.id) ? "lecturer" : "other";
}
/** Rule of permissions.json for a screen file and kind; null = no access. Screens not listed (index) are open. */
function ruleFor(file, kind) {
  const s = MOCK_LOGIN && MOCK_LOGIN.perms.find(p => p.file === file);
  if (!s) return { role: kind, allowed_actions: "all" };
  return s.applicable_roles.find(r => r.role === kind) || null;
}
function refreshPerm() {
  const kind = userKind(currentUser());
  PERM = { kind, rule: ruleFor(SCREEN_FILE, kind) };
}
function canOpen(file) {
  return !!ruleFor(file, PERM.kind);
}
/** Action allowed on this screen (not in denied_actions). */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function can(action) {
  return !!PERM.rule && !(PERM.rule.denied_actions || []).includes(action);
}
/** Record (description) inside the rule's scope: own = assigned to the user, published = published only. */
function inScope(rec) {
  const sc = PERM.rule && PERM.rule.scope;
  if (sc === "own") return !!currentUser() && rec.responsible_user_id === currentUser().id;
  if (sc === "published") return rec.status === "published";
  return true;
}
/** Record may be changed: in scope and edit_when holds. */
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
function canEdit(rec) {
  if (!PERM.rule || !inScope(rec)) return false;
  return !(PERM.rule.edit_when === "not_published" && rec.status === "published");
}
function currentRole() {
  refreshPerm();
  return PERM.kind === "dean" ? "admin" : "viewer";
}

function applyRole(role) {
  refreshPerm();
  document.body.classList.toggle("viewer", role === "viewer");
  $$(".ro-field").forEach((el) => {
    el.disabled = role === "viewer";
  });
  applyPerms();
  document.dispatchEvent(new CustomEvent("rolechange", { detail: role }));
}

/** Screen access, app nav and links, from PERM. */
function applyPerms() {
  if (!$("#permStyle")) document.head.insertAdjacentHTML("beforeend", `<style id="permStyle">
    .perm-nolink { color: inherit !important; pointer-events: none; text-decoration: none !important; }
    body.no-access main, body.no-access .modal, body.no-access .offcanvas { display: none !important; }
    #noAccess { max-width: 640px; margin: 48px auto; padding: 0 24px; }
    body.kind-public .logged-in-only, body:not(.kind-public) .public-only { display: none !important; }
    body.scope-published .draft-only { display: none !important; }
  </style>`);
  const scope = PERM.rule && PERM.rule.scope;
  document.body.className = document.body.className.replace(/\b(kind|scope)-\w+/g, "").trim()
    + ` kind-${PERM.kind}` + (scope ? ` scope-${scope}` : "");
  $$(".app-nav a").forEach((a) => {
    a.style.display = canOpen(a.getAttribute("href")) ? "" : "none";
    if (a.getAttribute("href") === "descriptions-list.html") {
      a.dataset.label = a.dataset.label || a.lastChild.textContent;
      a.lastChild.textContent = PERM.kind === "lecturer" ? "My descriptions" : a.dataset.label;
    }
  });
  showNoAccess(PERM.rule
    ? null
    : (PERM.kind === "public"
        ? "Log in to open this page."
        : `${esc(currentUser().name)} (${KIND_LABEL[PERM.kind]}) has no access to this page.`));
  stripLinks();
}
/** Replaces the page by a "no access" note (msg) or shows it again (null). Pages use it for record rights too. */
function showNoAccess(msg) {
  let box = $("#noAccess");
  if (!box) {
    box = document.createElement("div");
    box.id = "noAccess";
    (document.querySelector("main") || document.body).before(box);
  }
  box.innerHTML = msg ? `<div class="banner banner-warn"><i class="bi bi-lock"></i><div><b>No access.</b> ${msg}</div></div>` : "";
  document.body.classList.toggle("no-access", !!msg);
}
/** Links to screens the user cannot open become plain text (not on the mockup index). */
function stripLinks() {
  if (SCREEN_FILE === "index.html") return;
  $$("a[href], a[data-perm-href]").forEach((a) => {
    if (a.closest(".app-header")) return;
    const href = a.dataset.permHref || a.getAttribute("href");
    const file = href.split(/[?#]/)[0].split("/").pop();
    if (!file.endsWith(".html")) return;
    const ok = canOpen(file);
    if (!ok && a.hasAttribute("href")) {
      a.dataset.permHref = href;
      a.removeAttribute("href");
      a.classList.add("perm-nolink");
    }
    if (ok && a.dataset.permHref) {
      a.setAttribute("href", a.dataset.permHref);
      delete a.dataset.permHref;
      a.classList.remove("perm-nolink");
    }
  });
}
let stripQueued = false;
new MutationObserver(() => {
  if (stripQueued) return;
  stripQueued = true;
  requestAnimationFrame(() => {
    stripQueued = false;
    stripLinks();
  });
}).observe(document.documentElement, { childList: true, subtree: true });

/**
 * Replays the saved mock changes (sessionStorage, see mock-data.js) on the tables login needs,
 * so a newly assigned lecturer gets access. login.js also runs on pages without mock-data.js.
 */
function replayLoginChanges(tables) {
  let changes = [];
  try {
    changes = JSON.parse(sessionStorage.getItem("mhb-mock-changes")) || [];
  }
  catch { /* storage blocked or broken: no saved changes */ }
  changes.forEach((c) => {
    const rows = tables[c.table];
    if (!rows) return;
    if (c.op === "add") rows.push({ ...c.fields, id: c.id });
    const i = rows.findIndex(r => r.id === c.id);
    if (i < 0) return;
    if (c.op === "set") Object.assign(rows[i], c.fields);
    if (c.op === "del") rows.splice(i, 1);
  });
}

async function initLogin() {
  let users = [], editions = [], perms = [];
  try {
    [users, editions, perms] = await Promise.all(["users", "module_editions", "permissions"].map(f =>
      fetch(`${MOCK_LOGIN_DIR}${f}.json`).then(r => r.json())));
  }
  catch { /* no mock data: keep the full view */ }
  replayLoginChanges({ users, module_editions: editions });
  if (!users.length) {
    applyRole("admin");
    return;
  }
  let key = "1";
  try {
    key = localStorage.getItem("mhb-user") || "1";
  }
  catch { /* storage blocked: default user */ }
  MOCK_LOGIN = { users, editions, perms, user: key === "anon" ? null : (users.find(u => String(u.id) === key) || users[0]) };
  const sel = $("#roleSwitch");
  if (sel) {
    const nAssigned = u => editions.filter(e => e.responsible_user_id === u.id).length;
    const dean = users.filter(u => u.roles.includes("dean_of_studies"));
    const lect = users.filter(u => !dean.includes(u) && nAssigned(u));
    const rest = users.filter(u => !dean.includes(u) && !lect.includes(u));
    const opts = list => list.map(u => `<option value="${u.id}">${esc(u.name)}${lect.includes(u) ? ` (${plural(nAssigned(u), "description")})` : ""}</option>`).join("");
    sel.innerHTML = `<optgroup label="Role: Dean of Studies">${opts(dean)}</optgroup>`
      + `<optgroup label="Assigned lecturers (no role)">${opts(lect)}</optgroup>`
      + `<optgroup label="Other users (no role)">${opts(rest)}</optgroup>`
      + '<optgroup label="Public"><option value="anon">Not logged in</option></optgroup>';
    sel.value = MOCK_LOGIN.user ? String(MOCK_LOGIN.user.id) : "anon";
    sel.addEventListener("change", () => {
      try {
        localStorage.setItem("mhb-user", sel.value);
      }
      catch { /* storage blocked: the choice lasts for this page only */ }
      MOCK_LOGIN.user = users.find(u => String(u.id) === sel.value) || null;
      applyRole(currentRole());
    });
  }
  applyRole(currentRole());
}
document.addEventListener("DOMContentLoaded", () => {
  initLogin();
  $$('[data-bs-toggle="tooltip"]').forEach(el => new bootstrap.Tooltip(el));
});
// eslint-disable-next-line no-unused-vars, @typescript-eslint/no-unused-vars -- called from the pages' inline scripts
const isViewer = () => document.body.classList.contains("viewer");
