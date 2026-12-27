-- dooing: floating todo lists.
--
-- Keeps a global list (stdpath("data")/dooing_todos.json) and a per-project
-- list (dooing.json in the git root). Commands: :Dooing, :DooingLocal and
-- :DooingDue, plus `:Dooing add|list|set` from the command line.

return {
  {
    "atiladefreitas/dooing",
    -- Loaded shortly after startup rather than on a key or command, so the
    -- due-date reminder (due_notifications.on_startup) still fires without
    -- delaying the first screen.
    event = "VeryLazy",
    cmd = { "Dooing", "DooingLocal", "DooingDue" },
    opts = {
      -- The default global keys (<leader>td/tD/tN) sit in LazyVim's <leader>t
      -- test group, where <leader>td is DAP "Debug Nearest", so they move to a
      -- dedicated <leader>T group. All other keys (i, x, d, e, ?, <leader>p…)
      -- are mapped only inside the dooing window.
      keymaps = {
        toggle_window = "<leader>Tt",
        open_project_todo = "<leader>Tp",
        show_due_notification = "<leader>Td",
        -- Window-local, so a single key replaces <leader>tn. It only shadows
        -- search-next, and dooing provides its own search on `/`.
        create_nested_task = "n",
      },
    },
  },

  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>T", group = "todos", mode = "n" } } },
  },
}
