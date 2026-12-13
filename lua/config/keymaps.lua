vim.keymap.set("n", "<leader>bc", function()
  require("config.diff").toggle()
end, { desc = "Toggle diff", silent = true })
