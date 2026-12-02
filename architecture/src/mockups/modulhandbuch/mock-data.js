/* ===== Modulhandbuch mockups — mock data loader =====
 * Loads the JSON files from src/mock_data/modulhandbuch/ and adds the values
 * the screens derive from them (terms used, handbook counts, latest term, …).
 * Needs HTTP (e.g. `mdbook serve`); file:// blocks fetch().
 */
const MOCK_DATA_DIR = '../../mock_data/modulhandbuch/';
const MOCK_TODAY = '2026-11-21';
const MOCK_FILES = ['enums', 'terms', 'users', 'study_programs', 'curriculum_modules',
  'module_editions', 'handbooks', 'sections', 'section_entries'];

async function loadMockData() {
  let raw;
  try {
    const parts = await Promise.all(MOCK_FILES.map(f =>
      fetch(`${MOCK_DATA_DIR}${f}.json`).then(r => {
        if (!r.ok) throw new Error(`${f}.json: HTTP ${r.status}`);
        return r.json();
      })));
    raw = Object.fromEntries(MOCK_FILES.map((f, i) => [f, parts[i]]));
  } catch (e) {
    showMockDataError(e);
    throw e;
  }
  return buildMockData(raw);
}

function showMockDataError(e) {
  const div = document.createElement('div');
  div.className = 'banner banner-muted m-3';
  div.innerHTML = '<i class="bi bi-exclamation-triangle"></i><span>Could not load mock data from '
    + `<code>${MOCK_DATA_DIR}</code> (${String(e.message || e)}). `
    + 'Open the mockups through <code>mdbook serve</code>, not as a local file.</span>';
  (document.querySelector('main') || document.body).prepend(div);
}

function buildMockData(raw) {
  const byId = arr => Object.fromEntries(arr.map(x => [x.id, x]));
  const enumLabel = key => Object.fromEntries(raw.enums[key].map(v => [v.key, v.label_de]));

  /* Terms: chronological order key, short label */
  const terms = raw.terms.map(t => ({ ...t, order: t.year * 2 + (t.season === 'WS' ? 1 : 0) }))
    .sort((a, b) => a.order - b.order);
  const term = byId(terms);

  const users = byId(raw.users);
  const sections = byId(raw.sections);
  const studyProgram = byId(raw.study_programs);

  /* Handbooks: term, program, number of entries */
  const handbooks = raw.handbooks.map(h => {
    const secIds = new Set(raw.sections.filter(s => s.handbook_id === h.id).map(s => s.id));
    const entries = raw.section_entries.filter(e => secIds.has(e.section_id));
    return {
      ...h, term: term[h.term_id], program: studyProgram[h.study_program_id],
      sectionCount: secIds.size, moduleCount: entries.length,
    };
  });
  const handbook = byId(handbooks);

  /* Module editions: module, users, derived source, handbooks that list it */
  const curriculumModule = byId(raw.curriculum_modules);
  const editions = raw.module_editions.map(e => ({
    ...e,
    term: term[e.term_id],
    module: curriculumModule[e.curriculum_module_id],
    responsible: users[e.responsible_user_id] || null,
    createdBy: users[e.created_by_id] || null,
    updatedBy: users[e.updated_by_id] || null,
    source: editionSource(e),
    handbooks: raw.section_entries.filter(se => se.module_edition_id === e.id)
      .map(se => handbook[sections[se.section_id].handbook_id]),
  }));
  const edition = byId(editions);

  /* Curriculum modules: terms with a description (first, last, count) */
  const modules = raw.curriculum_modules.map(m => {
    const ts = editions.filter(e => e.curriculum_module_id === m.id).map(e => e.term)
      .sort((a, b) => a.order - b.order);
    return { ...m, editionCount: ts.length, first: ts[0] || null, last: ts[ts.length - 1] || null };
  });

  /* Study programs: expired flag, handbooks, latest term */
  const programs = raw.study_programs.map(p => {
    const hbs = handbooks.filter(h => h.study_program_id === p.id)
      .sort((a, b) => b.term.order - a.term.order);
    return {
      ...p,
      expired: !!p.expires_on && p.expires_on <= MOCK_TODAY,
      handbooks: hbs,
      handbookCount: hbs.length,
      latest: hbs[0] ? hbs[0].term : null,
      slug: p.short_name.toLowerCase().replace(/%/g, '').trim().replace(/\s+/g, '-'),
    };
  });

  return {
    raw, terms, term, users, editions, edition, sections, handbooks, handbook, modules, programs,
    module: byId(modules), program: byId(programs),
    subjectLabel: enumLabel('subject_area'),
    subjectAreas: [...raw.enums.subject_area].sort((a, b) => a.position - b.position),
    languageLabel: enumLabel('language'),
    editionSources: raw.enums.edition_source.values,
  };
}

/**
 * Old "Course Source", derived as in enums.json → edition_source:
 * cloned = copied and not edited since; lecturer = last editor is the
 * assigned lecturer; staff = anyone else (Dean of Studies).
 */
function editionSource(e) {
  if (e.cloned_from_id && e.updated_at === e.created_at) return 'cloned';
  if (e.responsible_user_id && e.updated_by_id === e.responsible_user_id) return 'lecturer';
  return 'staff';
}

/** Query string parameter as number, or the fallback. */
function paramId(name, fallback) {
  const v = new URLSearchParams(location.search).get(name);
  return v ? +v : fallback;
}
