-- kubectl.nvim: Kubernetes dashboard inside Neovim.
--
-- Requires `kubectl` on PATH. The 2.x releases download a prebuilt Rust
-- backend through blink.download, so no cargo toolchain is needed.

return {
  "ramilito/kubectl.nvim",
  version = "2.*",
  dependencies = { "saghen/blink.download" },
  keys = {
    {
      "<leader>k",
      function()
        require("kubectl").toggle({ tab = true })
      end,
      desc = "kubectl",
    },
  },
  opts = {},
}
