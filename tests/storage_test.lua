-- storage module tests — run with: luajit tests/storage_test.lua
-- Injects fake save/load functions; the Defold wrapper (sys.save/sys.load)
-- lives in the gui_script, not here.

package.path = package.path .. ';./modules/?.lua'

local M = require('storage')

local passed, failed = 0, 0
local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    print('ok — ' .. name)
  else
    failed = failed + 1
    print('FAIL — ' .. name .. ' — ' .. tostring(err))
  end
end
local function eq(a, b, msg)
  if a ~= b then error(((msg or 'not equal') .. ' (got %s, want %s)'):format(tostring(a), tostring(b)), 2) end
end
local function truthy(v, msg)
  if not v then error(msg or 'expected truthy', 2) end
end
local function deepcopy(t)
  if type(t) ~= 'table' then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = deepcopy(v) end
  return out
end
-- in-memory fake: save_fn(t) stores; load_fn() returns it (nil before first save)
local function fake_store()
  local cell
  return cell,
    function() return deepcopy(cell) end,
    function(t) cell = deepcopy(t) return true end
end

test('defaults when nothing stored', function()
  local s = M.load(function() return nil end)
  eq(s.v, 1, 'v')
  eq(s.appearance, 'light', 'appearance')
  eq(s.level.dual, 2, 'level.dual')
  eq(s.best.dual, 2, 'best.dual')
  eq(#s.history, 0, 'history empty')
  eq(s.blocks, 0, 'blocks counter')
end)

test('corrupt or wrong-version data returns defaults', function()
  local cases = {
    'garbage string',
    42,
    { v = 999, appearance = 'dark', level = { dual = 5 } },
    { v = 1 }, -- incomplete
    { v = 1, appearance = 'light', level = { dual = 2 }, best = { dual = 2 } }, -- missing history
  }
  for i, stored in ipairs(cases) do
    local s = M.load(function() return deepcopy(stored) end)
    eq(s.v, 1, 'case ' .. i .. ': v')
    eq(s.level.dual, 2, 'case ' .. i .. ': level reset')
    eq(s.blocks, 0, 'case ' .. i .. ': blocks reset')
    eq(#s.history, 0, 'case ' .. i .. ': history reset')
  end
end)

test('history appends and caps at 12 (oldest evicted)', function()
  local s = M.defaults()
  for i = 1, 15 do
    M.record_block(s, { d = ('2026-11-%02d'):format(i), mode = 'dual', n = 2, level_to = 2, acc_visual = 0.7, acc_audio = 0.7 })
  end
  eq(#s.history, 12, 'history length')
  eq(s.history[1].d, '2026-11-04', 'oldest row evicted')
  eq(s.history[12].d, '2026-11-15', 'newest row kept')
end)

test('best updates only when the level rises', function()
  local s = M.defaults()
  M.record_block(s, { d = '2026-11-14', mode = 'dual', n = 2, level_to = 3, acc_visual = 0.9, acc_audio = 0.9 })
  eq(s.best.dual, 3, 'best after rise')
  M.record_block(s, { d = '2026-11-14', mode = 'dual', n = 3, level_to = 2, acc_visual = 0.3, acc_audio = 0.3 })
  eq(s.best.dual, 3, 'best unchanged after drop')
  eq(s.level.dual, 2, 'current level does move')
end)

test('record_block increments blocks and sets the mode level', function()
  local s = M.defaults()
  M.record_block(s, { d = '2026-11-14', mode = 'audio', n = 2, level_to = 4, acc_visual = 0.8, acc_audio = 0.9 })
  eq(s.blocks, 1, 'blocks')
  eq(s.level.audio, 4, 'level.audio')
  eq(s.level.dual, 2, 'level.dual untouched')
  eq(s.best.audio, 4, 'best.audio')
end)

test('load after record round-trips', function()
  local _, load_fn, save_fn = fake_store()
  local s1 = M.load(load_fn)
  M.record_block(s1, { d = '2026-11-14', mode = 'dual', n = 2, level_to = 3, acc_visual = 0.9, acc_audio = 0.8 })
  save_fn(s1)
  local s2 = M.load(load_fn)
  eq(s2.blocks, 1, 'blocks round-trip')
  eq(s2.level.dual, 3, 'level round-trip')
  eq(s2.best.dual, 3, 'best round-trip')
  eq(#s2.history, 1, 'history round-trip')
  eq(s2.history[1].mode, 'dual', 'history row mode')
end)

test('serialize stamps schema version 1', function()
  local s = M.defaults()
  s.v = 99
  local out = M.serialize(s)
  eq(out.v, 1, 'v stamped back to 1')
end)

print(('\n%d passed, %d failed'):format(passed, failed))
if failed > 0 then os.exit(1) end
