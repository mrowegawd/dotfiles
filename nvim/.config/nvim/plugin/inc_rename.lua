local add_on_event = require("vim-pack").add_on_event

add_on_event("LspAttach", {
  -- { src = "stevearc/dressing.nvim", setup = false }, -- use Snacks.nvim input
  {
    src = "smjonas/inc-rename.nvim",
    setup = false,
  },
})
