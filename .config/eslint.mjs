import eslint from "@eslint/js";
import stylistic from "@stylistic/eslint-plugin";
import erb from "eslint-plugin-erb";
import globals from "globals";
import tseslint from "typescript-eslint";

const ignoreFilesWithSprocketRequireSyntax = [
  "app/assets/config/manifest.js",
  "vendor/assets/javascripts/thredded_timeago.js",
];

const customGlobals = {
  TomSelect: "readable",
  bootstrap: "readable",

  // Rails globals
  Routes: "readable",
  App: "readable",
  ActionCable: "readable",
  ActiveStorage: "readable",

  thymeAttributes: "readable",

  // Common global methods
  initBootstrapPopovers: "readable",

  // KaTeX
  renderMathInElement: "readable",

  Sortable: "readable",

  fillOptionsByAjax: "readable",
  previewTrixTalkContent: "readable",

  mermaid: "readable",
};

export default tseslint.config(
  {
    // Globally ignore the following paths
    ignores: [
      "node_modules/",
      "tmp/",
      "public/packs/",
      "public/packs-test/",
      "public/vite*/",
      "public/uploads/",
      ...ignoreFilesWithSprocketRequireSyntax,
      "architecture/src/js/mermaid.min.js",
      "architecture/book/**",
      "app/frontend/js/mampf_routes.js"
    ],
  },
  {
    files: ["**/*.ts", "**/*.js"],
    plugins: {
      "@stylistic": stylistic,
    },
    extends: [
      eslint.configs.recommended,
      // Allow linting of ERB files, see https://github.com/Splines/eslint-plugin-erb
      erb.configs.recommended,
      tseslint.configs.recommendedTypeChecked,
      tseslint.configs.strictTypeChecked,
    ],
    rules: {
      ...stylistic.configs.customize({
        "indent": 2,
        "jsx": false,
        "quote-props": "always",
        "semi": true,
        "brace-style": "1tbs",
      }).rules,
      "@stylistic/quotes": ["error", "double", { avoidEscape: true }],
      // The base rule does not understand TypeScript (e.g. constructor parameter
      // properties) and reports false positives. The @typescript-eslint rule
      // below checks JavaScript and TypeScript files alike.
      "no-unused-vars": "off",
      // https://playwright.dev/docs/best-practices#lint-your-tests
      "@typescript-eslint/no-floating-promises": "error",
      "@typescript-eslint/restrict-template-expressions": ["error", { allowNumber: true }],
      "@typescript-eslint/no-unsafe-member-access": "off",
      "@typescript-eslint/no-unsafe-call": "off",
      "@typescript-eslint/no-unsafe-assignment": "off",
      "@typescript-eslint/no-unsafe-argument": "off",
      "@typescript-eslint/no-explicit-any": "off",
      // annotation tools make heavy use of this unfortunately
      "@typescript-eslint/no-this-alias": "off",
      "@typescript-eslint/no-unused-vars": ["warn", { argsIgnorePattern: "^_" }],
    },
    languageOptions: {
      ecmaVersion: 2022,
      sourceType: "module",
      globals: {
        ...customGlobals,
        ...globals.browser,
        ...globals.jquery,
        ...globals.node,
      },
      parserOptions: {
        // https://typescript-eslint.io/blog/project-service
        projectService: true,
        tsconfigRootDir: import.meta.dirname,
      },
    },
    linterOptions: {
      // see https://github.com/Splines/eslint-plugin-erb/releases/tag/v2.0.1
      reportUnusedDisableDirectives: "off",
    },
  },
  {
    // Each Playwright worker talks to its own app server, which is set up by
    // the `baseURL` fixture in e2e/_support/fixtures.ts (re-exports everything
    // from @playwright/test). Plain `test` would use worker 0's server only.
    files: ["e2e/**/*.spec.ts"],
    rules: {
      "no-restricted-imports": ["error", {
        paths: [{
          name: "@playwright/test",
          message: "Import from the e2e/_support/fixtures instead, "
            + "so that each worker uses its own app server.",
        }],
      }],
    },
  },
  {
    // Disable type-checked linting
    // https://typescript-eslint.io/troubleshooting/typed-linting/#how-do-i-disable-type-checked-linting-for-a-file
    // https://typescript-eslint.io/troubleshooting/typed-linting/#i-get-errors-telling-me--was-not-found-by-the-project-service-consider-either-including-it-in-the-tsconfigjson-or-including-it-in-allowdefaultproject
    files: ["**/*.js", "**/*.mjs", "**/*.mts"],
    extends: [tseslint.configs.disableTypeChecked],
  }
);
