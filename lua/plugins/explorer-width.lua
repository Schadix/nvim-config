local TAIL = 5

local function mid_trunc(text, width)
  if vim.fn.strchars(text) <= width then
    return text
  end
  local dots = "..."
  local head = width - #dots - TAIL
  if head < 1 then
    return vim.fn.strcharpart(text, 0, math.max(width - #dots, 1)) .. dots
  end
  return vim.fn.strcharpart(text, 0, head) .. dots .. vim.fn.strcharpart(text, vim.fn.strchars(text) - TAIL)
end

return {
  "folke/snacks.nvim",
  init = function()
    vim.g.explorer_mid_trunc = true
    require("config.explorer").setup()
  end,
  opts = {
    picker = {
      sources = {
        explorer = {
          layout = { layout = { min_width = 20 } },
          matcher = { fuzzy = true },
          format = function(item, picker)
            local ret = Snacks.picker.format.file(item, picker)
            if not vim.g.explorer_mid_trunc then
              return ret
            end
            for i, seg in ipairs(ret) do
              if seg.field == "file" then
                local text, hl = seg[1], seg[2]
                ret[i] = {
                  "",
                  resolve = function(max_width)
                    return { { mid_trunc(text, max_width), hl, field = "file" } }
                  end,
                }
              end
            end
            return ret
          end,
          win = {
            list = {
              keys = {
                ["T"] = function(picker)
                  vim.g.explorer_mid_trunc = not vim.g.explorer_mid_trunc
                  picker.list:update({ force = true })
                end,
              },
            },
          },
        },
      },
    },
  },
}
