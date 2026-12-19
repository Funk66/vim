vim.keymap.set("n", "<leader>bc", function()
  require("config.diff").toggle()
end, { desc = "Toggle diff", silent = true })

vim.keymap.set("n", "<leader>fy", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    return vim.notify("Buffer has no file path", vim.log.levels.WARN)
  end
  file = vim.fn.fnamemodify(file, ":p")
  local root = Snacks.git.get_root(file)
  local path = file
  if root and file:sub(1, #root + 1) == root .. "/" then
    path = file:sub(#root + 2)
  end
  vim.fn.setreg("+", path)
  vim.notify("Copied path: " .. path, vim.log.levels.INFO, { title = "Yank path" })
end, { desc = "Copy file path" })
