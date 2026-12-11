-- VSCode-like project search with grug-far.nvim (ships with LazyVim, runs ripgrep, no index).
--
-- One panel with separate fields: Search, Replace, Files Filter, Flags, Paths.
--   Files Filter  one glob per line: *.go   *.{tf,tfvars}   !*_test.go   !vendor/**
--   Flags         any ripgrep flag; the toggles below edit this field
--
-- Open: SPC s r (word under cursor / selection), SPC s F (same, current file type only;
-- SPC s R stays LazyVim's "resume picker"),
-- SPC * (asks for extensions first, searches the project root). Code: config/search.lua.
--
-- In the panel, Spacemacs style: every key works with "," and with "SPC m" (normal mode).
--   RET        jump to the match under the cursor     , o   open it, stay in the panel
--   <down>/<up> open next/previous match               , i   preview it in a float
--   , q        send all matches to the quickfix list (then ]q / [q, or SPC x q)
--   , t c      toggle match case     , t w  whole word     , t r  regex
--   , t h      toggle hidden + gitignored files            , t s  show the rg command
--   , r        replace all           , f  refresh   , b  abort   , c  close
--   , h        history               , a  add to history
--   g?         all panel keys
local function open(opts)
  require("config.search").open(opts)
end

local function toggle(flags)
  return function()
    require("grug-far").get_instance(vim.api.nvim_get_current_buf()):toggle_flags(flags)
  end
end

return {
  {
    "MagicDuck/grug-far.nvim",
    opts = {
      headerMaxWidth = 80,
      debounceMs = 250, -- ripgrep is fast; start the search sooner after typing
      minSearchChars = 2,
      maxSearchMatches = 2000, -- stop early on very broad searches
      -- free ",t" and ",w" for the toggle group; the rest keeps grug-far's "," defaults
      keymaps = {
        historyOpen = { n = "<localleader>h" },
        toggleShowCommand = { n = "<localleader>ts" },
      },
      engines = {
        ripgrep = {
          -- skip huge generated files (minified bundles, dumps): they make broad searches slow
          extraArgs = "--max-filesize=2M",
        },
      },
    },
    keys = {
      { "<leader>sr", open, mode = { "n", "x" }, desc = "Search project (VSCode-like)" },
      {
        "<leader>sF",
        function()
          local ext = vim.bo.buftype == "" and vim.fn.expand("%:e") or ""
          open({ filesFilter = ext ~= "" and { "*." .. ext } or nil })
        end,
        mode = { "n", "x" },
        desc = "Search project, this file type",
      },
    },
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "grug-far",
        callback = function(ev)
          local buf = ev.buf
          local function map(suffix, flags, desc)
            vim.keymap.set("n", "<localleader>" .. suffix, toggle(flags), { buffer = buf, desc = desc })
          end
          map("tc", { "--ignore-case" }, "Toggle match case")
          map("tw", { "--word-regexp" }, "Toggle whole word")
          map("tr", { "--fixed-strings" }, "Toggle regex")
          map("th", { "--hidden", "--no-ignore" }, "Toggle hidden/ignored files")
          -- grug-far sets its own keys right after this event: mirror all "," keys to SPC m then
          vim.schedule(function()
            if not vim.api.nvim_buf_is_valid(buf) then
              return
            end
            local ll = vim.g.maplocalleader or "\\"
            for _, km in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
              if km.lhs:sub(1, #ll) == ll then
                vim.keymap.set("n", "<leader>m" .. km.lhs:sub(#ll + 1), km.callback or km.rhs, {
                  buffer = buf,
                  desc = km.desc,
                  silent = true,
                  nowait = km.nowait == 1,
                })
              end
            end
            local ok, wk = pcall(require, "which-key")
            if ok then
              wk.add({
                { "<leader>m", group = "search panel", buffer = buf },
                { "<leader>mt", group = "toggle", buffer = buf },
                { "<localleader>t", group = "toggle", buffer = buf },
              })
            end
          end)
        end,
      })
    end,
  },
}
