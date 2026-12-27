-- blink.cmp: completion engine (LazyVim `coding.blink` extra).
--
-- Overrides for sorting, typo tolerance, menu layout, command-line completion
-- and snippet visibility.

--- Filetypes whose friendly-snippets are dropped because the language server
--- already offers richer equivalents (jdtls: sysout, foreach, main, try…);
--- otherwise every trigger shows up twice in the menu.
---@type table<string, boolean>
local NO_FRIENDLY_SNIPPETS = { java = true }

return {
  {
    "saghen/blink.cmp",
    opts = {
      fuzzy = {
        -- blink default: { "score", "sort_text" }.
        -- "exact": an item whose label exactly matches the typed text comes
        -- first, even when frecency or proximity boosted a longer match above it.
        -- "label": final tie-break, so items with equal score and no sortText
        -- (buffer words, snippets) keep their order between keystrokes.
        sorts = { "exact", "score", "sort_text", "label" },
        -- No typo-tolerant matching: fewer odd matches for long names, at the
        -- cost of a mistyped letter finding nothing (default: 1 typo per 4
        -- typed characters).
        max_typos = function()
          return 0
        end,
      },
      completion = {
        menu = {
          draw = {
            -- blink's default columns plus the source (LSP, Snippets, Buffer,
            -- Path) on the right, which makes the ordering easy to read.
            columns = {
              { "kind_icon" },
              { "label", "label_description", gap = 1 },
              { "source_name" },
            },
          },
        },
        -- No menu while jumping between snippet fields with <Tab> (default: true).
        trigger = { show_in_snippet = false },
      },
      cmdline = {
        keymap = {
          -- LazyVim's cmdline preset leaves Up/Down to Vim's history recall,
          -- which ignores the open menu. Move through the menu instead, and
          -- fall back to history when it is closed.
          ["<Down>"] = { "select_next", "fallback" },
          ["<Up>"] = { "select_prev", "fallback" },
        },
        completion = {
          menu = {
            -- Also open the menu automatically in / and ? search, with words
            -- from the buffer (LazyVim: only in : commands).
            auto_show = function()
              local type = vim.fn.getcmdtype()
              return type == ":" or type == "/" or type == "?"
            end,
          },
        },
      },
      sources = {
        providers = {
          snippets = {
            -- After a trigger character (`list.`, `obj->`) the menu is for
            -- members; snippets only appear once a word is being typed.
            should_show_items = function(ctx)
              return ctx.trigger.initial_kind ~= "trigger_character"
            end,
            opts = {
              -- Runs once per (filetype, snippet file) when the registry loads.
              filter_snippets = function(ft, file)
                return not (NO_FRIENDLY_SNIPPETS[ft] and file:find("friendly-snippets", 1, true))
              end,
            },
          },
        },
      },
    },
  },
}
