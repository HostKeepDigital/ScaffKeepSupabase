// Test runner config, kept separate from vite.config.js so the
// Base44 build plugin is not loaded during tests.
import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: ["tests/**/*.test.{js,ts}"],
    environment: "node",
  },
});
