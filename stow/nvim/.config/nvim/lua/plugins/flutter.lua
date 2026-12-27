-- flutter-tools.nvim: Flutter IDE layer on top of the LazyVim `lang.dart` extra.
--
-- The extra already wires treesitter, dart_format on save (conform) and
-- neotest-dart. flutter-tools adds the Flutter side: run, hot reload, devices,
-- dev log, widget guides, outline and DAP debugging. It also starts dartls
-- itself, so lspconfig's dartls is disabled below; otherwise two dartls
-- clients would attach to every Dart buffer.

--- Analyzer exclusions for the Flutter SDK sources.
---
--- Resolved from the `flutter` on $PATH (Homebrew:
--- $HOMEBREW_PREFIX/share/flutter/bin/flutter); flutter-tools does its own SDK
--- lookup for everything else.
---@return string[] folders Empty when `flutter` is not on $PATH.
local function sdk_excludes()
  local bin = vim.fn.exepath("flutter")
  if bin == "" then
    return {}
  end
  local sdk = vim.fs.dirname(vim.fs.dirname(vim.fn.resolve(bin)))
  return { sdk .. "/packages", sdk .. "/bin/cache" }
end

--- Add profile and release launch configurations for Flutter apps.
---
--- These sit on top of the launch/attach configurations the plugin registers
--- itself (it injects dartSdkPath/flutterSdkPath into whichever one is
--- picked). The plugin calls this on startup and on every run and attach, so
--- configurations that already exist are skipped.
local function register_flutter_modes()
  local dap = require("dap")
  dap.configurations.dart = dap.configurations.dart or {}
  local configs = dap.configurations.dart
  for _, mode in ipairs({ "profile", "release" }) do
    local name = "Launch flutter (" .. mode .. ")"
    ---@param c dap.Configuration
    local exists = vim.iter(configs):any(function(c)
      return c.name == name
    end)
    if not exists then
      table.insert(configs, {
        type = "dart",
        request = "launch",
        name = name,
        program = "lib/main.dart",
        flutterMode = mode,
      })
    end
  end
end

--- Dart-buffer key spec that runs an Ex command.
---@param lhs string Key sequence.
---@param cmd string Ex command, without the colon.
---@param desc string which-key description.
---@return table spec
local function key(lhs, cmd, desc)
  return { lhs, "<cmd>" .. cmd .. "<cr>", desc = desc, ft = "dart" }
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = { servers = { dartls = { enabled = false } } },
  },

  {
    "nvim-flutter/flutter-tools.nvim",
    -- setup() starts dartls from a BufEnter autocmd on *.dart and
    -- pubspec.yaml, so the plugin must load before those buffers are read
    -- (BufEnter follows BufRead). This replaces `lazy = false`, which ran SDK
    -- detection in every session.
    event = { "BufReadPre *.dart", "BufNewFile *.dart", "BufReadPre pubspec.yaml" },
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      key("<leader>Fr", "FlutterRun", "Run"),
      key("<leader>FD", "FlutterDebug", "Debug"),
      key("<leader>Fd", "FlutterDevices", "Devices"),
      key("<leader>Fe", "FlutterEmulators", "Emulators"),
      key("<leader>Fh", "FlutterReload", "Hot reload"),
      key("<leader>FR", "FlutterRestart", "Hot restart"),
      key("<leader>Fq", "FlutterQuit", "Quit"),
      key("<leader>Fo", "FlutterOutlineToggle", "Outline"),
      key("<leader>Fl", "FlutterLogToggle", "Dev log"),
      key("<leader>Ft", "FlutterDevTools", "DevTools"),
      key("<leader>Fp", "FlutterPubGet", "Pub get"),
      key("<leader>Fn", "FlutterRename", "Rename class + file"),
    },
    -- Non-default values only; see flutter-tools/config.lua for the rest.
    opts = function()
      local ok, blink = pcall(require, "blink.cmp")
      return {
        ui = { border = "rounded" },
        decorations = {
          statusline = { app_version = true, device = true, project_config = true },
        },
        debugger = { enabled = true, register_configurations = register_flutter_modes },
        root_patterns = { ".git", "pubspec.yaml", ".fvm" },
        -- Set `fvm = true` to use <project>/.fvm/flutter_sdk instead of $PATH.
        widget_guides = { enabled = true },
        closing_tags = { highlight = "ErrorMsg" },
        dev_log = { open_cmd = "15split" },
        outline = { open_cmd = "30vnew" },
        lsp = {
          -- Merged over the plugin's own capabilities (snippets, documentColor…).
          capabilities = ok and blink.get_lsp_capabilities() or nil,
          -- Only keys from the analysis server's client-workspace-configuration
          -- spec take effect here; anything else is silently ignored:
          -- https://github.com/dart-lang/sdk/blob/main/pkg/analysis_server/tool/lsp_spec/README.md#client-workspace-configuration
          settings = {
            showTodos = true,
            completeFunctionCalls = true,
            renameFilesWithClasses = "prompt",
            enableSnippets = true,
            enableSdkFormatter = true,
            updateImportsOnRename = true, -- Required for :FlutterRename.
            lineLength = 100,
            onlyAnalyzeProjectsWithOpenFiles = false,
            suggestFromUnimportedLibraries = true,
            analysisExcludedFolders = sdk_excludes(),
          },
        },
      }
    end,
  },

  {
    "folke/which-key.nvim",
    opts = { spec = { { "<leader>F", group = "flutter", mode = "n" } } },
  },
}
