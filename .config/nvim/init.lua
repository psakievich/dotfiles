-- Clone 'mini.nvim' manually in a way that it gets managed by 'mini.deps'
local path_package = vim.fn.stdpath('data') .. '/site/'
local mini_path = path_package .. 'pack/deps/start/mini.nvim'
if not vim.loop.fs_stat(mini_path) then
  vim.cmd('echo "Installing `mini.nvim`" | redraw')
  local clone_cmd = {
    'git', 'clone', '--filter=blob:none',
    'https://github.com/nvim-mini/mini.nvim', mini_path
  }
  vim.fn.system(clone_cmd)
  vim.cmd('packadd mini.nvim | helptags ALL')
  vim.cmd('echo "Installed `mini.nvim`" | redraw')
end

-- Set up 'mini.deps' (customize to your liking)
require('mini.deps').setup({ path = { package = path_package } })

-- Use 'mini.deps'. `now()` and `later()` are helpers for a safe two-stage
-- startup and are optional.
local add, now, later = MiniDeps.add, MiniDeps.now, MiniDeps.later

local records_path = os.getenv("RECORDS_HOME") or "$HOME/records/"
tslangs = {
    'bash',
    'cmake',
    'make',
    'markdown',
    'lua',
    'git_config',
    'gitignore',
    'c',
    'cpp',
    'python',
    'yaml',
    'vimdoc',
  }
now(function()
  add({
    source = 'nvim-telescope/telescope.nvim',
    depends = { 'nvim-lua/plenary.nvim'},
  })
  add({
    source = 'nvim-telescope/telescope-ui-select.nvim',
    depends = { 'nvim-telescope/telescope.nvim'},
  })
  add({
    source = 'nvim-treesitter/nvim-treesitter',
    -- 'main' needs the tree-sitter CLI (>= 0.25) and a C compiler
    checkout = 'main',
    -- Perform action after every checkout
    hooks = { post_checkout = function() vim.cmd('TSUpdate') end },
  })
  add({
    source = 'neovim/nvim-lspconfig',
  })
  require('nvim-treesitter').install(tslangs)
  end)
later(function()
  add({
    source = "nvzone/typr",
    depends = {"nvzone/volt"},
  })
  add({
    source = "dautroc/nvim-flashcard",
  })
  require("flashcard").setup({
      decks_dir = vim.fn.expand(records_path .. "flashcard/decks"),
      new_cards_per_day = 20,
      picker = nil, -- nil=auto | "snacks" | "telescope" | "select" | function
      keymaps = {
        reveal = "<Space>",
        again = "1",
        hard = "2",
        good = "3",
        easy = "4",
        quit = "q",
      },
      window = { width = 0.5, height = 0.4, border = "rounded" },
  })
  add(
    {
      source = "Owen-Dechow/videre.nvim",
      depends = {
        "Owen-Dechow/graph_view_yaml_parser",
        "Owen-Dechow/graph_view_toml_parser",
      }
    }
  )

  local lang_patterns = {
    markdown_inline = {'markdown.json'}
  }
  local gen_loader = require('mini.snippets').gen_loader
  require('mini.snippets').setup({
    snippets = {
      gen_loader.from_lang({lang_patterns = lang_patterns}),
    },
  })
end)

-- This is your opts table
require("telescope").setup {
  defaults = {
    layout_config = {
      height = 50000,
      width = 50000,
      preview_width = 0.5,
    },
    mappings = {
      i = {
        ['<C-u>'] = false,
        ['<C-d>'] = false,
      },
    },
  },
  extensions = {
    ["ui-select"] = {
      require("telescope.themes").get_dropdown {
        -- even more opts
      }

      -- pseudo code / specification for writing custom displays, like the one
      -- for "codeactions"
      -- specific_opts = {
      --   [kind] = {
      --     make_indexed = function(items) -> indexed_items, width,
      --     make_displayer = function(widths) -> displayer
      --     make_display = function(displayer) -> function(e)
      --     make_ordinal = function(e) -> string
      --   },
      --   -- for example to disable the custom builtin "codeactions" display
      --      do the following
      --   codeactions = false,
      -- }
    }
  }
}

vim.api.nvim_create_autocmd('FileType', {
	-- parser names differ from filetypes (bash -> sh, git_config -> gitconfig)
	pattern = vim.iter(tslangs):map(vim.treesitter.language.get_filetypes):flatten():totable(),
	-- pcall: the parser may not be installed yet
	callback = function() pcall(vim.treesitter.start) end,
})

vim.lsp.enable({
    'pylsp',
    'clangd',
    'lua_ls',
    'marksman'
  })
vim.lsp.config['clangd'] = {
  cmd = {
    'clangd',
    '--background-index',
    '--clang-tidy',
    '--completion-style=detailed',
    '--header-insertion=never'
  },
  filetypes = { 'c', 'cpp' },
  root_markers = {
    '.clangd',
    '.clang-tidy',
    '.clang-format',
    'compile_commands.json',
    'compile_flags.txt',
    '.git'
  },
}
vim.lsp.config['lua_ls'] = {
  cmd = { 'lua-language-server' },
  filetypes = { 'lua' },
  root_markers = { '.luarc.json', '.luarc.jsonc', '.git' },
  settings = {
    Lua = {
      runtime = { version = 'LuaJIT' },
      diagnostics = { globals = { 'vim' } },
      workspace = { library = { vim.env.VIMRUNTIME } },
    },
  },
}
vim.lsp.config['pylsp'] = {
  cmd = {'pylsp'},
  filetypes = {'python'},
  root_markers = { ".git", "__init__.py"},
  plugins = {
    ruff = {
      enabled = true,
      formatEnabled = true,
    },
    pycodestyle = { enabled = false },
    pyflakes = { enabled = false },
    mccabe = { enabled = false },
    autopep8 = { enabled = false },
    yapf = { enabled = false },
  }
}
----------------------------------------
-- :help [anything]
-- <Ctrl>] to dive on help links in neovim

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.o.shiftwidth = 2
vim.o.tabstop = 2
vim.o.softtabstop = 2
vim.o.expandtab = true
vim.o.smartindent = true
vim.o.winborder = "rounded"
vim.o.splitbelow = true
vim.o.splitright = true

vim.o.swapfile = false
vim.o.mouse = 'a'
vim.o.undofile = true

vim.o.relativenumber = true
vim.o.number = true
vim.o.wrap = false
vim.o.cursorline = true
vim.o.signcolumn = "yes"
vim.o.colorcolumn = "100"
vim.o.errorbells = false

-- menu completion, wildmenu defaults to on/true, but putting here so I recall what it does
vim.o.wildmenu = true
vim.o.wildmode = "longest:full,full"

-- move lines
vim.keymap.set("n", "<C-k>", ":m -2<CR>", {desc="Move line down"})
vim.keymap.set("n", "<C-j>", ":m +1<CR>", {desc="Move line up"})
vim.keymap.set("v", "<C-k>", ":m '<-2<CR>gv", {desc="Move line down"})
vim.keymap.set("v", "<C-j>", ":m '>+1<CR>gv", {desc="Move line up"})

-- Performance
vim.o.updatetime = 250
vim.o.timeoutlen = 300

-- Search
vim.o.hlsearch = true
vim.o.incsearch = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.completeopt = "fuzzy,menuone,preview"

-- builtin colors is one less plugin to deal with
-- my favs are [ retrobox | unokai ]
vim.cmd.colorscheme("unokai")

vim.keymap.set("n", "<Leader>er", "<cmd>edit $MYVIMRC<CR>", { desc = "Edit Neovim config" })
vim.keymap.set("n", "<Leader>sr", "<cmd>so $MYVIMRC<CR>", { desc = "Source Neovim config"})
vim.keymap.set("n", "<Leader>w", ":w<CR>", {desc = "Save buffer quickly", noremap=true})
vim.keymap.set("n", "<Leader>q", ":q<CR>", {desc = "Quit buffer quickly", noremap=true})
vim.keymap.set("n", "<Leader>d", ":d<CR>", {desc = "Delete buffer quickly", noremap=true})
vim.keymap.set("n", "<Leader>W", ":w!<CR>", {desc = "Force save buffer quickly", noremap=true})
vim.keymap.set("n", "<Leader>Q", ":q!<CR>", {desc = "Force quit buffer quickly", noremap=true})
vim.keymap.set("n", "<Leader>D", ":d!<CR>", {desc = "Force delete buffer quickly", noremap=true})

vim.keymap.set({"n", "t", "i"}, "<C-Space>", "<C-\\><C-n>", {desc = "Quick ESC", noremap=true})

-- Close floating windows with <Esc> in normal mode (telescope-style).
-- nvim_win_get_config(0).relative is non-empty only for floating windows,
-- so this is a no-op in regular splits/tabs.
vim.keymap.set("n", "<Esc>", function()
  if vim.api.nvim_win_get_config(0).relative ~= "" then
    vim.api.nvim_win_close(0, true)
  end
end, { desc = "Close floating window" })

-- keymaps for the terminal
-- I like <C-W>... well not really... but also yes.
vim.keymap.set("t", "<C-W>j", "<C-\\><C-n><C-w>j", {noremap=true})
vim.keymap.set("t", "<C-W>k", "<C-\\><C-n><C-w>k", {noremap=true})
vim.keymap.set("t", "<C-W>h", "<C-\\><C-n><C-w>h", {noremap=true})
vim.keymap.set("t", "<C-W>l", "<C-\\><C-n><C-w>l", {noremap=true})

vim.keymap.set("n", "<Leader>lf", vim.lsp.buf.format, {desc = "Format current buffer"})
vim.keymap.set("n", "<Leader>la", vim.lsp.buf.code_action, {desc = "LSP code action (includes, fixes)"})
vim.keymap.set("n", "<Leader>lh", vim.diagnostic.open_float, {desc = "LSP see diagnostic"})

require("telescope").load_extension("ui-select")
local function telescope_live_grep_open_files()
  require('telescope.builtin').live_grep {
    grep_open_files = true,
    prompt_title = 'Live Grep in Open Files',
  }
end
vim.keymap.set('n', '<leader>s/', telescope_live_grep_open_files, { desc = '[S]earch [/] in Open Files' })
vim.keymap.set('n', '<leader>ss', require('telescope.builtin').builtin, { desc = '[S]earch [S]elect Telescope' })
vim.keymap.set('n', '<leader>gf', require('telescope.builtin').git_files, { desc = 'Search [G]it [F]iles' })
vim.keymap.set('n', '<leader>sf', require('telescope.builtin').find_files, { desc = '[S]earch [F]iles' })
vim.keymap.set('n', '<leader>sh', require('telescope.builtin').help_tags, { desc = '[S]earch [H]elp' })
vim.keymap.set('n', '<leader>sw', require('telescope.builtin').grep_string, { desc = '[S]earch current [W]ord' })
vim.keymap.set('n', '<leader>sg', require('telescope.builtin').live_grep, { desc = '[S]earch by [G]rep' })
vim.keymap.set('n', '<leader>sd', require('telescope.builtin').diagnostics, { desc = '[S]earch [D]iagnostics' })
vim.keymap.set('n', '<leader>sr', require('telescope.builtin').resume, { desc = '[S]earch [R]esume' })
vim.keymap.set('n', '<leader>sb', require('telescope.builtin').buffers, { desc = '[S]earch [Bbuffers' })

--------------------------------------------------
-- hooks for switching modes from personal dev to pairing and back
develop_mode = function()
  vim.wo.relativenumber = true
  vim.wo.number = true
  vim.wo.cursorline = true
  vim.wo.cursorcolumn = false
end
vim.api.nvim_create_user_command("ModeDev", "lua develop_mode()", {})
--
pairing_mode = function()
  vim.wo.relativenumber = false
  vim.wo.number = true
  vim.wo.cursorline = true
  vim.wo.cursorcolumn = true
end vim.api.nvim_create_user_command("ModePair", "lua pairing_mode()", {})
--
blank_mode = function()
  vim.wo.relativenumber = false
  vim.wo.number = false
  vim.wo.cursorline = false
  vim.wo.cursorcolumn = false
end
vim.api.nvim_create_user_command("ModeBlank", "lua blank_mode()", {})

--------------------------------------------------
-- Folding
fold_ts = function()
  vim.wo.foldmethod = "expr"
  vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
  vim.wo.foldenable = true
  vim.wo.foldlevel = 99
end
vim.api.nvim_create_user_command("FoldTS", "lua fold_ts()", {})

fold_lsp = function()
  vim.wo.foldmethod = "expr"
  vim.wo.foldexpr = "v:lua.vim.lsp.foldexpr()"
  vim.wo.foldenable = true
  vim.wo.foldlevel = 99
end
vim.api.nvim_create_user_command("FoldLSP", "lua fold_lsp()", {})

--------------------------------------------------
-- Markdown & Records
-- Snippets loaded via mini.snippets from snippets/markdown.json
-- User commands below handle dynamic date injection
--------------------------------------------------

local function open_floating_buf(bufnr, title)
  local width = math.floor(vim.o.columns * 0.85)
  local height = math.floor(vim.o.lines * 0.85)
  return vim.api.nvim_open_win(bufnr, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    border = "rounded",
    title = title and (" " .. title .. " ") or nil,
    title_pos = title and "center" or nil,
  })
end

local function open_floating(file)
  local bufnr = vim.fn.bufadd(file)
  vim.fn.bufload(bufnr)
  open_floating_buf(bufnr, vim.fn.fnamemodify(file, ":t"))
end

local open_cmds = { h = "split", v = "vsplit", t = "tabnew ", e = "e" }

-- fold by markdown heading level: '# x' starts at 1 '## x' level 2 etc
function _G.md_heading_foldexpr()
  local hashes = vim.fn.getline(vim.v.lnum):match("^(#+)%s")
  return hashes and (">" .. #hashes) or "="
end

-- goals view: fold every month and week except the current ones
-- headings come from SetGoalsMonth / SetGoalsWeek:
--   ## Month Goals: YYYY-MM
--   ### Weekly Goals: YYYY-MM (Week NN)
local function goals_folds()
  -- [0][0]: local to this buffer in this window, so the next file opened
  -- in the window doesn't inherit heading folds
  local wo = vim.wo[0][0]
  wo.foldmethod = "expr"
  wo.foldexpr = "v:lua.md_heading_foldexpr()"
  wo.foldenable = true
  wo.foldlevel = 99
  vim.cmd("normal! zX")

  local month_now = os.date("%Y-%m")
  local year_now, week_now = os.date("%Y"), tonumber(os.date("%V"))
  local months, weeks, cur_month, cur_week = {}, {}, nil, nil
  for lnum, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local month = line:match("^## Month Goals: (%d+%-%d+)")
    if month then
      table.insert(months, lnum)
      if month == month_now then cur_month = lnum end
    end
    local year, week = line:match("^### Weekly Goals: (%d+)%-%d+ %(Week (%d+)%)")
    if year then
      table.insert(weeks, lnum)
      -- same calendar year and ISO week; the last match wins
      if year == year_now and tonumber(week) == week_now then cur_week = lnum end
    end
  end
  cur_month = cur_month or months[#months]
  cur_week = cur_week or weeks[#weeks]

  -- close inner (week) folds first, then months
  for _, group in ipairs({ { weeks, cur_week }, { months, cur_month } }) do
    for _, lnum in ipairs(group[1]) do
      if lnum ~= group[2] then vim.cmd(lnum .. "foldclose") end
    end
  end
end

local function user_records(file_name, split)
  local file = vim.fn.expand(records_path .. file_name)
  local cmd = open_cmds[split]
  if cmd then
    vim.cmd(cmd .. " " .. file)
  else
    open_floating(file)
  end
  if file_name == "goals.md" then goals_folds() end
  vim.cmd(":normal G$zz")
end

local split_suffixes = { S = "h", V = "v", T = "t", E = "e" }

local function register_open_commands(Name, fn)
  vim.api.nvim_create_user_command(Name, function(o) fn(o.args ~= "" and o.args or nil) end, { nargs = "?" })
  for suffix, key in pairs(split_suffixes) do
    vim.api.nvim_create_user_command(Name..suffix, function() fn(key) end, {})
  end
end

local records = {
  notes = "notes.md",
  goals = "goals.md",
  todo  = "todo.md",
  workout = "workout.md",
}

for name, file_name in pairs(records) do
  local Name = name:sub(1,1):upper() .. name:sub(2)
  register_open_commands(Name, function(split) user_records(file_name, split) end)
end


vim.api.nvim_create_user_command(
  "NewNote",
  function()
    vim.cmd("Notes")
    local date_str = vim.fn.strftime('%Y-%m-%d %H:%M:%S')
    vim.api.nvim_put(
    {
      "",
      "## " .. date_str,
      ""
    }, "l", true, true)
  end,
  {}
)
vim.keymap.set('n', '<Leader>nn', function() vim.cmd('NewNote') end, {})

-- generic tool for injecting date time string blocks
local function date_injection(cmd, prefix, time_code, offset)
  vim.cmd(cmd)
  local offset = offset or 0
  local date_str = vim.fn.strftime(time_code, os.time() + offset)
  vim.api.nvim_put(
    {
      "",
      prefix .. date_str,
      ""
    }, "l", true, true)
end

local function register_date_inj_cmds(Name)
  vim.api.nvim_create_user_command("Set" .. Name .. "Day",      function() date_injection(Name .. 'E', "#### Day: ", '%Y-%m-%d (%a)') end, {})
  vim.api.nvim_create_user_command("Set" .. Name .. "Week",     function() date_injection(Name .. 'E', "### Week: ", '%Y-%m (Week %V)') end, {})
  vim.api.nvim_create_user_command("Set" .. Name .. "Month",    function() date_injection(Name .. 'E', "## Month: ", '%Y-%m') end, {})
  vim.api.nvim_create_user_command("Set" .. Name .. "Year",     function() date_injection(Name .. 'E', "# Year: ", '%Y') end, {})
  vim.api.nvim_create_user_command("Set" .. Name .. "Tomorrow", function() date_injection(Name .. 'E', "#### Day: ", '%Y-%m-%d (%a)', 86400) end, {})
end

register_date_inj_cmds("Workout")
register_date_inj_cmds("Goals")

-- :Journal [days_ago] runs bin/journal.sh with EDITOR=echo so the script
-- prepares the entry and prints its path, then opens it in this nvim
local journal_sh = vim.fn.fnamemodify(vim.fn.resolve(vim.fn.stdpath("config")), ":h:h") .. "/bin/journal.sh"
vim.api.nvim_create_user_command(
  "Journal",
  function(o)
    local cmd = { journal_sh }
    if o.args ~= "" then table.insert(cmd, o.args) end
    local res = vim.system(cmd, { text = true, env = { EDITOR = "echo" } }):wait()
    if res.code ~= 0 then
      vim.notify("journal.sh failed: " .. (res.stderr or ""), vim.log.levels.ERROR)
      return
    end
    vim.cmd.edit(vim.fn.fnameescape(vim.trim(res.stdout)))
  end,
  { nargs = "?" }
)

--------------------------------------------------
-- Named Terminals (shell + AI agents)
-- Commands: Claude, ClaudeSplit, ClaudeVSplit, ClaudeTab, ClaudeHere
--           Shell, ShellSplit, ShellVSplit, ShellTab, ShellHere
-- Configure via env vars: DOT_TERMINAL_CLAUDE, DOT_TERMINAL_SHELL, ...
-- Set default agent: DOT_AI_AGENT=claude
--------------------------------------------------
local terminals = {
  aider  = "aider",
  claude = "claude",
  codex  = "codex",
  cursor = "cursor",
  shell  = vim.env.SHELL or "zsh",
}

local function get_terminal_cmd(name)
  return vim.env["DOT_TERMINAL_" .. name:upper()] or terminals[name] or name
end

local function find_terminal_buf(name)
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(bufnr) then
      local ok, val = pcall(vim.api.nvim_buf_get_var, bufnr, 'terminal_name')
      if ok and val == name then return bufnr end
    end
  end
end

local function show_buf(split, bufnr, title)
  if split == "h" then vim.cmd("split"); vim.api.nvim_set_current_buf(bufnr)
  elseif split == "v" then vim.cmd("vsplit"); vim.api.nvim_set_current_buf(bufnr)
  elseif split == "t" then vim.cmd("tabnew"); vim.api.nvim_set_current_buf(bufnr)
  elseif split == "e" then vim.api.nvim_set_current_buf(bufnr)
  else open_floating_buf(bufnr, title) end
end

local function open_terminal(name, split, buf_name)
  buf_name = buf_name or name
  local existing = find_terminal_buf(buf_name)
  if existing then
    local win = vim.fn.bufwinid(existing)
    if win ~= -1 then
      vim.api.nvim_set_current_win(win)
    else
      show_buf(split, existing, buf_name)
    end
  else
    if split == "h" then vim.cmd("split")
    elseif split == "v" then vim.cmd("vsplit")
    elseif split == "t" then vim.cmd("tabnew")
    elseif split == "e" then -- stay in current window
    else
      local scratch = vim.api.nvim_create_buf(false, true)
      vim.bo[scratch].bufhidden = "wipe"
      open_floating_buf(scratch, buf_name)
    end
    vim.cmd("terminal " .. get_terminal_cmd(name))
    vim.b.terminal_name = buf_name
    vim.cmd("file " .. vim.fn.fnameescape(buf_name))
  end
  vim.cmd("startinsert")
end

-- a named session is scoped to its agent (":Claude work" -> buffer "claude:work")
-- so the same session name under two agents opens two terminals
local function scoped(name, buf_name)
  return buf_name and (name .. ":" .. buf_name) or nil
end

local function register_terminal_commands(Name, get_name)
  vim.api.nvim_create_user_command(Name, function(o)
    local split, buf_name = o.fargs[1], o.fargs[2]
    if split and not buf_name and not open_cmds[split] then
      split, buf_name = nil, split
    end
    local name = get_name()
    open_terminal(name, split, scoped(name, buf_name))
  end, { nargs = "*" })
  for suffix, key in pairs(split_suffixes) do
    vim.api.nvim_create_user_command(Name .. suffix, function(o)
      local name = get_name()
      open_terminal(name, key, scoped(name, o.fargs[1]))
    end, { nargs = "?" })
  end
end

for name in pairs(terminals) do
  local Name = name:sub(1,1):upper() .. name:sub(2)
  register_terminal_commands(Name, function() return name end)
end

register_terminal_commands("AiAgent", function() return vim.env.DOT_AI_AGENT or "claude" end)
