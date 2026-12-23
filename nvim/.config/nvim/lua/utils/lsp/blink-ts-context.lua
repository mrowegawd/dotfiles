local M = {}

local function safe_parser(bufnr)
  local ok, parser = pcall(vim.treesitter.get_parser, bufnr)
  return ok and parser or nil
end

local function find_ancestor(node, pred)
  while node do
    if pred(node) then
      return node
    end
    node = node:parent()
  end
end

local function type_matches(node, patterns)
  local t = node:type()
  for _, p in ipairs(patterns) do
    if t:match(p) then
      return true
    end
  end
  return false
end

-- ---- Node classifiers -------------------------------------------------------

local function is_function_node(node)
  return type_matches(node, {
    "function_definition",
    "function_declaration",
    "function_item",
    "method_declaration",
    "method_definition",
    "func_literal",
    "arrow_function",
    "lambda",
    "closure_expression",
    "method",
    "function_expression",
  })
end

local function is_struct_literal(node)
  return type_matches(node, {
    "composite_literal",
    "struct_expression",
    "struct_initializer",
    "initializer_list",
    "table_constructor",
  })
end

local function is_type_context(node)
  return type_matches(node, {
    "type_annotation",
    "type_identifier",
    "type_name",
    "type_argument",
    "type_parameter",
    "type_parameters",
    "type_arguments",
    "generic_type",
    "qualified_type",
    "type",
  })
end

local function is_import_context(node)
  return type_matches(node, {
    "import_statement",
    "import_declaration",
    "import_from_statement",
    "import_spec",
    "use_declaration",
    "using_declaration",
    "include_directive",
    "include_statement",
  })
end

local function is_call_argument(node)
  return type_matches(node, { "argument_list", "arguments", "argument" })
end

local function is_for_header(node)
  return type_matches(node, {
    "for_statement",
    "for_in_statement",
    "for_loop",
    "for_expression",
  })
end

-- ---- Positional checks ------------------------------------------------------

-- Apakah cursor di posisi KEY pada `{ key = value }` / `key: value`.
local function is_table_key(node)
  local parent = node:parent()
  if not parent then
    return false
  end
  if
    not type_matches(parent, {
      "pair",
      "field_initializer",
      "key_value_pair",
      "field",
      "entry",
    })
  then
    return false
  end

  local start_row = parent:range()
  local line = vim.api.nvim_buf_get_lines(0, start_row, start_row + 1, false)[1]
  if not line then
    return false
  end

  local eq_pos = line:find("[=:]", 1)
  if not eq_pos then
    return false
  end

  local cursor = vim.api.nvim_win_get_cursor(0)
  return cursor[2] < eq_pos
end

-- Apakah cursor di RHS `=` (setelah tanda `=`).
local function is_assignment_rhs(node)
  local parent = node:parent()
  if not parent then
    return false
  end
  if
    not type_matches(parent, {
      "assignment",
      "assignment_statement",
      "variable_declaration",
      "initializer",
      "short_var_declaration",
    })
  then
    return false
  end

  local start_row = parent:range()
  local line = vim.api.nvim_buf_get_lines(0, start_row, start_row + 1, false)[1]
  if not line then
    return false
  end

  local eq_pos = line:find("=", 1, true)
  if not eq_pos then
    return false
  end

  local cursor = vim.api.nvim_win_get_cursor(0)
  return cursor[2] > eq_pos
end

-- ---- Identifier collectors --------------------------------------------------

local function collect_identifiers(node, set)
  if type_matches(node, { "identifier", "variable_name", "pattern" }) then
    local text = vim.treesitter.get_node_text(node, 0)
    if text then
      set[text] = true
    end
  end
  for child in node:iter_children() do
    collect_identifiers(child, set)
  end
end

local function get_params(func_node)
  local params = {}

  for _, p in ipairs(func_node:field "parameters" or {}) do
    collect_identifiers(p, params)
  end

  for child in func_node:iter_children() do
    if type_matches(child, { "parameter", "parameter_list", "formal_parameters" }) then
      collect_identifiers(child, params)
    end
  end

  return params
end

-- Variable yang dideklarasi di dalam function ini (bukan parameter).
local function get_locals(func_node)
  local locals = {}

  local function walk(node)
    if
      type_matches(node, {
        "variable_declaration",
        "local_variable_declaration",
        "let_declaration",
        "const_declaration",
        "short_var_declaration",
        "lexical_declaration",
        "var_declaration",
      })
    then
      -- Ambil child pertama (LHS) saja.
      for child in node:iter_children() do
        collect_identifiers(child, locals)
        break
      end
    end

    for child in node:iter_children() do
      walk(child)
    end
  end

  walk(func_node)
  return locals
end

-- ---- Public API -------------------------------------------------------------

---@return table|nil
function M.get()
  local bufnr = vim.api.nvim_get_current_buf()
  local parser = safe_parser(bufnr)
  if not parser then
    return nil
  end

  local cursor = vim.api.nvim_win_get_cursor(0)
  local row, col = cursor[1] - 1, cursor[2]

  local ok, trees = pcall(parser.parse, parser)

  if not trees or not ok or not trees[1] then
    return nil
  end

  local root = trees[1]:root()
  local node = root:named_descendant_for_range(row, col, row, col)
  if not node then
    return nil
  end

  local line = vim.api.nvim_get_current_line()
  local before = line:sub(1, col)
  local after_member_access = before:match "[.:]%w*$" ~= nil or before:match "->%w*$" ~= nil

  local func = find_ancestor(node, is_function_node)
  local params, locals = {}, {}
  if func then
    params = get_params(func)
    locals = get_locals(func)
  end

  return {
    inside_function = func ~= nil,
    params = params,
    locals = locals,
    struct_literal = find_ancestor(node, is_struct_literal) ~= nil,
    after_member_access = after_member_access,
    type_context = find_ancestor(node, is_type_context) ~= nil,
    import_context = find_ancestor(node, is_import_context) ~= nil,
    call_argument = find_ancestor(node, is_call_argument) ~= nil,
    table_key = is_table_key(node),
    assignment_rhs = is_assignment_rhs(node),
    for_header = find_ancestor(node, is_for_header) ~= nil,
  }
end

return M
