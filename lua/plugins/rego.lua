return {
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "regal" } },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        regal = {},
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "rego" } },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = { rego = { "opa_fmt" } },
    },
  },
}
