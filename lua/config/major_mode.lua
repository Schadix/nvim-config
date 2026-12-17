-- Spacemacs-style major-mode leader: "SPC m" and its shortcut ",".
-- Common LSP keys are set on LspAttach; language-specific keys on FileType.

local M = {}

local aug = vim.api.nvim_create_augroup("spacemacs_major_mode", { clear = true })

---@param buf number
---@param suffix string  keys after the major-mode leader
local function bmap(buf, mode, suffix, rhs, desc)
  for _, prefix in ipairs({ "<leader>m", "<localleader>" }) do
    vim.keymap.set(mode, prefix .. suffix, rhs, { buffer = buf, desc = desc, silent = true })
  end
end

local function bgroup(buf, suffix, name)
  local ok, wk = pcall(require, "which-key")
  if not ok then
    return
  end
  wk.add({
    { "<leader>m" .. suffix, group = name, buffer = buf, mode = { "n", "x" } },
    { "<localleader>" .. suffix, group = name, buffer = buf, mode = { "n", "x" } },
  })
end

local function term(cmd, cwd)
  Snacks.terminal(cmd, { cwd = cwd or vim.fn.expand("%:p:h"), interactive = false, win = { position = "bottom" } })
end

local function code_action(kind)
  return function()
    vim.lsp.buf.code_action({ context = { only = { kind }, diagnostics = {} }, apply = true })
  end
end

------------------------------------------------------------------------------
-- LSP (all languages)
------------------------------------------------------------------------------
local function lsp_maps(buf)
  bgroup(buf, "", "major-mode")
  bgroup(buf, "=", "format")
  bgroup(buf, "a", "actions")
  bgroup(buf, "b", "backend")
  bgroup(buf, "g", "goto")
  bgroup(buf, "h", "help")
  bgroup(buf, "r", "refactor")

  bmap(buf, { "n", "x" }, "==", function() LazyVim.format({ force = true }) end, "Format buffer/region")
  bmap(buf, "n", "=o", code_action("source.organizeImports"), "Organize imports")

  bmap(buf, { "n", "x" }, "aa", vim.lsp.buf.code_action, "Code action")
  bmap(buf, "n", "al", vim.lsp.codelens.run, "Run code lens")

  bmap(buf, "n", "gg", function() Snacks.picker.lsp_definitions() end, "Go to definition")
  bmap(buf, "n", "gd", vim.lsp.buf.declaration, "Go to declaration")
  bmap(buf, "n", "gr", function() Snacks.picker.lsp_references() end, "References")
  bmap(buf, "n", "gi", function() Snacks.picker.lsp_implementations() end, "Implementations")
  bmap(buf, "n", "gt", function() Snacks.picker.lsp_type_definitions() end, "Type definition")
  bmap(buf, "n", "gs", function() Snacks.picker.lsp_symbols({ filter = LazyVim.config.kind_filter }) end, "Document symbols")
  bmap(buf, "n", "gS", function() Snacks.picker.lsp_workspace_symbols({ filter = LazyVim.config.kind_filter }) end, "Workspace symbols")
  bmap(buf, "n", "gc", function() Snacks.picker.lsp_incoming_calls() end, "Incoming calls")
  bmap(buf, "n", "gC", function() Snacks.picker.lsp_outgoing_calls() end, "Outgoing calls")

  bmap(buf, "n", "hh", vim.lsp.buf.hover, "Describe thing at point")
  bmap(buf, "n", "hs", vim.lsp.buf.signature_help, "Signature help")

  bmap(buf, "n", "rr", vim.lsp.buf.rename, "Rename")
  bmap(buf, "n", "ro", code_action("source.organizeImports"), "Organize imports")
  bmap(buf, "n", "rf", function() Snacks.rename.rename_file() end, "Rename file")

  bmap(buf, "n", "br", "<cmd>LspRestart<cr>", "Restart LSP")
  bmap(buf, "n", "bs", "<cmd>LspStop<cr>", "Stop LSP")
  bmap(buf, "n", "bd", "<cmd>checkhealth vim.lsp<cr>", "Describe LSP session")

  bmap(buf, "n", "Th", function() Snacks.toggle.inlay_hints():toggle() end, "Toggle inlay hints")
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = aug,
  callback = function(ev)
    lsp_maps(ev.buf)
  end,
})

------------------------------------------------------------------------------
-- Tests (neotest) + debugging (dap): go, python, ts/js
------------------------------------------------------------------------------
local function dev_maps(buf)
  local nt = function() return require("neotest") end
  local dap = function() return require("dap") end

  bgroup(buf, "t", "test")
  bgroup(buf, "d", "debug")

  bmap(buf, "n", "tt", function() nt().run.run() end, "Test nearest")
  bmap(buf, "n", "tb", function() nt().run.run(vim.fn.expand("%")) end, "Test buffer (file)")
  bmap(buf, "n", "tp", function() nt().run.run(vim.fn.expand("%:p:h")) end, "Test package (directory)")
  bmap(buf, "n", "ta", function() nt().run.run(vim.uv.cwd()) end, "Test all (cwd)")
  bmap(buf, "n", "tl", function() nt().run.run_last() end, "Test last")
  bmap(buf, "n", "td", function() nt().run.run({ strategy = "dap" }) end, "Debug nearest test")
  bmap(buf, "n", "ts", function() nt().summary.toggle() end, "Test summary")
  bmap(buf, "n", "to", function() nt().output.open({ enter = true, auto_close = true }) end, "Test output")
  bmap(buf, "n", "tO", function() nt().output_panel.toggle() end, "Test output panel")
  bmap(buf, "n", "tw", function() nt().watch.toggle(vim.fn.expand("%")) end, "Test watch file")
  bmap(buf, "n", "tS", function() nt().run.stop() end, "Stop tests")
  bmap(buf, "n", "tA", function() nt().run.attach() end, "Attach to test")

  bmap(buf, "n", "db", function() dap().toggle_breakpoint() end, "Toggle breakpoint")
  bmap(buf, "n", "dB", function() dap().set_breakpoint(vim.fn.input("Breakpoint condition: ")) end, "Conditional breakpoint")
  bmap(buf, "n", "dd", function() dap().continue() end, "Debug / continue")
  bmap(buf, "n", "dc", function() dap().continue() end, "Continue")
  bmap(buf, "n", "da", function() dap().continue({ before = function() return { vim.fn.input("Args: ") } end }) end, "Debug with args")
  bmap(buf, "n", "di", function() dap().step_into() end, "Step into")
  bmap(buf, "n", "dn", function() dap().step_over() end, "Step over (next)")
  bmap(buf, "n", "do", function() dap().step_out() end, "Step out")
  bmap(buf, "n", "dC", function() dap().run_to_cursor() end, "Run to cursor")
  bmap(buf, "n", "dp", function() dap().pause() end, "Pause")
  bmap(buf, "n", "dr", function() dap().run_last() end, "Debug last")
  bmap(buf, "n", "dR", function() dap().repl.toggle() end, "Toggle REPL")
  bmap(buf, "n", "dt", function() dap().terminate() end, "Terminate")
  bmap(buf, { "n", "x" }, "de", function() require("dapui").eval() end, "Eval expression")
  bmap(buf, "n", "du", function() require("dapui").toggle({}) end, "Debug UI")
end

------------------------------------------------------------------------------
-- Go
------------------------------------------------------------------------------
local function go_enclosing_func()
  local node = vim.treesitter.get_node()
  while node and node:type() ~= "function_declaration" and node:type() ~= "method_declaration" do
    node = node:parent()
  end
  local name = node and node:field("name")[1]
  return name and vim.treesitter.get_node_text(name, 0) or nil
end

local function go_maps(buf)
  bgroup(buf, "i", "imports")
  bgroup(buf, "x", "execute")
  bgroup(buf, "e", "playground")

  bmap(buf, "n", "ga", function()
    local file = vim.fn.expand("%:p")
    local alt = file:match("_test%.go$") and file:gsub("_test%.go$", ".go") or file:gsub("%.go$", "_test.go")
    vim.cmd.edit(alt)
  end, "Go to test/implementation file")

  bmap(buf, "n", "ia", function()
    vim.ui.input({ prompt = "Import path: " }, function(path)
      if not path or path == "" then
        return
      end
      local pkg = vim.fn.search("^package ", "nw")
      vim.fn.append(pkg, { "", 'import "' .. path:gsub('"', "") .. '"' })
    end)
  end, "Add import")
  bmap(buf, "n", "ig", function()
    vim.cmd("normal! m'")
    vim.fn.search("^import", "w")
  end, "Go to imports")
  bmap(buf, "n", "ir", code_action("source.organizeImports"), "Remove unused / organize imports")

  bmap(buf, "n", "rf", function()
    vim.lsp.buf.code_action({
      filter = function(a) return a.title:lower():find("fill") ~= nil end,
      apply = true,
    })
  end, "Fill struct")

  bmap(buf, "n", "hd", function()
    term("go doc " .. vim.fn.shellescape(vim.fn.expand("<cword>")))
  end, "go doc for word")

  bmap(buf, "n", "xx", function() term("go run .") end, "go run (package)")
  bmap(buf, "n", "xf", function() term("go run " .. vim.fn.shellescape(vim.fn.expand("%:p"))) end, "go run (file)")
  bmap(buf, "n", "xb", function() term("go build ./...", LazyVim.root()) end, "go build ./...")
  bmap(buf, "n", "xv", function() term("go vet ./...", LazyVim.root()) end, "go vet ./...")
  bmap(buf, "n", "xm", function() term("go mod tidy", LazyVim.root()) end, "go mod tidy")

  bmap(buf, "n", "tg", function()
    local fn = go_enclosing_func()
    if not fn then
      return vim.notify("Not inside a function", vim.log.levels.WARN)
    end
    local out = vim.fn.system({ "gotests", "-w", "-only", "^" .. fn .. "$", vim.fn.expand("%:p") })
    vim.notify(vim.trim(out) ~= "" and out or ("Generated test for " .. fn), vim.log.levels.INFO, { title = "gotests" })
  end, "Generate test for function")
  bmap(buf, "n", "tG", function()
    local out = vim.fn.system({ "gotests", "-w", "-all", vim.fn.expand("%:p") })
    vim.notify(vim.trim(out) ~= "" and out or "Generated tests", vim.log.levels.INFO, { title = "gotests" })
  end, "Generate tests for all functions")
end

------------------------------------------------------------------------------
-- Terraform
------------------------------------------------------------------------------
local function terraform_maps(buf)
  bgroup(buf, "x", "terraform")
  bmap(buf, "n", "xi", function() term("terraform init") end, "terraform init")
  bmap(buf, "n", "xv", function() term("terraform validate") end, "terraform validate")
  bmap(buf, "n", "xp", function() term("terraform plan") end, "terraform plan")
  bmap(buf, "n", "xf", function() term("terraform fmt -recursive") end, "terraform fmt -recursive")
  bmap(buf, "n", "xl", function() term("tflint") end, "tflint")
end

------------------------------------------------------------------------------
-- Python
------------------------------------------------------------------------------
local function python_maps(buf)
  bgroup(buf, "c", "execute")
  bgroup(buf, "s", "REPL")
  bgroup(buf, "V", "virtualenv")
  bmap(buf, "n", "cc", function() term("python3 " .. vim.fn.shellescape(vim.fn.expand("%:p"))) end, "Execute buffer")
  bmap(buf, "n", "si", function() Snacks.terminal("python3 -i", { cwd = LazyVim.root() }) end, "Start REPL")
  bmap(buf, "n", "Va", "<cmd>VenvSelect<cr>", "Activate virtualenv")
end

------------------------------------------------------------------------------
-- TypeScript / JavaScript
------------------------------------------------------------------------------
local function ts_maps(buf)
  bmap(buf, "n", "ra", code_action("source.addMissingImports.ts"), "Add missing imports")
  bmap(buf, "n", "rF", code_action("source.fixAll.ts"), "Fix all")
end

------------------------------------------------------------------------------
-- Markdown
------------------------------------------------------------------------------
local function markdown_maps(buf)
  bgroup(buf, "c", "preview")
  bgroup(buf, "t", "toggle")
  bmap(buf, "n", "cp", "<cmd>MarkdownPreviewToggle<cr>", "Toggle browser preview")
  bmap(buf, "n", "tr", "<cmd>RenderMarkdown toggle<cr>", "Toggle inline rendering")
end

------------------------------------------------------------------------------
local function ft(patterns, fn)
  vim.api.nvim_create_autocmd("FileType", {
    group = aug,
    pattern = patterns,
    callback = function(ev)
      fn(ev.buf)
    end,
  })
end

local dev = { "go", "python", "typescript", "typescriptreact", "javascript", "javascriptreact" }
ft(dev, dev_maps)
ft({ "go", "gomod", "gowork" }, go_maps)
ft({ "terraform", "terraform-vars", "hcl" }, terraform_maps)
ft("python", python_maps)
ft({ "typescript", "typescriptreact", "javascript", "javascriptreact" }, ts_maps)
ft("markdown", markdown_maps)

return M
