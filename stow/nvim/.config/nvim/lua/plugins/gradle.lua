-- gradle.nvim: Gradle task and dependency explorer.
--
-- Complements the bootRun/test keymaps in spring.lua when browsing
-- multimodule projects.

--- Gradle executable for the project in the current working directory.
---
--- The plugin always runs `gradle_executable` (default: the global Homebrew
--- gradle) with `-p <project>`, which can disagree with the version the
--- project pins and spring.lua's keymaps use through ./gradlew. The path is
--- absolute because the plugin does not set a job cwd.
---@return string executable The project's gradlew, or the global `gradle`.
local function gradle_executable()
  local jvm = require("util.jvm")
  local root = jvm.root(vim.uv.cwd())
  local tool = root and jvm.tool(root)
  -- Only the Gradle wrapper; Maven projects and wrapper-less ones use the global gradle.
  return tool and tool.bin == "./gradlew" and vim.fs.joinpath(root, "gradlew") or "gradle"
end

return {
  "oclay1st/gradle.nvim",
  cmd = { "Gradle", "GradleExec", "GradleInit", "GradleFavorites" },
  dependencies = { "MunifTanjim/nui.nvim" },
  keys = {
    { "<leader>jg", "<cmd>Gradle<cr>", desc = "Gradle projects" },
    { "<leader>jG", "<cmd>GradleExec<cr>", desc = "Gradle exec command" },
  },
  config = function(_, opts)
    opts.gradle_executable = gradle_executable()
    require("gradle").setup(opts)
    -- Follow :cd and worktree switches.
    vim.api.nvim_create_autocmd("DirChanged", {
      group = vim.api.nvim_create_augroup("gradle_wrapper", { clear = true }),
      callback = function()
        require("gradle.config").options.gradle_executable = gradle_executable()
      end,
    })
  end,
}
