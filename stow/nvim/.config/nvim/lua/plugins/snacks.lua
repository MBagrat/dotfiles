-- snacks.nvim: LazyVim's UI toolkit (picker, explorer, image, notifier…).
--
-- Overrides for image rendering and for the file, grep, todo and project
-- pickers.

--- Directories that directly contain git repositories, anywhere under `root`.
---
--- Used as `dev` roots for the projects picker, which only looks at the
--- immediate children of each dev root. Stops descending once a repository is
--- found, and skips dot-directories and build output.
---@param root string Directory to scan.
---@param max_depth integer Maximum directory depth below `root`.
---@return string[] parents Parent directories of repositories, or `{ root }` if none were found.
local function repo_parents(root, max_depth)
  root = vim.fs.normalize(root)
  local skip = { node_modules = true, target = true, build = true, out = true }
  local parents, seen = {}, {}

  ---@param dir string
  ---@param depth integer
  local function scan(dir, depth)
    if depth > max_depth then
      return
    end
    for name, type in vim.fs.dir(dir) do
      if type == "directory" and name:sub(1, 1) ~= "." and not skip[name] then
        local path = dir .. "/" .. name
        if vim.uv.fs_stat(path .. "/.git") then
          if not seen[dir] then
            seen[dir] = true
            table.insert(parents, dir)
          end
        else
          scan(path, depth + 1)
        end
      end
    end
  end
  if vim.fn.isdirectory(root) == 1 then
    scan(root, 1)
  end
  return #parents > 0 and parents or { root }
end

return {
  "folke/snacks.nvim",
  opts = {
    -- Inline image rendering through the kitty graphics protocol; works inside
    -- tmux thanks to `allow-passthrough on` in tmux.conf.
    image = {
      enabled = true,
      -- Resolve Obsidian attachments (e.g. ![[foo.png]]) against the vault.
      -- Only when obsidian.nvim is already loaded (i.e. a vault note is open);
      -- requiring it here would load it for every Markdown image anywhere.
      resolve = function(path, src)
        if not package.loaded["obsidian"] then
          return
        end
        local api = require("obsidian.api")
        if api.path_is_note(path) then
          return api.resolve_image_path(src)
        end
      end,
    },
    -- Include dot-directories in file, grep and todo search; otherwise nothing
    -- under stow/*/.config/ in this dotfiles repo is ever found (nor .github/,
    -- .mvn/… elsewhere). Git-ignored files stay excluded; <a-h> toggles them.
    picker = {
      sources = {
        files = { hidden = true },
        grep = { hidden = true },
        todo_comments = { hidden = true },
        -- List every git repository under ~/Workspace in <leader>fp, however
        -- deeply nested, not only those with recently opened files.
        projects = { dev = repo_parents("~/Workspace", 5) },
      },
    },
  },
}
