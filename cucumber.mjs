// Cucumber config: plain-English scenarios in features/, code in step_definitions/.
//
// Tags:
//   @pending    agreed behaviour, not built yet          -> never run
//   @quarantine built but known to fail (reason noted
//               in a comment above the scenario)         -> run only by the
//               non-blocking "quarantine" job on pushes to main
// A failing test is never deleted: tag it @quarantine instead.

const shared = {
  paths: ["features/**/*.feature"],
  import: ["features/support/**/*.mjs", "features/step_definitions/**/*.mjs"],
  strict: true,
};

// Normal run: must pass on every branch, PR and main.
export default {
  ...shared,
  format: ["progress", "html:reports/cucumber.html"],
  tags: "not @pending and not @quarantine",
};

// Known failures: reported on main, never block a merge.
export const quarantine = {
  ...shared,
  format: ["progress", "html:reports/quarantine.html"],
  tags: "@quarantine and not @pending",
};
