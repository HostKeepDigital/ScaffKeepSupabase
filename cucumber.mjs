// Cucumber config: plain-English scenarios in features/, code in step_definitions/.
export default {
  paths: ["features/**/*.feature"],
  import: ["features/support/**/*.mjs", "features/step_definitions/**/*.mjs"],
  format: ["progress", "html:reports/cucumber.html"],
  strict: true,
  tags: "not @pending", // agreed but not built yet
};
