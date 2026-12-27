-- intellij-lsp.nvim: JetBrains' IntelliJ language server for Java and Kotlin.
--
-- Opt-in: `NVIM_INTELLIJ=1 nvim` uses it instead of jdtls and kotlin_lsp,
-- while plain `nvim` keeps those. The plugin is pre-alpha, and the server
-- needs an IntelliJ IDEA Ultimate licence after a 30-day trial.
--
-- The first start downloads the ~400 MB server bundle and asks once for a
-- region, EULA acceptance and usage statistics. Run :checkhealth intellij-lsp
-- afterwards.

local enabled = vim.env.NVIM_INTELLIJ == "1"

local specs = {
  {
    "JetBrains/intellij-lsp.nvim",
    cond = enabled,
    -- Loaded at startup rather than on a filetype: `nvim` in a project
    -- directory starts the Maven/Gradle import before any source file is open.
    lazy = false,
    dependencies = { "mfussenegger/nvim-dap" },
    opts = {
      -- Its <leader>b/B, <leader>d* and <leader>ws maps clash with LazyVim's
      -- buffer, debug and window groups; use \rr, \rt, \ts, \b… instead.
      keymaps = { prefix = "<localleader>" },
      colorscheme = false, -- Keep tokyonight.
      -- blink.cmp drives completion and picks the server up as an LSP source.
      completeopt = false,
      autotrigger = false,
      word_triggers = false,
      enter_accepts_completion = false,
    },
  },
}

if enabled then
  vim.list_extend(specs, {
    -- Hand Java over: no jdtls (java extra, java.lua, spring.lua).
    { "mfussenegger/nvim-jdtls", optional = true, cond = false },
    -- Hand Kotlin over: no kotlin_lsp (kotlin.lua).
    { "neovim/nvim-lspconfig", opts = { servers = { kotlin_lsp = { enabled = false } } } },
  })
end

return specs
