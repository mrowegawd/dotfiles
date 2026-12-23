local add_on_event = require("vim-pack").add_on_event

add_on_event({ "BufReadPre", "BufNewFile" }, {
  {
    src = "kuznetsss/rainbow-delimiters.nvim", -- pakai fork
    version = "Fix_vim_query",
    setup = false,
  },
})
