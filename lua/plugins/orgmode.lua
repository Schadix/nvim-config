-- Org-mode with Spacemacs org-layer key bindings (SPC m / "," major-mode leader).
--
-- Only active when Neovim is started inside `org_dir` (`cond`). Outside, the plugin is
-- neither loaded nor are any of its keys registered. Inside, it is lazy: nothing loads
-- until an `org` buffer is opened, an `:Org` command runs or one of the SPC a o keys is used.
-- Drop the `cond` line to enable it everywhere.
local org_dir = vim.fn.expand("~/code/gc/org")

local function in_project()
  local cwd = vim.fn.getcwd()
  return cwd == org_dir or vim.startswith(cwd, org_dir .. "/")
end

---@param ... string suffixes after the major-mode leader
---@return string[] lhs list for both "SPC m" and ","
local function mm(...)
  local out = {}
  for _, suffix in ipairs({ ... }) do
    table.insert(out, "<leader>m" .. suffix)
    table.insert(out, "<localleader>" .. suffix)
  end
  return out
end

local function extend(list, ...)
  return vim.list_extend(vim.deepcopy(list), { ... })
end

local function act(name, arg)
  return function()
    require("orgmode").action(name, arg)
  end
end

-- Emphasis (SPC m x b/i/u/c/v/s/r): wraps the visual selection, or the word at point
local function emphasize(char)
  return function()
    if not vim.fn.mode():match("[vV\22]") then
      vim.cmd("normal! viw")
    end
    vim.cmd("normal! \27")
    local s, e = vim.api.nvim_buf_get_mark(0, "<"), vim.api.nvim_buf_get_mark(0, ">")
    local line = vim.api.nvim_buf_get_lines(0, e[1] - 1, e[1], false)[1] or ""
    if line == "" then
      return
    end
    local ecol = math.min(e[2], math.max(#line - 1, 0))
    ecol = ecol + 1 + vim.str_utf_end(line, ecol + 1)
    vim.api.nvim_buf_set_text(0, e[1] - 1, ecol, e[1] - 1, ecol, { char })
    vim.api.nvim_buf_set_text(0, s[1] - 1, s[2], s[1] - 1, s[2], { char })
  end
end

local function clear_emphasis()
  if not vim.fn.mode():match("[vV\22]") then
    vim.cmd("normal! viW")
  end
  vim.cmd("normal! \27")
  local s, e = vim.api.nvim_buf_get_mark(0, "<"), vim.api.nvim_buf_get_mark(0, ">")
  if s[1] ~= e[1] then
    return
  end
  local line = vim.api.nvim_buf_get_lines(0, s[1] - 1, s[1], false)[1] or ""
  local ecol = math.min(e[2], math.max(#line - 1, 0))
  local first, last = line:sub(s[2] + 1, s[2] + 1), line:sub(ecol + 1, ecol + 1)
  if first == last and first:match("[%*/_=~%+]") and ecol > s[2] then
    vim.api.nvim_buf_set_text(0, s[1] - 1, ecol, s[1] - 1, ecol + 1, {})
    vim.api.nvim_buf_set_text(0, s[1] - 1, s[2], s[1] - 1, s[2] + 1, {})
  end
end

-- keys that have no nvim-orgmode mapping entry; set per org buffer
local function org_buffer_maps(buf)
  local function map(mode, suffixes, rhs, desc)
    for _, lhs in ipairs(mm(unpack(suffixes))) do
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, silent = true, desc = desc })
    end
  end

  map("n", { "a" }, "<cmd>Org agenda<cr>", "Org agenda")
  map("n", { "c" }, "<cmd>Org capture<cr>", "Org capture")
  map("n", { "TI" }, "<cmd>Org indent_mode<cr>", "Toggle org indent mode")

  local emphasis = {
    b = { "*", "bold" },
    i = { "/", "italic" },
    u = { "_", "underline" },
    c = { "~", "code" },
    v = { "=", "verbatim" },
    s = { "+", "strike-through" },
  }
  for key, e in pairs(emphasis) do
    map({ "n", "x" }, { "x" .. key }, emphasize(e[1]), "Emphasis: " .. e[2])
  end
  map({ "n", "x" }, { "xr" }, clear_emphasis, "Emphasis: clear")

  vim.keymap.set("i", "<M-CR>", act("org_mappings.meta_return"), { buffer = buf, silent = true, desc = "org meta return" })

  local ok, wk = pcall(require, "which-key")
  if ok then
    local groups = {
      { "C", "clock" },
      { "d", "dates" },
      { "e", "export" },
      { "i", "insert" },
      { "s", "trees/subtrees" },
      { "T", "toggles" },
      { "x", "text" },
      { "b", "babel" },
    }
    local spec = {}
    for _, g in ipairs(groups) do
      for _, lhs in ipairs(mm(g[1])) do
        table.insert(spec, { lhs, group = g[2], buffer = buf, mode = { "n", "x" } })
      end
    end
    wk.add(spec)
  end
end

return {
  {
    "nvim-orgmode/orgmode",
    -- 0.7.x supports Neovim 0.11; master requires 0.12+
    version = "~0.7",
    cond = in_project,
    ft = "org",
    cmd = "Org",
    keys = {
      { "<leader>aoa", act("agenda.open_by_key", "a"), desc = "Org agenda list" },
      { "<leader>aoo", act("agenda.prompt"), desc = "Org agenda" },
      { "<leader>aot", act("agenda.open_by_key", "t"), desc = "Org todo list" },
      { "<leader>aom", act("agenda.open_by_key", "m"), desc = "Org tags view" },
      { "<leader>aos", act("agenda.open_by_key", "s"), desc = "Org search view" },
      { "<leader>aoc", act("capture.prompt"), desc = "Org capture" },
      { "<leader>aol", act("org_mappings.store_link"), desc = "Org store link" },
      { "<leader>aoCi", act("clock.org_clock_in"), desc = "Org clock in" },
      { "<leader>aoCo", act("clock.org_clock_out"), desc = "Org clock out" },
      { "<leader>aoCc", act("clock.org_clock_cancel"), desc = "Org cancel clock" },
      { "<leader>aoCj", act("clock.org_clock_goto"), desc = "Org jump to current clock" },
      { "<leader>Cc", act("capture.prompt"), desc = "Org capture" },
    },
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("spacemacs_org", { clear = true }),
        pattern = "org",
        callback = function(ev)
          org_buffer_maps(ev.buf)
        end,
      })
    end,
    opts = {
      org_agenda_files = { org_dir .. "/**/*" },
      org_default_notes_file = org_dir .. "/refile.org",
      mappings = {
        global = { org_agenda = false, org_capture = false },
        org = {
          -- SPC m , / SPC m T c: org-ctrl-c-ctrl-c / org-toggle-checkbox
          org_toggle_checkbox = extend(mm(",", "Tc"), "<C-Space>"),
          org_toggle_heading = mm("*", "Th"),
          org_open_at_point = mm("l", "xo"),
          org_edit_special = mm("'"),
          org_todo = mm("TT", "L"),
          org_todo_prev = mm("H"),
          org_priority = mm("P"),
          org_priority_up = mm("K"),
          org_priority_down = mm("J"),
          org_change_date = mm("dc"),
          org_deadline = mm("dd"),
          org_schedule = mm("ds"),
          org_time_stamp = mm("dt"),
          org_time_stamp_inactive = mm("dT"),
          org_toggle_timestamp_type = mm("d!"),
          org_export = mm("ee"),
          org_insert_link = mm("il"),
          org_store_link = false,
          org_add_note = mm("in"),
          org_set_tags_command = mm("it"),
          org_set_effort = mm("ie"),
          org_insert_todo_heading = mm("iT"),
          org_insert_heading_respect_content = extend(mm("iH"), "<C-CR>"),
          org_insert_todo_heading_respect_content = { "<C-S-CR>" },
          org_meta_return = extend(mm("ih", "ii"), "<M-CR>"),
          org_clock_in = mm("Ci"),
          org_clock_out = mm("Co"),
          org_clock_cancel = mm("Cc"),
          org_clock_goto = mm("Cg", "Cj"),
          org_babel_tangle = mm("bt"),
          -- trees (SPC m s ...) and evil-org style heading motions
          org_archive_subtree = mm("sA"),
          org_toggle_archive_tag = mm("sa"),
          org_refile = mm("sr"),
          org_promote_subtree = extend(mm("sh"), "<s", "<M-H>"),
          org_demote_subtree = extend(mm("sl"), ">s", "<M-L>"),
          org_move_subtree_up = extend(mm("sk"), "<M-K>", "<M-k>"),
          org_move_subtree_down = extend(mm("sj"), "<M-J>", "<M-j>"),
          org_do_promote = { "<<", "<M-h>" },
          org_do_demote = { ">>", "<M-l>" },
          outline_up_heading = { "gh", "g{" },
          org_forward_heading_same_level = { "gj", "]]" },
          org_backward_heading_same_level = { "gk", "[[" },
          org_next_visible_heading = { "gl", "}" },
          org_previous_visible_heading = { "{" },
        },
        agenda = {
          org_agenda_open_at_point = mm("l"),
          org_agenda_clock_goto = mm("Cg", "Cj"),
          org_agenda_set_effort = mm("ie"),
          org_agenda_priority = mm("P"),
          org_agenda_archive = mm("sA"),
          org_agenda_toggle_archive_tag = mm("sa"),
          org_agenda_set_tags = mm("it"),
          org_agenda_deadline = mm("dd"),
          org_agenda_schedule = mm("ds"),
          org_agenda_refile = mm("sr"),
          org_agenda_add_note = mm("in"),
        },
        capture = {
          org_capture_finalize = extend(mm("c"), "<C-c>"),
          org_capture_refile = mm("r"),
          org_capture_kill = mm("k"),
        },
        note = {
          org_note_finalize = extend(mm("c"), "<C-c>"),
          org_note_kill = mm("k"),
        },
        edit_src = {
          org_edit_src_abort = mm("k", "a"),
          org_edit_src_save = mm("w"),
          org_edit_src_save_exit = mm("'", "c"),
        },
      },
    },
  },

  {
    "folke/which-key.nvim",
    optional = true,
    opts = function(_, opts)
      if in_project() then
        opts.spec = opts.spec or {}
        vim.list_extend(opts.spec, {
          { "<leader>ao", group = "org" },
          { "<leader>aoC", group = "clock" },
          { "<leader>C", group = "capture" },
        })
      end
    end,
  },

  {
    "saghen/blink.cmp",
    optional = true,
    opts = function(_, opts)
      -- the orgmode plugin is only installed/loaded in_project; don't reference its module otherwise
      if not in_project() then
        return
      end
      opts.sources = opts.sources or {}
      opts.sources.per_filetype = vim.tbl_extend("force", opts.sources.per_filetype or {}, {
        org = { "orgmode", "buffer" },
      })
      opts.sources.providers = vim.tbl_extend("force", opts.sources.providers or {}, {
        orgmode = {
          name = "Orgmode",
          module = "orgmode.org.autocompletion.blink",
          fallbacks = { "buffer" },
        },
      })
    end,
  },
}
