return {
  "neovim/nvim-lspconfig",
  opts = {
    servers = {
      denols = {
        enabled = false,
      },
      vtsls = {
        enabled = true,
      },
      gleam = {
        enabled = true,
      },
    },
  },
}
