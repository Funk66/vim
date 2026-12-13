-- Smart diff toggle.
--   * diff active            -> turn it off (closing the diff tab if we opened it)
--   * exactly two buffers    -> diff them in a new tab
--   * more than two buffers  -> pick the second buffer with Snacks
--   * one buffer             -> pick the second file (find files) with Snacks
local M = {}

local function is_real_buf(buf)
  return vim.api.nvim_buf_is_valid(buf)
    and vim.bo[buf].buflisted
    and vim.bo[buf].buftype == ""
    and vim.api.nvim_buf_get_name(buf) ~= ""
end

local function real_buffers()
  return vim.tbl_filter(is_real_buf, vim.api.nvim_list_bufs())
end

local function diff_active()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.wo[win].diff then
      return true
    end
  end
  return false
end

-- Buffer to diff from: the current one, or else the first real buffer shown in this tab
-- (e.g. when the explorer sidebar has focus).
local function source_buf()
  local cur = vim.api.nvim_get_current_buf()
  if is_real_buf(cur) then
    return cur
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local b = vim.api.nvim_win_get_buf(win)
    if is_real_buf(b) then
      return b
    end
  end
end

local function open_diff(src, path)
  vim.cmd("tab split") -- new tab showing the source buffer
  local src_win = vim.api.nvim_get_current_win()
  if vim.api.nvim_win_get_buf(src_win) ~= src then
    vim.api.nvim_win_set_buf(src_win, src)
  end
  vim.t.smart_diff = true
  vim.cmd("rightbelow vertical diffsplit " .. vim.fn.fnameescape(path))
  vim.api.nvim_set_current_win(src_win)
end

local function close_diff()
  if vim.t.smart_diff and #vim.api.nvim_list_tabpages() > 1 then
    vim.cmd("tabclose") -- returns to the previous arrangement
  else
    vim.cmd("windo diffoff")
  end
end

local function item_path(item)
  if item.buf and vim.api.nvim_buf_is_valid(item.buf) then
    local name = vim.api.nvim_buf_get_name(item.buf)
    if name ~= "" then
      return name
    end
  end
  return Snacks.picker.util.path(item) or item.file
end

function M.toggle()
  if diff_active() then
    return close_diff()
  end

  local src = source_buf()
  if not src then
    return vim.notify("No file buffer to diff", vim.log.levels.WARN)
  end
  local src_path = vim.api.nvim_buf_get_name(src)

  local others = vim.tbl_filter(function(b)
    return b ~= src
  end, real_buffers())

  if #others == 1 then
    return open_diff(src, vim.api.nvim_buf_get_name(others[1]))
  end

  local opts = {
    title = "Diff against",
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          open_diff(src, item_path(item))
        end)
      end
    end,
  }

  if #others > 1 then
    opts.current = false
    Snacks.picker.buffers(opts)
  else
    -- Only one buffer: choose any file, excluding the source itself
    opts.transform = function(item)
      if Snacks.picker.util.path(item) == src_path then
        return false
      end
    end
    Snacks.picker.files(opts)
  end
end

return M
