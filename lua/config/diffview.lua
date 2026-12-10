local M = {}

function M.open(cwd, cmd, args)
  vim.schedule(function()
    for _, term in ipairs(Snacks.terminal.list()) do
      term:hide()
    end
    vim.cmd.tcd(vim.fn.fnameescape(cwd))
    vim.cmd({ cmd = cmd, args = args })
  end)
  return ""
end

return M
