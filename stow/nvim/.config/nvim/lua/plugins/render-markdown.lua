-- render-markdown.nvim: in-buffer Markdown rendering.
--
-- Extends the LazyVim `lang.markdown` extra, which installs the plugin and
-- provides the <leader>um toggle. This file is the single source of truth for
-- render-markdown options.

return {
  "MeanderingProgrammer/render-markdown.nvim",
  opts = {
    code = { sign = false, width = "block", right_pad = 1 },
    heading = {
      sign = false,
      -- The extra clears heading icons; restore render-markdown's own set.
      icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
    },
    -- The extra disables checkboxes, and obsidian.lua turns off obsidian's own
    -- UI, so this is the only renderer for [ ] / [x] in notes.
    checkbox = { enabled = true },
  },
}
