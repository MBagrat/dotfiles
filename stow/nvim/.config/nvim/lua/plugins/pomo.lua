-- pomo.nvim: Pomodoro timers (:TimerStart 25m Work, :TimerRepeat, :TimerSession).
--
-- Notifications go through vim.notify, i.e. LazyVim's Snacks notifier; adding
-- nvim-notify would only introduce a second notification system.

return {
  "epwalsh/pomo.nvim",
  version = "*", -- Latest release instead of the latest commit.
  cmd = {
    "TimerStart",
    "TimerRepeat",
    "TimerSession",
    "TimerStop",
    "TimerPause",
    "TimerResume",
    "TimerShow",
    "TimerHide",
  },
  opts = {},
}
