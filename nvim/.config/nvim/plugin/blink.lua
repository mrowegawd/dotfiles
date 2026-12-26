local add_on_event = require("vim-pack").add_on_event

_G.LspConfig = {}

-- Define higlights for markdown hover documentation
local md_docs_ns = vim.api.nvim_create_namespace "markdown_docs_highlights"
function _G.LspConfig.highlight_doc_patterns(bufnr)
  vim.api.nvim_buf_clear_namespace(bufnr, md_docs_ns, 0, -1)
  local patterns = {
    ["─"] = "RenderMarkdownDash",
    ["%-%-%-"] = "RenderMarkdownDash",
    -- Lua/vimdoc
    ["@%S+"] = "@variable.parameter",
    -- Python
    ["^%s*(Parameters)$"] = "@markup.heading.vimdoc",
    ["^%s*(Returns)$"] = "@markup.heading.vimdoc",
    ["^%s*(Examples)$"] = "@markup.heading.vimdoc",
    ["^%s*(Notes)$"] = "@markup.heading.vimdoc",
    ["^%s*(See Also)$"] = "@markup.heading.vimdoc",
  }

  for l, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)) do
    if vim.startswith(line, "``` man") then
      vim.bo[bufnr].filetype = "man"
      return
    end

    for pattern, hl_group in pairs(patterns) do
      local from = 1
      while true do
        local s, e = line:find(pattern, from)
        if not s then
          break
        end
        vim.api.nvim_buf_set_extmark(bufnr, md_docs_ns, l - 1, s - 1, {
          end_col = e,
          hl_group = hl_group,
        })
        from = e + 1
      end
    end
  end
end

local lazy = require("utils.plugin").require_lazy

local ConfigPath = lazy("config").path
local Icons = lazy "icons"

local providers = { "lsp", "snippets", "buffer" } -- remove codeium
local idx = 1

-- To resolve the menu draws over tiny cmdline
-- taken from here: https://github.com/rachartier/tiny-cmdline.nvim/issues/22
local function fix_north_menu()
  local menu = lazy "blink.cmp.completion.windows.menu"
  local cmd_win = require("vim._core.ui2").wins.cmd
  local menu_win = menu.win:get_win()
  if vim.fn.mode() ~= "c" or not menu_win or not vim.api.nvim_win_is_valid(cmd_win) then
    return
  end

  local cmd_top = vim.api.nvim_win_get_config(cmd_win).row
  local cfg = vim.api.nvim_win_get_config(menu_win)
  if cfg.row >= cmd_top then
    return -- south: already below the window
  end

  local border = menu.win:get_border_size().vertical
  local height = math.min(cfg.height, cmd_top - border)
  if height < 1 then
    return
  end
  vim.api.nvim_win_set_config(menu_win, {
    relative = "editor",
    row = cmd_top - height - border - 1,
    col = cfg.col,
    height = height,
  })
end

-- Auto-completion and snippets.
add_on_event({ "CmdlineEnter", "InsertEnter" }, {
  { src = "saghen/blink.lib", setup = false },
  -- { src = "mikavilpas/blink-ripgrep.nvim", setup = false },
  { src = "Kaiser-Yang/blink-cmp-git", setup = false },
  { src = "kristijanhusak/vim-dadbod-completion", setup = false },
  {
    src = "L3MON4D3/LuaSnip",
    module_name = "luasnip",
    opts = function()
      local types = lazy "luasnip.util.types"
      return {
        -- Check if the current snippet was deleted.
        delete_check_events = "TextChanged",
        -- Display a cursor-like placeholder in unvisited nodes
        -- of the snippet.
        ext_opts = {
          [types.insertNode] = {
            unvisited = {
              virt_text = { { "|", "Conceal" } },
              virt_text_pos = "inline",
            },
          },
          [types.exitNode] = {
            unvisited = {
              virt_text = { { "|", "Conceal" } },
              virt_text_pos = "inline",
            },
          },
          [types.choiceNode] = {
            active = {
              virt_text = { { "(snippet) choice node", "LspInlayHint" } },
            },
          },
        },
      }
    end,
    on_setup = function()
      lazy("luasnip.loaders.from_vscode").lazy_load {
        paths = ConfigPath.snippet_path,
      }
    end,
  },
  {
    src = "saghen/blink.cmp",
    opts = {
      keymap = {
        preset = "none", -- 'enter', 'none' -> (disable all mappings)
        -- How to disable keymap? -> ["<C-e>"] = {},
        ["<C-f>"] = {},
        ["<C-e>"] = {},
        ["<C-b>"] = {},

        ["<c-y>"] = {
          function(cmp)
            local luasnip = lazy "luasnip"
            if cmp.is_visible() then
              return cmp.select_and_accept()
            elseif luasnip.expand_or_jumpable() then
              return cmp.accept()
            elseif luasnip.get_active_snip() then
              return luasnip.jump(1)
            elseif vim.snippet.active() then
              return vim.snippet.jump(1)
            end
          end,
          "fallback",
        },
        ["<Tab>"] = {
          function()
            local luasnip = lazy "luasnip"
            if luasnip.expand_or_jumpable() then
              return luasnip.expand_or_jump()
            elseif luasnip.get_active_snip() then
              return luasnip.jump(1)
            elseif vim.snippet.active() then
              return vim.snippet.jump(1)
            end
          end,
          "fallback",
        },
        ["<S-Tab>"] = {
          function()
            local luasnip = lazy "luasnip"
            if luasnip.get_active_snip() then
              return luasnip.jump(-1)
            elseif vim.snippet.active() then
              return vim.snippet.jump(-1)
            else
              local cur = vim.api.nvim_win_get_cursor(0)
              pcall(vim.api.nvim_win_set_cursor, 0, { cur[1], cur[2] - 1 })
            end
          end,
        },
        ["<c-r>"] = {
          function(cmp)
            local current_provider = providers[idx]
            cmp.show { providers = { current_provider } }
            idx = (idx % #providers) + 1
          end,
        },
        ["<c-q>"] = { "hide" },
        ["<c-s>"] = {
          "hide",
          "cancel",
          "show",
        },
        ["<c-n>"] = {
          function(cmp)
            if not cmp.is_visible() then
              cmp.show {}
            else
              cmp.select_next()
            end
          end,
        },
        ["<c-p>"] = {
          function(cmp)
            if cmp.is_visible() then
              cmp.select_prev()
            end
          end,
        },

        ["<a-p>"] = { "scroll_documentation_up", "fallback" },
        ["<a-n>"] = { "scroll_documentation_down", "fallback" },
      },
      completion = {
        accept = { auto_brackets = { enabled = true } },
        list = {
          selection = {
            preselect = function(ctx)
              return ctx.mode == "cmdline" and not lazy("blink.cmp").snippet_active { direction = 1 }
            end,
            auto_insert = function(ctx)
              return ctx.mode == "cmdline" and not lazy("blink.cmp").snippet_active { direction = 1 }
            end,
          },
          max_items = 50,
        },
        menu = {
          max_height = 20,
          border = "none",
          winhighlight = "Normal:Pmenu,FloatBorder:PmenuFloatBorder,CursorLine:PmenuSel,Search:None",
          draw = {
            treesitter = { "lsp" },
            columns = {
              { "kind_icon" },
              { "label" },
              { "source_name" },
            },
            components = {
              label = {
                width = { fill = true, max = 60 },
                text = function(ctx)
                  if ctx.kind == "Snippet" then
                    return ctx.item.label .. "_" -- add suffix `_` for snippet kind
                  end
                  return ctx.label
                end,
                highlight = function(ctx)
                  -- https://github.com/saghen/blink.cmp/blob/033fbcc7ec55546aa0c3889aa50b6e76915c3f62/doc/configuration/reference.md#completion-menu-draw
                  local highlights = {
                    {
                      0,
                      #ctx.label,
                      group = ctx.deprecated and "BlinkCmpLabelDeprecated" or "LspKind" .. ctx.kind,
                    },
                  }

                  if ctx.label_detail then
                    table.insert(highlights, { #ctx.label, #ctx.label + #ctx.label_detail, group = "Comment" })
                  end

                  for _, item_idx in ipairs(ctx.label_matched_indices) do
                    table.insert(highlights, { item_idx, item_idx + 1, group = "BlinkCmpLabelMatch" })
                  end

                  return highlights
                end,
              },
              kind_icon = {
                text = function(ctx)
                  if ctx.source_name == "Cmdline" then
                    return ""
                  end

                  local kind = ""

                  if ctx.kind == "Color" then
                    return "██"
                  end

                  if ctx.kind == "Commit" then
                    kind = Icons.git.unmerged
                  elseif ctx.source_name == "codecompanion" then
                    kind = ctx.kind_icon
                  else
                    kind = Icons.kinds[ctx.kind] or ""
                  end

                  return " " .. lazy("utils.cmd").strip_whitespaces(kind) .. " "
                end,
                highlight = function(ctx)
                  if ctx.deprecated then
                    return "BlinkCmpLabelDeprecated"
                  end

                  if ctx.kind == "Text" then
                    return ""
                  end

                  return "LspKind" .. ctx.kind
                end,
              },
              source_name = {
                ellipsis = false,
                width = { fill = true },
                text = function(ctx)
                  local map = {
                    buffer = "[Buffer]",
                    codecompanion = "[CodeCompanion]",
                    copilot = "[Copilot]",
                    dbee = "[dbee]",
                    emoji = "[Emoji]",
                    git = "[Git]",
                    lsp = "[LSP]",
                    luasnip = "[Snippet]",
                    path = "[Path]",
                    tmux = "[Tmux]",
                  }
                  return map[ctx.source_id]
                    or map[ctx.source_name]
                    or ("[" .. (ctx.source_name or ctx.source_id or "?") .. "]")
                end,
                highlight = function(item)
                  if item.deprecated then
                    return "BlinkCmpLabelDeprecated"
                  end
                  if item.kind == "Color" then
                    return item.kind_hl
                  end
                  return vim.tbl_contains({ "org", "markdown" }, vim.bo.filetype) and "BlinkCmpLabelKindNote"
                    or "BlinkCmpLabelKind"
                end,
              },
            },
          },
        },
        documentation = {
          auto_show = true,
          window = {
            border = Icons.border.rightsideonly, -- or "none",
            winhighlight = "Normal:BlinkDocNormal,FloatBorder:BlinkDocFloatBorder,CursorLine:PmenuSel,Search:None",
          },
          draw = function(opts)
            opts.default_implementation()
            vim.schedule(function()
              _G.LspConfig.highlight_doc_patterns(opts.window.buf)
              local win_id = opts.window:get_win()
              if win_id then
                lazy("render-markdown.core.ui").update(opts.window.buf, win_id, "BlinkDraw", true)
              end
            end)
          end,
        },
        ghost_text = {
          enabled = false,
        },
      },
      snippets = { preset = "luasnip" },
      cmdline = {
        completion = { menu = { auto_show = true }, ghost_text = { enabled = false } },
        keymap = {
          preset = "none",
          ["<Right>"] = false,
          ["<Left>"] = false,

          ["<c-y>"] = { "select_and_accept" },

          ["<c-j>"] = {
            function()
              local type = vim.fn.getcmdtype()
              if type == "/" or type == "?" then
                return lazy("utils.map").feedkey "<C-Down>"
              end
              if type == ":" or type == "@" then
                return lazy("utils.map").feedkey "<C-Down>"
              end
            end,
          },
          ["<c-k>"] = {
            function()
              local type = vim.fn.getcmdtype()
              if type == "/" or type == "?" then
                return lazy("utils.map").feedkey "<C-Up>"
              end
              if type == ":" or type == "@" then
                return lazy("utils.map").feedkey "<C-Up>"
              end
            end,
          },
          ["<c-n>"] = {
            function(cmp)
              if not cmp.is_visible() then
                local type = vim.fn.getcmdtype()
                if type == "/" or type == "?" then
                  return lazy("utils.map").feedkey "<C-Down>"
                end
                if type == ":" or type == "@" then
                  return lazy("utils.map").feedkey "<C-Down>"
                end
              else
                cmp.select_next()
              end
            end,
          },
          ["<c-p>"] = {
            function(cmp)
              if not cmp.is_visible() then
                local type = vim.fn.getcmdtype()
                if type == "/" or type == "?" then
                  return lazy("utils.map").feedkey "<C-Up>"
                end
                if type == ":" or type == "@" then
                  return lazy("utils.map").feedkey "<C-Up>"
                end
              else
                cmp.select_prev()
              end
            end,
          },
          ["<c-r>"] = {
            "hide",
            "cancel",
            "show",
          },
          ["<c-s>"] = {
            "hide",
            "cancel",
            "show",
          },
          ["<c-q>"] = {
            "hide",
            "cancel",
            function()
              if vim.fn.getcmdtype() ~= "" then
                return lazy("utils.map").feedkey "<C-c>"
              end
            end,
          },
        },
      },
      sources = {
        -- Disable some sources in comments and strings.
        default = function()
          local sources = { "lsp", "buffer" }
          local ok, node = pcall(vim.treesitter.get_node)

          if ok and node then
            if not vim.tbl_contains({ "comment", "line_comment", "block_comment" }, node:type()) then
              table.insert(sources, "path")
            end
            if node:type() ~= "string" then
              table.insert(sources, "snippets")
            end
          end

          if vim.bo.filetype == "grug-far" then
            table.insert(sources, "path")
          end

          return sources
        end,
        per_filetype = {
          org = { inherit_defaults = true, "org" },
          sql = { "snippets", "dadbod", "buffer" },
        },
        providers = {
          dadbod = { name = "Dadbod", module = "vim_dadbod_completion.blink" },
          org = { name = "Org", module = "org.completion.blink" },
          git = {
            module = "blink-cmp-git",
            name = "Git",
            enabled = function()
              return vim.tbl_contains({ "octo", "gitcommit", "markdown" }, vim.bo.filetype)
            end,
            opts = {
              before_reload_cache = function() end,
            },
          },
          lsp = {
            name = "LSP",
            module = "blink.cmp.sources.lsp",
            score_offset = 0,
            -- I need a way to show completion items that match the current cursor
            -- context. For example, if the cursor is inside a function, its parameters
            -- should appear in the completion popup. If it's inside a struct object,
            -- its fields and properties should show up, and so on.
            transform_items = function(_, items)
              local ok, ctx = pcall(function()
                return lazy("utils.lsp.blink-ts-context").get()
              end)
              if not ok or not ctx then
                return items
              end

              local K = vim.lsp.protocol.CompletionItemKind

              local function add(item, delta)
                item.score_offset = (item.score_offset or 0) + delta
              end

              for _, item in ipairs(items) do
                local kind = item.kind

                -- 1. Parameter functions
                if ctx.inside_function and not ctx.after_member_access and not ctx.type_context then
                  if ctx.params[item.label] then
                    add(item, 120)
                  elseif ctx.locals[item.label] then
                    add(item, 80)
                  elseif kind == K.Variable then
                    add(item, 20)
                  end
                end

                -- 2. Struct literal / member access
                if ctx.struct_literal or ctx.after_member_access then
                  if kind == K.Field or kind == K.Property then
                    add(item, 110)
                  elseif kind == K.Method then
                    add(item, 90)
                  end
                end

                -- 3. Type annotation
                if ctx.type_context then
                  if
                    kind == K.Class
                    or kind == K.Struct
                    or kind == K.Interface
                    or kind == K.Enum
                    or kind == K.TypeParameter
                  then
                    add(item, 130)
                  elseif kind == K.EnumMember then
                    add(item, 60)
                  end
                end

                -- 4. Import statement
                if ctx.import_context then
                  if kind == K.Module or kind == K.Namespace or kind == K.File then
                    add(item, 130)
                  end
                end

                -- 5. Call argument → variabel / const / functions
                if ctx.call_argument then
                  if kind == K.Variable or kind == K.Constant or kind == K.EnumMember then
                    add(item, 40)
                  elseif kind == K.Function or kind == K.Method then
                    add(item, 30)
                  end
                end

                -- 6. Table key → field / property
                if ctx.table_key then
                  if kind == K.Field or kind == K.Property then
                    add(item, 120)
                  end
                end

                -- 7. Assignment RHS → variabel / const / function
                if ctx.assignment_rhs then
                  if kind == K.Variable or kind == K.Constant then
                    add(item, 50)
                  elseif kind == K.Function then
                    add(item, 30)
                  end
                end

                -- 8. For-loop header → variabel / const (iterable, index)
                if ctx.for_header then
                  if kind == K.Variable or kind == K.Constant then
                    add(item, 40)
                  end
                end
              end

              return items
            end,
          },
        },
      },
      appearance = {
        kind_icons = lazy("icons").kinds,
      },
      fuzzy = {
        implementation = "rust",
        sorts = {
          "score",
          function(a, b)
            -- A safe replacement for "sort_text".
            -- Return nil if either item doesn't have sortText,
            -- so blink can fall back to the next sorter.
            if a.sortText == nil or b.sortText == nil or a.sortText == b.sortText then
              return nil
            end
            return a.sortText < b.sortText
          end,
          "label",
        },
      },
    },
    -- To resolve the menu draws over tiny cmdline:
    on_setup = function()
      ---@diagnostic disable-next-line: undefined-field
      lazy("blink.cmp.completion.windows.menu").position_update_emitter:on(fix_north_menu)
    end,
  },
})

local on_plugin_update = require("vim-pack").on_plugin_update

on_plugin_update("blink.cmp", function()
  ---@diagnostic disable-next-line: undefined-field
  lazy("blink.cmp").build():pwait()
end)
