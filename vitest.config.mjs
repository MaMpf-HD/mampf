import { defineConfig } from "vitest/config";

// Deliberately separate from vite.config.mjs, which needs the Ruby/Rails
// setup (vite-plugin-ruby, gem paths). Unit tests only cover plain TypeScript.
export default defineConfig({
  test: {
    include: ["app/frontend/**/*.test.ts"],
  },
});
