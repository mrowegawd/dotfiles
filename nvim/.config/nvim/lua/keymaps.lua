local lazy = require("utils.plugin").require_lazy

local UtilKey = lazy "utils.map"
local Log = lazy "utils.log"
local IconMisc = lazy("icons").misc

local silent = { silent = true }
local nosilent = { silent = false }

local mc_ns = vim.api.nvim_create_namespace "nvim.multicursor"

-- Disable default native multicursor mappings
-- vim.keymap.set({ "n" }, "<C-l>", "<Nop>")
-- vim.keymap.set({ "n", "i", "x" }, "<C-LeftMouse>", "<Nop>")
-- vim.keymap.set({ "n", "i", "x" }, "<C-l>", "<Nop>")

-- Disable default native scroll window
-- vim.keymap.set({ "n", "i", "x" }, "<S-CR>", "<Nop>")
-- vim.keymap.set({ "n", "x" }, "K", "<Nop>")

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                 Edit/Insert                                 ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

-- Install: paste into your init.lua,
-- or save as ~/.config/nvim/plugin/multicursor-next.lua (sourced automatically).
--
-- KEYS (defaults)
--   Normal  s    Ctrl+D on a word: place a cursor at the start of the word under the
--                cursor and jump to its next whole-word match. Press again to add more.
--   Visual  s    Ctrl+D on a selection: add a cursor for the selection and select the
--                next match of the exact selected text. Press again to add more.
--   Visual  S    Ctrl+Shift+L: a cursor on every match of the selected text.
--
--   Normal  q=n  Skip a match.
--
-- With the default keys this REPLACES built-ins. Pick other keys below if
-- you use those.
--
-- Matching is exact: case-sensitive (ignores 'ignorecase'), literal (no regex), and
-- selections spanning several lines work.

local keys = {
  next_word = "s", -- normal mode: add cursor, go to next match of word
  next_selection = "s", -- visual mode: add cursor, go to next match of selection
  all_selection = "S", -- visual mode: cursor on every match of selection
}

-- if vim.fn.has "nvim-0.13" == 0 then
--   return
-- end

-- Move the primary cursor onto an extra cursor's position, removing that extra cursor
local function take_primary(lnum, col)
  vim.api.nvim_win_set_cursor(0, { lnum, col })
  for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, mc_ns, { lnum - 1, col }, { lnum - 1, col }, {})) do
    vim.api.nvim_buf_del_extmark(0, mc_ns, m[1])
  end
end

-- Normal s: add a cursor at the current word, jump to its next whole-word match.
vim.keymap.set("n", keys.next_word, function()
  local word = vim.fn.expand "<cword>"
  if word == "" then
    return
  end

  local pos = vim.fn.searchpos([[\<]], "bcn", vim.fn.line ".")
  if pos[1] == 0 or pos[2] == 0 then
    return
  end

  vim.bo.follow = false -- off during the jump, so only the primary moves
  vim.api.nvim_buf_set_extmark(0, mc_ns, pos[1] - 1, pos[2] - 1, {})

  -- like `*`, but exact case regardless of 'ignorecase'
  vim.fn.setreg("/", [[\V\C\<]] .. vim.fn.escape(word, [[\]]) .. [[\>]])
  vim.v.searchforward = 1
  vim.cmd "normal! n"

  -- wrapped around onto an existing cursor: the primary takes its place
  local r, c = unpack(vim.api.nvim_win_get_cursor(0))
  take_primary(r, c)

  vim.bo.follow = true
end, { desc = "Multicursor: add cursor and go to next match" })

-- Set the search pattern to the exact selected text. Returns selection start, end, pattern.
local function select_pattern()
  local s, e = vim.fn.getpos "v", vim.fn.getpos "."
  if s[2] > e[2] or (s[2] == e[2] and s[3] > e[3]) then
    s, e = e, s
  end
  local text = vim.fn.getregion(s, e, { type = vim.fn.mode() })
  local escaped = vim.tbl_map(function(l)
    return vim.fn.escape(l, [[\]])
  end, text)
  vim.fn.setreg("/", [[\V\C]] .. table.concat(escaped, [[\n]]))
  vim.bo.follow = false
  return s, e, vim.fn.getreg "/"
end

-- add a cursor for the selection and select the next match.
-- Cursors are placed with the native `zq` operator (not the extmark API), because only
-- `zq` gives each cursor its own selection. Placing cursors through the API can't do that
-- yet (neovim/neovim#42258).
vim.keymap.set("x", keys.next_selection, function()
  local s, e, pat = select_pattern()
  vim.api.nvim_win_set_cursor(0, { e[2], e[3] - 1 })
  local m = vim.fn.searchpos(pat, "W")
  if m[1] == 0 then -- no further match: keep the selection as it was
    vim.cmd "normal! \27gv"
    vim.bo.follow = true
    return
  end
  local me = vim.fn.searchpos(pat, "cenW")
  -- run zq over the range from the first selection to the end of the new match
  vim.cmd "normal! \27"
  vim.api.nvim_buf_set_mark(0, "<", s[2], s[3] - 1, {})
  vim.api.nvim_buf_set_mark(0, ">", me[1], me[2] - 1, {})
  vim.cmd "normal! gvzqgn"
  take_primary(m[1], m[2] - 1)
  vim.cmd "normal! gn\27" -- the primary's own `gv` area is the new match
  vim.bo.follow = true
  -- Sent as if typed, so it repeats at every cursor and each one reselects its match.
  vim.api.nvim_feedkeys("gv", "n", false)
end, { desc = "Multicursor: add cursor and go to next match of selection" })

-- a cursor on every match of the selection.
vim.keymap.set("x", keys.all_selection, function()
  local s = select_pattern()
  vim.cmd "normal! \27"
  local view = vim.fn.winsaveview()
  vim.cmd "normal! ggVGzqgn"
  vim.fn.winrestview(view)
  take_primary(s[2], s[3] - 1)
  vim.cmd "normal! gn\27" -- the primary's own `gv` area is its match
  vim.bo.follow = true
  vim.api.nvim_feedkeys("gv", "n", false) -- as if typed: selects the match at every cursor
end, { desc = "Multicursor: add cursor at every match of selection" })

UtilKey.inoremap("<C-a>", "<C-O>^", silent)
UtilKey.inoremap("<C-e>", "<C-O>$", silent)

UtilKey.inoremap("<C-l>", "<Right>", silent)
UtilKey.inoremap("<C-h>", "<Left>", silent)
UtilKey.inoremap("<C-j>", "<Down>", silent)
UtilKey.inoremap("<C-k>", "<Up>", silent)
UtilKey.inoremap("<C-b>", "<Esc>bi", silent)
UtilKey.inoremap("<C-f>", "<Esc>ea", silent)

UtilKey.vnoremap("<S-Down>", ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv", silent)
UtilKey.vnoremap("<S-Up>", ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv", silent)

--stylua: ignore
UtilKey.inoremap("hh", function() vim.schedule(function() vim.cmd "nohlsearch" UtilKey.actions.snippet_stop() UtilKey.feedkey "<Esc>" end) end, silent)
--stylua: ignore
UtilKey.snoremap("hh", function() vim.schedule(function() vim.cmd "nohlsearch" UtilKey.actions.snippet_stop() UtilKey.feedkey "<Esc>" end) end, silent)

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                    FOLD                                     ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

--stylua: ignore
UtilKey.nnoremap("zr", function() lazy "utils.fold".cycle_fold_level() end, { desc = "Fold: cycle level (state-aware)" })
--stylua: ignore
UtilKey.nnoremap("zf", function() lazy "utils.fold".focus_current() end, { desc = "Fold: focus current (respect cycle level)" })
--stylua: ignore
UtilKey.nnoremap("zM", function() lazy "utils.fold".close_all() end, { desc = "Fold: close all (level tersimpan)" })
--stylua: ignore
UtilKey.nnoremap("zR", function() lazy "utils.fold".open_all() end, { desc = "Fold: open all (state dipertahankan)" })
--stylua: ignore
UtilKey.nnoremap("zx", function() lazy "utils.fold".restore_level() end, { desc = "Fold: restore level sebelum zRUtils.fold" })

-- This works on ghostty+tmux but failed on kitty+tmux,
UtilKey.nnoremap("<Tab>", "za", { desc = "Fold: toggle fold" })

-- Restore the default `<C-i>` (alternate `<Tab>`) behavior because it was
-- previously used as a fold mapping.
UtilKey.nnoremap("<C-i>", "<C-i>", {})

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                              WINDOW <leader>w                               ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

local UtilWindow = lazy "utils.window"

--stylua: ignore
UtilKey.nnoremap("<Leader>wv", function() UtilWindow.arange_wins "vsplit"() end, { desc = "Window: vsplit" })

--stylua: ignore
UtilKey.nnoremap("<Leader>ws", function() UtilWindow.arange_wins "split"() end, { desc = "Window: split" })
--stylua: ignore
UtilKey.nnoremap("<C-w>s", function() UtilWindow.arange_wins "split"() end, { desc = "Window: split" })
--stylua: ignore
UtilKey.nnoremap("<C-w>j", function() UtilWindow.arange_wins "split"() end, { desc = "Window: split (alternative)" })
--stylua: ignore
UtilKey.nnoremap("<C-w>v", function() UtilWindow.arange_wins "vsplit"() end, { desc = "Window: vsplit (alternative)" })
--stylua: ignore
UtilKey.nnoremap("<C-w>l", function() UtilWindow.arange_wins "vsplit"() end, { desc = "Window: vsplit (alternative)" })
--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>ll", function() UtilWindow.switch_focus_targeted_window() end, { desc = "Window: switch focus" })

--stylua: ignore
UtilKey.nnoremap("<C-w>L", function() if vim.w.is_overlook_popup then UtilWindow.arange_wins "vsplit"() end UtilKey.feedkey "<C-w>L" end, { desc = "Window: vsplit (alternative)" })
--stylua: ignore
UtilKey.nnoremap("<C-w>t", function() UtilWindow.arange_wins "tabe"() end, { desc = "Window: move new tab", silent = true })

--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>wJ", function() UtilWindow.arange_wins "J"() end, { desc = "Window: move ↓" })
--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>wK", function() UtilWindow.arange_wins "K"() end, { desc = "Window: move ↑" })
--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>wH", function() UtilWindow.arange_wins "H"() end, { desc = "Window: move ←" })
--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>wL", function() UtilWindow.arange_wins "H"() end, { desc = "Window: move →" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                   TAB t..                                   ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

UtilKey.nnoremap("tn", function()
  if vim.bo.buftype == "nofile" then
    vim.cmd "tabnew"
    return
  end
  if vim.bo.filetype == "neo-tree" then
    vim.cmd "wincmd p"
  end
  vim.cmd "$tabedit %"
end, { desc = "Tab: new tab", silent = true })

UtilKey.nnoremap("tc", "<CMD>tabclose<CR>", { desc = "Tab: close" })
UtilKey.nnoremap("tH", "<CMD>tabfirst<CR>", { desc = "Tab: first" })
UtilKey.nnoremap("tL", "<CMD>tablast<CR>", { desc = "Tab: last" })
UtilKey.nnoremap("tl", "<CMD>tabnext<CR>", { desc = "Tab: next" })
UtilKey.nnoremap("th", "<CMD>tabprevious<CR>", { desc = "Tab: prev" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                              BUFFER <leader>b                               ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

UtilKey.nnoremap("<Leader>bl", "<C-^>", { desc = "Buffer: last buf (alternate)", silent = true })
UtilKey.nnoremap("<Leader>E", "<CMD>wincmd =<CR>", { desc = "Buffer: equalize window size", silent = true })

--stylua: ignore
UtilKey.nnoremap("<Leader>bK", function() UtilWindow._only() Log.info(IconMisc.checklist .. " Purge buffers") end, { desc = "Buffer: kill/purge other buffers" })
--stylua: ignore
UtilKey.nnoremap("<Leader>bk", function () UtilWindow.magic_quit() end, { desc = "Buffer: magic exit" })
--stylua: ignore
UtilKey.nnoremap("<Leader>bN", vim.cmd.E, { desc = "Buffer: open new buffer empty" })
--stylua: ignore
UtilKey.noremap({ "n", "t", "x" }, "<a-x>", function() local buf = vim.api.nvim_get_current_buf() lazy("bufdelete").bufdelete(buf, true) end, { desc = "Buffer: close", silent = true })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                               HELP <leader>h                                ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

--stylua: ignore
UtilKey.nnoremap("<Leader>hR", function() vim.cmd [[wall!]] vim.cmd [[restart]] end, { desc = "Help: restart nvim" }) --stylua: ignore
--stylua: ignore
UtilKey.nnoremap("<Leader>hb", lazy("utils.map").show_help_buf_keymap, { desc = "Help: show keymaps buffer", silent = true })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                              SEARCH <leader>s                               ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

local replace_keymap = lazy("utils.map").search_replace_keymap
--stylua: ignore
UtilKey.nnoremap("<Leader>xR", replace_keymap, { desc = "Exec: replace string under cursor" })
--stylua: ignore
UtilKey.xnoremap("<Leader>xR", function() replace_keymap(false, true) end, { desc = "Exec: replace visual selection", })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                               OPEN <leader>o                                ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>ob", function() lazy("utils.cmd").open_with "browser" end, { desc = "Open: lookup in browser" })
--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>oB", function() lazy("utils.cmd").open_with "mpv or svix" end, { desc = "Open: open-with" })
--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>oe", function() lazy("utils.cmd").open_with "go to file" end, { desc = "Open: under cursor" })
--stylua: ignore
UtilKey.noremap({ "n", "x" }, "<Leader>ov", function() lazy("utils.cmd").open_with("go to file", "vsplit") end, { desc = "Open: under cursor vsplit" })

--stylua: ignore
UtilKey.nnoremap("<Leader>oR", function() lazy("utils.cmd").browse_this_error(true) end, { desc = "Open: lookup error online" })
--stylua: ignore
UtilKey.xnoremap("<Leader>oR", function() lazy("utils.cmd").browse_this_error(true) end, { desc = "Open: lookup error online (visual)" })

UtilKey.nnoremap("<Leader>oU", function()
  if not package.loaded["undotree"] then
    vim.cmd "packadd nvim.undotree "
  end
  -- lazy("utils.layout").toggle_sidebar("nvim-undotree", function()
  lazy("undotree").open()
  -- end, true)
end, { desc = "Open: undotree" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                              TOGGLE <leader>u                               ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

UtilKey.nnoremap("<Leader>ul", lazy("utils.layout").disable, { desc = "Toggle: disable/enable layout" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                  TERMINAL                                   ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

--stylua: ignore
UtilKey.tnoremap("<esc><esc>", "<C-\\><C-n>", { desc = "Terminal: normal mode" })
--stylua: ignore
UtilKey.nnoremap("<C-a-l>", "<CMD>tabnext<CR>", { desc = "Tab: next (mod)", silent = true })
--stylua: ignore
UtilKey.nnoremap("<C-a-h>", "<CMD>tabprevious<CR>", { desc = "Tab: prev (mod)", silent = true })
--stylua: ignore
UtilKey.tnoremap("<C-a-l>", function() UtilKey.feedkey("<C-\\><C-n><C-a-l>") end, { desc = "Terminal: next tab" })
--stylua: ignore
UtilKey.tnoremap("<C-a-h>", function() UtilKey.feedkey("<C-\\><C-n><C-a-h>") end, { desc = "Terminal: prev tab" })

-- stylua: ignore
UtilKey.tnoremap("<C-x><C-h>", function() UtilKey.feedkey("<C-\\><C-n><C-w>h") end, { desc = "Terminal: move left" })
-- stylua: ignore
UtilKey.tnoremap("<C-x><C-j>", function() UtilKey.feedkey("<C-\\><C-n><C-w>j") end, { desc = "Terminal: move down" })
-- stylua: ignore
UtilKey.tnoremap("<C-x><C-k>", function() UtilKey.feedkey("<C-\\><C-n><C-w>k") end, { desc = "Terminal: move up" })
-- stylua: ignore
UtilKey.tnoremap("<C-x><C-l>", function() UtilKey.feedkey("<C-\\><C-n><C-w>l") end, { desc = "Terminal: move right" })

-- ════════════════════════════════ TOGGLE TERM ═════════════════════════════

local function get_term()
  return lazy "utils.terminal"
end

-- stylua: ignore
UtilKey.noremap({ "n", "x", "t" }, "<a-f>", function() get_term().toggle_term() end, { desc = "Terminal: toggle [ergoterm]" })

-- ══════════════════════════════════ TAB TERM ══════════════════════════════════
-- stylua: ignore
UtilKey.noremap({ "n", "x", "t" }, "<a-N>", function() get_term().tab_term() end, { desc = "Terminal: tab [ergoterm]" })
-- stylua: ignore
UtilKey.noremap({ "n", "x", "t" }, "<C-Space>l", function() get_term().open_right() end, { desc = "Terminal: right [ergoterm]" })
-- stylua: ignore
UtilKey.noremap({ "n", "x", "t" }, "<C-Space>j", function() get_term().open_below() end, { desc = "Terminal: below [ergoterm]" })

---- ═════════════════════════════════ FLOAT TERM ═════════════════════════════════
-- stylua: ignore
UtilKey.noremap({ "n", "x", "t" }, "<a-T>", function() get_term().open_float() end, { desc = "Terminal: float [ergoterm]" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                 COMMANDLINE                                 ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

UtilKey.cnoremap("hh", "<Esc>", { desc = "Commandline: exit" })
UtilKey.cnoremap("<C-a>", "<Home>", { desc = "Commandline: start" })
UtilKey.cnoremap("<C-e>", "<End>", { desc = "Commandline: end" })
UtilKey.cnoremap("<C-h>", "<Left>", { desc = "Commandline: left" })
UtilKey.cnoremap("<C-l>", "<Right>", { desc = "Commandline: right" })
UtilKey.cnoremap("<C-b>", "<S-Left>", { desc = "Commandline: back word" })
-- UtilKey.cnoremap("<C-f>", "<S-Right>", { desc = "Commandline: forward word" })

UtilKey.cabbrev("BD", "bd!")
UtilKey.cabbrev("Bd", "bd!")
UtilKey.cabbrev("Bd", "bd!")
UtilKey.cabbrev("Q!!", "q!")
UtilKey.cabbrev("Q!", "q!")
UtilKey.cabbrev("Q", "q")
UtilKey.cabbrev("Qal", "qal!")
UtilKey.cabbrev("Ql", "qal!")
UtilKey.cabbrev("Qla", "qal!")
UtilKey.cabbrev("W!", "update!")
UtilKey.cabbrev("W", "update!")
UtilKey.cabbrev("W;", "update!")
UtilKey.cabbrev("WQ", "up")
UtilKey.cabbrev("Wq", "wq")
UtilKey.cabbrev("bD", "bd!")
UtilKey.cabbrev("bd", "bd!")
UtilKey.cabbrev("q!!", "q!")
UtilKey.cabbrev("ql", "q!")
UtilKey.cabbrev("qla", "qal!")
UtilKey.cabbrev("w;", "update!")

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                   SCROLL                                    ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

--stylua: ignore
UtilKey.nnoremap("<c-n>", function() UtilKey.magic_jump() end, { desc = "Scroll: magic jump" })
--stylua: ignore
UtilKey.nnoremap("<c-p>", function() UtilKey.magic_jump(true) end, { desc = "Scroll: magic jump" })

UtilKey.nnoremap(
  "zz",
  [[(winline() == (winheight (0) + 1)/ 2) ?  'zt' : (winline() == 1)? 'zb' : 'zz']],
  { expr = true, desc = "Scroll: center cursor window" }
)

-- Scroll step sideways
local scroll = {
  horizontal_small = 20, -- columns moved by zl / zh
  horizontal_large = 50, -- columns moved by zL / zH
  nudge_lines = 2, -- lines moved by <C-e> / <C-y>  (nudge)
}

UtilKey.nnoremap("zl", scroll.horizontal_small .. "zl", { desc = "Scroll: right (small)" })
UtilKey.nnoremap("zh", scroll.horizontal_small .. "zh", { desc = "Scroll: left (small)" })
UtilKey.nnoremap("zL", scroll.horizontal_large .. "zl", { desc = "Scroll: right (large)" })
UtilKey.nnoremap("zH", scroll.horizontal_large .. "zh", { desc = "Scroll: left (large)" })

-- ---------------------------------------------------------------------------
-- Nudge  <C-e> / <C-y>
-- Viewport shifts by `nudge_lines`; cursor does not move.
-- Falls back to j/k when already at the buffer edge.
-- ---------------------------------------------------------------------------

UtilKey.nnoremap("<C-e>", function()
  local at_end = vim.fn.line "w$" >= vim.fn.line "$"
  local motion = at_end and (scroll.nudge_lines .. "j") -- at buffer end: move cursor instead
    or (scroll.nudge_lines .. "\5") -- \5 = <C-e>
  vim.cmd("normal! " .. motion)
end, { desc = "Scroll: nudge down (viewport)" })

UtilKey.nnoremap("<C-y>", function()
  local at_top = vim.fn.line "w0" <= 1
  local motion = at_top and (scroll.nudge_lines .. "k") -- at buffer top: move cursor instead
    or (scroll.nudge_lines .. "\25") -- \25 = <C-y>
  vim.cmd("normal! " .. motion)
end, { desc = "Scroll: nudge up (viewport)" })

-- ---------------------------------------------------------------------------
-- Step  <C-d> / <C-u>
-- Half-page scroll; cursor follows the viewport (standard vim behavior).
-- Falls back to j/k when already at the buffer edge.
-- ---------------------------------------------------------------------------

UtilKey.nnoremap("<C-d>", function()
  local half = math.max(math.floor(vim.api.nvim_win_get_height(0) / 2), 1)
  local at_end = vim.fn.line "w$" >= vim.fn.line "$"
  local motion = at_end and (half .. "j") -- at buffer end: just move cursor down
    or (half .. "\4") -- \4 = <C-d>
  vim.cmd("normal! " .. motion)
end, { desc = "Scroll: step down (half-page)" })

UtilKey.nnoremap("<C-u>", function()
  local half = math.max(math.floor(vim.api.nvim_win_get_height(0) / 2), 1)
  local at_top = vim.fn.line "w0" <= 1
  local motion = at_top and (half .. "k") -- at buffer top: just move cursor up
    or (half .. "\21") -- \21 = <C-u>
  vim.cmd("normal! " .. motion)
end, { desc = "Scroll: step up (half-page)" })

-- ---------------------------------------------------------------------------
-- Leap  <C-f> / <C-b>
-- Full viewport scroll (winheight - 2 lines); cursor adjusts to H/M/L.
-- At buffer edges the cursor snaps to L (bottom) or H (top) of window.
-- ---------------------------------------------------------------------------

UtilKey.nnoremap("<C-f>", function()
  local lines = math.max(vim.api.nvim_win_get_height(0) - 2, 1)
  local at_end = vim.fn.line "w$" >= vim.fn.line "$"
  -- \4 = <C-d>; repeat `lines` times to approximate a full-page leap
  vim.cmd("normal! " .. lines .. "\4" .. (at_end and "L" or "M"))
end, { desc = "Scroll: leap down (full-page)" })

UtilKey.nnoremap("<C-b>", function()
  local lines = math.max(vim.api.nvim_win_get_height(0) - 2, 1)
  local at_top = vim.fn.line "w0" <= 1
  -- \21 = <C-u>; repeat `lines` times to approximate a full-page leap
  vim.cmd("normal! " .. lines .. "\21" .. (at_top and "H" or "M"))
end, { desc = "Scroll: leap up (full-page)" })

-- Allow moving the cursor through wrapped lines using j and k,
-- note that I have line wrapping turned off but turned on only for Markdown
local function smart_move(dir)
  local count = vim.v.count
  local mode = vim.api.nvim_get_mode().mode
  local is_op = mode:match "^no" ~= nil

  local use_visual = (not is_op) and (count == 0 or count <= 3)
  local prefix = count > 0 and tostring(count) or ""

  local move = use_visual and (prefix .. "g" .. dir) or (prefix .. dir)
  local mark = count > 2 and "m'" or ""

  return mark .. move
end

-- stylua: ignore
UtilKey.nnoremap("j", function() return smart_move "j" end, { expr = true })
-- stylua: ignore
UtilKey.nnoremap("k", function() return smart_move "k" end, { expr = true })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                    DIFF                                     ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

-- =============================================================================
-- Compare Clipboard vs Visual Selection
--
-- Workflow:
--   1. Yank a function (from anywhere: file, git history, etc.)
--   2. Visual-select the function you want to compare in the current file
--   3. <Leader>gv
--   4. A new tab opens with two scratch buffers side-by-side:
--        left  = your visual selection
--        right = your yanked clipboard
--      Both buffers share the filetype of the original file so treesitter
--      and syntax highlighting work correctly.
--   5. Press <q> in either pane to close the whole tab.
-- =============================================================================

-- Create a scratch buffer in the current window.
-- Filetype is set BEFORE content is pasted so treesitter attaches properly.
---@param ftype string   original filetype to apply
---@param content string[] lines to paste into the buffer
local function open_scratch(ftype, content)
  vim.cmd "enew"
  local buf = vim.api.nvim_get_current_buf()

  -- Set filetype first → treesitter parser attaches to an empty buffer,
  -- then content arrives and highlighting is already active.
  vim.bo[buf].filetype = ftype
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, content)

  -- Close tab with <q>; map only for this buffer
  vim.keymap.set("n", "q", "<cmd>tabclose<cr>", { buffer = buf, desc = "Diff: close compare tab" })

  return buf
end

vim.api.nvim_create_user_command("CompareClipboardSelection", function()
  local ftype = vim.bo.filetype -- capture before switching buffers

  -- Yank the visual selection into register z
  vim.cmd [[normal! gv"zy]]

  local selection = vim.fn.getreg "z"
  local clipboard = vim.fn.getreg "+"

  local sel_lines = vim.split(selection, "\n", { plain = true })
  local clip_lines = vim.split(clipboard, "\n", { plain = true })

  -- Open a new tab for the diff view
  vim.cmd "tabnew"

  -- Left pane: visual selection
  open_scratch(ftype, sel_lines)
  vim.cmd "diffthis"

  -- Right pane: clipboard (yanked function)
  vim.cmd "vsplit"
  open_scratch(ftype, clip_lines)
  vim.cmd "diffthis"

  -- Start on the left pane
  vim.cmd "wincmd h"
end, {
  nargs = 0,
  range = true,
})

--stylua: ignore
UtilKey.xnoremap("<Leader>gv", "<esc><cmd>CompareClipboardSelection<cr>", { desc = "Git: compare selection vs clipboard" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                    MISC                                     ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

UtilKey.nmap("q", "<Nop>")

UtilKey.nnoremap("<Leader>n", function()
  -- convert into lua: "<Cmd>nohlsearch<Bar>diffupdate<Bar>normal! <C-L><CR>",

  vim.cmd "noh"
  UtilKey.actions.snippet_stop()
  -- Clear multicursor cursors
  vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)

  -- clean up vim-highlighter
  if vim.fn.exists "*HiList" == 1 then
    local ok, list = pcall(vim.fn.HiList)
    if ok and list and not vim.tbl_isempty(list) then
      vim.cmd "Hi clear"
    end
  end
end, { desc = "Misc: redraw / clear hlsearch / diff update" })

UtilKey.nnoremap("<F1>", function()
  -- local view = require "org.agenda.view"
  -- view.set_tag_filter { "+rust+struct+method" }

  require("org.agenda.view").redo()
  -- /.config/nvim/lua/keymaps.lua
  -- local j = lazy("utils.layout").get_support_win_layout()
  -- vim.notify(vim.inspect(j))
  -- for _, mode in ipairs { "n", "i", "v", "t" } do
  --   print(mode, vim.inspect(vim.fn.maparg("<S-CR>", mode)))
  -- end
end, { desc = "test bro org" })

--stylua: ignore
UtilKey.nnoremap("*", function() local word = vim.fn.expand "<cword>" vim.fn.setreg("/", "\\v" .. word) vim.o.hlsearch = true end, { remap = true, desc = "Misc: search word under cursor (no jump)" })
--stylua: ignore
UtilKey.nnoremap("dd", function() if vim.fn.getline "." == "" then return '"_dd' end return "dd" end, { expr = true })
UtilKey.nnoremap("x", '"_x')

UtilKey.nnoremap("<Leader>xl", function()
  ---@diagnostic disable-next-line: param-type-mismatch
  local ok, _ = pcall(vim.cmd, "vimgrep /\\%>70c./ %")
  if not ok then
    Log.warn "Lines is fine. Abort."
    return
  end
  vim.schedule(function()
    vim.cmd "copen"
  end)
end, { desc = "Exec: vimgrep 70c" })

-- It works better with "Very Magic", but it still doesn't work well with blink.
-- [[<Esc>/\v%V]])
--  "/\\v")
UtilKey.xnoremap("<C-g>", [[<Esc>/%V]]) --search within visual selection
UtilKey.nnoremap("<C-g>", "/", nosilent)

UtilKey.nnoremap("~", "%", { desc = "Misc: go to.. matching tag" })
UtilKey.nnoremap("g,", "g,zvzz", silent) -- go last edit
UtilKey.nnoremap("g;", "g;zvzz", silent) -- go prev edit

UtilKey.xnoremap(">", ">gv", { desc = "Misc: next align lines (visual)" })
UtilKey.xnoremap("<", "<gv", { desc = "Misc: prev align lines (visual)" })
UtilKey.nnoremap("vv", [[^vg_]], { desc = "Misc: select text lines" })

--stylua: ignore
UtilKey.nnoremap("<Leader>cd", function() local filepath =vim.fn.expand "%:p:h" vim.cmd(string.format("cd %s", filepath)) Log.info(string.format("ROOT CHANGED: %s", filepath)) end, { desc = "Action: cd to file" })
--stylua: ignore
UtilKey.nnoremap("<Leader>xy", function() local path = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":p") or "" vim.fn.setreg("+", path) Log.info("copied: "..path) end, { silent = true, desc = "Exec: copy path buffer" })
UtilKey.nnoremap("<Leader>xP", function()
  local cwd = vim.fn.expand "%:p:h"
  local fname = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":t")
  ---@diagnostic disable-next-line: undefined-field
  Log.info(cwd .. "/" .. fname)
end, { desc = "Exec: printout current path" })

-- https://github.com/mhinz/vim-galore#saner-behavior-of-n-and-n
UtilKey.nnoremap("n", "'Nn'[v:searchforward].'zv'", { expr = true, desc = "Misc: next search result" })
UtilKey.xnoremap("n", "'Nn'[v:searchforward]", { expr = true, desc = "Misc: next search result" })
UtilKey.onoremap("n", "'Nn'[v:searchforward].'zv'", { expr = true, desc = "Misc: next search result" })
UtilKey.nnoremap("N", "'nN'[v:searchforward]", { expr = true, desc = "Misc: prev search result" })
UtilKey.xnoremap("N", "'nN'[v:searchforward]", { expr = true, desc = "Misc: prev search result" })
UtilKey.onoremap("N", "'nN'[v:searchforward]", { expr = true, desc = "Misc: prev search result" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                    NOTES                                    ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

UtilKey.nnoremap("<Localleader>aft", lazy("utils.note").filter_by_tags, { desc = "Note: find notes by tag" })
UtilKey.nnoremap("<Localleader>afl", lazy("utils.note").last_filter_by_tags, { desc = "Note: repeat tag search" })
UtilKey.nnoremap("<Localleader>aff", lazy("utils.note").find_files, { desc = "Note: find note files" })
UtilKey.nnoremap("<Localleader>afg", lazy("utils.note").live_grep, { desc = "Note: live grep" })
UtilKey.vnoremap("<Localleader>afg", lazy("utils.note").live_grep_visual, { desc = "Note: live grep (visual)" })

--stylua: ignore
UtilKey.nnoremap("<Localleader>aS", lazy("utils.note").swith_note_mode, { desc = "Note: swith org or markdown note mode" })
--stylua: ignore
UtilKey.nnoremap("<Localleader>aud", "<CMD>OrgChangeDirAgenda<CR>", { desc = "Note: switch between agenda dir global and local" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                                  COMMANDS                                   ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

local load_plugin_keys = {
  g = "gitsigns.nvim",
  d = "diffview.nvim",
  c = "candela.nvim",
}

---@param p string
local load_plugin_now = function(p)
  local load_p = load_plugin_keys[p]
  if load_p then
    lazy("vim-pack").load_now(load_p)
    return
  end

  Log.warn(string.format("there is no plugin load for `%s`", p))
end

local function util_fzflua()
  return lazy "utils.fzflua"
end

-- vim.api.nvim_create_user_command("DFile", function()
--   local has_fzf, fzf = pcall(require, "fzf-lua")
--
--   if has_fzf then
--     -- Get current file path relative to git root
--     local current_file = vim.fn.expand "%:p"
--     local git_root = vim.fn.systemlist("git rev-parse --show-toplevel")[1]
--     local relative_path = current_file:sub(#git_root + 2) -- +2 to account for trailing slash
--
--     -- Use fzf-lua for commit selection
--     fzf.git_commits {
--       prompt = "Select commit> ",
--       cmd = string.format("git log --oneline --decorate --color=always %s", vim.fn.shellescape(relative_path)),
--       actions = {
--         ["alt-u"] = function(selected)
--           if selected and selected[1] then
--             -- Extract commit hash from the first word of the selected line
--             local commit_hash = selected[1]:match "^([^ ]+)"
--             if commit_hash then
--               vim.cmd(
--                 string.format("DiffviewOpen %s^ -- %s", commit_hash, current_file, vim.fn.shellescape(relative_path))
--               )
--             end
--           end
--         end,
--         ["default"] = function(selected)
--           if selected and selected[1] then
--             -- Extract commit hash from the first word of the selected line
--             local commit_hash = selected[1]:match "^([^ ]+)"
--             if commit_hash then
--               vim.cmd(
--                 string.format("DiffviewOpen %s^ -- %s", commit_hash, current_file, vim.fn.shellescape(relative_path))
--               )
--             end
--           end
--         end,
--       },
--       winopts = {
--         preview = { horizontal = "right:70%" }, -- right|left:size
--         title = "Changes of file against Commits - Selecting end change on right",
--       },
--       preview_pager = string.format(
--         "git diff {1}^..{1} -- %s | delta --features=commit-hashes --commit-style=box --side-by-side --width ${FZF_PREVIEW_COLUMNS-$COLUMNS}",
--         vim.fn.shellescape(relative_path)
--       ),
--     }
--   end
-- end, {})

local ctrl_o_nvim = function()
  util_fzflua().open_cmd_bulk_key_only({
    ["Clock mode"] = function()
      get_term().clock_mode("clock", true)
    end,
    ["Pomodoro 1h"] = function()
      get_term().clock_mode { pomodoro = { timer = "1h" } }
    end,
    ["Pomodoro 25m"] = function()
      get_term().clock_mode { pomodoro = { timer = "25m" } }
    end,
    ["Pomodoro 10m"] = function()
      get_term().clock_mode { pomodoro = { timer = "10m" } }
    end,
    ["Layout width toggle"] = function()
      get_term().layout.disable()
    end,
    ["News"] = function()
      get_term().float_newsboat()
    end,
    ["Calendar"] = function()
      get_term().float_calcure()
    end,
    ["Btop"] = function()
      get_term().float_btop()
    end,
    ["Rust upserv"] = function()
      print "sf"
    end,
    ["Rust upserv2"] = function()
      print "sf"
    end,
    ["Rust benc"] = function()
      print "sf"
    end,
    ["Grav term"] = function()
      print "sf"
    end,
    ["Log meta"] = function()
      print "sf"
    end,
    ["R-kill"] = function()
      get_term().float_rkill()
    end,
  }, { winopts = { title = "Alt-Y" } })
end

UtilKey.noremap({ "n", "x", "t" }, "<a-s-y>", ctrl_o_nvim, { desc = "Bulk: alt_Y commands (visual)" })

local bulk_cmd_misc = function()
  local cmds = {
    ["Screenkey - open screenkey on nvim"] = function()
      vim.cmd "Screenkey"
    end,
    ["PDFview - open pdf with nvim"] = function()
      lazy("pdfview").menu()
    end,
    ["tailwindcss.com - open in browser"] = function()
      vim.cmd "!open https://tailwindcss.com"
    end,
    ["Clock mode - run clock"] = function()
      get_term().clock_mode("clock", true)
    end,
    ["Pomodoro 1h - work 1hour"] = function()
      get_term().clock_mode { pomodoro = { timer = "1h" } }
    end,
    ["Pomodoro 25m - work 25minutes"] = function()
      get_term().clock_mode { pomodoro = { timer = "25m" } }
    end,
    ["Pomodoro 10m - work 10minutes"] = function()
      get_term().clock_mode { pomodoro = { timer = "10m" } }
    end,
    ["TestNotify - runt test notification"] = function()
      -- to replace an existing notification just use the same id.
      -- you can also use the return value of the notify function as id.
      for i = 1, 10 do
        vim.defer_fn(function()
          vim.notify("Hello " .. i, vim.log.levels.INFO, { id = "test" })
        end, i * 500)
      end

      Log.info "this is info msg"
      Log.warn "this is warn"
      Log.error "this is error"
    end,
    ["Browser devdocs - with input"] = function()
      local ok, query = pcall(vim.fn.input, "Search DevDocs: ")
      if not ok or not query or query == "" then
        return
      end

      local encoded_url = string.format('open "https://devdocs.io/#q=%s"', query:gsub(" ", "%%20"))
      os.execute(encoded_url)
    end,
    ["Treesitter - open inspect tree under cursor"] = function()
      vim.treesitter.inspect_tree()
      vim.api.nvim_input "I"
    end,
  }

  if vim.tbl_contains({ "log", "bigfile" }, vim.bo.filetype) then
    cmds["Candela - add color for log highlights"] = function()
      lazy("candela.ui").toggle()
    end
  end

  util_fzflua().open_cmd_bulk_center(cmds, { winopts = { title = "Open Commands" } })
end

UtilKey.noremap({ "n", "x", "t" }, "<Leader>oF", bulk_cmd_misc, { desc = "Bulk: open commands" })

local bulk_cmd_git = function()
  util_fzflua().open_cmd_bulk_center({
    ["Diffview - open DiffviewOpen"] = function()
      load_plugin_now "d"
      vim.cmd [[DiffviewOpen]]
    end,
    ["Diffview - open DiffviewFileHistory repo"] = function()
      load_plugin_now "d"
      vim.cmd [[DiffviewFileHistory]]
    end,
    ["Diffview - open DiffviewFileHistory curbuf"] = function()
      load_plugin_now "d"
      vim.cmd [[DiffviewFileHistory --follow %]]
    end,
    ["Diffview - open DiffviewFileHistory line"] = function()
      load_plugin_now "d"
      vim.cmd [[DiffviewFileHistory --follow]]
    end,
    ["Codediff - open VscodeDiff"] = function()
      vim.cmd [[VscodeDiff]]
    end,
    ["Diff - windo this"] = function()
      vim.cmd [[windo diffthis]]
    end,
    ["GH - open PR"] = function()
      vim.cmd [[GHOpenPR]]
    end,
    ["GH - open issue"] = function()
      vim.cmd [[GHOpenIssue]]
    end,
    ["GitWorktree - create"] = function()
      vim.cmd [[lua require("telescope").extensions.git_worktree.create_git_worktrees()]]
    end,
    ["GitWorktree - manage"] = function()
      vim.cmd [[lua require("telescope").extensions.git_worktree.git_worktrees()]]
    end,
    ["GitConflict - refresh"] = function()
      vim.cmd [[GitConflictRefresh]]
    end,
    ["GitConflict - send list to qf"] = function()
      vim.cmd [[GitConflictListQf]]
    end,
    ["GitConflict - choosing ours (current)"] = function()
      Log.info "Choosing ours (current)"
      vim.cmd [[GitConflictChooseOurs]]
    end,
    ["GitConflict - choosing theirs (incoming)"] = function()
      Log.info "Choosing theirs (incoming)"
      vim.cmd [[GitConflictChooseTheirs]]
    end,
    ["GitConflict - choosing none of them (deleted)"] = function()
      Log.info "Choosing none of them (deleted)"
      vim.cmd [[GitConflictChooseNone]]
    end,
    ["GitSigns - show blame"] = function()
      load_plugin_now "g"
      local gs = package.loaded.gitsigns
      gs.blame()
    end,
    ["GitSigns - toggle diff deleted"] = function()
      load_plugin_now "g"
      local gs = package.loaded.gitsigns
      gs.toggle_deleted()
    end,
    ["GitSigns - toggle word diff"] = function()
      load_plugin_now "g"
      local gs = package.loaded.gitsigns
      gs.toggle_word_diff()
    end,
  }, { winopts = { title = "Git Commands" } })
end

UtilKey.noremap({ "n", "x", "t" }, "<Leader>gF", bulk_cmd_git, { desc = "Bulk: git commands" })

local bulk_cmd_toggle = function()
  util_fzflua().open_cmd_bulk_center({
    ["Layout - toggle sidebar size"] = function()
      lazy("layout").disable()
    end,
    ["Color highlight - toggle CccHighlighterToggle"] = function()
      vim.cmd.CccHighlighterToggle()
    end,
    ["Outline - toggle auto follow"] = function()
      vim.cmd.OutlineToggleFollow()
    end,
    ["VimHighlighter - clear all"] = function()
      local ok, _ = pcall(vim.fn.HiList)
      if ok then
        local Hilist = vim.fn.HiList()
        if Hilist and #Hilist > 0 then
          vim.cmd "Hi clear"
          return
        end
      end
      Log.info "No active highlights to clear"
    end,
  }, { winopts = { title = "Toggle Commands" } })
end

UtilKey.noremap({ "n", "x", "t" }, "<Leader>uF", bulk_cmd_toggle, { desc = "Bulk: toggle commands" })

-- ┏╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┓
-- ╏                              TMUX INTEGRATION                               ╏
-- ┗╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍╍┛

UtilKey.noremap({ "n", "t" }, "<a-B>", function()
  get_term().float_btop()
end, { desc = "CTRL_o: btop" })

UtilKey.noremap({ "n", "t" }, "<a-Z>", function()
  get_term().float_resterm()
end, { desc = "CTRL_o: resterm" })

UtilKey.noremap({ "n", "t" }, "<a-C>", function()
  get_term().float_rkill()
end, { desc = "CTRL_o: rkill" })

UtilKey.noremap({ "n", "t" }, "<a-D>", function()
  get_term().lazydocker()
end, { desc = "CTRL_o: lazydocker" })

UtilKey.noremap({ "n", "t" }, "<a-G>", function()
  get_term().lazygit()
end, { desc = "CTRL_o: lazygit" })

UtilKey.noremap({ "n", "t" }, "<a-W>", function()
  get_term().float_note()
end, { desc = "CTRL_o: open notes" })

-- local get_right_pane_id_wez = function()
--   local result = vim.system({ "wezterm", "cli", "get-pane-direction", "right" }, { text = true }):wait()
--   if result.code ~= 0 then
--     return nil
--   end
--   return vim.trim(result.stdout)
-- end
--
-- ---@class TmuxDirectCmds
-- ---@field close_program string
-- ---@field is_kill boolean
--
-- ---@class TmuxLayoutCmds
-- ---@field command table
-- ---@field pane_id string
-- ---@field program string
-- ---@field direct_command TmuxDirectCmds

UtilKey.nnoremap("<a-E>", function()
  if vim.g.main_layout == "default" or not vim.g.main_layout then
    lazy("vim-pack").load_now "neo-tree.nvim"
    lazy("utils.layout").toggle_sidebar("neo-tree", function()
      vim.cmd "Neotree reveal focus"
    end)
    return
  end

  -- local dirname = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(vim.api.nvim_get_current_buf()), ":h:p")

  -- +-----------------------------------------------------------------------------+
  -- |                                   WEZTERM                                   |
  -- +-----------------------------------------------------------------------------+
  -- if not RUtils.tmux.is_tmux then
  --   if RUtils.tmux.is_terminal ~= "wezterm" then
  --     if RUtils.has "neo-tree.nvim" then
  --       vim.cmd "Neotree focus reveal right"
  --       return
  --     end
  --   end
  --
  --   local pane_right_id = get_right_pane_id_wez()
  --   if pane_right_id then
  --     vim.system { "wezterm", "cli", "kill-pane", "--pane-id", pane_right_id }
  --   end
  --
  --   vim.system { "wezterm", "cli", "split-pane", "--right", "--percent", "22" }
  --   vim.system { "sleep", "0.5" }
  --   vim.system { "wezterm", "cli", "activate-pane-direction", "left" }
  --
  --   pane_right_id = get_right_pane_id_wez()
  --   if pane_right_id then
  --     vim.system {
  --       "wezterm",
  --       "cli",
  --       "send-text",
  --       "--pane-id",
  --       pane_right_id,
  --       "--no-paste",
  --       fm_manager .. " " .. dirname .. "\r",
  --     }
  --     vim.system { "wezterm", "cli", "activate-pane-direction", "right" }
  --   end
  --   return
  -- end
  --
  -- -- +-----------------------------------------------------------------------------+
  -- -- |                                    TMUX                                     |
  -- -- +-----------------------------------------------------------------------------+
  --
  -- -- ─[ Resolve pane IDs ]─────────────────────────────────────────────
  --
  -- local current_session = RUtils.tmux.tmux_cmd "tmux display-message -p '#S'"
  -- local current_window = RUtils.tmux.tmux_cmd "tmux display-message -p '#I'"
  -- if not current_session or not current_window then
  --   return
  -- end
  --
  -- local file_manager_pane_id = RUtils.tmux.get_json_field(current_session, current_window, "file_manager_pane_id")
  --
  -- if not file_manager_pane_id or not RUtils.tmux.is_pane_alive(file_manager_pane_id) then
  --   Log.warn "<a-E>: file_manager_pane_id not found or pane dead.\nRun tm-toggle-pane first to create the layout."
  --   return
  -- end
  --
  -- -- ─[ Execute ]──────────────────────────────────────────────────────
  --
  -- local proc = RUtils.tmux.get_pane_process(file_manager_pane_id)
  -- if proc == fm_manager then
  --   vim.system { "sh", "-c", "tmux send-keys -t " .. file_manager_pane_id .. " 'q' Enter" }
  --   RUtils.tmux.wait_for_process(file_manager_pane_id, fm_manager, true) -- tunggu sampai bukan fm_manager
  -- end
  --
  -- proc = RUtils.tmux.get_pane_process(file_manager_pane_id)
  -- if proc == "nvim" then
  --   vim.system { "sh", "-c", "tmux send-keys -t " .. file_manager_pane_id .. " Escape ':qa!' Enter" }
  --   RUtils.tmux.wait_for_process(file_manager_pane_id, "nvim", true) -- tunggu sampai bukan nvim
  -- end
  --
  -- vim.system {
  --   "sh",
  --   "-c",
  --   "tmux send-keys -t " .. file_manager_pane_id .. " '" .. fm_manager .. " " .. dirname .. "' Enter",
  -- }
  --
  -- RUtils.tmux.wait_for_process(file_manager_pane_id, fm_manager, false)
  -- vim.system { "tmux", "select-pane", "-t", file_manager_pane_id }
end)
