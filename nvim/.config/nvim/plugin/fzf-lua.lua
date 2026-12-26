local add_on_event = require("vim-pack").add_on_event

local lazy = require("utils.plugin").require_lazy

local UtilKey = lazy "utils.map"
local icons = lazy "icons"
local Log = lazy "utils.log"
local UtilFzfDiffiew = lazy "utils.fzf_diffview"

-- Register the fzf-lua picker as the vim.ui.select handler. The override
-- defers requiring fzf-lua until the first call, by which point the plugin
-- is loaded.
---@diagnostic disable-next-line: duplicate-set-field
vim.ui.select = function(items, opts, on_choice)
  local ui_select = lazy "fzf-lua.providers.ui_select"

  if not ui_select.is_registered() then
    ui_select.register(function(ui_opts)
      if ui_opts.kind == "luasnip" then
        ui_opts.prompt = "Snippet choice: "
        ui_opts.winopts = {
          relative = "cursor",
          height = 0.35,
          width = 0.3,
        }
      elseif ui_opts.kind == "color_presentation" then
        ui_opts.winopts = {
          relative = "cursor",
          height = 0.35,
          width = 0.3,
        }
      else
        ui_opts.winopts = { height = 0.5, width = 0.4 }
      end

      -- Use the kind (if available) to set the previewer's title.
      if ui_opts.kind then
        ui_opts.winopts.title = string.format(" %s ", ui_opts.kind)
      end

      -- Ensure that there's a space at the end of the prompt.
      if ui_opts.prompt and not vim.endswith(ui_opts.prompt, " ") then
        ui_opts.prompt = ui_opts.prompt .. " "
      end

      return ui_opts
    end)
  end

  -- Don't show the picker if there's nothing to pick.
  if #items > 0 then
    return vim.ui.select(items, opts, on_choice)
  end
end

local path_normalize = function(path_str)
  local path = vim.uv.cwd() .. "/" .. lazy("utils.cmd").__strip_str(path_str) or path_str
  return vim.fs.normalize(path)
end

local function call_overlook()
  return function(selected, opts)
    if not selected or vim.tbl_isempty(selected) then
      return
    end

    if #selected > 1 then
      Log.warn "Multiple paths selected; using the first one"
    end

    local entry = lazy("fzf-lua.path").entry_to_file(selected[1], opts)
    local path = vim.fn.fnamemodify(entry.path, ":p")

    if not vim.uv.fs_stat(path) then
      Log.warn("File not found: " .. path)
      return
    end

    local buf = lazy("utils.cmd").get_or_create_bufnr(path)
    local line_count = vim.api.nvim_buf_line_count(buf)
    local lnum = math.min(math.max(tonumber(entry.line) or 1, 1), line_count)
    local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
    local col = math.min(math.max(tonumber(entry.col) or 1, 1), #line + 1)

    local overlook = lazy "overlook.window"
    overlook.instances[vim.api.nvim_get_current_win()] = nil
    overlook.open_popup {
      target_bufnr = buf,
      lnum = lnum,
      col = col,
      title = vim.fn.bufname(buf),
    }
  end
end

local grep_fullscreen = false
local BASE_RG_OPTS

-- Picker, finder, etc.
add_on_event("UIEnter", {
  {
    src = "ibhagwan/fzf-lua",
    opts = function()
      local actions = lazy "fzf-lua.actions"
      local utils = lazy "fzf-lua.utils"
      local H = lazy "utils.highlights"

      local match_fg = H.get("BlinkCmpLabelMatch", "fg")
      local match_rgb = H.hex_to_rgb(match_fg)

      local BASE_FD_OPTS = "--color never "
        .. "--type f "
        .. "--hidden "
        .. "--follow "
        .. "--exclude .git --exclude '*.pyc' --exclude '*.pytest_cache'"

      BASE_RG_OPTS = "--column --line-number --no-heading"
        .. ' --color="always"' -- always, never
        .. " --colors=path:none"
        .. " --colors=match:fg:"
        .. table.concat(match_rgb, ",")
        .. " --colors=column:fg:130,120,90"
        .. ' --smart-case --max-columns=4096 -g "!.git"'

      local function save_fullscreen()
        local win = utils.fzf_winobj()
        grep_fullscreen = win ~= nil and win.fullscreen == true
      end
      local function reopen(opts, override)
        override.resume = true
        override.winopts = { fullscreen = grep_fullscreen }
        opts.__call_fn(vim.tbl_deep_extend("keep", override, opts.__call_opts or {}))
      end

      local function copy_path(selected, opts)
        if not selected or #selected == 0 then
          return
        end

        local path = lazy "fzf-lua.path"
        local paths = vim.tbl_map(function(sel)
          local file = path.entry_to_file(sel, opts).path
          return vim.fn.fnamemodify(file, ":p") -- path absolut
        end, selected)

        vim.fn.setreg("+", table.concat(paths, "\n"))
        Log.info(string.format("Copied %d path(s):\n%s", #paths, table.concat(paths, "\n")))
      end

      local function open_commit(selected, opts)
        if not selected or #selected == 0 then
          return
        end
        if #selected > 1 then
          return UtilFzfDiffiew.git_open_to_qf(selected, "Selected hash commit")
        end

        local hash = selected[1]:match "%x%x%x%x%x%x%x+"
        if not hash then
          return
        end

        local name = vim.api.nvim_buf_get_name(0)
        if vim.bo.buftype == "" and name ~= "" then
          local res = vim
            .system({
              "git",
              "-C",
              vim.fs.dirname(name),
              "cat-file",
              "-e",
              hash .. ":./" .. vim.fs.basename(name),
            })
            :wait()
          if res.code == 0 then
            return actions.git_buf_edit(selected, opts)
          end
        end

        local cmd = lazy("fzf-lua.path").git_cwd({ "git", "show", hash }, opts)
        local lines = vim.fn.systemlist(cmd)
        vim.cmd "new"
        vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
        vim.bo.buftype = "nofile"
        vim.bo.bufhidden = "wipe"
        vim.bo.filetype = "git"
        vim.bo.modifiable = false
      end

      return {
        { "border-fused", "hide" },
        -- Make stuff better combine with the editor.
        fzf_colors = {
          fg = { "fg", "FzfLuaFilePart" },
          -- fg = { "fg", "FzfLuaNormal" },
          bg = { "bg", "FzfLuaNormal" },
          ["fg+"] = { "fg", "FzfLuaSel" },
          ["bg+"] = { "bg", "FzfLuaSel" },
          gutter = { "bg", "FzfLuaNormal" },
          -- ["prompt"] = { "bg", "FzfLuaNormal" },
          -- info = { "fg", "Conditional" },
          -- scrollbar = { "bg", "Normal" },
          -- separator = { "fg", "Comment" },
          -- border = { "FzfLuaBorder" },
        },
        fzf_opts = {
          ["--info"] = "default",
          ["--layout"] = "reverse-list",
        },
        fzf_bin = "sk",
        keymap = {
          builtin = {
            ["<C-/>"] = "toggle-help",
            ["<a-a>"] = "toggle-fullscreen",
            ["<a-r>"] = "toggle-preview-cw",

            ["<a-`>"] = "toggle-preview", -- <TAB>

            ["<C-u>"] = "preview-up",
            ["<C-d>"] = "preview-down",
          },
          fzf = {
            ["tab"] = "toggle+down",
            ["shift-tab"] = "toggle+up",
            ["alt-r"] = "toggle-preview-cw",

            ["<PageUp>"] = "preview-page-up",
            ["<PageDown>"] = "preview-page-down",

            ["alt-s"] = "toggle-all",
            ["alt-z"] = "deselect-all",
          },
        },
        winopts = {
          height = 0.85,
          width = 0.55,
          backdrop = 100,
          preview = {
            scrollbar = false,
            layout = "vertical",
            vertical = "up:40%",
          },
        },
        defaults = { git_icons = false },
        previewers = {
          builtin = {
            syntax_limit_b = 1024 * 100, -- skip syntax untuk file > 100KB
            limit_b = 1024 * 1024, -- jangan preview file > 1MB
            treesitter = { enabled = false }, -- matikan treesitter di preview
          },
        },
        files = {
          winopts = {
            preview = { hidden = true },
          },
          fd_opts = BASE_FD_OPTS,
          actions = {
            ["alt-y"] = {
              fn = copy_path,
              desc = "copy-path",
            },
            ["alt-q"] = {
              prefix = "select-all",
              fn = function(selected, opts)
                actions.file_sel_to_qf(selected, opts)
              end,
            },
            ["alt-j"] = {
              fn = function(selected, opts)
                actions.file_sel_to_qf(selected, opts)
              end,
              desc = "select-to-qf",
            },
            ["alt-l"] = {
              fn = function(selected, opts)
                actions.file_sel_to_ll(selected, opts)
              end,
              desc = "select-to-loclist",
            },
            ["ctrl-x"] = {
              fn = function()
                lazy("fzf-lua").files {
                  fd_opts = [[--color=never --type d --type l --exclude .git]],
                  actions = {
                    ["default"] = function(selected, opts)
                      if not selected or #selected > 1 then
                        return
                      end

                      local path_str = path_normalize(selected[1])

                      local title_path
                      opts.cwd = path_str
                      opts.cmd = "rg --hidden --files " .. path_str
                      title_path = path_str

                      opts.winopts.title = "Path: " .. title_path .. " "
                      opts.actions = {
                        ["alt-y"] = actions.file_edit_or_qf,
                        ["enter"] = actions.file_edit_or_qf,
                      }

                      lazy("fzf-lua").files(opts)
                    end,
                  },
                }
              end,
              noclose = true,
              desc = "find-at-dir",
              header = "find-at-dir",
            },
            ["alt-o"] = {
              fn = call_overlook(),
              noclose = false,
              desc = "peek-file",
              header = "peek-file",
            },
            ["alt-g"] = {
              fn = function(selected)
                if not selected then
                  return
                end

                local paths = {}
                if #selected > 1 then
                  for _, file in pairs(selected) do
                    if not lazy("utils.cmd").check_tbl_element(paths, file) then
                      paths[#paths + 1] = path_normalize(file)
                    end
                  end
                else
                  table.insert(paths, path_normalize(selected[1]))
                end

                UtilKey.plugin_load_now "grug-far.nvim"
                local grug = lazy "grug-far"
                grug.open {
                  prefills = {
                    search = "",
                    replacement = "",
                    filesFilter = "",
                    flags = "--hidden -i",
                    paths = table.concat(paths, "  "),
                  },
                }
              end,
              noclose = false,
              desc = "on-grug-far",
              header = "on-grug-far",
            },
          },
        },
        git = {
          commits = {
            fzf_opts = {
              ["--no-multi"] = false,
              ["--multi"] = true,
            },
            actions = {
              ["enter"] = {
                fn = function(selected, opts)
                  if not selected or #selected == 0 then
                    return
                  end
                  if #selected > 1 then
                    UtilFzfDiffiew.git_open_to_qf(selected, "Selected hash commit")
                    return
                  end
                  actions.git_buf_edit(selected, opts)
                end,
                header = false,
              },
              ["ctrl-y"] = {
                fn = open_commit,
                header = false,
                exec_silent = false,
              },
              ["alt-q"] = {
                prefix = "select-all",
                fn = function(selected, _)
                  UtilFzfDiffiew.git_open_to_qf(selected, "Select all commits")
                end,
              },
              ["alt-j"] = {
                fn = function(selected, _)
                  UtilFzfDiffiew.git_open_to_qf(selected, "Selected hash commit")
                end,
              },
              ["alt-l"] = {
                fn = function(selected, _)
                  UtilFzfDiffiew.git_open_to_qf(selected, "Selected hash commit")
                end,
              },
              ["alt-c"] = {
                fn = UtilFzfDiffiew.git_open_with_compare_hash(),
                desc = "compare",
                header = "compare",
              },
              ["alt-o"] = {
                fn = function(selected)
                  if not selected or #selected == 0 then
                    return
                  end
                  for _, sel in ipairs(selected) do
                    UtilFzfDiffiew.git_open_with_browser(sel)
                  end
                end,
                desc = "browser",
                header = "browser",
              },
              ["alt-h"] = {
                fn = function(selected)
                  UtilFzfDiffiew.git_open_diff_to_head(selected)
                end,
                desc = "diff-head",
                header = "diff-head",
              },
              ["alt-d"] = {
                fn = function(selected)
                  UtilFzfDiffiew.git_open_with_diffview(selected)
                end,
                desc = "oin-diffview",
                header = "oin-diffview",
              },
              ["alt-u"] = {
                fn = function(selected)
                  UtilFzfDiffiew.git_open_with_fugitive(selected)
                end,
                desc = "oin-fugitive",
                header = "oin-fugitive",
              },
              ["ctrl-g"] = {
                fn = UtilFzfDiffiew.git_grep_log(),
                desc = "grep",
                header = "grep",
              },
              ["alt-y"] = {
                fn = function(selected)
                  if not selected or #selected == 0 then
                    return
                  end
                  for _, sel in ipairs(selected) do
                    UtilFzfDiffiew.git_copy_to_clipboard_or_yank(sel)
                  end
                end,
                desc = "copy",
              },
              ["ctrl-s"] = actions.git_buf_split,
              ["ctrl-v"] = actions.git_buf_vsplit,
              ["ctrl-t"] = actions.git_buf_tabedit,
            },
          },
          bcommits = {
            fzf_opts = {
              ["--no-multi"] = false,
              ["--multi"] = true,
            },
            actions = {
              ["enter"] = {
                fn = function(selected, opts)
                  if not selected or #selected == 0 then
                    return
                  end
                  if #selected > 1 then
                    UtilFzfDiffiew.git_open_to_qf(selected, "Selected hash commit")
                    return
                  end
                  actions.git_buf_edit(selected, opts)
                end,
                header = false,
              },
              ["ctrl-y"] = {
                fn = open_commit,
                header = false,
                exec_silent = false,
              },
              ["alt-q"] = {
                prefix = "select-all",
                fn = function(selected, _)
                  UtilFzfDiffiew.git_open_to_qf(selected, "Select all commits")
                end,
              },
              ["alt-j"] = {
                fn = function(selected, _)
                  UtilFzfDiffiew.git_open_to_qf(selected, "Select all commits")
                end,
              },
              ["alt-l"] = {
                fn = function(selected, _)
                  UtilFzfDiffiew.git_open_to_loc(selected, "Selected hash commit")
                end,
              },
              ["alt-c"] = {
                fn = UtilFzfDiffiew.git_open_with_compare_hash(),
                desc = "compare",
                header = "compare",
              },
              ["alt-o"] = {
                fn = function(selected)
                  if not selected or #selected == 0 then
                    return
                  end
                  for _, sel in ipairs(selected) do
                    UtilFzfDiffiew.git_open_with_browser(sel)
                  end
                end,
                desc = "browser",
                header = "browser",
              },
              ["alt-h"] = {
                fn = function(selected)
                  UtilFzfDiffiew.git_open_diff_to_head(selected)
                end,
                desc = "diff-head",
                header = "diff-head",
              },
              ["alt-d"] = {
                fn = function(selected)
                  UtilFzfDiffiew.git_open_with_diffview(selected)
                end,
                desc = "oin-diffview",
                header = "oin-diffview",
              },
              ["alt-u"] = {
                fn = function(selected)
                  UtilFzfDiffiew.git_open_with_fugitive(selected)
                end,
                desc = "oin-fugitive",
                header = "oin-fugitive",
              },
              ["ctrl-g"] = {
                fn = UtilFzfDiffiew.git_grep_log(),
                desc = "grep",
                header = "grep",
              },
              ["alt-y"] = {
                fn = function(selected)
                  if not selected or #selected == 0 then
                    return
                  end
                  for _, sel in ipairs(selected) do
                    UtilFzfDiffiew.git_copy_to_clipboard_or_yank(sel)
                  end
                end,
                desc = "copy",
                -- header = "copy",
              },
              ["ctrl-s"] = actions.git_buf_split,
              ["ctrl-v"] = actions.git_buf_vsplit,
              ["ctrl-t"] = actions.git_buf_tabedit,
            },
          },
        },
        grep = {
          hidden = true,
          header_prefix = icons.misc.search .. " ",
          -- Custom colors for grep paths, matches, and columns in fzf-lua.
          -- Use --color=never if you don't want colored output.
          rg_opts = BASE_RG_OPTS .. " -e ",
          winopts = {
            on_close = save_fullscreen,
            treesitter = {
              enabled = false,
            },
          },
          actions = {
            ["alt-y"] = {
              fn = copy_path,
              desc = "copy-path",
            },
            ["alt-q"] = {
              prefix = "select-all",
              fn = function(selected, opts)
                actions.file_sel_to_qf(selected, opts)
              end,
            },
            ["alt-j"] = {
              fn = function(selected, opts)
                actions.file_sel_to_qf(selected, opts)
              end,
              desc = "select-to-qf",
            },
            ["alt-l"] = {
              fn = function(selected, opts)
                actions.file_sel_to_ll(selected, opts)
              end,
              desc = "select-to-loclist",
            },
            ["alt-o"] = {
              fn = call_overlook(),
              noclose = false,
              desc = "peek-file",
              header = "peek-file",
            },
            ["alt-g"] = {
              fn = function(_, opts)
                local base_cmd = opts.__call_opts._user_rg_base_cmd or opts._cmd or opts.cmd

                vim.schedule(function()
                  vim.ui.input({
                    prompt = "Fzf-lua rg glob opts: ",
                    default = opts.__call_opts._user_rg_glob_opts_curr,
                  }, function(input)
                    if input == nil then
                      reopen(opts, { _user_rg_base_cmd = base_cmd })
                      return
                    end

                    opts.__call_opts._user_rg_glob_opts_curr = input
                    local cmd = base_cmd
                    if #vim.fn.trim(input) > 0 then
                      cmd = utils.toggle_cmd_flag(base_cmd, input, true)
                    end

                    reopen(opts, { cmd = cmd, _user_rg_base_cmd = base_cmd })
                  end)
                end)
              end,
              desc = "set-rg-opts",
              header = function(opts)
                local rg_user_opts = opts.__call_opts._user_rg_glob_opts_curr
                if opts.cmd and rg_user_opts ~= nil and opts.cmd:match(utils.lua_regex_escape(rg_user_opts)) then
                  return "Globs [" .. rg_user_opts .. "]"
                else
                  return "Globs []"
                end
              end,
            },
            ["ctrl-r"] = {
              fn = function(_, opts)
                reopen(opts, { cmd = utils.toggle_cmd_flag(opts._cmd or opts.cmd, "--fixed-strings") })
              end,
              desc = "toggle-fixed-strings",
              header = function(opts)
                local flag = "--fixed-strings"
                local cmd = opts.cmd or opts._cmd
                if cmd and cmd:match(utils.lua_regex_escape(flag)) then
                  return "[ ] Regex"
                else
                  return "[x] Regex"
                end
              end,
            },
            ["alt-c"] = {
              fn = function(_, opts)
                local cmd = opts._cmd or opts.cmd
                if cmd:find("--case-sensitive", 1, true) then
                  cmd = cmd:gsub("%-%-case%-sensitive", "--smart-case")
                else
                  cmd = cmd:gsub("%-%-smart%-case", "--case-sensitive")
                end
                reopen(opts, { cmd = cmd })
              end,
              desc = "toggle-case-sensitive",
              header = function(opts)
                local cmd = opts.cmd or opts._cmd
                local on = cmd and cmd:find("--case-sensitive", 1, true)
                return (on and "[x]" or "[ ]") .. " Case-sensitive"
              end,
            },
            ["ctrl-x"] = {
              fn = function()
                lazy("fzf-lua").files {
                  fd_opts = [[--color=never --type d --type l --exclude .git]],
                  actions = {
                    ["default"] = function(selected)
                      if not selected then
                        return
                      end

                      local paths = {}
                      if #selected > 1 then
                        for _, sel in pairs(selected) do
                          if #sel > 0 then
                            table.insert(paths, path_normalize(sel))
                          end
                        end
                      else
                        table.insert(paths, path_normalize(selected[1]))
                      end

                      local opts = {}
                      opts.rg_opts = BASE_RG_OPTS .. table.concat(paths, " ") .. " -e "

                      local title_path = #paths > 1 and "[ " .. table.concat(paths, ", ") .. " ]"
                        or table.concat(paths, " ")

                      opts.winopts = {}
                      opts.winopts.title = "Grep path: " .. title_path .. " "
                      opts.actions = {
                        ["alt-y"] = actions.file_edit_or_qf,
                        ["enter"] = actions.file_edit_or_qf,
                      }

                      lazy("fzf-lua").live_grep(opts)
                    end,
                  },
                }
              end,
              noclose = true,
              desc = "grep-at-dir",
              header = "grep-at-dir",
            },
          },
        },
        helptags = {
          actions = {
            -- Open help pages in a vertical split.
            ["enter"] = actions.help_vert,
            ["alt-y"] = actions.help_vert,
          },
        },
        lsp = {
          symbols = { symbol_icons = icons.symbol_kinds },
          code_actions = {
            winopts = {
              width = 70,
              height = 20,
              relative = "cursor",
              preview = {
                hidden = true,
                vertical = "down:50%",
              },
            },
          },
        },
        diagnostics = {
          -- Remove the dashed line between diagnostic items.
          multiline = 1,
          diag_icons = {
            icons.diagnostics.Error,
            icons.diagnostics.Warn,
            icons.diagnostics.Info,
            icons.diagnostics.Hint,
          },
          actions = {
            ["ctrl-e"] = {
              fn = function(_, opts)
                -- If not filtering by severity, show all diagnostics.
                if opts.severity_only then
                  opts.severity_only = nil
                else
                  -- Else only show errors.
                  opts.severity_only = vim.diagnostic.severity.ERROR
                end
                lazy("fzf-lua").resume(opts)
              end,
              noclose = true,
              desc = "toggle-all-only-errors",
              header = function(opts)
                return opts.severity_only and "show all" or "show only errors"
              end,
            },
          },
        },
        oldfiles = {
          include_current_session = true,
          winopts = { preview = { hidden = true } },
          actions = {
            ["ctrl-o"] = {
              fn = function(_, opts)
                if not opts.is_hidden then
                  opts.is_hidden = true
                else
                  opts.is_hidden = false
                end
                opts = {
                  cwd_only = false,
                  winopts = { preview = { hidden = opts.hidden } },
                }
                lazy("fzf-lua").oldfiles(opts)
              end,
              noclose = true,
              desc = "toggle-hidden-oldfiles",
              header = function(opts)
                return opts.is_hidden and "is hidden" or "only"
              end,
            },
          },
        },
        complete_path = {
          cmd = "fd " .. BASE_FD_OPTS,
          actions = {
            ["enter"] = actions.complete_insert,
            ["alt-y"] = actions.complete_insert,
          },
        },
      }
    end,
    on_setup = function()
      local function search_current_buf()
        local actions = lazy "fzf-lua.actions"
        local opts = {
          winopts = {
            height = 0.6,
            width = 0.5,
            preview = { vertical = "up:70%", hidden = true },
            -- Disable Treesitter highlighting for the matches.
            treesitter = {
              enabled = false,
              fzf_colors = { ["fg"] = { "fg", "CursorLine" }, ["bg"] = { "bg", "Normal" } },
            },
          },
          fzf_opts = {
            ["--layout"] = "reverse",
          },

          rg_opts = BASE_RG_OPTS .. " -e ",
          actions = {
            ["alt-q"] = {
              prefix = "select-all",
              fn = function(selected, opts)
                actions.file_sel_to_qf(selected, opts)
              end,
              desc = "select yall",
            },
            ["alt-j"] = {
              fn = function(selected, opts)
                actions.file_sel_to_qf(selected, opts)
              end,
              desc = "select-item-to-qf",
            },
            ["alt-l"] = {
              fn = function(selected, opts)
                actions.file_sel_to_ll(selected, opts)
              end,
              desc = "select-item-to-ll",
            },
          },
        }

        -- Use grep when in normal mode and blines in visual mode since the
        -- former doesn't support searching inside visual selections.
        -- See https://github.com/ibhagwan/fzf-lua/issues/2051
        local mode = vim.api.nvim_get_mode().mode
        if vim.startswith(mode, "n") then
          lazy("fzf-lua").lgrep_curbuf(opts)
        else
          local sel = lazy("utils.cmd").get_selection() or ""
          sel = vim.trim((sel:gsub("\n.*", "")))
          opts.query = sel

          vim.api.nvim_feedkeys(vim.keycode "<Esc>", "nx", false)
          lazy("fzf-lua").blines(opts)
        end
      end

      UtilKey.noremap(
        { "n", "x" },
        "<Leader>fb",
        search_current_buf,
        { desc = "Picker: search current buffer [fzflua]" }
      )
      UtilKey.nnoremap("<Leader>ff", "<cmd>FzfLua files<cr>", { desc = "Picker: find files [fzflua]" })
      UtilKey.nnoremap("<Leader>fc", "<cmd>FzfLua highlights<cr>", { desc = "Picker: highlights [fzfua]" })
      UtilKey.nnoremap("<Leader>fC", "<cmd>FzfLua colorschemes<cr>", { desc = "Picker: colorschemes [fzfua]" })
      UtilKey.nnoremap("<Leader>fA", "<cmd>FzfLua autocmds<cr>", { desc = "Picker: list autocmds [fzfua]" })
      UtilKey.nnoremap("<Leader>fm", "<cmd>FzfLua marks<cr>", { desc = "Picker: marks [fzflua]" })
      UtilKey.nnoremap("<Leader>fF", function()
        local packs = vim.pack.get()

        local items = vim.tbl_map(function(pack)
          return pack.spec.name
        end, packs)

        lazy("fzf-lua").fzf_exec(items, {
          prompt = "Plugins> ",
          actions = {
            ["enter"] = {
              fn = function(selected)
                if not selected or #selected == 0 then
                  return
                end

                local item_plugins = {}
                for _, path in pairs(selected) do
                  item_plugins[#item_plugins + 1] = path
                end

                Log.info(item_plugins[1])
                local cj = vim.fn.stdpath "data" .. "/site/pack/core/opt/" .. item_plugins[1]
                lazy("fzf-lua").files { cwd = cj }
              end,
            },
            ["ctrl-y"] = {
              fn = function(selected)
                if not selected or #selected == 0 then
                  return
                end

                local sel = selected[1]

                local result = {}

                local function slice_last(t, count)
                  local n = #t
                  local from = math.max(1, n - count + 1)
                  for i = from, n do
                    result[#result + 1] = t[i]
                  end
                  return result
                end

                for _, p in ipairs(packs) do
                  if p.spec.name == sel then
                    local prepo = p.spec.src
                    local tbl_prepo = vim.split(prepo, "/")
                    slice_last(tbl_prepo, 2)
                  end
                end

                local pathrepo = table.concat(result, "/")
                Log.info("`" .. pathrepo .. "` > copied")
                vim.fn.setreg("+", pathrepo)
              end,
              desc = "copy-repo-name-for-octo",
              header = "copy-repo-name-for-octo",
            },
          },
        })
      end, { desc = "Picker: list plugins [fzfua]" })

      UtilKey.nnoremap("<Leader>fz", function()
        lazy("fzf-lua").files {
          cwd = "~/.config/miscxrdb/xresource-theme",
          fzf_opts = { ["--header"] = "" },
          actions = {
            ["default"] = function(selected)
              local colorscheme = lazy("utils.cmd").__strip_str(selected[1])

              local script_path = vim.fn.expand "$HOME" .. "/.config/rofi/menu/_themes setup " .. colorscheme
              vim.cmd [[ChangeMasterTheme]]
              vim.cmd([[!bash ]] .. script_path)
            end,
          },
        }
      end, { desc = "Picker: marks [fzflua]" })

      -- Diagnostics
      --stylua: ignore
      UtilKey.nnoremap( "<Leader>fd", "<cmd>FzfLua lsp_document_diagnostics<cr>", { desc = "Diagnostics: document diagnostics" })

      -- Grep
      UtilKey.nnoremap("<Leader>fg", "<Cmd>FzfLua live_grep<CR>", { desc = "Picker: live grep [fzflua]" })
      UtilKey.xnoremap("<Leader>fg", "<Cmd>FzfLua grep_visual<CR>", { desc = "Picker: grep visual selection [fzflua]" })

      UtilKey.nnoremap("<Leader>fh", "<cmd>FzfLua command_history<cr>", { desc = "Picker: history [fzflua]" })
      UtilKey.nnoremap("<Leader>fH", "<cmd>FzfLua search_history<cr>", { desc = "Picker: search history [fzflua]" })

      UtilKey.nnoremap("<Leader>fo", function()
        return lazy("fzf-lua").files { cwd = "~/moxconf/development/dotfiles" }
      end, { desc = "Picker: dotfiles [fzflua]" })

      -- Help
      UtilKey.nnoremap("<Leader>hB", "<cmd>FzfLua keymaps<cr>", { desc = "Help: show global keymaps [fzflua]" })
      UtilKey.nnoremap("<Leader>hm", "<cmd>FzfLua man_pages<cr>", { desc = "Help: man pages [fzflua]" })
      UtilKey.nnoremap("<Leader>hh", "<cmd>FzfLua help_tags<cr>", { desc = "Help: nvim [fzflua]" })
      UtilKey.xnoremap("<Leader>hh", function()
        local sel = lazy("utils.cmd").get_selection()
        if sel then
          local selection = lazy("utils.cmd").strip_whitespaces(sel)
          local _, err = pcall(function()
            vim.cmd("h " .. selection)
          end)

          if err then
            Log.warn(selection .. " -> Not found ")
          end
        end
      end, { desc = "Help: nvim [fzflua]" })

      UtilKey.nnoremap(
        "<Leader>fr",
        "<cmd>FzfLua oldfiles<cr>",
        { desc = "Picker: recent files (history buffer) [fzflua]" }
      )
      UtilKey.nnoremap("<Leader>fl", "<cmd>FzfLua resume<cr>", { desc = "Picker: resume (last search) [fzfua]" })
      UtilKey.nnoremap("z=", "<cmd>FzfLua spell_suggest<cr>", { desc = "Picker: spelling suggestions [fzflua]" })
      UtilKey.inoremap("<C-x><C-f>", function()
        lazy("fzf-lua").complete_path {
          winopts = {
            height = 0.4,
            width = 0.5,
            relative = "cursor",
          },
        }
      end, { desc = "Picker: fuzzy complete path [fzflua]" })

      -- Git
      UtilKey.nnoremap("<C-x>gs", "<cmd>FzfLua git_status<cr>", { desc = "Git: status [fzfua]" })
      UtilKey.nnoremap("<C-x>gS", "<cmd>FzfLua git_stash<cr>", { desc = "Git: stash [fzfua]" })
      UtilKey.nnoremap("<C-x>gl", "<cmd>FzfLua git_bcommits<cr>", { desc = "Git: bcommits [fzfua]" })
      UtilKey.nnoremap("<C-x>gL", "<cmd>FzfLua git_commits<cr>", { desc = "Git: commits [fzfua]" })

      --stylua: ignore
      UtilKey.nnoremap( "<C-x>gD", lazy("utils.git").trace_file_event, { desc = "Git: track commit for renamed or file deleted [fzflua]" })
      --stylua: ignore
      UtilKey.nnoremap( "<C-x>gf", lazy("utils.git").select_file_different_branch, { desc = "Git: find files branch [fzflua]" })

      -- LSP
      --stylua: ignore
      UtilKey.nnoremap("<Leader>fs", "<cmd>FzfLua lsp_document_symbols<cr>", { desc = "LSP: symbols [fzflua]" })
      --stylua: ignore
      UtilKey.nnoremap( "<Leader>fS", "<cmd>FzfLua lsp_workspace_symbols<cr>", { desc = "LSP: workspaces symbols [fzflua]" })                                                                                                                                                                                                                                                                                                                                                                                                                                                                     end,
  },
})
