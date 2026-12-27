-- Kotlin IDE layer on top of the LazyVim `lang.kotlin` extra.
--
-- The extra provides treesitter, ktlint and the kotlin-debug-adapter DAP
-- configurations. Spring Boot integration and the <leader>j run/test keymaps
-- live in spring.lua.
--
-- Indentation: ktlint and IntelliJ use 4 spaces, which is already the global
-- default in config/options.lua, so no Kotlin-specific override is needed.

--- Nearest detekt configuration, walking up from `path`.
---
--- Matches a detekt.yml next to the sources, or the Gradle plugin's default
--- config/detekt/detekt.yml.
---@param path string File or directory to start from.
---@return string? config Path to the configuration file, if any.
local function detekt_config(path)
  for dir in vim.fs.parents(path) do
    for _, rel in ipairs({ "detekt.yml", "config/detekt/detekt.yml" }) do
      local file = vim.fs.joinpath(dir, rel)
      if vim.uv.fs_stat(file) then
        return file
      end
    end
  end
end

return {
  -- JetBrains' official Kotlin LSP (IntelliJ-based; understands Gradle and
  -- Maven project models, including build.gradle.kts). It replaces the
  -- community kotlin_language_server that the extra configures, which is
  -- archived and crashes on startup with JDK 25 (IllegalArgumentException: 25.0.3).
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        kotlin_lsp = {
          -- The default root_markers stop at the *nearest* pom.xml, which in a
          -- Maven multi-module project is whichever submodule was opened;
          -- kotlin-lsp then imports only that module, and references from
          -- sibling modules come back empty. Prefer an explicit workspace or
          -- Gradle root; otherwise climb the contiguous chain of pom.xml
          -- directories to the aggregator pom.
          root_dir = function(bufnr, on_dir)
            local fname = vim.api.nvim_buf_get_name(bufnr)
            local root = vim.fs.root(fname, { "settings.gradle", "settings.gradle.kts", "workspace.json" })
            if not root then
              for dir in vim.fs.parents(fname) do
                if vim.uv.fs_stat(vim.fs.joinpath(dir, "pom.xml")) then
                  root = dir
                elseif root then
                  break
                end
              end
            end
            on_dir(root or vim.fs.root(fname, { "build.gradle", "build.gradle.kts", ".git" }))
          end,
          -- LazyVim's global <leader>co only appears when the server
          -- advertises source.organizeImports, which kotlin-lsp does not. The
          -- server still handles the action: it expands wildcard imports per
          -- .editorconfig ij_kotlin_name_count and drops unused ones.
          -- Known gap: IntelliJ's built-in star list (java.util.*,
          -- kotlinx.android.synthetic.*) is never expanded, because
          -- ij_kotlin_packages_to_use_star_imports is ignored as of kotlin-lsp
          -- 262.8190.0. Fix those by hand when ktlint flags them.
          keys = {
            {
              "<leader>co",
              LazyVim.lsp.action["source.organizeImports"],
              desc = "Organize Imports",
              has = "codeAction",
            },
          },
        },
        kotlin_language_server = { enabled = false },
      },
    },
  },

  -- The extra wires dap.adapters.kotlin to the kotlin-debug-adapter binary,
  -- but only ensures ktlint is installed.
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "kotlin-debug-adapter", "detekt" } },
  },

  -- Two ktlint CLI problems break conform's default stdin invocation:
  --  1. ktlint exits 1 whenever violations it cannot auto-correct remain
  --     (wildcard imports, max-line-length…), so conform discarded the whole
  --     format even though the formatted code was fine.
  --  2. In --stdin mode ktlint prints the result through printf, so a literal
  --     %s anywhere in the source crashes it mid-write and only a truncated
  --     prefix reaches stdout (MissingFormatArgumentException, ktlint 1.8.0).
  -- Formatting a temp file in place avoids the printf path entirely (after a
  -- crash the temp file is left untouched and the buffer stays intact), and
  -- exit code 1 (violations remain) is accepted as success; the violations
  -- still surface through nvim-lint. The temp file's .conform.* name trips the
  -- standard:filename rule, which is harmless: the rule is not
  -- auto-correctable, so it never edits the code, and diagnostics come from
  -- nvim-lint on the real file name.
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters = {
        ktlint = {
          stdin = false,
          args = { "--format", "--log-level=none", "$FILENAME" },
          exit_codes = { 0, 1 },
        },
      },
    },
  },

  -- Show detekt findings inline (next to ktlint) in projects that have a
  -- detekt configuration; nvim-lint appends the buffer path after --input.
  -- linters_by_ft lists are replaced, not extended, across specs, so ktlint
  -- from the extra is restated alongside detekt.
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters_by_ft = { kotlin = { "ktlint", "detekt" } },
      linters = {
        detekt = {
          condition = function(ctx)
            return detekt_config(ctx.filename) ~= nil
          end,
          args = {
            "--build-upon-default-config",
            "--config",
            function()
              return detekt_config(vim.api.nvim_buf_get_name(0))
            end,
            "--input",
          },
        },
      },
    },
  },

  -- Kotest specs in the neotest UI. Kotlin JUnit tests run through the
  -- <leader>jT / <leader>jn Gradle/Maven filters in spring.lua instead, since
  -- no reliable JUnit adapter exists for Kotlin yet.
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = { "codymikol/neotest-kotlin" },
    opts = { adapters = { ["neotest-kotlin"] = {} } },
  },

  -- The extra registers ktlint in both nvim-lint and none-ls, which reports
  -- every diagnostic twice. Drop the none-ls copy: nvim-lint keeps the
  -- diagnostics and conform keeps the formatting.
  {
    "nvimtools/none-ls.nvim",
    optional = true,
    opts = function(_, opts)
      opts.sources = vim.tbl_filter(function(source)
        return source.name ~= "ktlint"
      end, opts.sources or {})
    end,
  },
}
