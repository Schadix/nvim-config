-- Spacemacs-style global keymaps. Loaded after LazyVim's own keymaps.
-- Language/major-mode keys (SPC m / ",") live in config/major_mode.lua.

local function map(lhs, rhs, desc, mode)
  vim.keymap.set(mode or "n", "<leader>" .. lhs, rhs, { desc = desc, silent = true })
end

local function unmap(lhs, mode)
  pcall(vim.keymap.del, mode or "n", "<leader>" .. lhs)
end

local function root()
  return LazyVim.root()
end

local function focus_explorer()
  local picker = Snacks.picker.get({ source = "explorer" })[1]
  if picker then
    picker:focus("list")
  else
    Snacks.explorer({ cwd = root() })
  end
end

local function cwd_of_file()
  local dir = vim.fn.expand("%:p:h")
  return dir ~= "" and dir or vim.uv.cwd()
end

------------------------------------------------------------------------------
-- Remove LazyVim bindings that collide with Spacemacs prefixes
------------------------------------------------------------------------------
for _, l in ipairs({ "<tab>l", "<tab>o", "<tab>f", "<tab><tab>", "<tab>]", "<tab>d", "<tab>[" }) do
  unmap(l)
end
for _, l in ipairs({ "l", "gf", "ft", "fT", "xl", "xq", "n", "e", "E" }) do
  unmap(l)
end

-- evil-escape: "fd" leaves insert mode (Spacemacs default)
vim.keymap.set("i", "fd", "<esc>", { desc = "Escape (evil-escape)", nowait = true })

------------------------------------------------------------------------------
-- Top level
------------------------------------------------------------------------------
map("<space>", function() Snacks.picker.commands() end, "M-x (commands)")
map("<tab>", "<cmd>e #<cr>", "Last buffer")
map("'", function() Snacks.terminal(nil, { cwd = root() }) end, "Open shell")
map("!", ":!", "Shell command")
-- Fuzzy-search every line of the project's text files: rg emits all non-empty lines
-- once, the picker fuzzy-filters them, seeded with the word at point. Prompts for file
-- extensions first (pre-filled with the usual ones) so rg only has to read matching files.
-- Hidden dirs (.git, .venv, ...) are skipped; explicit globs bypass .gitignore; empty
-- input searches all files.
local function fuzzy_project_search()
  local visual = Snacks.picker.util.visual()
  local word = visual and visual.text or vim.fn.expand("<cword>")
  vim.ui.input({ prompt = "Extensions (space separated, empty = all): ", default = "tf tfvars yaml go py" }, function(input)
    if input == nil then
      return
    end
    local glob = {}
    for ext in input:gmatch("[^%s,]+") do
      glob[#glob + 1] = "*." .. ext:gsub("^[%*%.]+", "")
    end
    Snacks.picker.grep({
      cwd = root(),
      title = "Fuzzy project search" .. (#glob > 0 and (" [" .. table.concat(glob, " ") .. "]") or ""),
      live = false,
      regex = true,
      search = ".",
      pattern = word,
      glob = #glob > 0 and glob or nil,
      hidden = false,
      exclude = { "node_modules", "venv", "__pycache__" },
      args = { "--max-filesize=1M" },
    })
  end)
end
map("*", fuzzy_project_search, "Fuzzy search project (symbol at point)", { "n", "x" })
vim.keymap.set({ "n", "x" }, "<leader>;", "gc", { remap = true, desc = "Comment (operator)" })
map("0", focus_explorer, "Focus file tree")
for i = 1, 9 do
  map(tostring(i), "<cmd>" .. i .. "wincmd w<cr>", "Window " .. i)
end
map("v", function() require("flash").treesitter() end, "Expand region (treesitter)", { "n", "x" })

------------------------------------------------------------------------------
-- a: applications
------------------------------------------------------------------------------
map("al", "<cmd>Lazy<cr>", "Lazy (plugins)")
map("am", "<cmd>Mason<cr>", "Mason (LSP/tools)")
map("ax", "<cmd>LazyExtras<cr>", "LazyVim extras")
map("au", function() Snacks.picker.undo() end, "Undo tree")

------------------------------------------------------------------------------
-- b: buffers
------------------------------------------------------------------------------
map("bb", function() Snacks.picker.buffers() end, "List buffers")
map("bn", "<cmd>bnext<cr>", "Next buffer")
map("bp", "<cmd>bprevious<cr>", "Previous buffer")
map("bN", "<cmd>enew<cr>", "New empty buffer")
map("bm", function() Snacks.bufdelete.other() end, "Kill other buffers")
map("bR", "<cmd>edit!<cr>", "Revert buffer")
map("bs", function() Snacks.scratch() end, "Scratch buffer")
map("bh", function() Snacks.dashboard() end, "Home (dashboard)")
map("bY", "<cmd>%yank +<cr>", "Copy whole buffer to clipboard")
map("bP", '<cmd>%delete _<bar>put +<bar>1delete _<cr>', "Replace buffer with clipboard")
map("bw", "<cmd>setlocal readonly!<cr>", "Toggle read-only")
map("bx", "<cmd>bd<cr>", "Kill buffer and window")

------------------------------------------------------------------------------
-- e: errors
------------------------------------------------------------------------------
local function diag_jump(count, severity)
  return function()
    vim.diagnostic.jump({ count = count * vim.v.count1, severity = severity, float = true })
  end
end
map("en", diag_jump(1), "Next error")
map("ep", diag_jump(-1), "Previous error")
map("eN", diag_jump(-1), "Previous error")
map("ee", vim.diagnostic.open_float, "Explain error at point")
map("ev", "<cmd>checkhealth vim.lsp<cr>", "Verify LSP setup")

------------------------------------------------------------------------------
-- f: files
------------------------------------------------------------------------------
local function save_file()
  if vim.bo.buftype ~= "" or vim.api.nvim_buf_get_name(0) ~= "" then
    return vim.cmd.write()
  end
  vim.ui.input({ prompt = "Save as: ", default = vim.uv.cwd() .. "/", completion = "file" }, function(path)
    if not path or path == "" or path:sub(-1) == "/" then
      return
    end
    path = vim.fn.fnamemodify(vim.fn.expand(path), ":p")
    vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
    vim.cmd.saveas(vim.fn.fnameescape(path))
  end)
end
map("fs", save_file, "Save file")
map("fS", "<cmd>wa<cr>", "Save all files")
map("ft", function() Snacks.explorer({ cwd = root() }) end, "Toggle file tree")
map("fT", function() Snacks.explorer({ cwd = root() }) end, "Toggle file tree")
map("fj", function() Snacks.explorer.reveal() end, "Jump to file in tree (dired)")
map("fo", function() vim.ui.open(vim.fn.expand("%:p")) end, "Open in external app")
map("fR", function()
  if vim.bo.filetype:find("^snacks_picker") then
    local picker = Snacks.picker.get({ source = "explorer" })[1]
    if picker then
      return picker:action("explorer_rename")
    end
  end
  Snacks.rename.rename_file()
end, "Rename file")
map("fD", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" or vim.fn.filereadable(file) == 0 then
    return vim.notify("Buffer is not a file on disk", vim.log.levels.WARN)
  end
  if vim.fn.confirm("Delete " .. vim.fn.fnamemodify(file, ":~:.") .. "?", "&Yes\n&No", 2) == 1 then
    Snacks.bufdelete()
    vim.fn.delete(file)
  end
end, "Delete file and buffer")

-- In the file tree the current buffer is the picker list, so use the item under the cursor.
local function current_file()
  if vim.bo.filetype:find("^snacks_picker") then
    local picker = Snacks.picker.get({ source = "explorer" })[1]
    local item = picker and picker:current()
    if item and item.file then
      return item.file
    end
  end
  return vim.api.nvim_buf_get_name(0)
end

local function yank(what, desc)
  map("fy" .. what, function()
    local fmt = ({ y = ":p", d = ":p:h", n = ":t", r = ":." })[what]
    local file = current_file()
    if file == "" then
      return vim.notify("No file", vim.log.levels.WARN)
    end
    local text = vim.fn.fnamemodify(file, fmt)
    vim.fn.setreg("+", text)
    vim.notify(text, vim.log.levels.INFO, { title = "Copied" })
  end, desc)
end
yank("y", "Copy absolute path")
yank("d", "Copy directory")
yank("n", "Copy file name")
yank("r", "Copy path relative to cwd")

map("fed", function() vim.cmd.edit(vim.fn.stdpath("config") .. "/init.lua") end, "Open init.lua")
map("fek", function() vim.cmd.edit(vim.fn.stdpath("config") .. "/lua/config/keymaps.lua") end, "Open keymaps.lua")
map("fem", function() vim.cmd.edit(vim.fn.stdpath("config") .. "/lua/config/major_mode.lua") end, "Open major_mode.lua")
map("fep", function() vim.cmd.edit(vim.fn.stdpath("config") .. "/lua/plugins/spacemacs.lua") end, "Open plugins/spacemacs.lua")
map("feR", function()
  package.loaded["config.keymaps"] = nil
  require("config.keymaps")
  vim.notify("Reloaded config.keymaps")
end, "Reload keymaps")

------------------------------------------------------------------------------
-- g: git (magit -> lazygit)
------------------------------------------------------------------------------
map("gs", function() Snacks.lazygit({ cwd = LazyVim.root.git() }) end, "Git status (lazygit)")
map("gm", function() Snacks.lazygit({ cwd = LazyVim.root.git() }) end, "Git dispatch (lazygit)")
map("gb", function() require("gitsigns").blame() end, "Git blame (buffer)")
map("gt", function() Snacks.picker.git_log_file() end, "Git time machine (file history)")
map("gfh", function() Snacks.picker.git_log_file() end, "File history")
map("gff", function() Snacks.picker.git_files() end, "Find git file")
map("gS", function() require("gitsigns").stage_buffer() end, "Stage file")
map("gU", function() require("gitsigns").reset_buffer_index() end, "Unstage file")

------------------------------------------------------------------------------
-- B: browser (GitLab remote + web search)
------------------------------------------------------------------------------
local function git_out(args, cwd)
  local res = vim.system(vim.list_extend({ "git" }, args), { cwd = cwd, text = true }):wait()
  if res.code ~= 0 then
    return nil
  end
  return vim.trim(res.stdout)
end

local function url_encode(s)
  return (s:gsub("[^%w%-_%.~]", function(c)
    return ("%%%02X"):format(c:byte())
  end))
end

-- origin remote (ssh, scp-style or https, with or without credentials) -> https://host/group/project
local function remote_url()
  local cwd = LazyVim.root.git()
  local raw = git_out({ "remote", "get-url", "origin" }, cwd)
  if not raw or raw == "" then
    vim.notify("No 'origin' remote found", vim.log.levels.WARN)
    return nil
  end
  local host, path = raw:match("^[%w%.%-_]+@([^:/]+):(.+)$") -- git@host:group/project.git
  if not host then
    local bare = raw:gsub("^(%a[%w+.-]*://)[^/@]*@", "%1") -- drop user[:token]@
    host, path = bare:match("^%a[%w+.-]*://([^/:]+):?%d*/(.+)$") -- ssh:// or https://
  end
  if not host then
    vim.notify("Cannot parse remote URL: " .. raw, vim.log.levels.WARN)
    return nil
  end
  path = path:gsub("%.git$", ""):gsub("/+$", "")
  return ("https://%s/%s"):format(host, path), cwd
end

local function browse(suffix)
  return function()
    local url = remote_url()
    if url then
      vim.ui.open(url .. (suffix or ""))
    end
  end
end

local function browse_branch(fmt)
  return function()
    local url, cwd = remote_url()
    if not url then
      return
    end
    local branch = git_out({ "rev-parse", "--abbrev-ref", "HEAD" }, cwd)
    if not branch or branch == "HEAD" then
      vim.notify("Detached HEAD: no branch to open", vim.log.levels.WARN)
      return
    end
    vim.ui.open(url .. fmt(branch))
  end
end

local function browse_file()
  local url, cwd = remote_url()
  if not url then
    return
  end
  local toplevel = git_out({ "rev-parse", "--show-toplevel" }, cwd)
  local file = vim.fn.expand("%:p")
  if not toplevel or file == "" or file:sub(1, #toplevel + 1) ~= toplevel .. "/" then
    vim.notify("Current buffer is not a file in this repository", vim.log.levels.WARN)
    return
  end
  local branch = git_out({ "rev-parse", "--abbrev-ref", "HEAD" }, cwd)
  if not branch or branch == "HEAD" then
    branch = git_out({ "rev-parse", "HEAD" }, cwd)
  end
  local first, last = vim.fn.line("."), vim.fn.line("v")
  if vim.fn.mode():match("^[vV\22]") then
    first, last = math.min(first, last), math.max(first, last)
  else
    last = first
  end
  local anchor = first == last and ("#L%d"):format(first) or ("#L%d-%d"):format(first, last)
  vim.ui.open(("%s/-/blob/%s/%s%s"):format(url, branch, file:sub(#toplevel + 2), anchor))
end

map("Br", browse(), "Repo home")
map("Bm", browse("/-/merge_requests"), "Merge requests")
map("Bp", browse("/-/pipelines"), "Pipelines")
map("Bi", browse("/-/issues"), "Issues")
map("Bs", browse("/-/settings/general"), "Settings")
map("Bb", browse_branch(function(b) return "/-/tree/" .. b end), "Current branch")
map("Bn", browse_branch(function(b)
  return "/-/merge_requests/new?merge_request%5Bsource_branch%5D=" .. url_encode(b)
end), "New merge request for branch")
map("Bf", browse_file, "File/line on remote", { "n", "x" })
map("Bg", function()
  vim.ui.input({ prompt = "Google: ", default = vim.fn.expand("<cword>") }, function(q)
    if q and q ~= "" then
      vim.ui.open("https://www.google.com/search?q=" .. url_encode(q))
    end
  end)
end, "Google search")

------------------------------------------------------------------------------
-- h: help
------------------------------------------------------------------------------
map("hdf", function() Snacks.picker.help() end, "Describe function/help")
map("hdk", function() Snacks.picker.keymaps() end, "Describe key")
map("hdb", function() Snacks.picker.keymaps() end, "Describe bindings")
map("hdc", function() Snacks.picker.highlights() end, "Describe face (highlight)")
map("hdp", function() Snacks.picker.lazy() end, "Describe plugin")
map("hdC", function() Snacks.picker.commands() end, "Describe command")
map("hh", function() Snacks.picker.help() end, "Help pages")
map("hm", function() Snacks.picker.man() end, "Man pages")
map("hl", "<cmd>messages<cr>", "View lossage (messages)")
map("hn", function() Snacks.picker.notifications() end, "Notification history")
map("hT", "<cmd>Tutor<cr>", "Vim tutor")
map("h<space>", "<cmd>LazyExtras<cr>", "Layers (LazyVim extras)")

------------------------------------------------------------------------------
-- i: insert
------------------------------------------------------------------------------
map("ik", function()
  local l = vim.fn.line(".")
  vim.fn.append(l - 1, vim.fn["repeat"]({ "" }, vim.v.count1))
end, "Insert blank line above")
map("ij", function()
  vim.fn.append(vim.fn.line("."), vim.fn["repeat"]({ "" }, vim.v.count1))
end, "Insert blank line below")
map("iu", function()
  math.randomseed(vim.uv.hrtime())
  local uuid = ("xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx"):gsub("[xy]", function(c)
    local v = c == "x" and math.random(0, 15) or math.random(8, 11)
    return ("%x"):format(v)
  end)
  vim.api.nvim_put({ uuid }, "c", true, true)
end, "Insert UUID")

------------------------------------------------------------------------------
-- j: jump
------------------------------------------------------------------------------
map("jj", function() require("flash").jump() end, "Jump to char/pattern", { "n", "x", "o" })
map("jw", function()
  require("flash").jump({ pattern = ".", search = { mode = function(str) return "\\<" .. str end } })
end, "Jump to word", { "n", "x", "o" })
map("jl", function()
  require("flash").jump({ search = { mode = "search", max_length = 0 }, label = { after = { 0, 0 } }, pattern = "^" })
end, "Jump to line", { "n", "x", "o" })
map("ji", function()
  if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/documentSymbol" }) > 0 then
    Snacks.picker.lsp_symbols({ filter = LazyVim.config.kind_filter })
  else
    Snacks.picker.treesitter()
  end
end, "Jump to symbol (imenu)")
map("jI", function() Snacks.picker.lsp_workspace_symbols({ filter = LazyVim.config.kind_filter }) end, "Jump to workspace symbol")
map("jd", function() Snacks.explorer.reveal() end, "Jump to dired (file tree)")
map("jb", "<C-o>", "Jump back")
map("jf", "<C-i>", "Jump forward")
map("j=", function()
  local view = vim.fn.winsaveview()
  vim.cmd("silent keepjumps normal! gg=G")
  vim.fn.winrestview(view)
end, "Indent buffer")

------------------------------------------------------------------------------
-- l: layouts (tabs) and sessions
------------------------------------------------------------------------------
map("ln", "<cmd>tabnext<cr>", "Next layout (tab)")
map("lp", "<cmd>tabprevious<cr>", "Previous layout (tab)")
map("lc", "<cmd>tabnew<cr>", "Create layout (tab)")
map("lx", "<cmd>tabclose<cr>", "Kill layout (tab)")
map("lX", "<cmd>tabonly<cr>", "Kill other layouts")
map("l<tab>", "<cmd>tabnext #<cr>", "Last layout")
for i = 1, 9 do
  map("l" .. i, "<cmd>" .. i .. "tabnext<cr>", "Layout " .. i)
end

------------------------------------------------------------------------------
-- p: projects
------------------------------------------------------------------------------
map("pf", LazyVim.pick("files"), "Find file in project")
map("pp", function() Snacks.picker.projects() end, "Switch project")
map("pb", function() Snacks.picker.buffers({ filter = { cwd = true } }) end, "Project buffers")
map("pr", function() Snacks.picker.recent({ filter = { cwd = true } }) end, "Recent project files")
map("pt", function() Snacks.explorer({ cwd = root() }) end, "Project tree")
map("p/", LazyVim.pick("live_grep"), "Search in project")
map("p*", LazyVim.pick("grep_word"), "Search project for symbol", { "n", "x" })
map("p'", function() Snacks.terminal(nil, { cwd = root() }) end, "Shell in project root")
map("pk", function()
  local r = root()
  Snacks.bufdelete({
    filter = function(buf)
      local name = vim.api.nvim_buf_get_name(buf)
      return name:sub(1, #r) == r
    end,
  })
end, "Kill project buffers")

local function switch_worktree()
  local paths = {}
  for _, line in ipairs(vim.fn.systemlist({ "git", "worktree", "list", "--porcelain" })) do
    local path = line:match("^worktree (.+)$")
    if path then table.insert(paths, path) end
  end
  vim.ui.select(paths, { prompt = "Switch worktree" }, function(choice)
    if not choice then return end
    vim.t.project_root = nil
    vim.cmd.cd(choice)
    for _, picker in ipairs(Snacks.picker.get({ source = "explorer" })) do
      picker:close()
    end
    Snacks.explorer({ cwd = choice })
  end)
end
map("pW", switch_worktree, "Switch worktree")

local function set_project_root()
  local dir
  if vim.bo.filetype:find("^snacks_picker") then
    local picker = Snacks.picker.get({ source = "explorer" })[1]
    local item = picker and picker:current()
    dir = item and Snacks.picker.util.dir(item)
  end
  dir = dir or cwd_of_file()
  vim.t.project_root = dir
  vim.cmd.tcd(vim.fn.fnameescape(dir))
  for _, picker in ipairs(Snacks.picker.get({ source = "explorer" })) do
    picker:close()
  end
  Snacks.explorer({ cwd = dir })
  vim.notify(dir, vim.log.levels.INFO, { title = "Project root" })
end
map("p.", set_project_root, "Set folder under cursor as project root")

------------------------------------------------------------------------------
-- q: quit
------------------------------------------------------------------------------
map("qq", "<cmd>qa<cr>", "Quit (ask if unsaved)")
map("qs", "<cmd>wqa<cr>", "Save all and quit")
map("qQ", "<cmd>qa!<cr>", "Quit WITHOUT saving")
map("qf", "<cmd>tabclose<cr>", "Close layout (frame)")

------------------------------------------------------------------------------
-- r: registers / rings
------------------------------------------------------------------------------
map("rr", function() Snacks.picker.registers() end, "Registers")
map("ry", function() Snacks.picker.registers() end, "Yank/kill ring")
map("rm", function() Snacks.picker.marks() end, "Marks")
map("rl", function() Snacks.picker.resume() end, "Resume last picker")

------------------------------------------------------------------------------
-- s: search
------------------------------------------------------------------------------
map("ss", function() Snacks.picker.lines() end, "Swoop (search buffer)")
map("sb", function() Snacks.picker.grep_buffers() end, "Search open buffers")
map("sp", LazyVim.pick("live_grep"), "Search project")
map("sP", LazyVim.pick("grep_word"), "Search project for symbol", { "n", "x" })
map("sd", function() Snacks.picker.grep({ cwd = cwd_of_file() }) end, "Search in current directory")
map("sf", function() Snacks.picker.grep({ cwd = vim.uv.cwd() }) end, "Search in cwd")
map("sc", "<cmd>nohlsearch<cr>", "Clear search highlight")
map("sj", function()
  if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/documentSymbol" }) > 0 then
    Snacks.picker.lsp_symbols({ filter = LazyVim.config.kind_filter })
  else
    Snacks.picker.treesitter()
  end
end, "Jump to symbol in buffer")
map("sh", function()
  local w = vim.fn.expand("<cword>")
  vim.fn.setreg("/", "\\<" .. w .. "\\>")
  vim.o.hlsearch = true
end, "Highlight symbol")
map("se", function()
  local w = vim.fn.expand("<cword>")
  local keys = vim.api.nvim_replace_termcodes(":%s/\\<" .. w .. "\\>/" .. w .. "/g<Left><Left>", true, false, true)
  vim.api.nvim_feedkeys(keys, "n", false)
end, "Edit symbol in buffer (iedit)")

------------------------------------------------------------------------------
-- S: spelling
------------------------------------------------------------------------------
Snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>Ss")
map("Sc", function() vim.api.nvim_feedkeys("z=", "n", false) end, "Correct word")
map("Sn", "]s", "Next misspelling")
map("Sp", "[s", "Previous misspelling")
map("Sa", "zg", "Add word to dictionary")

------------------------------------------------------------------------------
-- t: toggles
------------------------------------------------------------------------------
Snacks.toggle.line_number():map("<leader>tn")
Snacks.toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>tr")
Snacks.toggle.option("wrap", { name = "Line Wrap (truncate-lines)" }):map("<leader>tl")
Snacks.toggle.option("list", { name = "Whitespace" }):map("<leader>tw")
Snacks.toggle.diagnostics():map("<leader>ts")
Snacks.toggle.option("cursorline", { name = "Highlight Current Line" }):map("<leader>th")
Snacks.toggle.indent():map("<leader>ti")
Snacks.toggle.inlay_hints():map("<leader>tH")
Snacks.toggle.zen():map("<leader>tz")
Snacks.toggle.dim():map("<leader>tD")
Snacks.toggle.treesitter():map("<leader>tT")
Snacks.toggle.option("background", { off = "light", on = "dark", name = "Dark Background" }):map("<leader>tb")
LazyVim.format.snacks_toggle():map("<leader>tf")
Snacks.toggle({
  name = "Fill Column Indicator",
  get = function() return vim.wo.colorcolumn ~= "" end,
  set = function(state) vim.wo.colorcolumn = state and "80" or "" end,
}):map("<leader>tF")
Snacks.toggle({
  name = "Centered Cursor",
  get = function() return vim.o.scrolloff >= 999 end,
  set = function(state) vim.o.scrolloff = state and 999 or 4 end,
}):map("<leader>t-")

------------------------------------------------------------------------------
-- T: themes
------------------------------------------------------------------------------
map("Ts", function() Snacks.picker.colorschemes() end, "Select theme")

------------------------------------------------------------------------------
-- w: windows (LazyVim proxies SPC w <key> to <C-w> <key>: s v c o = x r H J K L ...)
------------------------------------------------------------------------------
vim.keymap.set("n", "<leader>w/", "<C-w>v", { desc = "Split window right", remap = true })
vim.keymap.set("n", "<leader>w-", "<C-w>s", { desc = "Split window below", remap = true })
map("wF", "<cmd>tabnew<cr>", "New layout (frame)")
map("wx", "<cmd>bd<cr>", "Kill buffer and window")
map("w.", function() require("which-key").show({ keys = "<c-w>", loop = true }) end, "Window transient state")

local RESIZE_STEP = 5
local RESIZE_KEYS = {
  ["]"] = { "vertical resize", "+" },
  ["["] = { "vertical resize", "-" },
  ["}"] = { "resize", "+" },
  ["{"] = { "resize", "-" },
}
local function resize_step(key, count)
  local spec = RESIZE_KEYS[key]
  vim.cmd(("%s %s%d"):format(spec[1], spec[2], count * RESIZE_STEP))
  require("config.explorer").refresh()
end
-- Transient state: after SPC w [ ] { }, keep pressing [ ] { } to resize again.
-- Any other key leaves the mode and is handled normally (<Esc> is swallowed).
local function resize_mode(key)
  return function()
    resize_step(key, vim.v.count1)
    while true do
      vim.cmd("redraw")
      vim.api.nvim_echo({ { "-- RESIZE -- [ ] width, { } height, any other key exits", "ModeMsg" } }, false, {})
      local ok, c = pcall(vim.fn.getcharstr)
      if not ok then
        break
      elseif RESIZE_KEYS[c] then
        resize_step(c, 1)
      else
        if c ~= "\27" then
          vim.api.nvim_feedkeys(c, "mt", false)
        end
        break
      end
    end
    vim.cmd("redraw | echo ''")
  end
end
map("wm", function()
  if not require("config.explorer").toggle_max() then
    Snacks.toggle.zoom():toggle()
  end
end, "Maximize window (toggle)")
map("w]", resize_mode("]"), "Window wider (repeat with [ ] { })")
map("w[", resize_mode("["), "Window narrower (repeat with [ ] { })")
map("w}", resize_mode("}"), "Window taller (repeat with [ ] { })")
map("w{", resize_mode("{"), "Window shorter (repeat with [ ] { })")

------------------------------------------------------------------------------
-- x: text
------------------------------------------------------------------------------
map("xdw", function()
  local view = vim.fn.winsaveview()
  vim.cmd([[keeppatterns %s/\s\+$//e]])
  vim.fn.winrestview(view)
end, "Delete trailing whitespace")
map("xu", "u", "Lowercase region", "x")
map("xU", "U", "Uppercase region", "x")
map("xls", ":sort<cr>", "Sort lines", "x")
map("xlu", ":sort u<cr>", "Sort + unique lines", "x")
map("xld", "<cmd>t.<cr>", "Duplicate line")
map("xld", ":t'><cr>", "Duplicate lines", "x")
map("xwc", "g<C-g>", "Count words")
map("xtc", "xp", "Transpose chars")
map("xtl", "ddp", "Transpose lines")
map("xJ", "<cmd>execute 'move .+' . v:count1<cr>==", "Move line down")
map("xK", "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", "Move line up")
map("xo", "gx", "Open link at point")

------------------------------------------------------------------------------
-- z: folds by level (extends the built-in z commands: zM zR zm zr za ...)
------------------------------------------------------------------------------
local function set_foldlevel(n)
  vim.wo.foldlevel = math.max(n, 0)
  vim.notify("foldlevel = " .. vim.wo.foldlevel, vim.log.levels.INFO, { title = "Fold" })
end

vim.keymap.set("n", "zS", function()
  if vim.v.count > 0 then
    return set_foldlevel(vim.v.count)
  end
  local current = vim.wo.foldlevel < 99 and vim.wo.foldlevel or 3
  vim.ui.input({ prompt = "Fold everything deeper than level: ", default = tostring(current) }, function(input)
    local n = tonumber(input)
    if n then
      set_foldlevel(n)
    end
  end)
end, { desc = "Fold deeper than level ([count]zS)" })

vim.keymap.set("n", "zT", function()
  local level = vim.fn.foldlevel(vim.fn.line("."))
  if level == 0 then
    return vim.notify("No fold at cursor", vim.log.levels.WARN, { title = "Fold" })
  end
  set_foldlevel(level - 1)
end, { desc = "Fold all at this fold level and deeper" })
