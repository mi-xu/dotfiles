-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
local map = vim.keymap.set

map("n", "<C-h>", "<cmd> TmuxNavigateLeft<CR>", { desc = "window left", remap = true })
map("n", "<C-l>", "<cmd> TmuxNavigateRight<CR>", { desc = "window right", remap = true })
map("n", "<C-j>", "<cmd> TmuxNavigateDown<CR>", { desc = "window down", remap = true })
map("n", "<C-k>", "<cmd> TmuxNavigateUp<CR>", { desc = "window up", remap = true })

map("i", "<C-Space>", function()
  require("blink.cmp").show()
end, { desc = "Show completion", remap = false })

-- =========================================================================

-- Replace all occurrences of visually selected text
map("v", "<leader>cR", function()
  -- Get the visually selected text
  local old_reg = vim.fn.getreg("v")
  vim.cmd('normal! "vy')
  local selected = vim.fn.getreg("v")
  vim.fn.setreg("v", old_reg)

  -- Escape special characters for search pattern
  selected = vim.fn.escape(selected, "/\\")

  -- Prompt for replacement text
  local replacement = vim.fn.input('Replace "' .. selected .. '" with: ')
  if replacement ~= "" then
    vim.cmd("%s/" .. selected .. "/" .. replacement .. "/g")
  end
end, { desc = "Replace all occurrences of selected text" })
-- Replace yanked text within visual selection
vim.keymap.set("v", "<leader>cr", function()
  -- Get the yanked text (from default register)
  local source_text = vim.fn.getreg('"')
  if source_text == "" then
    print("No text in yank register")
    return
  end

  -- Escape special characters for search pattern
  source_text = vim.fn.escape(source_text, "/\\")

  -- Prompt for replacement text
  local replacement = vim.fn.input('Replace "' .. vim.fn.getreg('"') .. '" with: ')
  if replacement ~= "" then
    -- Use visual selection range for replacement
    vim.cmd("'<,'>s/" .. source_text .. "/" .. replacement .. "/g")
  end
end, { desc = "Replace yanked text within selection" })

-- =========================================================================

local move_timer = nil
local MOVE_TIMEOUT = 1000 -- milliseconds
local original_cj, original_ck

local function setup_move_mode()
  if move_timer then
    move_timer:stop()
  end

  -- Save original bindings only once
  if not original_cj then
    original_cj = vim.fn.maparg("<C-j>", "n", false, true)
  end
  if not original_ck then
    original_ck = vim.fn.maparg("<C-k>", "n", false, true)
  end

  -- Set temporary bindings
  vim.keymap.set("n", "<C-j>", function()
    vim.cmd("m .+1")
    vim.cmd("normal! ==")
    setup_move_mode() -- Reset timer
  end, { buffer = true })

  vim.keymap.set("n", "<C-k>", function()
    vim.cmd("m .-2")
    vim.cmd("normal! ==")
    setup_move_mode() -- Reset timer
  end, { buffer = true })

  -- Auto-exit timer
  move_timer = vim.defer_fn(function()
    -- Remove temporary bindings
    pcall(vim.keymap.del, "n", "<C-j>", { buffer = true })
    pcall(vim.keymap.del, "n", "<C-k>", { buffer = true })

    -- Reset for next time
    original_cj, original_ck = nil, nil
    move_timer = nil

    print("Move mode: OFF")
  end, MOVE_TIMEOUT)

  print("Move mode: ON")
end

-- Initial triggers
vim.keymap.set("n", "<leader><C-j>", function()
  vim.cmd("m .+1")
  vim.cmd("normal! ==")
  setup_move_mode()
end, { desc = "Move line down (enter move mode)" })

vim.keymap.set("n", "<leader><C-k>", function()
  vim.cmd("m .-2")
  vim.cmd("normal! ==")
  setup_move_mode()
end, { desc = "Move line up (enter move mode)" })

-- =========================================================================

-- Yank file paths
map("n", "yp", function()
  local filename = vim.fn.expand("%:t")
  vim.fn.setreg("+", filename)
  print("Yanked filename: " .. filename)
end, { desc = "Yank current filename" })

map("n", "yP", function()
  local filepath = vim.fn.expand("%")
  vim.fn.setreg("+", filepath)
  print("Yanked relative path: " .. filepath)
end, { desc = "Yank relative filepath" })

map("n", "yA", function()
  local filepath = vim.fn.expand("%:p")
  vim.fn.setreg("+", filepath)
  print("Yanked absolute path: " .. filepath)
end, { desc = "Yank absolute filepath" })
