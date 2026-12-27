-- lazy.nvim bootstrap and setup.
--
-- Clones lazy.nvim on first start, then loads LazyVim and the specs in
-- lua/plugins/.

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    { import = "plugins" },
  },
  defaults = {
    -- Custom specs load at startup unless they set keys, cmd, ft or event
    -- (nearly all of them do).
    lazy = false,
    -- Track the latest commit; individual specs pin `version` where releases
    -- are maintained (obsidian, pomo, kubectl, git-worktree…).
    version = false,
  },
  install = { colorscheme = { "tokyonight", "habamax" } },
  -- No plugin ships a rockspec; this skips the luarocks/hererocks setup and
  -- its Lua 5.1 health warnings.
  rocks = { enabled = false },
  -- Check for plugin updates in the background without notifications; the
  -- lazy statusline component and dashboard show the count.
  checker = { enabled = true, notify = false },
  performance = {
    rtp = {
      -- Built-in runtime plugins that are never used here (archives, :TOhtml,
      -- :Tutor); matchit, matchparen and netrw stay enabled.
      disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
    },
  },
})
