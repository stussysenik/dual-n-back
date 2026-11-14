-- Semantic tokens, both appearances. Pure Lua 5.1, no Defold API:
-- the gui_script converts the rgba tables to vmath vectors.
-- Values are verbatim from the design spec token table (constrained-todo palette).

local M = {}

local function hex(s)
  local r, g, b = s:match('^#?(%x%x)(%x%x)(%x%x)$')
  assert(r, 'theme: bad hex ' .. tostring(s))
  return { r = tonumber(r, 16) / 255, g = tonumber(g, 16) / 255, b = tonumber(b, 16) / 255, a = 1 }
end

local ROLES = {
  canvas = { light = '#fcfcfc', dark = '#000000' },
  surface = { light = '#f4f4f4', dark = '#101010' },
  text = { light = '#1c1c1c', dark = '#f2f2f2' },
  textMuted = { light = '#6e6e6e', dark = '#8a8a8a' },
  hairline = { light = '#e1e1e1', dark = '#1f1f1f' },
  hairlineStrong = { light = '#c9c9c9', dark = '#2b2b2b' },
  inverse = { light = '#1c1c1c', dark = '#f2f2f2' },
  onInverse = { light = '#fcfcfc', dark = '#000000' },
  accent = { light = '#1c1c1c', dark = '#f2f2f2' },
}

-- Tracking note: spec calls for −2.8 at numeral and 0 elsewhere. Defold text
-- nodes have no letter-spacing API, so tracking is not applied in production;
-- the numeral keeps SemiBold and tabular-metric glyphs via the bundled Inter.
M.TYPE = {
  micro = 11,
  label = 13,
  body = 15,
  title = 17,
  statement = 26,
  heading = 22,
  numeral = 56,
  numeral_tracking = -2.8,
}

-- 4-pt grid, 2-pt half-step
M.SPACE = { half = 2, one = 4, two = 8, three = 12, four = 16, five = 20, six = 24, eight = 32, ten = 40 }

function M.resolve(appearance)
  local mode = appearance == 'dark' and 'dark' or 'light'
  local tokens = { appearance = mode, type = M.TYPE, space = M.SPACE }
  for role, pair in pairs(ROLES) do
    tokens[role] = hex(pair[mode])
  end
  return tokens
end

return M
