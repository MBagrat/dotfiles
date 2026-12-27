-- obsidian.nvim: Obsidian vault integration.
--
-- Uses the maintained community fork; upstream epwalsh/obsidian.nvim is
-- archived. The vault path comes from $OBSIDIAN_VAULT (set in zsh exports).

local VAULT = vim.fs.normalize(vim.env.OBSIDIAN_VAULT or "~/Workspace/personal/obsidian/my-second-brain")

--- Lazy key spec that runs an `:Obsidian` subcommand.
---@param lhs string Key sequence.
---@param cmd string Obsidian subcommand.
---@param desc string which-key description.
---@param extra? table Extra key-spec fields, e.g. { mode = "v" } or { ft = "markdown" } for note-local actions.
---@return table spec
local function key(lhs, cmd, desc, extra)
  return vim.tbl_extend("force", { lhs, "<cmd>Obsidian " .. cmd .. "<cr>", desc = desc }, extra or {})
end

local note = { ft = "markdown" }
local selection = { mode = "v", ft = "markdown" }

return {
  "obsidian-nvim/obsidian.nvim",
  version = "*", -- Latest release instead of the latest commit.
  -- Load for notes inside the vault only, not every Markdown file (e.g.
  -- READMEs); the keys and command below still load it from anywhere.
  event = {
    "BufReadPre " .. VAULT .. "/*.md",
    "BufNewFile " .. VAULT .. "/*.md",
  },
  cmd = "Obsidian",
  dependencies = { "nvim-lua/plenary.nvim" },
  keys = {
    -- Vault-wide.
    key("<leader>on", "new", "New note"),
    key("<leader>oN", "new_from_template", "New note from template"),
    key("<leader>oq", "quick_switch", "Quick switch note"),
    key("<leader>os", "search", "Search notes"),
    key("<leader>ot", "tags", "Search tags"),
    key("<leader>od", "today", "Daily note (today)"),
    key("<leader>oy", "yesterday", "Daily note (yesterday)"),
    key("<leader>oD", "dailies", "Browse daily notes"),
    -- Current note.
    key("<leader>oo", "open", "Open in Obsidian app", note),
    key("<leader>ob", "backlinks", "Backlinks", note),
    key("<leader>ol", "links", "Links in note", note),
    key("<leader>oT", "template", "Insert template", note),
    key("<leader>op", "paste_img", "Paste image", note),
    key("<leader>or", "rename", "Rename note (update links)", note),
    key("<leader>oc", "toggle_checkbox", "Toggle checkbox", note),
    -- Visual selection.
    key("<leader>ox", "extract_note", "Extract selection to note", selection),
    key("<leader>ok", "link", "Link selection to existing note", selection),
    key("<leader>oK", "link_new", "Link selection to new note", selection),
  },
  opts = {
    -- `:Obsidian <cmd>` subcommands only; the legacy :ObsidianToday-style
    -- commands are removed in v4.0.
    legacy_commands = false,
    workspaces = { { name = "my-second-brain", path = VAULT } },

    -- render-markdown.nvim already draws checkboxes, bullets and links;
    -- obsidian's own UI layer on top would render them twice.
    ui = { enable = false },

    -- Vault notes are named by their literal title (e.g. Budapest.md) rather
    -- than a zettel timestamp; untitled notes fall back to a zettel id.
    note_id_func = function(title)
      if title and title ~= "" then
        return title
      end
      return require("obsidian.builtin").zettel_id()
    end,

    -- Daily notes live in the vault root as YYYY-MM-DD.md (the Obsidian app default).
    daily_notes = {
      date_format = "YYYY-MM-DD",
      default_tags = { "daily-notes" },
      workdays_only = false,
    },

    -- Mirrors .obsidian/templates.json; the folder is created on first load.
    templates = {
      folder = "meta/templates",
      date_format = "DD-MM-YYYY",
      time_format = "HH:mm",
    },

    -- Pasted images (<leader>op, requires pngpaste) go here, relative to the
    -- vault root; snacks.image resolves them for inline preview in kitty.
    attachments = { folder = "attachments" },
  },
}
