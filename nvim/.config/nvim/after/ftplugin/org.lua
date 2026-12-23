local bo, api = vim.bo, vim.api

bo.textwidth = 60
vim.opt_local.list = false
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.bo.smartindent = true

vim.wo.foldexpr = "v:lua.require'org.fold'.foldexpr(v:lnum)"

vim.wo.number = false

local lazy = require("utils.plugin").require_lazy

local UtilKey = lazy "utils.map"

UtilKey.nnoremap("<Leader>ri", function()
  vim.cmd.ImgInsert()
end, {
  desc = "Note: insert image",
  buffer = vim.api.nvim_get_current_buf(),
  remap = true,
  force = true,
})

UtilKey.nnoremap("<Leader>rn", function()
  local opts = {
    winopts = {
      fullscreen = false,
      width = 0.60,
      height = 0.25,
      col = 0.50,
      row = 0.50,
    },
  }

  opts.actions = vim.tbl_extend("keep", {
    ["default"] = {
      fn = function(selected, _)
        local sel = selected[1]
        if sel then
          vim.cmd(sel)
        end
      end,
    },
  }, {})

  lazy("fzf-lua").fzf_exec({ "SnipRun", "ImgInsert" }, opts)
end, {
  desc = "Note: task runner",
  buffer = vim.api.nvim_get_current_buf(),
  remap = true,
  force = true,
})

UtilKey.nnoremap(
  "<C-x>sg",
  lazy("utils.note").insert_tag,
  { desc = "Org: insert tag", buffer = vim.api.nvim_get_current_buf(), remap = true, force = true }
)

local whichkey = lazy "which-key"
whichkey.add {
  { "<Localleader>aF", group = "filter/sort", buffer = api.nvim_get_current_buf() },

  { "<Localleader>as", group = "set:deadline/schedule/clock", buffer = api.nvim_get_current_buf() },
  { "<Localleader>asc", group = "set:clock", buffer = api.nvim_get_current_buf() },
  { "<Localleader>ase", group = "set:effort", buffer = api.nvim_get_current_buf() },
  { "<Localleader>asP", group = "set:property", buffer = api.nvim_get_current_buf() },
  { "<Localleader>asa", group = "set:archive", buffer = api.nvim_get_current_buf() },
  { "<Localleader>au", group = "set:toggle", buffer = api.nvim_get_current_buf() },

  { "<Localleader>ar", group = "refile", buffer = api.nvim_get_current_buf() },

  { "<Localleader>ae", group = "exec", buffer = api.nvim_get_current_buf() },

  { "<Localleader>ao", group = "open", buffer = api.nvim_get_current_buf() },

  { "<Localleader>ai", group = "insert", buffer = api.nvim_get_current_buf() },
  { "<Localleader>ail", group = "insert:links", buffer = api.nvim_get_current_buf() },
  { "<Localleader>ait", group = "insert:todo/timestamp", buffer = api.nvim_get_current_buf() },
  { "<Localleader>aih", group = "insert:heading", buffer = api.nvim_get_current_buf() },

  { "<Localleader>av", group = "view", buffer = api.nvim_get_current_buf() },

  { "<C-x>s", group = "set", buffer = api.nvim_get_current_buf() },
  { "<C-x>sc", group = "set:clock", buffer = api.nvim_get_current_buf() },
  { "<C-x>sa", group = "set:archive", buffer = api.nvim_get_current_buf() },
  { "<C-x>sP", group = "set:property", buffer = api.nvim_get_current_buf() },

  { "<C-x>b", group = "babel", buffer = api.nvim_get_current_buf() },
  { "<C-x>be", group = "babel:execute", buffer = api.nvim_get_current_buf() },

  { "<C-x>v", group = "view", buffer = api.nvim_get_current_buf() },

  { "<C-x>i", group = "insert", buffer = api.nvim_get_current_buf() },
  { "<C-x>ic", group = "insert:column", buffer = api.nvim_get_current_buf() },
  { "<C-x>il", group = "insert:links", buffer = api.nvim_get_current_buf() },
  { "<C-x>it", group = "insert:todo/timestamp", buffer = api.nvim_get_current_buf() },
  { "<C-x>ih", group = "insert:heading", buffer = api.nvim_get_current_buf() },

  { "<C-x>r", group = "refile", buffer = api.nvim_get_current_buf() },
}
