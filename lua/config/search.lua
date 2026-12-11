-- Opens the grug-far search panel (see plugins/search.lua) with the word under the cursor or
-- the visual selection as search text.

local M = {}

-- VSCode defaults: case-insensitive, literal text
M.default_flags = "--ignore-case --fixed-strings"

---@param opts? { filesFilter?: string[], paths?: string }
function M.open(opts)
  opts = opts or {}
  local grug = require("grug-far")
  local prefills = {
    flags = M.default_flags,
    filesFilter = opts.filesFilter and #opts.filesFilter > 0 and table.concat(opts.filesFilter, "\n") or nil,
    paths = opts.paths,
  }
  local visual = vim.fn.mode():find("[vV\22]") ~= nil
  if not visual then
    local word = vim.fn.expand("<cword>")
    prefills.search = word ~= "" and word or nil
  end
  local args = { transient = true, prefills = prefills }
  if visual then
    grug.with_visual_selection(args)
  else
    grug.open(args)
  end
end

-- The project root as "paths" prefill, only when it differs from the working directory: an empty
-- field makes ripgrep search the cwd at search time, so an open panel follows a worktree switch.
local function root_paths()
  local root = LazyVim.root()
  return vim.fs.normalize(root) ~= vim.fs.normalize(vim.uv.cwd()) and root or nil
end

-- Asks for file extensions first (pre-filled with the usual ones), then opens the panel on the
-- project root with them as files filter; empty input searches all files.
function M.by_extensions()
  local visual = vim.fn.mode():find("[vV\22]") ~= nil
  if visual then
    -- vim.ui.input leaves visual mode: open directly, the filter can be typed in the panel
    return M.open({ paths = root_paths() })
  end
  vim.ui.input({ prompt = "Extensions (space separated, empty = all): ", default = "tf tfvars yaml go py" }, function(input)
    if input == nil then
      return
    end
    local filter = {}
    for ext in input:gmatch("[^%s,]+") do
      filter[#filter + 1] = "*." .. ext:gsub("^[%*%.]+", "")
    end
    if #filter > 0 then
      vim.list_extend(filter, { "!**/node_modules/**", "!**/venv/**", "!**/__pycache__/**" })
    end
    M.open({ filesFilter = filter, paths = root_paths() })
  end)
end

return M
