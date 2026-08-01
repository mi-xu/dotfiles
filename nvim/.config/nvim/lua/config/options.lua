-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.opt.backupcopy = "yes"

-- Over SSH, route the system clipboard through OSC 52 so yanks land in the
-- local terminal's clipboard (e.g. MacBook Air) instead of the remote host's.
-- LazyVim blanks `clipboard` under SSH on the assumption the user handles it,
-- so we re-enable `unnamedplus` here to route yanks into the `+` register.
if os.getenv("SSH_TTY") then
  vim.opt.clipboard = "unnamedplus"
  vim.g.clipboard = {
    name = "OSC 52",
    copy = {
      ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
      ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
    },
    paste = {
      ["+"] = require("vim.ui.clipboard.osc52").paste("+"),
      ["*"] = require("vim.ui.clipboard.osc52").paste("*"),
    },
  }
end
