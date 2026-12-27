-- diffview.nvim: whole-branch diffs, file history and merge-conflict resolution.
--
-- Complements gitsigns and lazygit. GitHub pull-request review (octo.nvim)
-- comes from the LazyVim `util.octo` extra, which already maps
-- <leader>gp/gP/gi/gI and uses the Snacks picker, so no separate octo spec or
-- fzf-lua is needed here.

-- Diffview ships no close key; `q` closes it from the diff, file and history panes.
local close = { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } }

return {
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewToggleFiles" },
    keys = {
      { "<leader>gv", "<cmd>DiffviewOpen<cr>", desc = "Diffview (working tree)" },
      { "<leader>gV", "<cmd>DiffviewFileHistory %<cr>", desc = "File history (Diffview)" },
    },
    opts = {
      keymaps = {
        view = { close },
        file_panel = { close },
        file_history_panel = { close },
      },
    },
  },

  -- `util.octo` maps <leader>gS to Octo search, shadowing the Snacks picker's
  -- Git Stash. `:Octo search` remains available.
  { "pwntester/octo.nvim", optional = true, keys = { { "<leader>gS", false } } },
}
