local add = require("vim-pack").add

local lazy = require("utils.plugin").require_lazy

local UtilKey = lazy "utils.map"
local UtilQf = lazy "utils.qf"
local Log = lazy "utils.log"

---@param mode string  Trouble mode, e.g. "lsp_definitions"
---@param extra? string
local function trouble(mode, extra)
  return function()
    lazy("vim-pack").load_now "trouble.nvim"
    -- vim.cmd(("Trouble %s toggle focus=true auto_refresh=false%s"):format(mode, extra and (" " .. extra) or ""))
    vim.cmd(("Trouble %s focus=false new=true auto_refresh=false%s"):format(mode, extra and (" " .. extra) or ""))
  end
end

local SYMBOL_KINDS_BY_FILETYPE = {
  lua = { "Function", "Method", "Namespace", "Module", "Object" },
  go = { "Struct", "Interface", "Function", "Method", "TypeParameter" },
  python = { "Class", "Function", "Method", "Module" },
  javascript = { "Class", "Function", "Method", "Interface", "Variable", "Constant" },
  typescript = { "Class", "Function", "Method", "Interface", "TypeAlias", "Enum", "Variable" },
  rust = { "Struct", "Enum", "Trait", "Function", "Method", "Module" },
  -- add more?
}

local DEFAULT_KINDS = {
  "Class",
  "Constructor",
  "Enum",
  "Function",
  "Interface",
  "Method",
  "Module",
  "Namespace",
  "Struct",
}

local pad_symbol = 0
local function create_lookup_set(list)
  local set = {}
  for _, kind in ipairs(list) do
    set[kind] = true
    if pad_symbol < #kind then
      pad_symbol = #kind
    end
  end
  return set
end

local function document_symbols_to_loclist()
  local ft = vim.bo.filetype
  local allowed_list = SYMBOL_KINDS_BY_FILETYPE[ft] or DEFAULT_KINDS
  local allowed_set = create_lookup_set(allowed_list)

  vim.lsp.buf.document_symbol {
    on_list = function(opts)
      local items = opts.items or {}

      items = vim.tbl_filter(function(item)
        return item.kind and allowed_set[item.kind] == true
      end, items)

      if #items == 0 then
        Log.warn("No relevant symbols found for filetype: " .. (ft ~= "" and ft or "unknown"))
        return
      end

      items = vim.tbl_map(function(item)
        local name = item.name or item.text or ""
        name = name:gsub("^%[.*%]%s*", "")

        local padded_kind = string.format("[%s]%-" .. pad_symbol - #item.kind .. "s", item.kind or "Unknown", "")
        item.text = string.format("%s %s", padded_kind, name)
        return item
      end, items)

      local title = "textDocumentSymbol"
      local list_items = { items = items, title = title }
      UtilQf.save_to_qf_and_auto_open_qf(list_items, true)
    end,
  }
end

local function code_action()
  if vim.bo.filetype == "rust" then
    return vim.cmd.RustLsp "codeAction"
  end
  if lazy("utils.plugin").has_module "tiny-code-action.nvim" then
    return lazy("tiny-code-action").code_action {}
  end
  vim.lsp.buf.code_action()
end

---@param scope? "line"|"cursor"
local function diagnostic_float_markdown(scope)
  scope = scope or "line"
  local pos = vim.api.nvim_win_get_cursor(0)
  local lnum, col = pos[1] - 1, pos[2]

  local diags = vim.diagnostic.get(0, { lnum = lnum })
  if scope == "cursor" then
    diags = vim.tbl_filter(function(d)
      local end_col = (d.end_lnum == d.lnum) and d.end_col or math.huge
      return col >= d.col and col <= math.max(end_col, d.col)
    end, diags)
  end

  if #diags == 0 then
    Log.info "No diagnostics here"
    return
  end

  table.sort(diags, function(a, b)
    return a.severity < b.severity
  end)

  local icons = lazy("icons").diagnostics
  local S = vim.diagnostic.severity
  local label = {
    [S.ERROR] = { "Error", icons.Error },
    [S.WARN] = { "Warn", icons.Warn },
    [S.INFO] = { "Info", icons.Info },
    [S.HINT] = { "Hint", icons.Hint },
  }

  local lines = {}
  for i, d in ipairs(diags) do
    local l = label[d.severity] or label[S.INFO]
    local meta = {}
    if d.source then
      meta[#meta + 1] = ("`%s`"):format(d.source)
    end
    if d.code then
      meta[#meta + 1] = ("`%s`"):format(d.code)
    end

    lines[#lines + 1] = ("**%s %s**  %s"):format(l[2], l[1], table.concat(meta, " "))
    lines[#lines + 1] = ""
    vim.list_extend(lines, vim.split(d.message, "\n", { plain = true, trimempty = true }))

    if i < #diags then
      vim.list_extend(lines, { "", "---", "" })
    end
  end

  local _, winnr = vim.lsp.util.open_floating_preview(lines, "markdown", {
    border = "rounded",
    focus_id = "lsp_diagnostic_float",
    max_width = math.floor(vim.o.columns * 0.6),
    close_events = { "CursorMoved", "InsertEnter", "BufHidden" },
  })

  if winnr and vim.api.nvim_win_is_valid(winnr) then
    vim.wo[winnr].conceallevel = 2
    vim.wo[winnr].wrap = true
  end
end

---@param fts table<string> | string
local function check_current_ft(fts)
  if type(fts) == "string" then
    return vim.bo[0].filetype == fts
  else
    if vim.tbl_contains(fts, vim.bo[0].filetype) then
      return true
    end
    return false
  end
end

local function buil_lsp_cmds()
  local lang_lsp_cmds = {}

  if check_current_ft { "typescriptreact", "typescript" } then
    table.insert(lang_lsp_cmds, {
      ["Run TSC"] = function()
        vim.cmd [[TSC]]
      end,
      ["TypescriptLSP - Organizer Imports"] = function()
        vim.cmd [[TSToolsOrganizeImports]]
      end,
      ["TypescriptLSP - Short Imports"] = function()
        vim.cmd [[TSToolsSortImports]]
      end,
      ["TypescriptLSP - Remove Unused imports"] = function()
        vim.cmd [[TSToolsRemoveUnusedImports]]
      end,
      ["TypescriptLSP - Check missing imports"] = function()
        vim.cmd [[TSToolsAddMissingImports]]
      end,
      ["Eslint - Fix all"] = function()
        vim.cmd [[TSToolsFixAll]]
      end,
    })
  end

  if check_current_ft "go" then
    table.insert(lang_lsp_cmds, {
      ["LSP - Run Gomod"] = function()
        vim.cmd [[GoGenerate %]]
      end,
      ["LSP - Run go tidy"] = function()
        vim.cmd [[GoMod tidy]]
      end,
    })
  end

  -- if check_current_ft { "python" } then
  --   table.insert(lang_lsp_cmds, {
  --     ["PythonLSP - Run organize imports"] = function()
  --       RUtils.lsp.action["source.organizeImports"]()
  --     end,
  --     ["Virtualenv - List cmds from uv.nvim"] = function()
  --       require("uv").pick_uv_commands()
  --     end,
  --   })
  -- end

  local lsp_cmds = vim.tbl_deep_extend("force", {
    ["Plugin - PluginStatus"] = function()
      vim.cmd [[PluginStatus]]
    end,
    ["LSP - open Mason"] = function()
      vim.cmd [[Mason]]
    end,
    ["LSP - show LspInfo"] = function()
      vim.cmd [[LspInfo]]
    end,
    ["LSP - show LspInfo New"] = function()
      vim.cmd [[LspInfoNew]]
    end,
    ["LSP - show LspLog"] = function()
      vim.cmd [[LspLog]]
    end,
    ["LSP - restart LSP"] = function()
      vim.cmd [[LspRestart]]
    end,
    ["LSP - disable LSP client"] = function()
      vim.cmd [[lsp stop]]
    end,
    ["Diagnostics - toggle diagnostics"] = function()
      local new_value = not vim.diagnostic.is_enabled()

      vim.diagnostic.enable(new_value)
      Log.info("Diagnostics enabled: " .. tostring(new_value))
    end,
    ["Diagnostics - toggle diagnostics virtual lines"] = function()
      local new_value = not vim.diagnostic.config().virtual_lines

      Log.info("Diagnostic virtual_lines: " .. tostring(new_value))
      vim.diagnostic.config { virtual_lines = new_value }
    end,
  }, unpack(lang_lsp_cmds) or {})

  table.sort(lsp_cmds)

  lazy("utils.fzflua").open_cmd_bulk_center(lsp_cmds, { { winopts = { title = "LSP Commands" } } })
end

---@return LspKeySpec[]
local function get_keys()
  local diag = UtilKey.lsp.diagnostic_goto

  return {
    -- Nav
    { "<Leader>ld", trouble "lsp_definitions", has = "definition", desc = "LSP: definitions [trouble]" },
    {
      "<Leader>lv",
      trouble("lsp_definitions", "open_mode=vsplit"),
      has = "definition",
      desc = "LSP: definitions vsplit [trouble]",
    },
    { "<Leader>lC", trouble "lsp_incoming_calls", has = "definition", desc = "LSP: who call this func [trouble]" },
    { "<Leader>lc", trouble "lsp_outgoing_calls", has = "definition", desc = "LSP: what this func calls [trouble]" },
    { "<Leader>la", trouble "lsp", has = "typeDefinition", desc = "LSP: all [trouble]" },
    { "<Leader>lt", trouble "lsp_type_definitions", has = "typeDefinition", desc = "LSP: type definitions [trouble]" },
    { "<Leader>lr", trouble "lsp_references", has = "references", desc = "LSP: references [trouble]", nowait = true },
    { "<Leader>lR", trouble "lsp", desc = "LSP: lsp stuff [trouble]", nowait = true },
    --stylua: ignore
    { "<Leader>lF", buil_lsp_cmds, desc = "LSP: toggle hover [hover_eglot]" },
    { "gO", document_symbols_to_loclist, has = "documentSymbol", desc = "LSP: document symbols to location list" },

    -- Hover
    { "K", vim.lsp.buf.hover, has = "hover", desc = "LSP: Hover" },

    --stylua: ignore
    { "<Leader>lE", function() lazy("utils.hover_eldoc").show "float" end, has = "hover", desc = "LSP: show hover [hover_eglot]" },
    --stylua: ignore
    { "<Leader>le", function() lazy("utils.hover_eldoc").toggle "float" end, has = "hover", desc = "LSP: toggle hover [hover_eglot]" },

    --stylua: ignore
    { "<C-s>", function() lazy("utils.hover_eldoc").toggle_auto_hover() end, has = "hover", desc = "LSP: show signature [hover_eglot]", mode = { "i", "v" }, },

    -- Code actions & rename
    { "<Leader>ca", code_action, mode = { "n", "x" }, has = "codeAction", desc = "Action: source action" },
    { "<Leader>cr", vim.lsp.buf.rename, has = "rename", desc = "Action: rename" },

    -- Diagnostics (doesn't need `has`, still attached to buffers with LSP)
    { "dn", diag(1), desc = "Diagnostic: next item" },
    { "dp", diag(-1), desc = "Diagnostic: prev item" },
    --stylua: ignore
    { "<C-w>D", function() diagnostic_float_markdown "line" end, desc = "Diagnostic: open float peek (markdown)" },
    --stylua: ignore
    { "<C-w>d", function() diagnostic_float_markdown "cursor" end, desc = "Diagnostic: float at cursor (markdown)" },
  }
end

local function setup_diagnostics()
  local icons = lazy("icons").diagnostics
  local S = vim.diagnostic.severity

  vim.diagnostic.config {
    underline = true,
    update_in_insert = false,
    virtual_text = false,
    virtual_lines = false,
    severity_sort = true,
    signs = {
      text = {
        [S.ERROR] = icons.Error,
        [S.WARN] = icons.Warn,
        [S.HINT] = icons.Hint,
        [S.INFO] = icons.Info,
      },
      numhl = {
        [S.ERROR] = "DiagnosticsErrorNumHl",
        [S.WARN] = "DiagnosticsWarnNumHl",
        [S.HINT] = "DiagnosticsHintNumHl",
        [S.INFO] = "DiagnosticsInfoNumHl",
      },
    },
  }
end

local function disable_default_keymaps()
  for _, lhs in ipairs { "grn", "gri", "grr", "grt", "gO", "grx", "K" } do
    pcall(vim.keymap.del, "n", lhs)
  end
  pcall(vim.keymap.del, { "n", "x" }, "gra")
  for _, mode in ipairs { "i", "s" } do
    pcall(vim.keymap.del, mode, "<C-s>")
  end
end

local function setup_global_lsp_config()
  local capabilities = vim.tbl_deep_extend("force", vim.lsp.protocol.make_client_capabilities(), {
    textDocument = {
      completion = {
        completionItem = {
          documentationFormat = { "markdown", "plaintext" },
          snippetSupport = true,
          preselectSupport = true,
          insertReplaceSupport = true,
          labelDetailsSupport = true,
          deprecatedSupport = true,
          commitCharactersSupport = true,
          tagSupport = { valueSet = { 1 } },
          resolveSupport = { properties = { "documentation", "detail", "additionalTextEdits" } },
        },
      },
    },
  })

  vim.lsp.config("*", {
    capabilities = capabilities,
    on_init = function(client)
      -- PERFORMANCE: disable semantic tokens
      client.server_capabilities.semanticTokensProvider = nil
    end,
  })
end

local servers = {
  lua_ls = {
    settings = {
      Lua = {
        workspace = { checkThirdParty = false },
        codeLens = { enable = true },
        hint = { enable = true, arrayIndex = "Disable" },
        runtime = { version = "LuaJIT" },
        format = { enable = false }, -- use stylua
        completion = { callSnippet = "Replace" },
        doc = { privateName = { "^_" } },
      },
    },
  },
}

add {
  { src = "ray-x/lsp_signature.nvim", opts = {} },
  { src = "mason-org/mason.nvim" },
  { src = "mason-org/mason-lspconfig.nvim" },
  { src = "WhoIsSethDaniel/mason-tool-installer.nvim" },
  {
    src = "neovim/nvim-lspconfig",
    setup = false,
    on_setup = function()
      lazy("mason").setup()
      lazy("mason-lspconfig").setup()
      lazy("mason-tool-installer").setup {
        ensure_installed = {
          "lua_ls",
          "cbfmt",
          "stylua",
          "markdownlint-cli2",
          "markdown-toc",
          "cspell",
          "sqlfluff",
          "codelldb",
        },
      }

      setup_diagnostics()
      disable_default_keymaps()
      setup_global_lsp_config()

      -- Config per server, then enable explicitly (safe even if mason-lspconfig
      -- auto-enables too)
      for name, opts in pairs(servers) do
        vim.lsp.config(name, opts)
      end
      vim.lsp.enable(vim.tbl_keys(servers))

      -- Keymaps: attached buffer-local on LspAttach, ONCE for all servers
      UtilKey.lsp.setup_keymaps(get_keys())

      -- Only relevant for nvim < 0.11
      if vim.fn.has "nvim-0.11" == 0 then
        local buf_request = vim.lsp.buf_request
        ---@diagnostic disable-next-line: duplicate-set-field
        vim.lsp.buf_request = function(bufnr, method, params, handler)
          return buf_request(bufnr, method, params, handler, function() end)
        end
      end
    end,
  },
}
