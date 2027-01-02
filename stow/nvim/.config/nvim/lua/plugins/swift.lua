-- Swift: sourcekit-lsp and treesitter (LazyVim has no Swift extra).
--
-- sourcekit-lsp ships with Xcode (/usr/bin/sourcekit-lsp), so it is not
-- installed through Mason. Full semantic support for Xcode app targets needs
-- a buildServer.json from xcode-build-server (`xcode-build-server config
-- -project X.xcodeproj -scheme X`, after one build); without it, files
-- outside a SwiftPM package cannot resolve their modules.

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        sourcekit = {
          mason = false,
          -- The shipped config also claims c/cpp/objc/objcpp; attach to Swift
          -- only so it never grabs vendored C headers or Flutter runner code.
          filetypes = { "swift" },
          -- The shipped root prefers *.xcodeproj over Package.swift, so files
          -- in a SwiftPM package nested in an Xcode project (BrowserPicker's
          -- Sources/BrowserPickerCore) would lose package-aware indexing.
          -- Prefer the nearest package: xcode-build-server cannot resolve
          -- files of a local package Xcode builds as a dependency. App-target
          -- files have no Package.swift above them, so they fall through to
          -- the build server, then to the repo.
          root_dir = function(bufnr, on_dir)
            on_dir(
              vim.fs.root(bufnr, "Package.swift")
                or vim.fs.root(bufnr, { "buildServer.json", ".bsp" })
                or vim.fs.root(bufnr, ".git")
            )
          end,
        },
      },
    },
  },

  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "swift" } },
  },
}
