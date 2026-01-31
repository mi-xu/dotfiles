return {
  {
    "MrcJkb/haskell-tools.nvim",
    version = "^3",
    ft = { "haskell", "lhaskell" },
    opts = {
      hls = {
        cmd = {
          "/Users/mike/.ghcup/hls/2.9.0.1/lib/haskell-language-server-2.9.0.1/bin/haskell-language-server-wrapper",
          "--lsp",
        },
      },
    },
  },
}
