-- git-worktree.nvim: switch, create and delete git worktrees.
--
-- Uses polarmutex's v2 fork of ThePrimeagen's plugin. Its bundled telescope
-- extension is unused (this setup uses the Snacks picker), so the pickers
-- below go through vim.ui.select and vim.ui.input instead.

---@class Worktree
---@field path string Absolute path of the worktree.
---@field branch string Branch name, "(detached)" or "(bare)".

--- Worktrees of the current repository.
---
--- Excludes the bare entry and the current worktree: switching to it is a
--- no-op, and deleting it would remove the cwd out from under Neovim.
---@return Worktree[]? worktrees nil when the cwd is not inside a git repository.
local function worktrees()
  local out = vim.fn.systemlist({ "git", "worktree", "list", "--porcelain" })
  if vim.v.shell_error ~= 0 then
    vim.notify("Not a git repository", vim.log.levels.WARN)
    return nil
  end
  local cwd = vim.fs.normalize(vim.uv.cwd() or "")
  local list, wt = {}, nil
  -- Porcelain output: one blank-line-separated block per worktree; the
  -- appended "" acts as a final separator.
  for _, line in ipairs(vim.list_extend(out, { "" })) do
    local path = line:match("^worktree (.+)$")
    if path then
      wt = { path = path, branch = "(detached)" }
    elseif wt and line == "bare" then
      wt.branch = "(bare)"
    elseif wt and line:match("^branch ") then
      wt.branch = line:match("^branch refs/heads/(.+)$") or line:sub(8)
    elseif wt and line == "" then
      if wt.branch ~= "(bare)" and vim.fs.normalize(wt.path) ~= cwd then
        table.insert(list, wt)
      end
      wt = nil
    end
  end
  return list
end

--- Prompt for one of the other worktrees with vim.ui.select.
---@param prompt string Picker title.
---@param cb fun(path: string) Called with the chosen worktree's path.
local function pick(prompt, cb)
  local list = worktrees()
  if not list then
    return
  end
  if #list == 0 then
    return vim.notify("No other worktrees", vim.log.levels.INFO)
  end
  vim.ui.select(list, {
    prompt = prompt,
    format_item = function(wt)
      return string.format("%-30s %s", wt.branch, vim.fn.fnamemodify(wt.path, ":~"))
    end,
  }, function(wt)
    if wt then
      cb(wt.path)
    end
  end)
end

--- Switch to another worktree.
local function switch()
  pick("Switch worktree", function(path)
    require("git-worktree").switch_worktree(path)
  end)
end

--- Create a worktree for a branch, prompting for the branch and the path.
local function create()
  vim.ui.input({ prompt = "Worktree branch: " }, function(branch)
    if not branch or branch == "" then
      return
    end
    -- feature/foo becomes ../feature-foo rather than a nested ../feature/foo.
    local default = "../" .. branch:gsub("/", "-")
    vim.ui.input({ prompt = "Worktree path: ", default = default }, function(path)
      if path and path ~= "" then
        require("git-worktree").create_worktree(path, branch, "origin")
      end
    end)
  end)
end

--- Delete another worktree.
---
--- Tries a clean delete first; if git refuses (modified or untracked files, a
--- locked worktree), offers a forced delete. `force` is a required parameter
--- in the v2 signature.
local function delete()
  pick("Delete worktree", function(path)
    local gwt = require("git-worktree")
    gwt.delete_worktree(path, false, {
      -- Runs inside the plenary job callback, off the main loop.
      on_failure = vim.schedule_wrap(function()
        vim.ui.select({ "Yes", "No" }, { prompt = "Delete failed. Force delete " .. path .. "?" }, function(choice)
          if choice == "Yes" then
            gwt.delete_worktree(path, true, {})
          end
        end)
      end),
    })
  end)
end

return {
  {
    "polarmutex/git-worktree.nvim",
    version = "^2",
    keys = {
      { "<leader>gw", switch, desc = "Switch worktree" },
      { "<leader>gW", create, desc = "Create worktree" },
      { "<leader>gX", delete, desc = "Delete worktree" },
    },
    -- v2 has no setup(); register the built-in hook so the current buffer
    -- follows a switch. There is no DELETE hook: the current worktree cannot
    -- be picked for deletion, so reloading the root (`e .`) would only replace
    -- the open buffer with a directory listing.
    config = function()
      local Hooks = require("git-worktree.hooks")
      Hooks.register(Hooks.type.SWITCH, Hooks.builtins.update_current_buffer_on_switch)
    end,
  },
}
