-- Brewfile.vim: syntax highlighting for Homebrew Brewfiles.
--
-- Loaded at startup rather than on a filetype: the plugin's own ftdetect
-- script is what recognizes Brewfiles, so an `ft` trigger could never fire.
-- It is a tiny ftdetect/syntax-only plugin, so eager loading costs nothing.

return {
  "bfontaine/Brewfile.vim",
  lazy = false,
}
