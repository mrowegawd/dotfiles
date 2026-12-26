local add_on_event = require("vim-pack").add_on_event

local lazy = require("utils.plugin").require_lazy

local ConfigPath = lazy("config").path

add_on_event("UIEnter", {
  {
    src = "xheisenbugx/org.nvim",
    opts = function()
      local H = lazy "utils.highlights"
      H.plugin("org.nvim", {
        theme = {
          ["catppuccin"] = {
            {
              OrgBlockDelimiter = {
                fg = {
                  from = "CodeBlock",
                  attr = "bg",
                  alter = 3,
                  transparency = 0.4,
                  color = { from = "NormalNote", attr = "bg" },
                },
              },
            },
            {
              OrgContext = {
                bg = {
                  from = "NormalNote",
                  attr = "bg",
                  alter = 0.4,
                },
              },
            },

            {
              OrgContextBottom = {
                underline = true,
                reverse = false,
                sp = {
                  from = "OrgContext",
                  attr = "bg",
                  alter = 1,
                  transparency = 0,
                  color = { from = "OrgContext", attr = "bg" },
                },
              },
            },
          },
          ["*"] = {
            {
              OrgLink = {
                sp = {
                  from = "Directory",
                  attr = "fg",
                  transparency = 0.4,
                  color = { from = "NormalNote", attr = "bg" },
                },
                fg = { from = "Directory", attr = "fg" },
                underline = true,
              },
            },
            { OrgBold = { bg = "NONE" } },
            { OrgCheckbox = { bg = "NONE", reverse = false } },
            { OrgQuoteBlock = { inherit = "@markup.quote.markdown" } },

            { OrgStatistic = { fg = { from = "Error", attr = "fg" }, bg = "NONE" } },
            { OrgDone = { fg = { from = "Comment", attr = "fg" }, bg = "NONE" } },
            {
              OrgTodo = {
                fg = {
                  from = "Error",
                  attr = "fg",
                  transparency = 0.5,
                  color = { from = "NormalNote", attr = "bg" },
                },
                bold = true,
              },
            },

            { OrgTable = { bg = "NONE" } },

            {
              OrgBlockDelimiter = {
                fg = {
                  from = "CodeBlock",
                  attr = "bg",
                  alter = 3,
                  transparency = 0.6,
                  color = { from = "NormalNote", attr = "bg" },
                },
              },
            },

            {
              OrgContext = {
                bg = {
                  from = "NormalNote",
                  attr = "bg",
                  alter = 1,
                },
              },
            },

            {
              OrgContextBottom = {
                underline = true,
                reverse = false,
                sp = {
                  from = "OrgContext",
                  attr = "bg",
                  alter = 1,
                  transparency = 0.4,
                  color = { from = "OrgContext", attr = "bg" },
                },
              },
            },

            {
              OrgAgendaDate = {
                fg = { from = "Directory", attr = "fg" },
                bg = {
                  from = "Normal",
                  attr = "bg",
                  alter = 1,
                  combine = { from = "FloatTitle", attr = "bg" },
                  combine_mode = "screen",
                  combine_intensity = 0.1,
                },
              },
            },

            {
              OrgAgendaDateToday = {
                fg = { from = "Normal", attr = "bg" },
                bg = {
                  from = "FloatTitle",
                  attr = "bg",
                  -- alter = 0.2,
                  -- transparency = 0.08,
                  -- color = { from = "NormalNote", attr = "bg" },
                },
                underline = false,
                reverse = false,
                bold = true,
              },
            },

            {
              OrgAgendaDateWeekend = {
                fg = { from = "Error", attr = "fg", alter = 0.5 },
                bg = {
                  from = "Error",
                  attr = "fg",
                  alter = 0.2,
                  transparency = 0.1,
                  color = { from = "NormalNote", attr = "bg" },
                },
              },
            },

            {
              OrgAgendaClocking = {
                fg = { from = "Boolean", attr = "fg", alter = 0.5 },
                bg = {
                  from = "Boolean",
                  attr = "fg",
                  alter = 0.2,
                  transparency = 0.1,
                  color = { from = "NormalNote", attr = "bg" },
                },
              },
            },
          },
          ["vscode"] = {
            {
              OrgContext = {
                bg = {
                  from = "NormalNote",
                  attr = "bg",
                  alter = 0.4,
                },
              },
            },

            {
              OrgContextBottom = {
                underline = true,
                reverse = false,
                sp = {
                  from = "OrgContext",
                  attr = "bg",
                  alter = 1,
                  transparency = 0.4,
                  color = { from = "OrgContext", attr = "bg" },
                },
              },
            },
          },
          ["zenburn"] = {
            {
              OrgBlockDelimiter = {
                fg = {
                  from = "CodeBlock",
                  attr = "fg",
                  alter = 2,
                  transparency = 0.1,
                  color = { from = "NormalNote", attr = "bg" },
                },
              },
            },
          },
        },
      })

      local codeblock_bg = H.get("CodeBlock", "bg")
      local codeblocktext_bg = H.get("CodeBlockFiletypeText", "bg")
      local codeblockjson_bg = H.get("CodeBlockFiletypeJson", "bg")
      local codeblockDb_bg = H.get("CodeBlockFiletypeDb", "bg")

      local mappings = {
        { "<Localleader>af", group = "find" },
        { "<Localleader>as", group = "set:deadline/schedule/clock" },
        { "<Localleader>asc", group = "set:clock" },
        { "<Localleader>au", group = "toggle" },
      }

      local whichkey = lazy "which-key"
      whichkey.add(mappings)

      local wiki_path = ConfigPath.wiki_path
      local refile_file = string.format("%s/orgmode/gtd/refile.org", wiki_path)
      local inbox_file = string.format("%s/orgmode/gtd/inbox.org", wiki_path)

      return {
        picker = "fzf-lua",
        picker_opts = { winopts = {} },
        picker_keys = { split = "<C-s>", vsplit = "<C-v>", tab = "<C-t>", qflist = "<c-q>" },

        org_directory = wiki_path,
        agenda_files = { string.format("%s/orgmode/**/*.org", wiki_path) },
        default_notes_file = refile_file,

        complete_tags_always_offer_all_agenda_tags = true,

        extensions = {
          roam = { directory = ConfigPath.wiki_path },
          review = {},
          -- super_agenda = {
          --   groups = {
          --     { name = "Important", priority = "A" },
          --     { name = "Today", time_grid = true, date = "today" },
          --     { name = "Due soon", deadline = "future", order = 2 },
          --     { name = "Work", tag = { "work", "office" }, order = 1 },
          --     -- { discard = { tag = "someday" } },
          --     { auto_category = true, order = 9 },
          --   },
          -- },
        },

        capture = {
          templates = {
            t = {
              description = "Task",
              template = "* TODO %?\n SCHEDULED: %t",
              target = inbox_file,
              datetree = true,
            },
            l = {
              description = "link",
              template = "* TODO %?\n SCHEDULED: %t\n %a",
              target = inbox_file,
              datetree = true,
            },
            -- w = "Work", -- group label for keys starting with w
            -- wt = { description = "Work task", template = "* TODO %?", target = "~/org/work.org", headline = "Inbox" },
            -- j = { description = "Journal", template = "* %<%H:%M> %?", target = "~/org/journal.org", datetree = true },
          },
          window = "split",
        },

        -- NOTE: this is just a test of custom_commands in the agenda.
        agenda = {
          window = "split",
          custom_commands = {
            K = {
              description = "Agenda with no -workout",
              types = {
                { type = "agenda", span = "day", header = "Hari Ini" },
                { type = "todo", match = "-workout", header = "Semua Tugas Aktif" },
              },
            },
          },
        },
        links = {
          frame_setup = { file = "current-window" },
        },
        refile = {
          max_level = 2,
          include_current_file = true,
          use_outline_path = "file",
        },
        log_done = true,
        ui = {
          images = {
            actual_width = false,
            startup = false,
            max_width = "window",
            max_height = 30,
            backend = "snacks",
          },
          context = { enabled = true },
          hide_emphasis_markers = true,
          fontify_quote_and_verse_blocks = true,
          fontify_done_headline = true,
          fontify_todo_headline = true,
          src_block_faces = {
            python = { bg = codeblock_bg },
            bash = { bg = codeblock_bg },
            make = { bg = codeblock_bg },
            rust = { bg = codeblock_bg },
            ini = { bg = codeblock_bg },
            sql = { bg = codeblockDb_bg },
            java = { bg = codeblock_bg },
            text = { bg = codeblocktext_bg },
            vim = { bg = codeblocktext_bg },
            tmux = { bg = codeblockjson_bg },
            css = { bg = codeblock_bg },
            scss = { bg = codeblock_bg },
            cpp = { bg = codeblock_bg },
            html = { bg = codeblock_bg },
            json = { bg = codeblockjson_bg },
            yaml = { bg = codeblockjson_bg },
            conf = { bg = codeblock_bg },
            http = { bg = codeblock_bg },
            cfg = { bg = codeblock_bg },
            lua = { bg = codeblock_bg },
            php = { bg = codeblock_bg },
            go = { bg = codeblock_bg },
            c = { bg = codeblock_bg },
            ruby = { bg = codeblock_bg },
            jsx = { bg = codeblock_bg },
            typescript = { bg = codeblock_bg },
            javascript = { bg = codeblock_bg },
            tsx = { bg = codeblock_bg },
            toml = { bg = codeblock_bg },
          },
        },
        mappings = {
          disable_all = false,
          prefix = "<Localleader>a",
          global = {
            agenda = "<Localleader>aa",
            capture = "<Localleader>aC",
            store_link = "<Localleader>aL",
            goto_heading = false,
            clock_goto = false,
            clock_out = false,
            clock_cancel = false,
          },
          org = {
            help = "g?",
            -- visibility
            cycle = "<Tab>",
            global_cycle = "zr",
            -- context / links
            context_action = { "<C-x>ec", "<prefix><CR>" },
            open_at_point = { "<CR>", "<Leader>ld", "<Leader>lv" },
            open_at_mouse = "<MiddleMouse>",
            find_file_at_mouse = "<RightMouse>",
            -- structure
            meta_return = false,
            meta_shift_return = "<M-S-CR>",
            insert_heading = "<prefix>ihh",
            insert_todo_heading = "<prefix>ith",
            insert_subheading = "<prefix>ihs",
            insert_drawer = "<prefix>id",
            insert_structure_template = "<prefix>itb",
            insert_footnote = "<prefix>if",
            cite_insert = "<prefix>i@",
            promote_heading = "<<",
            demote_heading = ">>",
            promote_subtree = "<prefix>H",
            demote_subtree = "<prefix>L",
            meta_left = { "<M-Left>" },
            meta_right = { "<M-Right>" },
            meta_up = { "<M-Up>" },
            meta_down = { "<M-Down>" },
            shift_meta_left = "<C-x><C-c>H",
            shift_meta_right = "<C-x><C-c>L",
            shift_meta_up = "<C-x><C-c>K",
            shift_meta_down = "<C-x><C-c>J",
            move_subtree_up = "<prefix>K",
            move_subtree_down = "<prefix>J",
            copy_subtree = "<prefix>hy",
            cut_subtree = "<prefix>hx",
            paste_subtree = "<prefix>hp",
            yank = "<C-x><C-c>p", -- org-yank: folds / adjusts pasted subtrees
            yank_before = "<C-x><C-c>P",
            clone_subtree = "<prefix>hc",
            sort = { "<prefix>Fs", "<C-x>Fs" },
            narrow_subtree = { "<prefix>os", "<C-x>os" },
            toggle_comment = "<prefix>uc",
            toggle_archive_tag = "<prefix>sag",
            toggle_heading = "<prefix>*",
            toggle_item = "<prefix>-",
            emphasize = "<prefix>E",
            mark_element = "<prefix>sm",
            narrow_block = { "<prefix>ob", "<C-x>ob" },
            narrow_element = { "<prefix>oe", "<C-x>oe" },
            goto_parent = false,
            next_heading = "<C-n>",
            prev_heading = "<C-p>",
            next_sibling = "][",
            prev_sibling = "[]",
            buffer_goto = false,
            imenu = "gO", -- like gO in help and markdown buffers
            -- todo / priority / tags / properties
            todo_next = "cit",
            todo_prev = "ciT",
            shift_right = "<S-Right>",
            shift_left = "<S-Left>",
            todo_select = { "<prefix>st", "<C-x>st" },
            shift_up = "<S-Up>",
            shift_down = "<S-Down>",
            increment = "<prefix><C-a>",
            decrement = "<prefix><C-x>",
            priority = "<prefix>sp",
            set_tags = "<prefix>sg",
            set_property = "<prefix>sPp",
            delete_property = "<prefix>sPC",
            id_get_create = { "<prefix>si", "<C-x>si" },
            -- dates
            schedule = "<prefix>ss",
            deadline = "<prefix>sd",
            timestamp = "<prefix>itt",
            timestamp_inactive = "<prefix>itT",
            -- lists
            toggle_checkbox = "<C-C><C-c>",
            update_statistics = "<prefix>#",
            cycle_bullet = { "<prefix>ul", "<C-x>ul" },
            -- clock
            clock_in = "<prefix>sci",
            clock_out = "<prefix>sco",
            clock_cancel = "<prefix>scC",
            clock_goto = false,
            set_effort = "<prefix>see",
            inc_effort = "<prefix>sei",
            clock_modify_effort = "<prefix>scm",
            clock_resolve = "<prefix>scz",
            clock_report = "<prefix>scr",
            clock_display = { "<prefix>scd", "<C-x>scd" },
            link_preview = { "<prefix>uv", "<C-x>uv" },
            link_preview_refresh = { "<prefix>uV", "<C-x>uV" },
            latex_preview = "<prefix>el",
            dblock_update = "<prefix>eu",
            dblock_update_all = "<prefix>eU",
            column_view = "<prefix>vc",
            -- links
            insert_link = "<prefix>ill",
            store_link = false,
            toggle_link_display = "<prefix>ilt",
            next_link = false,
            prev_link = false,
            insert_last_stored_link = "<prefix>ilL",
            insert_all_links = "<prefix>ilA",
            id_goto = "<prefix>ilg",
            id_copy = "<prefix>ily",
            -- refile / archive / attach
            refile = "<prefix>rr",
            refile_copy = "<prefix>rc",
            archive_subtree = "<prefix>saa",
            attach = "<prefix>A",
            -- search / export
            sparse_tree = "<prefix>/",
            export = "<prefix>eE",
            -- tables
            table_create = "<prefix>Tc",
            table_insert_hline = "<prefix>T-",
            table_recalc = "<prefix>Tf",
            table_sort = "<prefix>Ts",
            table_insert_row = "<prefix>Tr",
            table_delete_row = "<prefix>TR",
            table_insert_column = "<prefix>Ti",
            table_delete_column = "<prefix>TI",
            table_copy_down = false,
            table_transpose = "<prefix>Tt",
            table_rotate_marks = "<prefix>T#",
            -- babel
            edit_special = "<prefix>ee",
            babel_execute = "<prefix>bee",
            babel_execute_buffer = "<prefix>beb",
            babel_execute_subtree = "<prefix>bes",
            babel_tangle = "<prefix>bt",
            babel_remove_result = "<prefix>bC",
            babel_next_block = { "<prefix>bn", "<C-Down>" },
            babel_prev_block = { "<prefix>bp", "<C-Up>" },
            babel_tangle_file = "<prefix>bf",
            babel_expand = "<prefix>bv",
            babel_view_info = "<prefix>bI",
            babel_check = "<prefix>bc",
            babel_insert_header_arg = "<prefix>bj",
            babel_goto_named = "<prefix>bg",
            babel_goto_named_result = "<prefix>br",
            babel_goto_head = "<prefix>bu",
            babel_open_result = "<prefix>bo",
            babel_demarcate = "<prefix>bd",
            babel_lob_ingest = "<prefix>bi",
            babel_load_in_session = "<prefix>bl",
            babel_switch_to_session = "<prefix>bz",
            babel_switch_to_session_with_code = "<prefix>bZ",
            babel_kill_session = "<prefix>bK",
            babel_cancel = "<prefix>bq",
            babel_sha1_hash = "<prefix>ba",
            babel_describe_bindings = "<prefix>bh",
            babel_mark_block = "<prefix>bm",
            babel_do_key_sequence = "<prefix>bx",
          },
          --- Insert-mode mappings inside org buffers.
          org_insert = {
            meta_return = false,
            --- table: next field; empty headline / item: cycle its level
            insert_tab = false,
            table_prev_field = false,
            table_next_row = "<CR>",
            table_copy_down = false,
          },
          --- Emacs Org keys (org-mode-map), on top of the Vim-style keys above.
          --- Set a section to `false` to disable it, or an entry to `false` to
          --- drop one key.
          emacs_global = {
            agenda = false,
            capture = "<C-x>C",
            store_link = "<C-x>L",
            clock_goto = "<C-x><C-g><C-c>",
          },
          emacs = {
            -- structure
            insert_heading = "<C-x>ihh",
            insert_todo_heading = "<C-x>ith",
            ctrl_c_ret = "<C-x><CR>",
            ctrl_c_star = "<C-c>*",
            table_recalc_buffer = false, -- also C-u C-u C-c * in a table
            ctrl_c_minus = "<C-c>-",
            ctrl_c_caret = "<C-c>^",
            toggle_comment = "<C-x>sC",
            insert_structure_template = "<C-x>itb",
            insert_drawer = "<C-x>id",
            insert_footnote = "<C-x>if",
            cite_insert = "<C-c><C-x>@",
            emphasize = "<C-c><C-x><C-f>",
            clone_subtree = "<C-c><C-x>c",
            copy_special = "<C-c><C-x><M-w>",
            cut_special = "<C-c><C-x><C-w>",
            paste_special = "<C-c><C-x><C-y>",
            mark_subtree = "<C-c>@",
            indirect_subtree = "<C-c><C-x>b",
            -- elements (M-h org-mark-element is taken by meta_left)
            forward_element = "<M-}>",
            backward_element = "<M-{>",
            up_element = "<C-c><C-^>",
            down_element = "<C-c><C-_>",
            transpose_element = "<C-M-t>",
            next_block = "<C-x><C-g><C-j>",
            previous_block = "<C-x><C-g><C-k>",
            toggle_fixed_width = "<C-c>:",
            list_make_subtree = "<C-c><C-*>",
            toggle_radio_button = "<C-c><C-x><C-r>",
            toggle_pretty_entities = "<C-c><C-x>\\",
            inlinetask_insert = "<C-c><C-x>t",
            -- visibility
            show_branches = "<C-c><C-k>",
            show_children = "<C-c><Tab>",
            reveal = "<C-x>eR",
            force_cycle_archived = "<C-c><C-Tab>",
            copy_visible = "<C-c><C-x>v",
            -- motion
            next_heading = false,
            prev_heading = false,
            next_sibling = false,
            prev_sibling = false,
            goto_parent = "<C-x><C-g><C-g>",
            buffer_goto = "<C-x><C-g><C-b>", -- navigate headings across buffers
            -- todo / priority / tags / properties
            todo = "<C-c><C-t>",
            todo_next_sequence = "<C-S-Right>",
            todo_prev_sequence = "<C-S-Left>",
            priority = "<C-x>sp",
            set_tags = "<C-x>sg",
            set_property = "<C-x>sPp",
            set_property_and_value = "<C-x>sPv",
            toggle_tags_groups = "<C-c><C-x>q",
            toggle_ordered = "<C-c><C-x>o",
            add_note = { "<C-x>sn", "<prefix>sn" },
            -- dates
            schedule = "<C-x>ss",
            deadline = "<C-x>sd",
            timestamp = "<C-x>itt",
            timestamp_inactive = "<C-x>itT",
            toggle_time_stamp_overlays = "<C-x>utt",
            date_today = "<C-c><",
            goto_calendar = "<C-x>oc",
            evaluate_time_range = "<C-c><C-y>",
            -- lists
            toggle_checkbox = "<C-c><C-x><C-b>",
            update_statistics = "<C-c>#",
            -- clock / effort / dynamic blocks
            clock_in = "<C-x>sci",
            clock_in_last = "<C-x>scl",
            clock_out = "<C-x>sco",
            clock_cancel = "<C-x>scC",
            clock_goto = false,
            -- no key in Emacs: C-c C-x C-r is org-toggle-radio-button (above);
            -- insert a clocktable with <C-c><C-x>x or <prefix>xr
            clock_report = false,
            clock_display = "<C-c><C-x><C-d>",
            link_preview = "<C-c><C-u><C-v>",
            link_preview_refresh = "<C-c><C-u><C-M-v>",
            latex_preview = "<C-x>el",
            set_effort = "<C-c><C-x>e",
            inc_effort = "<C-c><C-x>E",
            clock_modify_effort = "<C-c><C-x><C-e>",
            clock_resolve = "<C-c><C-x><C-z>",
            shift_control_up = "<C-S-Up>",
            shift_control_down = "<C-S-Down>",
            dblock_update = "<C-c><C-x><C-u>",
            column_view = "<C-c><C-x><C-c>",
            insert_columnview = "<C-c><C-x>i",
            insert_dblock = "<C-x>ib",
            -- timers
            timer_start = "<C-c><C-x>0",
            timer_stop = "<C-c><C-x>_",
            timer_pause = "<C-c><C-x>,",
            timer_insert = "<C-c><C-x>.",
            timer_item = "<C-c><C-x>-",
            timer_countdown = "<C-c><C-x>;",
            -- feeds
            feed_update_all = "<C-c><C-x>g",
            feed_goto_inbox = "<C-c><C-x>G",
            -- links
            insert_link = "<C-x>ill",
            open_link_or_entry = false,
            insert_last_stored_link = "<C-x>ilL",
            insert_all_links = "<C-x>ilA",
            mark_ring_goto = "<C-c>&",
            next_link = "<C-x><C-g><C-n>",
            prev_link = "<C-x><C-g><C-p>",
            -- refile / archive / attach / agenda files
            refile = "<C-x>rr",
            refile_copy = "<C-x>rc",
            refile_reverse = "<C-x>rR",
            archive_subtree = "<C-x>saa",
            archive_subtree_default = "<C-x>sad",
            toggle_archive_tag = "<C-x>sag",
            archive_to_sibling = "<C-x>sas",
            attach = "<C-x>A",
            agenda_file_to_front = "<C-c>[",
            agenda_file_remove = "<C-c>]",
            cycle_agenda_files = { "<C-'>", "<C-,>" },
            agenda_set_restriction_lock = { "<prefix>u<", "<C-x>u<" },
            agenda_remove_restriction_lock = { "<prefix>u>", "<C-x>u>" },
            -- search / export / special
            sparse_tree = "<C-c>/",
            tags_sparse_tree = "<C-c>\\",
            export = "<C-x>eE",
            edit_special = "<C-x>ee",
            -- tables
            table_create = "<C-c>|",
            table_formula = "<C-c>=",
            table_edit_field = "<C-c>`",
            table_sum = "<C-c>+",
            table_blank_field = "<C-c><Space>",
            table_coordinates = "<C-c>}",
            table_field_info = "<C-c>?",
            table_rotate_marks = "<C-#>",
            table_formula_debugger = "<C-c>{",
            table_ascii_plot = '<C-c>"a',
            table_plot = '<C-c>"g',
            table_el = "<C-c>~",
            -- babel
            babel_execute = "<C-x>bee",
            babel_execute_buffer = "<C-x>beb",
            babel_execute_subtree = "<C-x>bes",
            babel_tangle = "<C-x>bt",
            babel_remove_result = "<C-x>bC",
            babel_next_block = "<C-x>bn",
            babel_prev_block = "<C-x>bp",
            babel_tangle_file = "<C-x>bf",
            babel_expand = "<C-x>bv",
            babel_view_info = "<C-x>bI",
            babel_check = "<C-x>bc",
            babel_insert_header_arg = { "<C-c><C-v>j", "<C-c><C-v><C-j>" },
            babel_goto_named = "<C-c><C-v>g",
            babel_goto_named_result = { "<C-c><C-v>r", "<C-c><C-v><C-r>" },
            babel_goto_head = { "<C-c><C-v>u", "<C-c><C-v><C-u>" },
            babel_open_result = { "<C-c><C-v>o", "<C-c><C-v><C-o>" },
            babel_demarcate = { "<C-c><C-v>d", "<C-c><C-v><C-d>" },
            babel_lob_ingest = { "<C-c><C-v>i", "<C-c><C-v><Tab>" },
            babel_load_in_session = { "<C-c><C-v>l", "<C-c><C-v><C-l>" },
            babel_switch_to_session = "<C-c><C-v><C-z>",
            babel_switch_to_session_with_code = "<C-c><C-v>z",
            babel_sha1_hash = { "<C-c><C-v>a", "<C-c><C-v><C-a>" },
            babel_describe_bindings = "<C-c><C-v>h",
            babel_mark_block = "<C-x>bm",
            babel_do_key_sequence = { "<C-c><C-v>x", "<C-c><C-v><C-x>" },
          },
          --- Insert-mode Emacs keys.
          emacs_insert = {
            insert_heading = "<C-x>ihh",
            insert_todo_heading = "<C-x>ith",
          },
          text_objects = {
            inner_heading = "ih",
            around_heading = "ah",
            inner_subtree = "ir",
            around_subtree = "ar",
            inner_element = "ie",
            around_element = "ae",
            inner_item = "i-",
            around_item = "a-",
            inner_cell = "ic",
            around_cell = "ac",
            inner_row = "iR",
            around_row = "aR",
            inner_column = "iC",
            around_column = "aC",
            inner_link = "iL",
            around_link = "aL",
            inner_timestamp = "id",
            around_timestamp = "ad",
          },
          agenda = {
            quit = "q",
            quit_kill = "Q",
            exit = "x",
            redo = "R",
            redo_all = "<C-x><C-z>", -- Emacs: g (a Vim prefix key)
            later = "f",
            earlier = "b",
            today = "~",
            goto_date = { "<prefix>od", "<C-x>od" },
            day_view = { "<prefix>vd", "<C-x>vd" },
            week_view = { "<prefix>vw", "<C-x>vw" },
            fortnight_view = { "<prefix>vt", "<C-x>vt" },
            month_view = { "<prefix>vm", "<C-x>vm" },
            year_view = { "<prefix>vy", "<C-x>vy" },
            reset_view = { "<prefix>vC", "<C-x>vC" },
            ["goto"] = "o",
            switch_to = "<CR>",
            show = "<Tab>",
            show_scroll_down = "<BS>",
            show_1 = false, -- Emacs: unbound
            cycle_show = false, -- Emacs: unbound
            goto_mouse = "<MiddleMouse>", -- Emacs: mouse-2
            show_mouse = "<RightMouse>", -- Emacs: mouse-3
            recenter = false,
            delete_other_windows = "<Leader>bK",
            follow_mode = { "<prefix>uf", "<C-x>uf" },
            tree_to_indirect_buffer = "<C-x>eb",
            todo = { "<prefix>st", "<C-x>st" },
            todo_yesterday = false, -- Emacs: unbound
            todo_next = "<C-S-Right>",
            todo_prev = "<C-S-Left>",
            priority = { "<prefix>sp", "<C-x>sp" },
            priority_up = "<S-Up>",
            priority_down = "<S-Down>",
            set_tags = { "<prefix>sg", "<C-x>sg" },
            show_tags = { "<prefix>ug", "<C-x>ug" },
            set_property = "<prefix>spa",
            schedule = { "<prefix>ss", "<C-x>ss" },
            deadline = { "<prefix>sd", "<C-x>sd" },
            date_later = { "<S-Right>", "<C-x><Right>" },
            date_earlier = { "<S-Left>", "<C-x><Left>" },
            -- Emacs: unbound (C-u / C-u C-u <S-Right>, here counts 4 / 16)
            date_later_hours = false,
            date_earlier_hours = false,
            date_later_minutes = false,
            date_earlier_minutes = false,
            date_prompt = false,
            clock_in = { "<prefix>sci", "<C-x>sci" },
            clock_out = { "<prefix>sco", "<C-x>sco" },
            clock_cancel = { "<prefix>scC", "<C-x>scC" },
            clock_goto = false,
            attach = "<C-x>A",
            set_effort = { "<prefix>see", "<C-x>se" },
            timer = "<prefix>smm",
            timer_stop = "<prefix>smC",
            restriction_lock = "<C-c><C-x><",
            remove_restriction_lock = "<C-c><C-x>>",
            refile = { "<prefix>rr", "<C-x>rr" },
            archive = { "<prefix>saa", "<C-x>saa" },
            archive_default = { "<prefix>sad", "<C-x>sad" },
            archive_default_confirm = { "<prefix>saD", "<C-x>saD" },
            archive_sibling = "<C-x>sas",
            toggle_archive_tag = { "<prefix>sag", "<C-x>sag" },
            kill = "<C-x>ex",
            open_link = "<C-x>oo",
            add_note = { "<prefix>sn", "<C-x>sn" },
            log_mode = "<prefix>ul",
            log_all_mode = "<prefix>uL",
            clockcheck_mode = "<prefix>scm",
            clockreport_mode = "<prefix>scr",
            entry_text_mode = "<prefix>ut",
            archives_mode = "va",
            archives_files_mode = "vA",
            inactive_mode = "v[",
            time_grid = "vG", -- Emacs: G (kept free for motion)
            toggle_deadlines = { "!", "v!" },
            toggle_diary = "D",
            diary_entry = "i", -- org-agenda-diary-entry (also in Visual mode)
            toggle_habits_display = "vh", -- Emacs: K (capture here)
            toggle_habits = false, -- Emacs: unbound
            dim_blocked = "#",
            filter = { "<prefix>Ff", "<C-x>Ff" },
            filter_tag = { "<prefix>Fg", "<C-x>Fg" },
            filter_category = { "<prefix>Fc", "<C-x>Fc" },
            filter_regexp = { "<prefix>Fr", "<C-x>Fr" },
            filter_effort = { "<prefix>Fe", "<C-x>Fe" },
            filter_top_headline = { "<prefix>Ft", "<C-x>Ft" },
            filter_remove = { "<prefix>FC", "<C-x>FC" },
            limit = { "<prefix>Fl", "<C-x>Fl" },
            query_add = "[",
            query_subtract = "]",
            query_add_re = "{",
            query_subtract_re = "}",
            mark = "m",
            unmark = "u",
            unmark_all = "U",
            toggle_mark = "<M-m>",
            mark_all = "*",
            toggle_mark_all = "<M-*>",
            mark_regexp = "%",
            bulk_action = "B",
            next_item = "n",
            prev_item = "p",
            next_date_line = "<C-n>",
            prev_date_line = "<C-p>",
            forward_block = "<C-Down>",
            backward_block = "<C-Up>",
            drag_line_forward = "<M-Down>",
            drag_line_backward = "<M-Up>",
            append = "A",
            columns = { "<prefix>vc", "<C-x>vc" },
            calendar = { "<prefix>oc", "<C-x>oc" },
            convert_date = "gC", -- Emacs: C (the clock report here)
            phases_of_moon = "M",
            sunrise_sunset = "S",
            holidays = "H",
            save_all = { "<C-x><C-x>", "<C-x>es" },
            undo = { "<C-_>", "<C-/>", "<C-x>u" }, -- org-agenda-undo (Emacs undo keys)
            capture = false,
            export = { "<prefix>eE", "<C-x>eE" },
            help = "g?",
            show_flagging_note = "?",
            mobile_pull = "<C-x>eP",
            mobile_push = "<C-x>ep",
          },
          capture = {
            finalize = { "<C-x><C-x>", "<prefix>w", "<C-o>" },
            kill = { "<C-x><C-k>", "<prefix>k", "<Leader>bk" },
            refile = { "<prefix>rr", "<C-x>rr" },
          },
          edit_src = {
            save_exit = { "<C-x><C-x>", "<prefix>w" },
            abort = { "<C-x><C-k>", "<prefix>k", "<Leader>bk" },
            -- the block has a :session: send the buffer (Visual: the lines) to it
            -- (org-src-associate-babel-session)
            send_to_session = { "<C-x>Ss" },
          },
          --- Keys of the Beamer mode (org-beamer-mode-map), only while it is on.
          beamer = {
            beamer_select_environment = "<C-x><C-b>",
          },
        },
      }
    end,
  },
})
