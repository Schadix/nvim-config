-- Spacemacs-style key layout. Anything that LazyVim binds through a lazy-loaded
-- plugin `keys` spec has to be disabled/re-homed here (a plain vim.keymap.set
-- from keymaps.lua would be clobbered when the plugin loads).
return {
  {
    "folke/which-key.nvim",
    opts = {
      spec = {
        {
          mode = { "n", "x" },
          { "<leader><tab>", group = false },
          { "<leader>a", group = "applications" },
          { "<leader>b", group = "buffers" },
          { "<leader>B", group = "browser" },
          { "<leader>c", group = "code" },
          { "<leader>e", group = "errors" },
          { "<leader>f", group = "files" },
          { "<leader>fe", group = "config" },
          { "<leader>fy", group = "yank path" },
          { "<leader>g", group = "git" },
          { "<leader>gf", group = "file" },
          { "<leader>h", group = "help" },
          { "<leader>hd", group = "describe" },
          { "<leader>i", group = "insert" },
          { "<leader>j", group = "jump" },
          { "<leader>l", group = "layouts/sessions" },
          { "<leader>m", group = "major-mode" },
          { "<leader>p", group = "projects" },
          { "<leader>q", group = "quit" },
          { "<leader>r", group = "registers" },
          { "<leader>s", group = "search" },
          { "<leader>S", group = "spelling" },
          { "<leader>t", group = "toggles" },
          { "<leader>T", group = "themes" },
          { "<leader>u", group = "ui (lazyvim)" },
          { "<leader>w", group = "windows" },
          { "<leader>x", group = "text" },
          { "<leader>xl", group = "lines" },
          { "<leader>xt", group = "transpose" },
          { "<leader>xd", group = "delete" },
        },
      },
    },
    keys = {
      { "<leader>?", function() Snacks.picker.keymaps() end, desc = "Show keybindings" },
    },
  },

  -- evil-surround: visual `S"`, normal `ys{motion}"`, `yss"`, `cs"'`, `ds"`.
  -- Flash keeps `s`/`S` in normal/operator mode only, so visual `s` is the native change.
  {
    "folke/flash.nvim",
    keys = {
      { "s", mode = { "n", "x", "o" }, false },
      { "S", mode = { "n", "o", "x" }, false },
      { "s", mode = { "n", "o" }, function() require("flash").jump() end, desc = "Flash" },
      { "S", mode = { "n", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
    },
  },
  {
    "nvim-mini/mini.surround",
    keys = {
      { "S", [[:<C-u>lua MiniSurround.add("visual")<CR>]], mode = "x", silent = true, desc = "Add Surrounding" },
      { "yss", "ys_", remap = true, desc = "Surround line" },
    },
    opts = {
      mappings = {
        add = "ys",
        delete = "ds",
        find = "",
        find_left = "",
        highlight = "",
        replace = "cs",
        update_n_lines = "",
      },
    },
    config = function(_, opts)
      require("mini.surround").setup(opts)
      -- `ys` in visual mode would delay plain `y`
      pcall(vim.keymap.del, "x", "ys")
    end,
  },

  -- errors: Trouble moves from SPC x to SPC e
  {
    "folke/trouble.nvim",
    keys = {
      { "<leader>xx", false },
      { "<leader>xX", false },
      { "<leader>xL", false },
      { "<leader>xQ", false },
      { "<leader>el", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Buffer errors list" },
      { "<leader>eL", "<cmd>Trouble diagnostics toggle<cr>", desc = "Project errors list" },
      { "<leader>eo", "<cmd>Trouble loclist toggle<cr>", desc = "Location list (Trouble)" },
      { "<leader>eq", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix list (Trouble)" },
    },
  },
  {
    "folke/todo-comments.nvim",
    optional = true,
    keys = {
      { "<leader>xt", false },
      { "<leader>xT", false },
      { "<leader>et", "<cmd>Trouble todo toggle<cr>", desc = "TODO list (Trouble)" },
      { "<leader>eT", "<cmd>Trouble todo toggle filter = {tag = {TODO,FIX,FIXME}}<cr>", desc = "TODO/FIX list (Trouble)" },
    },
  },

  -- tests: neotest keys leave SPC t (toggles) and live under SPC m t
  {
    "nvim-neotest/neotest",
    optional = true,
    keys = {
      { "<leader>t", false },
      { "<leader>ta", false },
      { "<leader>tt", false },
      { "<leader>tT", false },
      { "<leader>tr", false },
      { "<leader>tl", false },
      { "<leader>ts", false },
      { "<leader>to", false },
      { "<leader>tO", false },
      { "<leader>tS", false },
      { "<leader>tw", false },
      { "<leader>td", false },
    },
  },

  -- sessions: SPC q s etc. move under SPC l
  {
    "folke/persistence.nvim",
    keys = {
      { "<leader>qs", false },
      { "<leader>qS", false },
      { "<leader>ql", false },
      { "<leader>qd", false },
      { "<leader>ls", function() require("persistence").load() end, desc = "Restore session (cwd)" },
      { "<leader>lS", function() require("persistence").select() end, desc = "Select session" },
      { "<leader>ll", function() require("persistence").load({ last = true }) end, desc = "Restore last session" },
      { "<leader>ld", function() require("persistence").stop() end, desc = "Don't save current session" },
    },
  },

  -- free SPC e / SPC n for the Spacemacs meaning
  {
    "folke/snacks.nvim",
    keys = {
      { "<leader>e", false },
      { "<leader>E", false },
      { "<leader>n", false },
    },
  },

  -- SPC s s is "swoop" (buffer lines); LSP symbols live on SPC j i / SPC m g s
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ["*"] = {
          keys = {
            { "<leader>ss", false },
            { "<leader>sS", false },
          },
        },
      },
    },
  },

  -- terraformls' bundled on_attach calls vim.lsp.codelens.enable, which only exists in nvim >= 0.12
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        terraformls = {
          on_attach = function(_, bufnr)
            if vim.lsp.codelens.enable then
              vim.lsp.codelens.enable(true, { bufnr = bufnr })
            end
          end,
        },
      },
    },
  },

  -- gotests for `SPC m t g`
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "gotests" } },
  },
}
