local M = {}

local MAX_FRACTION = 0.9
local DEFAULT_WIDTH = 40

local saved_width
local last_width = setmetatable({}, { __mode = "k" })

local function pickers()
  return Snacks.picker.get({ source = "explorer" })
end

local function explorer_at(win)
  for _, p in ipairs(pickers()) do
    if p.list.win.win == win or (p.input and p.input.win.win == win) then
      return p
    end
  end
end

-- Re-render so width-dependent formatting (name truncation) is recomputed.
function M.refresh()
  for _, p in ipairs(pickers()) do
    if p.list.win:valid() then
      last_width[p] = vim.api.nvim_win_get_width(p.list.win.win)
      p.list:update({ force = true })
    end
  end
end

-- Maximize / restore the explorer width. Returns false if the current window is not the explorer.
function M.toggle_max()
  local p = explorer_at(vim.api.nvim_get_current_win())
  if not p then
    return false
  end
  local win = p.list.win.win
  local max = math.floor(vim.o.columns * MAX_FRACTION)
  local current = vim.api.nvim_win_get_width(win)
  if current >= max - 1 then
    vim.api.nvim_win_set_width(win, saved_width or DEFAULT_WIDTH)
    saved_width = nil
  else
    saved_width = current
    vim.api.nvim_win_set_width(win, max)
  end
  M.refresh()
  vim.schedule(M.refresh)
  return true
end

function M.setup()
  vim.api.nvim_create_autocmd("WinResized", {
    group = vim.api.nvim_create_augroup("explorer_refresh_on_resize", { clear = true }),
    callback = function()
      vim.schedule(function()
        for _, p in ipairs(pickers()) do
          if p.list.win:valid() and last_width[p] ~= vim.api.nvim_win_get_width(p.list.win.win) then
            M.refresh()
            return
          end
        end
      end)
    end,
  })
end

return M
