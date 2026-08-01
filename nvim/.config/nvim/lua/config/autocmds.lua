-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
-- Add any additional autocmds here

-- Diagnostics off by default for markdown; always on for programming languages
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("disable_markdown_diagnostics", { clear = true }),
  pattern = "markdown",
  callback = function(event)
    vim.diagnostic.enable(false, { bufnr = event.buf })
  end,
})
