-- SPC f f: create the file when nothing matches (Enter), or force with <a-n>.
local function create_file(picker)
  local pattern = vim.trim(picker.input.filter.pattern)
  if pattern == "" then
    return
  end
  local path = vim.fn.fnamemodify(vim.fs.joinpath(picker:cwd(), vim.fn.expand(pattern)), ":p")
  picker:close()
  vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
  vim.schedule(function()
    vim.cmd.edit(vim.fn.fnameescape(path))
  end)
end

return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        files = {
          actions = {
            create_file = create_file,
            confirm = function(picker, item, action)
              if item or #picker:selected() > 0 then
                return Snacks.picker.actions.confirm(picker, item, action)
              end
              create_file(picker)
            end,
          },
          win = {
            input = { keys = { ["<a-n>"] = { "create_file", mode = { "i", "n" }, desc = "Create file" } } },
          },
        },
      },
    },
  },
}
