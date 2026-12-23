local M = {}

local lazy = require("utils.plugin").require_lazy

local Log = lazy "utils.log"
local orgagenda = lazy "org.agenda"
local Fzflua = lazy "fzf-lua"

local selected_tag, state_name = {}, {}

local function cache_tags(stat_name)
  if not state_name[stat_name] then
    state_name[stat_name] = {
      val = {},
      tags = {},
      match_tag = "",
    }
  end
  return state_name[stat_name]
end

---@param stat_name "search tags" | "insert tags"
local function __resume_picker(stat_name)
  local s = cache_tags(stat_name)
  if not s then
    Log.warn("No cache for picker: `" .. stat_name .. "`")
    return
  end
  if s.match_tag then
    orgagenda.open_tags(s.match_tag)
  end
end

---@param select_from_picker table
---@return string | nil
local function __org_matching_tags(select_from_picker, contents)
  local function item_of(items, entry)
    local idx = tonumber(tostring(entry or ""):match "^%s*(%d+)\t")
    return idx and items[idx] or nil
  end

  local chosen = {}

  for _, e in ipairs(select_from_picker or {}) do
    local it = item_of(contents.val, e)
    if it then
      chosen[#chosen + 1] = it
    end
  end

  local match = chosen[1].value
  contents.match_tag = match

  local orgagenda_search = lazy "org.agenda.search"
  local pred, err = orgagenda_search.try_compile(match)
  if not pred then
    Log.error("Orgagenda try compile went error: " .. tostring(err))
    return nil
  end

  return match
end

local Mapping = {}

function Mapping.open_tags(fn, contents)
  return {
    ["default"] = {
      fn = function(selection)
        if selection == nil then
          return
        end
        local match_tag
        if selected_tag and #selected_tag > 0 then
          match_tag = table.concat(selected_tag, "+")
        else
          match_tag = __org_matching_tags(selection, contents)
        end
        orgagenda.open_tags(match_tag)
        contents.match_tag = match_tag
        selected_tag = {}
        fn()
      end,
      desc = "select+search tag",
      header = "select+search tag",
    },
    ["alt-s"] = {
      fn = function(selection, opts)
        if selection == nil then
          return
        end

        local match = __org_matching_tags(selection, contents)
        if not match then
          return
        end

        selected_tag[#selected_tag + 1] = match

        local msg = "selected tag"
        if #selected_tag > 1 then
          msg = "selected tags"
        end

        Log.info(msg .. ": `" .. table.concat(selected_tag, " ") .. "`")

        Fzflua.resume(opts)
      end,
      desc = "select tag",
      header = "select tag",
    },
  }
end

local function opts_fzf(opts)
  return {
    winopts = opts.winopts,
    actions = opts.actions,
    fzf_opts = opts.fzf_opts,
  }
end

---@param contents table
---@param opts table
local function picker(contents, opts)
  opts = opts or {}

  Fzflua.fzf_exec(contents.tags, opts_fzf(opts))
end

---@param stat_name "search tags" | "insert tags"
---@param fn function
---@param opts? {last: boolean, title: string, use_plugin: boolean?}
function M.insert_tag(stat_name, fn, opts)
  opts = opts or {}

  -- if opts.last then
  --   __resume_picker(stat_name)
  --   return
  -- end

  if opts.use_plugin then
    vim.cmd "Org pick_set_tags"
  else
    local optsfzf = {
      winopts = { title = opts.title },
      actions = {
        ["default"] = function(selection)
          if selection == nil then
            return
          end

          local sel = selection[1]
          if not sel then
            return
          end

          vim.api.nvim_put({ sel }, "c", false, true)
          fn()
        end,
      },
    }
    local tags = lazy "org.tags"
    local counts, defined = {}, {}

    local function define(defs)
      for _, d in ipairs(defs or {}) do
        if type(d) == "table" and d.name and not d.name:match "^[{}]" then
          defined[d.name] = true
        end
      end
    end

    pcall(function()
      define(tags.option_definitions())
    end)

    for _, f in ipairs(lazy("org.files").agenda_files()) do
      pcall(function()
        define(f:tag_definitions())
      end)

      for _, t in ipairs(f.settings.filetags or {}) do
        counts[t] = (counts[t] or 0) + 1
      end

      for _, hl in ipairs(f.headlines) do
        for _, t in ipairs(hl.tags) do
          counts[t] = (counts[t] or 0) + 1
        end
      end
    end

    local names = {}
    for k in pairs(counts) do
      names[#names + 1] = k
    end
    for k in pairs(defined) do
      if not counts[k] then
        names[#names + 1] = k
      end
    end

    table.sort(names)
    local contents = cache_tags(stat_name)
    contents.tags = names

    if not contents.tags or #contents.tags == 0 then
      return
    end
    picker(contents, optsfzf)
  end
  fn()
end

---@param stat_name "search tags" | "insert tags"
---@param fn function
---@param opts? {last: boolean, title: string}
function M.match_tags(stat_name, fn, opts)
  opts = opts or {}

  selected_tag = {}

  if opts.last then
    __resume_picker(stat_name)
    return
  end

  local files = require "org.files"
  local sources = require "org.pickers.sources"
  local file_list = files.agenda_files_with_current()

  local ok_u, fzfluaUtils = pcall(require, "fzf-lua.utils")
  local ansi
  if ok_u and type(fzfluaUtils) == "table" and type(fzfluaUtils.ansi_from_hl) == "function" then
    ansi = function(hl, s)
      return (fzfluaUtils.ansi_from_hl(hl, s))
    end
  end

  local tag_items = sources.tag_items(sources.tag_list(file_list))

  local function line(item)
    if item.text then
      return item.text
    end
    local parts = {}
    for i, c in ipairs(item.display or {}) do
      parts[i] = c[1]
    end
    return table.concat(parts)
  end

  local function colored(item)
    local parts = {}
    for i, c in ipairs(item.display or { { line(item) } }) do
      local text = c[1]:gsub("[\t\n]", " ")
      parts[i] = ansi and c[2] and ansi(c[2], text) or text
    end
    return table.concat(parts)
  end

  local entries = {}
  for i, it in ipairs(tag_items) do
    entries[i] = i .. "\t" .. colored(it)
  end

  local contents = cache_tags(stat_name)
  contents.tags = entries
  contents.val = tag_items

  local fzfopts = {
    winopts = { title = opts.title },
    fzf_opts = {
      ["--ansi"] = true,
      ["--delimiter"] = "\t",
      ["--with-nth"] = "2..",
      -- ["--multi"] = spec.multi and true or false,
      -- ["--no-multi"] = not spec.multi and true or nil,
    },
    -- previewer = spec.preview and previewer(spec.items) or nil,
    actions = Mapping.open_tags(fn, contents),
  }
  picker(contents, fzfopts)
end

return M
