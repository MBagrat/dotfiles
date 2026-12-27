-- Autocommands, loaded on the VeryLazy event after LazyVim's own.
--
-- LazyVim's default autocommands:
-- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua

-- Native LSP folding, replacing nvim-ufo: ufo's promise-async collides with
-- refactoring.nvim's async.nvim, as both claim the `async` Lua module.
-- Buffers whose server lacks foldingRange keep LazyVim's treesitter foldexpr.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("lsp_folding", { clear = true }),
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not (client and client:supports_method("textDocument/foldingRange")) then
      return
    end
    -- Fold options are window-local, so apply them to every window showing
    -- the buffer, not only the current one (splits, and buffers attached in
    -- the background by a picker preview).
    for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
      vim.wo[win][0].foldmethod = "expr"
      vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
    end
  end,
})
