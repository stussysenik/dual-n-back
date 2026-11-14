-- dual n-back protocol core. Pure Lua 5.1, no Defold API, no dependencies.
-- Sequence generation, scoring, adaptation. Seeded LCG per the design spec;
-- the same seed produces the same block on every run.

local M = {}

local TRIALS = 25
local WARMUP = 5
local SCORED_START = 5
local SCORED_COUNT = TRIALS - SCORED_START
local LETTERS = { 'C', 'H', 'K', 'L', 'Q', 'R', 'S', 'T' }
local MOD_BITS = 4294967296
local LCG_A, LCG_C = 1664525, 1013904223
local MAX_REDRAWS = 8

local function lcg_step(state)
  return (LCG_A * state + LCG_C) % MOD_BITS
end
local function rng_next(r)
  r.state = lcg_step(r.state)
  return r.state / MOD_BITS
end
local function rng_int(r, upper)
  return math.floor(rng_next(r) * upper) + 1
end

-- K match positions chosen from the scored region (index >= n), drawn with a
-- dedicated rng so streams stay reproducible and independent.
local function pick_matches(rng, from_index, target_count)
  local candidates = {}
  for i = from_index, TRIALS - 1 do
    candidates[#candidates + 1] = i
  end
  for k = 1, math.min(target_count, #candidates) do
    local j = k + rng_int(rng, #candidates - k + 1) - 1
    candidates[k], candidates[j] = candidates[j], candidates[k]
  end
  local chosen = {}
  for k = 1, math.min(target_count, #candidates) do
    chosen[candidates[k]] = true
  end
  return chosen
end

local function make_domain(kind)
  if kind == 'visual' then
    return { domain = 9, at = function(i) return i end }
  end
  return { domain = #LETTERS, at = function(i) return LETTERS[i] end }
end

local function build_stream(kind, seed, level, d_rng)
  local domain = make_domain(kind)
  local target_count = math.min(math.max(math.floor(0.25 * SCORED_COUNT + 0.5), 4), 6)
  local chosen = pick_matches(d_rng, math.max(SCORED_START, level), target_count)
  local rng = { state = seed % MOD_BITS }
  local symbols, forced = {}, 0
  for i = 0, TRIALS - 1 do
    local sym
    if chosen[i] and i - level >= 0 then
      sym = symbols[i - level] -- a designation overrides the draw
    else
      sym = nil
      for attempt = 1, MAX_REDRAWS + 1 do
        sym = rng_int(rng, domain.domain)
        if not (i - level >= 0 and sym == symbols[i - level]) then break end
        if attempt > MAX_REDRAWS then
          forced = forced + 1 -- eight redraws lost: the match stands, counted
        end
      end
    end
    symbols[i] = sym
  end
  return { symbols = symbols, domain = domain, forced = forced }
end

function M.new_stream(seed, count, level)
  level = level or 2
  local gen = M.generate(seed, 'dual', level)
  return { positions = gen.visual.symbols, letters = gen.audio.symbols, forced = gen.visual.forced + gen.audio.forced }
end

-- seed (number), mode ("dual"|"visual"|"audio"), level (1..9)
function M.generate(seed, mode, level)
  level = level or 2
  local d_rng = { state = (seed + 0x5BD1E995) % MOD_BITS }
  local visual = build_stream('visual', seed, level, d_rng)
  local audio = build_stream('audio', (seed + 0x9E3779B9) % MOD_BITS, level, d_rng)
  return {
    mode = mode,
    level = level,
    seed = seed,
    visual = visual,
    audio = audio,
    forced = visual.forced + audio.forced,
  }
end

function M.trial_at(gen, index)
  local level = gen.level
  local is_v = index - level >= 0 and gen.visual.symbols[index] == gen.visual.symbols[index - level]
  local is_a = index - level >= 0 and gen.audio.symbols[index] == gen.audio.symbols[index - level]
  return {
    index = index,
    visual = gen.visual.symbols[index],
    audio = gen.audio.domain.at(gen.audio.symbols[index]),
    is_match_visual = is_v,
    is_match_audio = is_a,
    warmup = index < WARMUP,
  }
end

function M.new(mode, level, seed)
  seed = seed or (os.clock() + os.time())
  return {
    mode = mode,
    level = level,
    seed = seed,
    gen = M.generate(seed, mode, level),
    pressed = {},
    aborted = false,
  }
end

function M.reset(state)
  state.pressed = {}
  state.aborted = false
  return state
end

function M.abort(state)
  state.aborted = true
  return state
end

-- pressed = { audio=bool, visual=bool } for the trial's response window
function M.score_trial(state, index, pressed)
  state.pressed[index] = {
    audio = pressed and pressed.audio and true or false,
    visual = pressed and pressed.visual and true or false,
  }
  return state
end

local MODALITIES = { 'visual', 'audio' }

local function is_match(gen, modality, index)
  local s = gen[modality].symbols
  return index - gen.level >= 0 and s[index] == s[index - gen.level]
end

function M.finalize(state)
  local result = {}
  for _, m in ipairs(MODALITIES) do
    local judged = (state.mode == 'dual') or (state.mode == m)
    if judged then
      local hits, misses, fa, cr = 0, 0, 0, 0
      for i = SCORED_START, TRIALS - 1 do
        local match = is_match(state.gen, m, i)
        local p = state.pressed[i] and state.pressed[i][m] or false
        if match and p then hits = hits + 1
        elseif match then misses = misses + 1
        elseif p then fa = fa + 1
        else cr = cr + 1 end
      end
      result[m] = {
        hits = hits,
        misses = misses,
        fa = fa,
        cr = cr,
        accuracy = (hits + cr) / SCORED_COUNT,
      }
    end
  end
  if result.visual and result.audio then
    result.combined = (result.visual.accuracy + result.audio.accuracy) / 2
  elseif result.visual then
    result.combined = result.visual.accuracy
  else
    result.combined = result.audio and result.audio.accuracy or 0
  end
  return result
end

-- "up" (both modalities >= 0.8), "down" (either <= 0.5), else "hold"
function M.adapt(acc_visual, acc_audio, mode)
  if mode == 'visual' then
    return acc_visual >= 0.8 and 'up' or (acc_visual <= 0.5 and 'down' or 'hold')
  elseif mode == 'audio' then
    return acc_audio >= 0.8 and 'up' or (acc_audio <= 0.5 and 'down' or 'hold')
  end
  if acc_visual <= 0.5 or acc_audio <= 0.5 then return 'down' end
  if acc_visual >= 0.8 and acc_audio >= 0.8 then return 'up' end
  return 'hold'
end

-- result is the table from M.finalize; applies the adapt rule and clamps 1..9
function M.level_delta(result, current, mode)
  local acc_v = result.visual and result.visual.accuracy or 0
  local acc_a = result.audio and result.audio.accuracy or 0
  local decision = M.adapt(acc_v, acc_a, mode)
  local delta = decision == 'up' and 1 or (decision == 'down' and -1 or 0)
  local next_level = current + delta
  if next_level > 9 then next_level = 9 end
  if next_level < 1 then next_level = 1 end
  return next_level
end

return M
