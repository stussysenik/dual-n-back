-- Geometry for the three screens and the session grid.
-- Defold GUI screen space: origin bottom-left, y grows upward. Every y below
-- was converted from the approved mock's top-down coordinates (mock was CSS,
-- Defold is not) and from the spec's LAYOUT constants (960×640 window,
-- 560 content column, 24 gutter, 52 header, 44 controls, 2-pt radius).

local M = {}

local H = 640
local function from_top(top, height) -- CSS-top/h → Defold y (bottom edge)
  return H - top - height
end

M.window = { w = 960, h = H }
M.header_h = 52
M.hairline_h = 1
M.content_x = 200 -- (960 − 560) / 2
M.content_w = 560
M.gutter = 24
M.control_h = 44
M.radius = 2
M.stat_col_w = M.content_w / 3

-- 3×3 stimulus grid: 96-pt cells, 8-pt gap → 304×304, centered in the column
M.grid = { cell = 96, gap = 8, w = 96 * 3 + 8 * 2 }

-- Summary history rows
M.history_row_h = 40
M.summary_row_h = 36
M.row_cols = { date = 104, mode = 48, acc = 72 } -- acc right-aligned to content_w

M.rects = {}
local function rect(name, x, y, w, h)
  M.rects[name] = { x = x, y = y, w = w, h = h }
end

-- header: full-width bar, hairline on its bottom edge (y = 588)
rect('header', 0, H - M.header_h, M.window.w, M.header_h)
-- content column: everything below the header
rect('content', M.content_x, 0, M.content_w, H - M.header_h)

-- home (mock: stats top at 52+40 = 92; numeral line-height 56 + 10 + label 11)
rect('stats', M.content_x, from_top(92, 77), M.content_w, 77)
-- hairline + controls (two 44-pt groups, 12-pt gap), starting 16 below rule at CSS 205
rect('controls', M.content_x, from_top(222, 100), M.content_w, 100)
-- start button row (22 below controls)
rect('start_row', M.content_x, from_top(344, M.control_h), M.content_w, M.control_h)
-- last-blocks label + history (3 rows × 40)
rect('last_label', M.content_x, from_top(430, 11), M.content_w, 11)
rect('history', M.content_x, from_top(451, 3 * M.history_row_h), M.content_w, 3 * M.history_row_h)

-- session: fixation strip (56) above the grid; grid below it
rect('fixation', M.content_x, from_top(86, 56), M.content_w, 56)
rect('grid', M.content_x + (M.content_w - M.grid.w) / 2, from_top(142, M.grid.w), M.grid.w, M.grid.w)
-- answer cues (28-pt key boxes), below the grid
rect('cues', M.content_x, from_top(448, 28), M.content_w, 28)
-- feedback line (44), below the rule at CSS 490
rect('feedback', M.content_x, from_top(504, 44), M.content_w, 44)

-- summary
rect('statement', M.content_x, from_top(94, 11), M.content_w, 11)
rect('hero', M.content_x, from_top(121, 56), M.content_w, 56)
rect('level_line', M.content_x, from_top(209, 22), M.content_w, 22)
rect('rows', M.content_x, from_top(249, 4 * M.summary_row_h), M.content_w, 4 * M.summary_row_h)
rect('btn_row', M.content_x, from_top(443, M.control_h), M.content_w, M.control_h)

function M.rect(name)
  local r = M.rects[name]
  assert(r, 'layout: unknown rect "' .. tostring(name) .. '"')
  return { x = r.x, y = r.y, w = r.w, h = r.h }
end

-- Stat pair columns (home hero pair on summary): three equal columns of the column width
function M.stat_col(index) -- 1..3, 1-based
  assert(index >= 1 and index <= 3, 'layout: stat column out of range')
  return { x = M.content_x + (index - 1) * M.stat_col_w, w = M.stat_col_w }
end

-- Grid cell rect (1..9 row-major, top-left first), bottom-left origin
function M.cell(index)
  assert(index >= 1 and index <= 9, 'layout: cell index out of range')
  local col = (index - 1) % 3
  local row = math.floor((index - 1) / 3) -- 0 = top row
  local g = M.grid
  local r = M.rect('grid')
  return {
    x = r.x + col * (g.cell + g.gap),
    y = r.y + (2 - row) * (g.cell + g.gap),
    w = g.cell,
    h = g.cell,
  }
end

return M
