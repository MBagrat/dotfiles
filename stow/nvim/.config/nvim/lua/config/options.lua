-- Editor options: only deviations from the LazyVim and Neovim defaults.
--
-- LazyVim defaults:
-- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua

-- vim.opt accepts plain values in assignments, but Neovim's type annotations
-- only allow vim.Option objects there.
---@diagnostic disable: assign-type-mismatch
local opt = vim.opt

-- UI.
opt.cmdheight = 0
opt.scrolloff = 10 -- LazyVim: 4.
opt.title = true
opt.breakindent = true
opt.inccommand = "split" -- LazyVim: "nosplit".
opt.splitkeep = "cursor" -- LazyVim: "screen".
opt.mouse = "nicr" -- LazyVim: "a" (no mouse in visual mode).
opt.colorcolumn = "120"

-- Text: comments hard-wrap at 120, matching the colorcolumn; code does not.
-- Removing "t" from formatoptions stops LazyVim's "jcroqlnt" from wrapping
-- code lines too.
opt.textwidth = 120
opt.formatoptions:remove("t")

-- Indentation: 4 spaces (LazyVim: 2; expandtab is already on).
opt.shiftwidth = 4
opt.tabstop = 4

-- :find searches recursively, excluding node_modules.
opt.path:append("**")
opt.wildignore:append("*/node_modules/*")

-- No zsh treesitter parser exists; the bash parser covers most zsh syntax.
vim.treesitter.language.register("bash", "zsh")

-- Providers: no installed plugin is a remote plugin (there is no
-- rplugin.vim), so none needs a Node, Python, Perl or Ruby host. Re-enable
-- one (and point node_host_prog / python3_host_prog at it) if a plugin ever
-- requires it.
for _, p in ipairs({ "node", "perl", "python3", "ruby" }) do
  vim.g["loaded_" .. p .. "_provider"] = 0
end
