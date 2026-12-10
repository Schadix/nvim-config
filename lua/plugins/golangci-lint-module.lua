-- nvim-lint picks "lint file vs. directory" from `go env GOMOD` in Neovim's cwd; with no go.mod at the
-- repo root that lints the lone file and reports bogus typecheck errors. Lint from the file's module root.
return {
  "mfussenegger/nvim-lint",
  opts = {
    linters = {
      golangcilint = function()
        local linter = vim.deepcopy(require("lint.linters.golangcilint"))
        local file = vim.api.nvim_buf_get_name(0)
        local module_root = vim.fs.root(file, "go.mod")
        if module_root then
          linter.cwd = module_root
          linter.args[#linter.args] = vim.fs.dirname(file)
        end
        return linter
      end,
    },
  },
}
