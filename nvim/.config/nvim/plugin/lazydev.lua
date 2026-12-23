local add = require("vim-pack").add_on_file_type

add("lua", {
  {
    src = "hareki/lazydev.nvim", --  pakai fork orang lain, karena original punya depcreated
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        { path = "wezterm-types", mods = { "wezterm" } },
      },
    },
  },
})
