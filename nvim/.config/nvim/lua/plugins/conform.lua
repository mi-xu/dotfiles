return {
  "stevearc/conform.nvim",
  optional = true,
  ---@param opts ConformOpts
  opts = function(_, opts)
    opts.formatters_by_ft = opts.formatters_by_ft or {}
    opts.formatters_by_ft["typescript"] = { "prettier" }
    opts.formatters_by_ft["typescriptreact"] = { "prettier" }
    opts.formatters_by_ft["javascript"] = { "prettier" }
    opts.formatters_by_ft["javascriptreact"] = { "prettier" }
    opts.formatters_by_ft["markdown"] = { "prettier", "markdownlint" }
    opts.formatters_by_ft["gleam"] = { "gleam" }

    opts.formatters = opts.formatters or {}
    opts.formatters.prettier = {
      condition = function(_, ctx)
        -- return M.has_parser(ctx) and (vim.g.lazyvim_prettier_needs_config ~= true or M.has_config(ctx))
        return true
      end,
    }
  end,
}
