-- Disabled plugins: LazyVim defaults that are turned off entirely.
--
-- `enabled = false` removes a plugin from the spec, so `:Lazy clean`
-- uninstalls it. Use `cond = false` instead for plugins that are only
-- toggled off temporarily.

return {
  -- Tabs-style buffer line; buffers are switched with the picker and harpoon.
  { "akinsho/bufferline.nvim", enabled = false },
}
