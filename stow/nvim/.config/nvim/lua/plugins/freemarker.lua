-- vim-freemarker: syntax highlighting for FreeMarker templates (*.ftl).
--
-- Highlighting only: no treesitter parser or Mason language server exists
-- for FreeMarker.

return {
  "andreshazard/vim-freemarker",
  ft = "freemarker",
  init = function()
    -- Neovim maps *.ftl to Fluent, and the plugin's ftdetect only overrides
    -- that after the fact, which leaves `nvim file.ftl` on Fluent syntax.
    vim.filetype.add({ extension = { ftl = "freemarker" } })
  end,
}
