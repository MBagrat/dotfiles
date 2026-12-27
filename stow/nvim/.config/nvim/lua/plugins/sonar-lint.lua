-- sonarlint.nvim: SonarLint diagnostics for Java and XML (pom.xml, config files).
--
-- The language server and analyzer jars come from the Mason
-- `sonarlint-language-server` package. Recent versions no longer bundle
-- sonarkotlin.jar, so Kotlin is not wired up.

--- Analyzer jars passed to the server, by base name.
---@type string[]
local ANALYZERS = { "sonarjava", "sonarjavasymbolicexecution", "sonarxml" }

return {
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "sonarlint-language-server" } },
  },
  {
    "sonarlint.nvim",
    url = "https://gitlab.com/schrieveslaach/sonarlint.nvim",
    ft = { "java", "xml" },
    dependencies = { "mason-org/mason.nvim" },
    config = function()
      local cmd = { vim.fn.expand("$MASON/bin/sonarlint-language-server"), "-stdio", "-analyzers" }
      for _, name in ipairs(ANALYZERS) do
        table.insert(cmd, vim.fn.expand("$MASON/share/sonarlint-analyzers/" .. name .. ".jar"))
      end

      local opts = { server = { cmd = cmd }, filetypes = { "java", "xml" } }

      -- SonarLint only pairs with a jdtls client that has the same root_dir,
      -- but it roots itself at the nearest .git. In a monorepo (git root above
      -- the Gradle/Maven root) the two never match and SonarLint gets no
      -- classpath. setup() reads opts.root_dir on every FileType event, so set
      -- it to jdtls's root just before (autocmds run in definition order).
      vim.api.nvim_create_autocmd("FileType", {
        pattern = opts.filetypes,
        group = vim.api.nvim_create_augroup("sonarlint_root", { clear = true }),
        callback = function(ev)
          local jdtls = vim.lsp.config.jdtls
          opts.root_dir = jdtls and vim.fs.root(ev.buf, jdtls.root_markers)
        end,
      })
      require("sonarlint").setup(opts)
    end,
  },
}
