-- Disable markdownlint (MD013 line-length etc.) added by the lang.markdown extra.
-- Rendering/preview from the extra stay enabled.
return {
  {
    "mfussenegger/nvim-lint",
    opts = function(_, opts)
      opts.linters_by_ft = opts.linters_by_ft or {}
      opts.linters_by_ft.markdown = {}
    end,
  },
}
