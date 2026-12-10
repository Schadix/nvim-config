-- jq formats plain JSON (jsonls stays for validation/schemas and formats jsonc/json5).
-- Invoked via `SPC m = =` (see config/major_mode.lua) or format-on-save.
return {
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = { json = { "jq" } },
    },
  },

  -- Minified one-line JSON (API payloads, test data) is routinely > 1000 chars/line, which
  -- makes snacks flip the filetype to "bigfile": no LSP, no SPC m, no formatter.
  -- The 1.5MB size limit still applies.
  {
    "folke/snacks.nvim",
    opts = {
      bigfile = { line_length = 200000 },
    },
  },
}
