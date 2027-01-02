-- TypeScript overrides for the LazyVim `lang.typescript.tsc` and
-- `lang.typescript.oxc` extras.
--
-- tsc is TypeScript 7's native language server (`tsc --lsp`), which replaces
-- vtsls. The oxc extra adds oxlint diagnostics through its language server,
-- which attaches only in projects with an oxlint config.

--- Formatters that should never run, removed from every conform filetype.
---
--- oxfmt: the oxc extra appends it to every JS/TS/JSON filetype with no
--- project check, so it would reformat after Prettier (ignoring .prettierrc,
--- e.g. drivo's printWidth 120) and rewrite unrelated JSON such as
--- lazy-lock.json. Prettier (`formatting.prettier`) stays the formatter.
local DROP = { oxfmt = true }

return {
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      for ft, list in pairs(opts.formatters_by_ft or {}) do
        if type(list) == "table" then
          opts.formatters_by_ft[ft] = vim.tbl_filter(function(f)
            return not DROP[f]
          end, list)
        end
      end
    end,
  },

  -- The oxc extra also asks Mason for oxfmt; nothing uses it now.
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = vim.tbl_filter(function(pkg)
        return not DROP[pkg]
      end, opts.ensure_installed or {})
    end,
  },
}
