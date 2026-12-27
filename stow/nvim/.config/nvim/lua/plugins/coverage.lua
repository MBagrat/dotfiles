-- nvim-coverage: JaCoCo coverage signs next to neotest results.
--
-- Run the Gradle `jacocoTestReport` task (or Maven `jacoco:report`) first.
--
-- The plugin's defaults are cwd-relative (build/reports/... and
-- dir_prefix=src/main/java), so in a multimodule project they only work after
-- :cd-ing into the module. Both are resolved from the module that owns the
-- current buffer instead.

--- JaCoCo XML report for the module that owns the current buffer.
---
--- `coverage_file` may be a function, but `dir_prefix` must be a string. The
--- Java loader reads `dir_prefix` right after resolving `coverage_file`, so it
--- is updated here as a side effect.
---@return string path The module's report, or the plugin's cwd-relative default outside a project.
local function jacoco_report()
  local build_file = vim.fs.find({ "build.gradle.kts", "build.gradle", "pom.xml" }, {
    path = vim.fs.dirname(vim.api.nvim_buf_get_name(0)),
    upward = true,
  })[1]
  if not build_file then
    return "build/reports/jacoco/test/jacocoTestReport.xml"
  end
  local module = vim.fs.dirname(build_file)
  require("coverage.config").opts.lang.java.dir_prefix = vim.fs.joinpath(module, "src/main/java")
  local rel = vim.endswith(build_file, "pom.xml") and "target/site/jacoco/jacoco.xml"
    or "build/reports/jacoco/test/jacocoTestReport.xml"
  return vim.fs.joinpath(module, rel)
end

return {
  "andythigpen/nvim-coverage",
  -- The Java loader parses the JaCoCo XML with neotest.lib.xml.
  dependencies = { "nvim-lua/plenary.nvim", "nvim-neotest/neotest" },
  cmd = { "Coverage", "CoverageLoad", "CoverageShow", "CoverageHide", "CoverageToggle", "CoverageSummary" },
  keys = {
    { "<leader>tc", "<cmd>Coverage<cr>", desc = "Coverage (load & show)" },
    { "<leader>tC", "<cmd>CoverageSummary<cr>", desc = "Coverage summary" },
  },
  opts = {
    auto_reload = true,
    lang = { java = { coverage_file = jacoco_report } },
  },
}
