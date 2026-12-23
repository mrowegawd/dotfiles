local add = require("vim-pack").add

local lazy = require("utils.plugin").require_lazy
local UtilKey = lazy "utils.map"
local UtilPopup = lazy "utils.popup"

add {
  {
    src = "CoreyKaylor/diffbandit.nvim",
    lazy = true,
    opts = function()
      local H = require "utils.highlights"
      H.plugin("DiffBanditHiCol", {
        theme = {
          ["*"] = {
            -- { DiffBanditAdd = { inherit = "diffAdded", fg = "NONE" } },
            -- { DiffBanditSignAdd = { inherit = "DiffBanditAdd" } },
            -- { DiffBanditConnectorAdd = { inherit = "DiffBanditAdd" } },
            --
            -- { DiffBanditSignChange = { inherit = "diffChanged", fg = "NONE" } },
            -- { DiffBanditChangeLeft = { inherit = "DiffBanditSignChange" } },
            -- { DiffBanditChangeRight = { inherit = "DiffBanditSignChange" } },
            -- { DiffBanditConnectorChange = { inherit = "DiffBanditSignChange" } },
            -- { DiffBanditLineNumberRightChange = { inherit = "DiffBanditSignChange" } },
            -- { DiffBanditLineNumberLeftChange = { inherit = "DiffBanditSignChange" } },
            --
            --
            -- { DiffBanditChangeEmphasis = { inherit = "DiffText" } },

            -- { DiffBanditSplit = { fg = { from = "WinSepearator", attr = "fg" } } },
            -- { DiffBanditHiddenSplit = { inherit = "WinSepearator" } },

            { DiffBanditSplit = { fg = { from = "WinSeparator", attr = "fg" } } },
            { DiffBanditHiddenSplit = { fg = { from = "DiffBanditSplit", attr = "fg" } } },
            --
            -- { DiffBanditDelete = { inherit = "diffRemoved" } },
            -- { DiffBanditConnectorDelete = { inherit = "diffRemoved" } },
          },
        },
      })
      return {
        navigation = {
          -- Hunk jumps in the diff view and from the commit panel. They step from
          -- the cursor once it has moved off the last hunk jumped to.
          hunk_keys = {
            next = "<C-n>",
            prev = "<C-p>",
          },
          document_keys = {
            top = "[d",
            bottom = "]d",
          },
          snap_key = "]s",
          close_key = "<Leader>bk",
          -- help_key = "g?",
          -- Open the file in a new tab: from the diff at the cursor line, from the
          -- commit panel at the active hunk. A review opens the working-tree file.
          open_file_key = { "<Leader>oe", "<Leader>ov" },
          -- open_file_cmd = "tabedit",
          -- prompt_message = "Reached final change in this diff. Open next file with changes?",
          -- on_request_next_file = nil,
        },
        git = {
          file_keys = {
            next = "gn",
            prev = "gp",
          },
          log_keys = {
            next = "<a-n>", -- older (down the log)
            prev = "<a-p>", -- newer (up the log)
            toggle_dock = "q",
            focus_dock = "L",
          },
          log = {
            follow = false,
            keys = {
              toggle_details = "K",
              refresh = "<C-x>R",
              focus_diff = "<Tab>",
              focus_panel = "<a-e>",
            },
          },
          panel = {
            keys = {
              toggle_stage = "<Leader>gs",
              focus_diff = "<CR>",
              focus_panel = "<a-e>",
              focus_commit = "cc",
              file_actions = "a",
              toggle_amend = "<Space>",
              toggle_view = "<S-Tab>",
              toggle_dir = { "<Tab>", "za" },
              refresh = "<C-x>R",
              toggle_panel = "<a-e>",
              close = "<Leader>bk",
              -- Scroll the previewed diff half a page without leaving the panel
              -- (a count scrolls that many half pages). The scroll lock moves the
              -- other pane.
              scroll_diff_down = "J",
              scroll_diff_up = "K",
            },
          },
        },
        folder = {
          keys = {
            open = "<CR>",
            alternate_open = "o",
            toggle_expand = "<TAB>",
            alternate_toggle_expand = "za",
            expand_all = "zR",
            collapse_all = "zM",
            next_diff = "<C-n>",
            prev_diff = "<C-p",
            refresh = "<C-x>R",
            filter = "<C-x>F",
            -- close = { "q", "<Leader>bk" },
            close = "<Leader>bk",
          },
        },
        actions = {
          keys = {
            toggle_stage = "<Leader>gs",
            apply_left = ">>",
            apply_right = "<<",
            undo = "<Leader>gr",
          },
        },
        merge = {
          keys = {
            next_conflict = "<C-x><C-n>",
            prev_conflict = "<C-x><C-p>",
            accept_local = "<C-x>c1",
            accept_remote = "<C-x>c3",
            accept_both = "<C-x>c2",
            apply_non_conflicting = "gA",
            focus_panel = "<Leader>op",
            snap = "]s",
            toggle_panel = "<Leader>oo",
            toggle_local = "gzh",
            toggle_remote = "gzl",
            show_all = "gza",
            -- close = { "q", "<Leader>bk" },
            close = "<Leader>bk",
          },
        },
      }
    end,
  },
}

local load_diffbandit = function()
  lazy("vim-pack").load_now "diffbandit.nvim"
end

local jc = {}

UtilKey.nnoremap("<Leader>gdB", function()
  load_diffbandit()
  local cmds = table.concat(jc, " ")
  vim.cmd("DiffBanditBuffers " .. cmds)
  UtilPopup.close()
  jc = {}
end, { desc = "Git: compare buffers [diffbandit]" })

UtilKey.nnoremap("<Leader>gdb", function()
  load_diffbandit()

  local buf = vim.api.nvim_get_current_buf()
  UtilPopup.open("float", { "current " .. buf })
  jc[#jc + 1] = buf
end, { desc = "Git: asdf [diffbandit]" })

UtilKey.nnoremap("<Leader>gdl", function()
  load_diffbandit()
  vim.cmd "DiffBandit log"
end, { desc = "Git: open log [diffbandit]" })

UtilKey.nnoremap("<Leader>gdd", function()
  load_diffbandit()
  vim.cmd "DiffBandit menu"
end, { desc = "Git: menu [diffbandit]" })

UtilKey.nnoremap("<Leader>gdo", function()
  load_diffbandit()
  vim.cmd "DiffBandit git"
end, { desc = "Git: open git [diffbandit]" })
