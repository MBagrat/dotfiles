-- treesj: split or join syntax nodes with treesitter.
--
-- Toggles argument lists, builder chains and annotations between one line and
-- one item per line.

return {
  "Wansmer/treesj",
  keys = {
    { "<leader>cj", "<cmd>TSJToggle<cr>", desc = "Split/Join toggle" },
  },
  opts = {
    use_default_keymaps = false,
    max_join_length = 150,
  },
}
