-- overseer.nvim: background task runner with output panels.
--
-- Runs Gradle builds, bootRun and ad-hoc shell tasks, under the <leader>j
-- (jvm) group next to the spring.lua keymaps. Overseer ships no Gradle or
-- Maven templates, so the provider below offers the shared task list from
-- lua/util/jvm.lua (the same tasks as the <leader>j keymaps), run through the
-- project's wrapper when present.

--- Template provider for the shared JVM task list.
---
--- A TemplateProvider (registered in code, needs `name`) rather than a
--- TemplateFileProvider (for lua/overseer/template/*.lua modules). Generating
--- is cheap (a few stat calls), so there is no `cache_key`: overseer only
--- invalidates its cache when the key *file* is written, which would go stale
--- for a root directory.
---@type overseer.TemplateProvider
local jvm_provider = {
  name = "jvm",
  generator = function(opts)
    local jvm = require("util.jvm")
    local root = jvm.root(opts.dir)
    if not root then
      return "No Gradle/Maven project found"
    end
    local tool = jvm.tool(root)
    return vim.tbl_map(function(task)
      return {
        name = tool.name .. " " .. task.name,
        builder = function()
          return {
            cmd = vim.list_extend({ tool.bin }, tool.gradle and task.gradle or task.maven),
            cwd = root,
          }
        end,
      }
    end, jvm.TASKS)
  end,
}

return {
  "stevearc/overseer.nvim",
  -- v2 command set; OverseerRunCmd/Info/Build/QuickAction/ClearCache were removed.
  cmd = { "OverseerOpen", "OverseerClose", "OverseerToggle", "OverseerRun", "OverseerShell", "OverseerTaskAction" },
  keys = {
    { "<leader>jo", "<cmd>OverseerToggle<cr>", desc = "Overseer task list" },
    { "<leader>jR", "<cmd>OverseerRun<cr>", desc = "Overseer run task" },
  },
  config = function(_, opts)
    local overseer = require("overseer")
    overseer.setup(opts)
    overseer.register_template(jvm_provider)
  end,
}
