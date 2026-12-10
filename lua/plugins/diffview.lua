return {
  -- Drop the LazyVim snacks_picker extra's Git Diff (hunks) bindings so they cannot
  -- shadow the Diffview ones below.
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>gd", false },
      { "<leader>gD", false },
    },
  },
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewRefresh" },
    keys = {
      { "<leader>gd", function() require("config.diffview").open(LazyVim.root.git(), "DiffviewOpen") end, desc = "Diffview (status/diff)" },
      { "<leader>gD", "<cmd>DiffviewClose<cr>", desc = "Diffview close" },
      { "<leader>gH", function() require("config.diffview").open(LazyVim.root.git(), "DiffviewFileHistory") end, desc = "Repo history (diffview)" },
    },
    opts = function()
      local actions = require("diffview.actions")
      -- <leader>e is the "errors" prefix and <leader>b the "buffers" prefix, so the
      -- default focus/toggle bindings would only ever wait on a timeout.
      local panel = {
        { "n", "<leader>e", false },
        { "n", "<leader>b", false },
        { "n", "<leader>0", actions.focus_files, { desc = "Focus file panel" } },
        { "n", "<leader>9", actions.toggle_files, { desc = "Toggle file panel" } },
        { "n", "q", actions.close, { desc = "Close Diffview" } },
      }
      return {
        keymaps = {
          view = panel,
          file_panel = panel,
          file_history_panel = panel,
        },
      }
    end,
  },
}
