-- Storage for dual n-back. Pure Lua 5.1, no Defold API: the caller injects
-- save/load functions (tests: in-memory fakes; Defold: thin wrappers over
-- sys.save / sys.load). Aborts never reach this module; saves happen only
-- in the summary state, transactionally.

local M = {}

local SCHEMA_V = 1
local HISTORY_CAP = 12
local MODES = { 'dual', 'visual', 'audio' }

function M.defaults()
  return {
    v = SCHEMA_V,
    appearance = 'light',
    level = { dual = 2, visual = 2, audio = 2 },
    best = { dual = 2, visual = 2, audio = 2 },
    history = {},
    blocks = 0,
  }
end

-- Strict schema check: anything unexpected or incomplete resets to defaults.
-- We would rather forget an honest block than misread corrupt state.
local function valid(s)
  if type(s) ~= 'table' then return false end
  if s.v ~= SCHEMA_V then return false end
  if s.appearance ~= 'light' and s.appearance ~= 'dark' then return false end
  for _, mode in ipairs(MODES) do
    if type(s.level) ~= 'table' or type(s.level[mode]) ~= 'number' then return false end
    if type(s.best) ~= 'table' or type(s.best[mode]) ~= 'number' then return false end
  end
  if type(s.history) ~= 'table' or type(s.blocks) ~= 'number' then return false end
  return true
end

-- load_fn: zero-arg function returning the stored value (or nil)
function M.load(load_fn)
  local stored = load_fn()
  if not valid(stored) then return M.defaults() end
  -- normalize: copy through, fill nothing new (strict means strict)
  return {
    v = SCHEMA_V,
    appearance = stored.appearance,
    level = { dual = stored.level.dual, visual = stored.level.visual, audio = stored.level.audio },
    best = { dual = stored.best.dual, visual = stored.best.visual, audio = stored.best.audio },
    history = stored.history,
    blocks = stored.blocks,
  }
end

-- block = { d = 'YYYY-MM-DD', mode = 'dual'|'visual'|'audio', n = <level from>, level_to, acc_visual, acc_audio }
function M.record_block(state, block)
  state.history[#state.history + 1] = {
    d = block.d,
    mode = block.mode,
    n = block.n,
    level_to = block.level_to,
    acc_visual = block.acc_visual,
    acc_audio = block.acc_audio,
  }
  while #state.history > HISTORY_CAP do
    table.remove(state.history, 1)
  end
  state.level[block.mode] = block.level_to
  if block.level_to > (state.best[block.mode] or 2) then
    state.best[block.mode] = block.level_to
  end
  state.blocks = (state.blocks or 0) + 1
  return state
end

-- Marker only: the real abort guard in the gui_script never calls save at all.
function M.abort(state)
  return state
end

-- Stamps the schema version; the actual serialization is sys.save's job.
function M.serialize(state)
  state.v = SCHEMA_V
  return state
end

return M
