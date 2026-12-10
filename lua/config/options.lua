-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua

-- Spacemacs: SPC = leader, "," = shortcut for the major-mode leader (SPC m)
vim.g.mapleader = " "
vim.g.maplocalleader = ","

-- LazyVim root detection: a root picked with `SPC p .` (vim.t.project_root, per tab) wins
vim.g.root_spec = {
  function()
    return vim.t.project_root
  end,
  "lsp",
  { ".git", "lua" },
  "cwd",
}

-- Spacemacs-ish defaults
vim.opt.scrolloff = 4
vim.opt.timeoutlen = 400
