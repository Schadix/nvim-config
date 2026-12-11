-- Git worktrees and branches, switched as a whole.
--
-- Switching a worktree changes Neovim's working directory, swaps the open buffers of the old
-- worktree for the same files in the new one, restarts the LSP clients of the old worktree and
-- refreshes explorer, git signs and statusline. Worktrees nested inside another one (e.g.
-- <repo>/.claude/worktrees/x) are told apart by the longest matching path.
--
--   M.switch(path)    switch to a worktree
--   M.pick()          picker of worktrees (<c-x> deletes the selected one)
--   M.create()        new worktree for a branch (existing, remote or new), then switch
--   M.branches()      picker of branches: a branch checked out in a worktree switches to that
--                     worktree, any other is checked out here (`git switch`); text without a
--                     match + <cr> creates that branch
--   M.lazygit(opts)   Snacks.lazygit that follows worktree/branch changes made inside lazygit
--                     (via LAZYGIT_NEW_DIR_FILE)

local M = {}

local function norm(path)
  if not path or path == "" then
    return nil
  end
  path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
  return vim.uv.fs_realpath(path) or path:gsub("/$", "")
end

local function git(args, cwd)
  local cmd = { "git" }
  if cwd then
    vim.list_extend(cmd, { "-C", cwd })
  end
  vim.list_extend(cmd, args)
  local out = vim.fn.systemlist(cmd)
  if vim.v.shell_error ~= 0 then
    return nil, table.concat(out, "\n")
  end
  return out
end

--- Worktrees of the repository at `cwd`: { path, branch, main }
function M.list(cwd)
  local out = git({ "worktree", "list", "--porcelain" }, cwd or vim.uv.cwd())
  if not out then
    return nil
  end
  local items, cur = {}, nil
  for _, line in ipairs(out) do
    local key, value = line:match("^(%S+)%s?(.*)$")
    if key == "worktree" then
      cur = { path = norm(value), main = #items == 0 }
      table.insert(items, cur)
    elseif cur and key == "branch" then
      cur.branch = value:gsub("^refs/heads/", "")
    elseif cur and key == "detached" then
      cur.branch = "(detached)"
    elseif cur and key == "bare" then
      cur.bare = true
    end
  end
  return items
end

--- The worktree (path) that contains `path`: the longest worktree path that is a prefix.
function M.containing(path, worktrees)
  path = norm(path)
  local best
  for _, wt in ipairs(worktrees or {}) do
    if path and (path == wt.path or vim.startswith(path, wt.path .. "/")) then
      if not best or #wt.path > #best then
        best = wt.path
      end
    end
  end
  return best
end

local function current_root()
  local out = git({ "rev-parse", "--show-toplevel" }, vim.uv.cwd())
  return out and norm(out[1]) or nil
end

local function head(root)
  local out = git({ "rev-parse", "--abbrev-ref", "HEAD" }, root)
  return out and out[1] or nil
end

--- File buffers whose file lies in worktree `root`.
local function buffers_in(root, worktrees)
  local bufs = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then
      local name = vim.api.nvim_buf_get_name(buf)
      if name ~= "" and M.containing(name, worktrees) == root then
        table.insert(bufs, buf)
      end
    end
  end
  return bufs
end

local function unsaved(bufs)
  for _, buf in ipairs(bufs) do
    if vim.bo[buf].modified then
      return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:.")
    end
  end
end

local function refresh()
  pcall(vim.cmd.checktime)
  local explorer = Snacks.picker.get({ source = "explorer" })[1]
  if explorer then
    local win = vim.api.nvim_get_current_win()
    explorer:close()
    Snacks.explorer({ cwd = vim.uv.cwd() })
    vim.schedule(function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_set_current_win(win)
      end
    end)
  end
  pcall(function() require("gitsigns").refresh() end)
  pcall(function() require("lualine").refresh() end)
end

--- Switch Neovim to the worktree at `target`.
function M.switch(target)
  target = norm(target)
  local worktrees = M.list(target)
  if not target or not worktrees then
    return vim.notify("Not a git worktree: " .. tostring(target), vim.log.levels.ERROR)
  end
  local old = current_root()
  if old == target then
    return vim.notify("Already in " .. vim.fn.fnamemodify(target, ":~"), vim.log.levels.INFO)
  end

  local old_bufs = old and buffers_in(old, worktrees) or {}
  local dirty = unsaved(old_bufs)
  if dirty then
    return vim.notify("Save or discard changes first: " .. dirty, vim.log.levels.WARN)
  end

  -- the file and cursor to keep, relative to the old worktree
  local cur_name = vim.api.nvim_buf_get_name(0)
  local rel, cursor
  if old and vim.bo.buftype == "" and M.containing(cur_name, worktrees) == old then
    rel = norm(cur_name):sub(#old + 2)
    cursor = vim.api.nvim_win_get_cursor(0)
  end

  vim.cmd.cd(vim.fn.fnameescape(target))
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.fn.haslocaldir(win) == 1 then
      vim.api.nvim_win_call(win, function() vim.cmd.lcd(vim.fn.fnameescape(target)) end)
    end
  end

  -- LSP servers rooted in the old worktree would keep serving the old files
  for _, client in ipairs(vim.lsp.get_clients()) do
    if client.root_dir and old and M.containing(client.root_dir, worktrees) == old then
      client:stop()
    end
  end

  local new_file = rel and (target .. "/" .. rel)
  if new_file and vim.uv.fs_stat(new_file) then
    vim.cmd.edit(vim.fn.fnameescape(new_file))
    pcall(vim.api.nvim_win_set_cursor, 0, cursor)
  end
  for _, buf in ipairs(old_bufs) do
    if vim.api.nvim_buf_is_valid(buf) then
      Snacks.bufdelete({ buf = buf })
    end
  end
  vim.cmd.clearjumps()
  refresh()

  local wt = vim.tbl_filter(function(w) return w.path == target end, worktrees)[1]
  vim.notify(("Worktree: %s  (%s)"):format(wt and wt.branch or "?", vim.fn.fnamemodify(target, ":~")), vim.log.levels.INFO)
  if not (new_file and vim.uv.fs_stat(new_file)) then
    Snacks.picker.files({ cwd = target })
  end
end

--- After `git switch` in the current worktree: reload files, close buffers of deleted files.
local function after_branch_change(root)
  local worktrees = M.list(root) or {}
  for _, buf in ipairs(buffers_in(root, worktrees)) do
    local name = vim.api.nvim_buf_get_name(buf)
    if not vim.uv.fs_stat(name) and not vim.bo[buf].modified then
      Snacks.bufdelete({ buf = buf })
    end
  end
  refresh()
  vim.notify("Branch: " .. (head(root) or "?"), vim.log.levels.INFO)
end

local function checkout(branch, create)
  local root = current_root()
  if not root then
    return vim.notify("Not inside a git repository", vim.log.levels.WARN)
  end
  local dirty = unsaved(buffers_in(root, M.list(root) or {}))
  if dirty then
    return vim.notify("Save or discard changes first: " .. dirty, vim.log.levels.WARN)
  end
  local args = create and { "switch", "-c", branch } or { "switch", branch }
  local ok, err = git(args, root)
  if not ok then
    return vim.notify("git " .. table.concat(args, " ") .. "\n" .. err, vim.log.levels.ERROR)
  end
  after_branch_change(root)
end

--- Picker of local and remote branches.
function M.branches()
  local root = current_root()
  if not root then
    return vim.notify("Not inside a git repository", vim.log.levels.WARN)
  end
  local out = git({
    "for-each-ref", "--sort=-committerdate",
    "--format=%(refname)%09%(refname:short)%09%(worktreepath)%09%(committerdate:relative)",
    "refs/heads", "refs/remotes",
  }, root) or {}
  local locals, items = {}, {}
  for _, line in ipairs(out) do
    local ref, short, wt, date = unpack(vim.split(line, "\t", { plain = true }))
    local remote = vim.startswith(ref, "refs/remotes/")
    local name = remote and short:gsub("^[^/]+/", "") or short
    if not (remote and (short:match("/HEAD$") or locals[name])) then
      if not remote then
        locals[name] = true
      end
      wt = norm(wt)
      local mark = wt == root and "●" or (wt and "⎇" or " ")
      table.insert(items, {
        text = ("%s %-50s %-16s %s"):format(mark, short, date, wt and vim.fn.fnamemodify(wt, ":~") or ""),
        branch = name, worktree = wt, current = wt == root,
      })
    end
  end
  Snacks.picker.pick({
    title = "Branches  (● here, ⎇ in another worktree; new name + <cr> creates it)",
    items = items,
    format = "text",
    preview = "none",
    layout = { preset = "select" },
    confirm = function(picker, item)
      local pattern = vim.trim(picker.input.filter.pattern)
      picker:close()
      if not item then
        if pattern ~= "" then
          checkout(pattern, true)
        end
      elseif item.current then
        vim.notify("Already on " .. item.branch, vim.log.levels.INFO)
      elseif item.worktree then
        M.switch(item.worktree)
      else
        checkout(item.branch, false)
      end
    end,
  })
end

--- Picker of worktrees.
function M.pick()
  local worktrees = M.list()
  if not worktrees then
    return vim.notify("Not inside a git repository", vim.log.levels.WARN)
  end
  local root = current_root()
  local items = {}
  for _, wt in ipairs(worktrees) do
    if not wt.bare then
      wt.current = wt.path == root
      wt.text = ("%s %-45s %s"):format(wt.current and "●" or " ", wt.branch or "", vim.fn.fnamemodify(wt.path, ":~"))
      table.insert(items, wt)
    end
  end
  Snacks.picker.pick({
    title = "Git Worktrees  (<c-x> delete)",
    items = items,
    format = "text",
    preview = "none",
    layout = { preset = "select" },
    confirm = function(picker, item)
      picker:close()
      if item and not item.current then
        M.switch(item.path)
      end
    end,
    actions = {
      worktree_delete = function(picker, item)
        if not item then
          return
        end
        if item.current or item.main then
          return vim.notify("Will not delete the current or the main worktree", vim.log.levels.WARN)
        end
        picker:close()
        local answer = vim.fn.confirm("Delete worktree " .. item.path .. "?", "&Yes\n&No\n&Force (discard changes)", 2)
        if answer == 1 or answer == 3 then
          local args = { "worktree", "remove", item.path }
          if answer == 3 then
            table.insert(args, 3, "--force")
          end
          local ok, err = git(args, root)
          vim.notify(ok and ("Deleted " .. item.path) or err, ok and vim.log.levels.INFO or vim.log.levels.ERROR)
        end
      end,
    },
    win = { input = { keys = { ["<c-x>"] = { "worktree_delete", mode = { "n", "i" } } } } },
  })
end

--- New worktree for a branch (local, remote or new), next to the main worktree; then switch.
function M.create()
  local worktrees = M.list()
  if not worktrees then
    return vim.notify("Not inside a git repository", vim.log.levels.WARN)
  end
  local main = worktrees[1].path
  vim.ui.input({ prompt = "Branch (existing, remote or new): " }, function(branch)
    if not branch or branch == "" then
      return
    end
    local default = vim.fs.dirname(main) .. "/" .. vim.fs.basename(main) .. "-" .. branch:gsub("[/\\]", "-")
    vim.ui.input({ prompt = "Worktree path: ", default = default, completion = "dir" }, function(path)
      if not path or path == "" then
        return
      end
      path = vim.fn.fnamemodify(vim.fn.expand(path), ":p"):gsub("/$", "")
      local exists = git({ "rev-parse", "--verify", "--quiet", "refs/heads/" .. branch }, main)
      local remote = not exists and git({ "rev-parse", "--verify", "--quiet", "refs/remotes/origin/" .. branch }, main)
      local args = exists and { "worktree", "add", path, branch }
        or remote and { "worktree", "add", "--track", "-b", branch, path, "origin/" .. branch }
        or { "worktree", "add", "-b", branch, path }
      local ok, err = git(args, main)
      if not ok then
        return vim.notify("git " .. table.concat(args, " ") .. "\n" .. err, vim.log.levels.ERROR)
      end
      M.switch(path)
    end)
  end)
end

--- Snacks.lazygit that follows a worktree or branch switch made inside lazygit.
function M.lazygit(opts)
  opts = vim.deepcopy(opts or {})
  M._dirfile = M._dirfile or vim.fn.tempname()
  local dirfile = M._dirfile
  vim.fn.delete(dirfile)
  local root = current_root()
  local before = root and head(root)
  opts.env = vim.tbl_extend("force", opts.env or {}, { LAZYGIT_NEW_DIR_FILE = dirfile })
  local term = Snacks.lazygit(opts)
  if term and term.buf then
    vim.api.nvim_create_autocmd("TermClose", {
      group = vim.api.nvim_create_augroup("worktree_lazygit_" .. term.buf, { clear = true }),
      buffer = term.buf,
      once = true,
      callback = function()
        vim.schedule(function()
          local new_dir = vim.uv.fs_stat(dirfile) and vim.fn.readfile(dirfile)[1]
          local new_root = new_dir and git({ "rev-parse", "--show-toplevel" }, new_dir)
          new_root = new_root and norm(new_root[1])
          if new_root and new_root ~= current_root() then
            M.switch(new_root)
          elseif root and head(root) ~= before then
            after_branch_change(root)
          else
            refresh()
          end
        end)
      end,
    })
  end
  return term
end

return M
