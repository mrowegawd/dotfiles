local add = require("vim-pack").add

local lazy = require("utils.plugin").require_lazy

add {
  {
    src = "rachartier/tiny-cmdline.nvim",
    opts = function()
      return {
        position = {
          x = "50%",
          y = "50%",
        },
        border = "rounded",
        title = {
          enabled = true,
          pos = "center",
        },
        on_reposition = lazy("tiny-cmdline").adapters.blink,
      }
    end,
    on_setup = function()
      vim.o.cmdheight = 0
    end,
  },
}
