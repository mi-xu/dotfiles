return {
  "nvim-lualine/lualine.nvim",
  opts = function(_, opts)
    -- remove the clock (LazyVim's default lualine_z section)
    opts.sections.lualine_z = {}
  end,
}
