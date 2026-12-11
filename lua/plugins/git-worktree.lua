-- git worktrees and branches, switched as a whole (see config/worktree.lua):
--
--   <leader>gw  switch worktree   (in the picker: <c-x> deletes the selected worktree)
--   <leader>gW  create worktree   (asks for a branch, then a path next to the main worktree)
--   <leader>gc  switch branch     (a branch checked out in another worktree switches there)
--   <leader>gg  lazygit           (worktree/branch switches inside lazygit are followed on quit)
--   <leader>gG  lazygit (cwd)

local wt = function() return require("config.worktree") end

return {
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>gw", function() wt().pick() end, desc = "Worktree switch" },
      { "<leader>gW", function() wt().create() end, desc = "Worktree create" },
      { "<leader>gc", function() wt().branches() end, desc = "Branch switch" },
      -- <leader>gg / <leader>gG (and gs / gm) are set in config/keymaps.lua, after LazyVim's own
    },
  },
}
