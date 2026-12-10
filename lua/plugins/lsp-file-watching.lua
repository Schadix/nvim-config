-- Neovim does not advertise didChangeWatchedFiles on Linux, so gopls misses files changed outside the editor.
return {
  "neovim/nvim-lspconfig",
  opts = {
    servers = {
      gopls = {
        capabilities = {
          workspace = { didChangeWatchedFiles = { dynamicRegistration = true } },
        },
      },
    },
  },
}
