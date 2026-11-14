-- core protocol tests — run with: luajit tests/core_test.lua
-- Pure Lua 5.1, no dependencies. The module under test: modules/core.lua

package.path = package.path .. ';./modules/?.lua'

local M = require('core')

local passed, failed = 0, 0
local failures = {}
local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then
    passed = passed + 1
    print('ok — ' .. name)
  else
    failed = failed + 1
    failures[#failures + 1] = name .. ': ' .. tostring(err)
    print('FAIL — ' .. name .. ' — ' .. tostring(err))
  end
end
local function eq(a, b, msg)
  if a ~= b then error((msg or 'not equal') .. ' (got ' .. tostring(a) .. ', want ' .. tostring(b) .. ')', 2) end
end
local function truthy(v, msg)
  if not v then error(msg or 'expected truthy', 2) end
end

-- spec: 25 trials, 5 warmup (index < 5) + 20 scored
local TRIALS, WARMUP, SCORED_START, scored, n_back = 25, 5, 5, 20, 2

local function match_count(gen, modality)
  local n = 0
  for i = SCORED_START, TRIALS - 1 do
    local t = M.trial_at(gen, i)
    if (modality == 'visual' and t.is_match_visual) or (modality == 'audio' and t.is_match_audio) then
      n = n + 1
    end
  end
  return n
end

test('generation is reproducible under the same seed', function()
  local a = M.generate(1234, 'dual', 2)
  local b = M.generate(1234, 'dual', 2)
  for i = 0, TRIALS - 1 do
    local ta, tb = M.trial_at(a, i), M.trial_at(b, i)
    eq(ta.visual, tb.visual, 'visual stimulus differs at ' .. i)
    eq(ta.audio, tb.audio, 'audio stimulus differs at ' .. i)
    eq(ta.is_match_visual, tb.is_match_visual, 'visual match flag differs at ' .. i)
    eq(ta.is_match_audio, tb.is_match_audio, 'audio match flag differs at ' .. i)
  end
end)

test('different seeds produce different sequences', function()
  local a, b = M.generate(1, 'dual', 2), M.generate(2, 'dual', 2)
  local same = 0
  for i = 0, TRIALS - 1 do
    local ta, tb = M.trial_at(a, i), M.trial_at(b, i)
    if ta.visual == tb.visual and ta.audio == tb.audio then same = same + 1 end
  end
  truthy(same < TRIALS, 'sequences identical under different seeds')
end)

test('match count is 4..6 per stream over 20 scored trials (200 seeds)', function()
  for seed = 1, 200 do
    local gen = M.generate(seed, 'dual', 2)
    local vc, ac = match_count(gen, 'visual'), match_count(gen, 'audio')
    truthy(vc >= 4 and vc <= 6, ('visual count %d out of range, seed %d'):format(vc, seed))
    truthy(ac >= 4 and ac <= 6, ('audio count %d out of range, seed %d'):format(ac, seed))
  end
end)

test('every match equals the n-back stimulus in its stream', function()
  for seed = 1, 50 do
    local gen = M.generate(seed, 'dual', 3)
    for i = 0, TRIALS - 1 do
      local t = M.trial_at(gen, i)
      if i >= 3 then
        local prev = M.trial_at(gen, i - 3)
        if t.is_match_visual then eq(t.visual, prev.visual, 'visual match mismatch') end
        if t.is_match_audio then eq(t.audio, prev.audio, 'audio match mismatch') end
      end
    end
  end
end)

test('warmup trials are flagged warmup, scored are not', function()
  local gen = M.generate(7, 'dual', 2)
  for i = 0, WARMUP - 1 do truthy(M.trial_at(gen, i).warmup, 'index ' .. i .. ' not warmup') end
  for i = WARMUP, TRIALS - 1 do eq(M.trial_at(gen, i).warmup, false, 'index ' .. i .. ' flagged warmup') end
end)

test('warmup responses do not affect accuracy', function()
  local gen = M.generate(99, 'dual', 2)
  local function run(press_warmup)
    local s = M.new('dual', 2, 99)
    for i = WARMUP, TRIALS - 1 do
      M.score_trial(s, i, { audio = true, visual = true })
    end
    if press_warmup then
      for i = 0, WARMUP - 1 do
        M.score_trial(s, i, { audio = true, visual = true })
      end
    end
    return M.finalize(s)
  end
  local a, b = run(false), run(true)
  eq(a.visual.accuracy, b.visual.accuracy, 'visual accuracy changed with warmup presses')
  eq(a.audio.accuracy, b.audio.accuracy, 'audio accuracy changed with warmup presses')
end)

test('all-wrong block ends in level down (0% accuracy)', function()
  local s = M.new('dual', 2, 123)
  local gen = s.gen
  for i = SCORED_START, TRIALS - 1 do
    local t = M.trial_at(gen, i)
    -- per modality: miss on matches (no press), false alarm on non-matches (press)
    M.score_trial(s, i, { visual = not t.is_match_visual, audio = not t.is_match_audio })
  end
  local r = M.finalize(s)
  eq(r.visual.accuracy, 0, 'visual not 0')
  eq(r.audio.accuracy, 0, 'audio not 0')
  eq(M.adapt(r.visual.accuracy, r.audio.accuracy, 'dual'), 'down', 'adapt should be down')
end)

test('fa-heavy block (press everything) ends in level down', function()
  local s = M.new('dual', 2, 321)
  for i = SCORED_START, TRIALS - 1 do
    M.score_trial(s, i, { audio = true, visual = true })
  end
  local r = M.finalize(s)
  eq(M.adapt(r.visual.accuracy, r.audio.accuracy, 'dual'), 'down', 'adapt should be down')
end)

test('both modalities >= 0.8 ends in level up', function()
  eq(M.adapt(0.8, 0.95, 'dual'), 'up', 'dual up')
  eq(M.adapt(0.8, 0.8, 'dual'), 'up', 'exact boundary up')
  eq(M.adapt(0.9, 0.9, 'visual'), 'up', 'single mode up')
  eq(M.adapt(0.9, 0.9, 'audio'), 'up', 'single mode up')
end)

test('adaptation boundary 0.79 is hold, 0.80 is up, 0.50 is down, 0.51 is hold', function()
  eq(M.adapt(0.79, 0.9, 'dual'), 'hold', '0.79 not hold')
  eq(M.adapt(0.80, 0.9, 'dual'), 'up', '0.80 not up')
  eq(M.adapt(0.50, 0.9, 'dual'), 'down', '0.50 not down')
  eq(M.adapt(0.51, 0.9, 'dual'), 'hold', '0.51 not hold')
  -- either modality <= 0.5 forces down even if the other is perfect
  eq(M.adapt(1.0, 0.45, 'dual'), 'down', 'low modality did not force down')
  -- single modes judge on their one modality only
  eq(M.adapt(0.9, 0.0, 'visual'), 'up', 'visual mode judged audio')
  eq(M.adapt(0.0, 0.9, 'audio'), 'up', 'audio mode judged visual')
  eq(M.adapt(0.4, 1.0, 'visual'), 'down', 'visual mode not down')
  eq(M.adapt(1.0, 0.4, 'audio'), 'down', 'audio mode not down')
end)

test('hits, misses, false alarms and correct rejections sum to 20 per modality', function()
  local s = M.new('dual', 2, 777)
  for i = SCORED_START, TRIALS - 1 do
    M.score_trial(s, i, { audio = (i % 2 == 0), visual = (i % 3 == 0) })
  end
  local r = M.finalize(s)
  for _, m in ipairs({ 'visual', 'audio' }) do
    local x = r[m]
    eq(x.hits + x.misses + x.fa + x.cr, 20, m .. ' counts do not sum to 20')
  end
end)

test('level_delta applies clamp 1..9', function()
  eq(M.level_delta({ combined = 0.95, visual = { accuracy = 0.95 }, audio = { accuracy = 0.95 } }, 9, 'dual'), 9, 'up clamp at 9')
  eq(M.level_delta({ combined = 0.1, visual = { accuracy = 0.1 }, audio = { accuracy = 0.1 } }, 1, 'dual'), 1, 'down clamp at 1')
  eq(M.level_delta({ combined = 0.95, visual = { accuracy = 0.95 }, audio = { accuracy = 0.95 } }, 2, 'dual'), 3, 'level 2 -> 3')
  eq(M.level_delta({ combined = 0.7, visual = { accuracy = 0.7 }, audio = { accuracy = 0.7 } }, 4, 'dual'), 4, 'hold at 4')
end)

test('single-mode finalize reports the judging modality only', function()
  local s = M.new('visual', 2, 55)
  for i = SCORED_START, TRIALS - 1 do
    M.score_trial(s, i, { visual = true })
  end
  local r = M.finalize(s)
  eq(r.audio, nil, 'audio stats leaked into visual-only mode')
  truthy(type(r.visual.accuracy) == 'number', 'visual accuracy missing')
end)

print(('\n%d passed, %d failed'):format(passed, failed))
if failed > 0 then os.exit(1) end
