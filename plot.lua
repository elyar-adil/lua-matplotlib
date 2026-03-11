-- plot.lua: Pure Lua drawing library (matplotlib-style)
-- Installed as the "matplotlib" LuaRocks module; depends on "matplotlib.png"
--
-- Two APIs:
--   1. Low-level Canvas  – direct pixel/shape drawing
--   2. High-level Figure – axes, data plots, labels  (matplotlib-like)
--
-- Canvas quick-start:
--   local plot = require("matplotlib")
--   local c = plot.new_canvas(400, 300)
--   c:fill({255,255,255})
--   c:line(10,10, 390,290, plot.RED, 2)
--   c:circle(200,150, 80, plot.BLUE)
--   c:text(50, 50, "Hello!", plot.BLACK, 2)
--   c:save("out.png")
--
-- Figure quick-start:
--   local fig = plot.figure(640, 480)
--   fig:plot({1,2,3,4,5}, {1,4,2,5,3}, {color=plot.RED, label="series"})
--   fig:scatter({1,3,5}, {2,4,1}, {color=plot.BLUE, size=6})
--   fig:title("My Chart")
--   fig:xlabel("X"); fig:ylabel("Y")
--   fig:save("chart.png")

local png = require("matplotlib.png")
local M   = {}

-- ═══════════════════════════════════════════════════════════════════════════
-- SECTION 1 – Colours
-- ═══════════════════════════════════════════════════════════════════════════

M.BLACK      = {0,   0,   0  }
M.WHITE      = {255, 255, 255}
M.RED        = {220, 50,  50 }
M.GREEN      = {50,  180, 50 }
M.BLUE       = {50,  100, 220}
M.YELLOW     = {240, 200, 0  }
M.CYAN       = {0,   200, 220}
M.MAGENTA    = {200, 0,   200}
M.ORANGE     = {255, 140, 0  }
M.PURPLE     = {140, 0,   180}
M.GRAY       = {128, 128, 128}
M.LIGHT_GRAY = {200, 200, 200}
M.DARK_GRAY  = {64,  64,  64 }

--- Parse a colour: pass {r,g,b}, or "#RRGGBB", or a named table from M.
function M.color(r, g, b)
    if type(r) == "table" then return r end
    if type(r) == "string" then
        local h = r:match("^#?(%x%x%x%x%x%x)$")
        if h then
            return { tonumber(h:sub(1,2),16),
                     tonumber(h:sub(3,4),16),
                     tonumber(h:sub(5,6),16) }
        end
        error("Invalid colour string: " .. r)
    end
    return {r, g, b}
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SECTION 2 – Bitmap font  (Adafruit GFX 5×8, public domain)
-- Each character is 5 column-bytes; bit-0 = topmost pixel.
-- Characters 32–126 (printable ASCII).
-- ═══════════════════════════════════════════════════════════════════════════

local FONT_W, FONT_H = 5, 8   -- glyph cell size in pixels

-- 475 bytes, stored as a flat array (5 bytes per glyph, indexed from 1)
local _FONT = {
--  sp      !       "       #       $       %       &       '
    0x00,0x00,0x00,0x00,0x00, 0x00,0x00,0x5F,0x00,0x00,
    0x00,0x07,0x00,0x07,0x00, 0x14,0x7F,0x14,0x7F,0x14,
    0x24,0x2A,0x7F,0x2A,0x12, 0x23,0x13,0x08,0x64,0x62,
    0x36,0x49,0x55,0x22,0x50, 0x00,0x05,0x03,0x00,0x00,
--  (       )       *       +       ,       -       .       /
    0x00,0x1C,0x22,0x41,0x00, 0x00,0x41,0x22,0x1C,0x00,
    0x08,0x2A,0x1C,0x2A,0x08, 0x08,0x08,0x3E,0x08,0x08,
    0x00,0x50,0x30,0x00,0x00, 0x08,0x08,0x08,0x08,0x08,
    0x00,0x60,0x60,0x00,0x00, 0x20,0x10,0x08,0x04,0x02,
--  0       1       2       3       4       5       6       7
    0x3E,0x51,0x49,0x45,0x3E, 0x00,0x42,0x7F,0x40,0x00,
    0x42,0x61,0x51,0x49,0x46, 0x21,0x41,0x45,0x4B,0x31,
    0x18,0x14,0x12,0x7F,0x10, 0x27,0x45,0x45,0x45,0x39,
    0x3C,0x4A,0x49,0x49,0x30, 0x01,0x71,0x09,0x05,0x03,
--  8       9       :       ;       <       =       >       ?
    0x36,0x49,0x49,0x49,0x36, 0x06,0x49,0x49,0x29,0x1E,
    0x00,0x36,0x36,0x00,0x00, 0x00,0x56,0x36,0x00,0x00,
    0x00,0x08,0x14,0x22,0x41, 0x14,0x14,0x14,0x14,0x14,
    0x41,0x22,0x14,0x08,0x00, 0x02,0x01,0x51,0x09,0x06,
--  @       A       B       C       D       E       F       G
    0x32,0x49,0x79,0x41,0x3E, 0x7E,0x11,0x11,0x11,0x7E,
    0x7F,0x49,0x49,0x49,0x36, 0x3E,0x41,0x41,0x41,0x22,
    0x7F,0x41,0x41,0x22,0x1C, 0x7F,0x49,0x49,0x49,0x41,
    0x7F,0x09,0x09,0x01,0x01, 0x3E,0x41,0x41,0x51,0x32,
--  H       I       J       K       L       M       N       O
    0x7F,0x08,0x08,0x08,0x7F, 0x00,0x41,0x7F,0x41,0x00,
    0x20,0x40,0x41,0x3F,0x01, 0x7F,0x08,0x14,0x22,0x41,
    0x7F,0x40,0x40,0x40,0x40, 0x7F,0x02,0x04,0x02,0x7F,
    0x7F,0x04,0x08,0x10,0x7F, 0x3E,0x41,0x41,0x41,0x3E,
--  P       Q       R       S       T       U       V       W
    0x7F,0x09,0x09,0x09,0x06, 0x3E,0x41,0x51,0x21,0x5E,
    0x7F,0x09,0x19,0x29,0x46, 0x46,0x49,0x49,0x49,0x31,
    0x01,0x01,0x7F,0x01,0x01, 0x3F,0x40,0x40,0x40,0x3F,
    0x1F,0x20,0x40,0x20,0x1F, 0x7F,0x20,0x18,0x20,0x7F,
--  X       Y       Z       [       \       ]       ^       _
    0x63,0x14,0x08,0x14,0x63, 0x03,0x04,0x78,0x04,0x03,
    0x61,0x51,0x49,0x45,0x43, 0x00,0x00,0x7F,0x41,0x41,
    0x02,0x04,0x08,0x10,0x20, 0x41,0x41,0x7F,0x00,0x00,
    0x04,0x02,0x01,0x02,0x04, 0x40,0x40,0x40,0x40,0x40,
--  `       a       b       c       d       e       f       g
    0x00,0x01,0x02,0x04,0x00, 0x20,0x54,0x54,0x54,0x78,
    0x7F,0x48,0x44,0x44,0x38, 0x38,0x44,0x44,0x44,0x20,
    0x38,0x44,0x44,0x48,0x7F, 0x38,0x54,0x54,0x54,0x18,
    0x08,0x7E,0x09,0x01,0x02, 0x08,0x54,0x54,0x54,0x3C,
--  h       i       j       k       l       m       n       o
    0x7F,0x08,0x04,0x04,0x78, 0x00,0x44,0x7D,0x40,0x00,
    0x20,0x40,0x44,0x3D,0x00, 0x00,0x7F,0x10,0x28,0x44,
    0x00,0x41,0x7F,0x40,0x00, 0x7C,0x04,0x18,0x04,0x78,
    0x7C,0x08,0x04,0x04,0x78, 0x38,0x44,0x44,0x44,0x38,
--  p       q       r       s       t       u       v       w
    0x7C,0x14,0x14,0x14,0x08, 0x08,0x14,0x14,0x18,0x7C,
    0x7C,0x08,0x04,0x04,0x08, 0x48,0x54,0x54,0x54,0x20,
    0x04,0x3F,0x44,0x40,0x20, 0x3C,0x40,0x40,0x20,0x7C,
    0x1C,0x20,0x40,0x20,0x1C, 0x3C,0x40,0x30,0x40,0x3C,
--  x       y       z       {       |       }       ~
    0x44,0x28,0x10,0x28,0x44, 0x0C,0x50,0x50,0x50,0x3C,
    0x44,0x64,0x54,0x4C,0x44, 0x00,0x08,0x36,0x41,0x00,
    0x00,0x00,0x7F,0x00,0x00, 0x00,0x41,0x36,0x08,0x00,
    0x08,0x08,0x2A,0x1C,0x08,
}

-- Return the 5 column bytes for ASCII code c (32-126), or a fallback box.
local function font_glyph(c)
    if c < 32 or c > 126 then
        -- Replacement: a small box
        return { 0x3E, 0x22, 0x22, 0x22, 0x3E }
    end
    local base = (c - 32) * 5 + 1
    return { _FONT[base], _FONT[base+1], _FONT[base+2], _FONT[base+3], _FONT[base+4] }
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SECTION 3 – Canvas (low-level drawing)
-- ═══════════════════════════════════════════════════════════════════════════

local Canvas = {}
Canvas.__index = Canvas

--- Create a new canvas filled with bg (default white).
function M.new_canvas(width, height, bg)
    bg = bg or M.WHITE
    local pixels = {}
    for y = 1, height do
        pixels[y] = {}
        for x = 1, width do
            pixels[y][x] = { bg[1], bg[2], bg[3] }
        end
    end
    return setmetatable({
        width  = width,
        height = height,
        pixels = pixels,
    }, Canvas)
end

--- Fill the entire canvas with a colour.
function Canvas:fill(color)
    for y = 1, self.height do
        for x = 1, self.width do
            self.pixels[y][x] = { color[1], color[2], color[3] }
        end
    end
end

--- Set a single pixel (clipped to canvas bounds).
function Canvas:pixel(x, y, color)
    x = math.floor(x + 0.5)
    y = math.floor(y + 0.5)
    if x >= 1 and x <= self.width and y >= 1 and y <= self.height then
        local row = self.pixels[y]
        row[x][1] = color[1]; row[x][2] = color[2]; row[x][3] = color[3]
    end
end

--- Draw a filled circle of radius r centred at (cx,cy) – used for thick dots.
local function fill_circle_raw(canvas, cx, cy, r, color)
    cx = math.floor(cx + 0.5)
    cy = math.floor(cy + 0.5)
    r  = math.floor(r + 0.5)
    for dy = -r, r do
        for dx = -r, r do
            if dx*dx + dy*dy <= r*r then
                canvas:pixel(cx+dx, cy+dy, color)
            end
        end
    end
end

--- Draw a point. size=1 → single pixel, size>1 → filled circle.
function Canvas:point(x, y, color, size)
    size = size or 1
    if size <= 1 then
        self:pixel(x, y, color)
    else
        fill_circle_raw(self, x, y, math.floor(size/2), color)
    end
end

--- Bresenham line. thickness=1 → 1 px, thickness>1 → fat line.
function Canvas:line(x1, y1, x2, y2, color, thickness)
    thickness = thickness or 1
    x1 = math.floor(x1 + 0.5); y1 = math.floor(y1 + 0.5)
    x2 = math.floor(x2 + 0.5); y2 = math.floor(y2 + 0.5)
    local dx = math.abs(x2 - x1)
    local dy = math.abs(y2 - y1)
    local sx = x1 < x2 and 1 or -1
    local sy = y1 < y2 and 1 or -1
    local err = dx - dy
    while true do
        if thickness <= 1 then
            self:pixel(x1, y1, color)
        else
            fill_circle_raw(self, x1, y1, math.floor(thickness/2), color)
        end
        if x1 == x2 and y1 == y2 then break end
        local e2 = 2 * err
        if e2 > -dy then err = err - dy; x1 = x1 + sx end
        if e2 <  dx then err = err + dx; y1 = y1 + sy end
    end
end

--- Rectangle outline.
function Canvas:rect(x1, y1, x2, y2, color, thickness)
    self:line(x1, y1, x2, y1, color, thickness)
    self:line(x2, y1, x2, y2, color, thickness)
    self:line(x2, y2, x1, y2, color, thickness)
    self:line(x1, y2, x1, y1, color, thickness)
end

--- Filled rectangle.
function Canvas:filled_rect(x1, y1, x2, y2, color)
    if x1 > x2 then x1,x2 = x2,x1 end
    if y1 > y2 then y1,y2 = y2,y1 end
    x1 = math.max(1, math.floor(x1 + 0.5))
    y1 = math.max(1, math.floor(y1 + 0.5))
    x2 = math.min(self.width,  math.floor(x2 + 0.5))
    y2 = math.min(self.height, math.floor(y2 + 0.5))
    local c1,c2,c3 = color[1],color[2],color[3]
    for y = y1, y2 do
        local row = self.pixels[y]
        for x = x1, x2 do
            row[x][1]=c1; row[x][2]=c2; row[x][3]=c3
        end
    end
end

--- Circle outline using Bresenham's midpoint algorithm.
function Canvas:circle(cx, cy, r, color, thickness)
    cx = math.floor(cx+0.5); cy = math.floor(cy+0.5); r = math.floor(r+0.5)
    if r <= 0 then return end
    local draw = thickness and thickness > 1
        and function(px,py) fill_circle_raw(self, px, py, math.floor(thickness/2), color) end
        or  function(px,py) self:pixel(px, py, color) end

    local x, y, d = 0, r, 3 - 2*r
    local function pts(px,py)
        draw(cx+px, cy+py); draw(cx-px, cy+py)
        draw(cx+px, cy-py); draw(cx-px, cy-py)
        draw(cx+py, cy+px); draw(cx-py, cy+px)
        draw(cx+py, cy-px); draw(cx-py, cy-px)
    end
    while y >= x do
        pts(x, y)
        if d > 0 then d = d + 4*(x-y) + 10; y = y-1 else d = d + 4*x + 6 end
        x = x + 1
    end
end

--- Filled circle.
function Canvas:filled_circle(cx, cy, r, color)
    fill_circle_raw(self, cx, cy, r, color)
end

--- Ellipse outline (midpoint algorithm).
function Canvas:ellipse(cx, cy, rx, ry, color, thickness)
    cx=math.floor(cx+0.5); cy=math.floor(cy+0.5)
    rx=math.floor(rx+0.5); ry=math.floor(ry+0.5)
    if rx<=0 or ry<=0 then return end
    local draw = thickness and thickness > 1
        and function(px,py) fill_circle_raw(self,px,py,math.floor(thickness/2),color) end
        or  function(px,py) self:pixel(px,py,color) end
    local function pts(px,py)
        draw(cx+px,cy+py); draw(cx-px,cy+py)
        draw(cx+px,cy-py); draw(cx-px,cy-py)
    end
    -- Region 1
    local x,y = 0, ry
    local rx2,ry2 = rx*rx, ry*ry
    local d1 = ry2 - rx2*ry + 0.25*rx2
    local dx,dy = 2*ry2*x, 2*rx2*y
    while dx < dy do
        pts(x, y)
        if d1 < 0 then
            x=x+1; dx=dx+2*ry2; d1=d1+dx+ry2
        else
            x=x+1; y=y-1; dx=dx+2*ry2; dy=dy-2*rx2; d1=d1+dx-dy+ry2
        end
    end
    -- Region 2
    local d2 = ry2*(x+0.5)^2 + rx2*(y-1)^2 - rx2*ry2
    while y >= 0 do
        pts(x, y)
        if d2 > 0 then
            y=y-1; dy=dy-2*rx2; d2=d2+rx2-dy
        else
            y=y-1; x=x+1; dx=dx+2*ry2; dy=dy-2*rx2; d2=d2+dx-dy+rx2
        end
    end
end

--- Filled ellipse.
function Canvas:filled_ellipse(cx, cy, rx, ry, color)
    cx=math.floor(cx+0.5); cy=math.floor(cy+0.5)
    rx=math.floor(rx+0.5); ry=math.floor(ry+0.5)
    if rx<=0 or ry<=0 then return end
    local rx2, ry2 = rx*rx, ry*ry
    for dy = -ry, ry do
        local hw = rx * math.sqrt(1 - (dy*dy)/(ry2+1e-12))
        local x1 = math.max(1, math.floor(cx - hw + 0.5))
        local x2 = math.min(self.width, math.floor(cx + hw + 0.5))
        local py = cy + dy
        if py >= 1 and py <= self.height then
            local row = self.pixels[py]
            local c1,c2,c3 = color[1],color[2],color[3]
            for x = x1, x2 do
                row[x][1]=c1; row[x][2]=c2; row[x][3]=c3
            end
        end
    end
end

--- Polygon outline. points = {{x1,y1},{x2,y2},...}  closed=true by default.
function Canvas:polygon(points, color, thickness, closed)
    if closed == nil then closed = true end
    local n = #points
    if n < 2 then return end
    for i = 1, n-1 do
        self:line(points[i][1],points[i][2], points[i+1][1],points[i+1][2], color, thickness)
    end
    if closed then
        self:line(points[n][1],points[n][2], points[1][1],points[1][2], color, thickness)
    end
end

--- Filled polygon (scan-line fill, supports concave shapes).
function Canvas:filled_polygon(points, color)
    local n = #points
    if n < 3 then return end
    local min_y, max_y = math.huge, -math.huge
    for _,p in ipairs(points) do
        if p[2] < min_y then min_y = p[2] end
        if p[2] > max_y then max_y = p[2] end
    end
    min_y = math.max(1, math.floor(min_y + 0.5))
    max_y = math.min(self.height, math.floor(max_y + 0.5))
    local c1,c2,c3 = color[1],color[2],color[3]
    for y = min_y, max_y do
        local xs = {}
        for i = 1, n do
            local j = i % n + 1
            local y1, y2 = points[i][2], points[j][2]
            local x1, x2 = points[i][1], points[j][1]
            if (y1 <= y and y < y2) or (y2 <= y and y < y1) then
                xs[#xs+1] = x1 + (y - y1) * (x2 - x1) / (y2 - y1)
            end
        end
        table.sort(xs)
        local row = self.pixels[y]
        for i = 1, #xs-1, 2 do
            local xa = math.max(1,          math.floor(xs[i]   + 0.5))
            local xb = math.min(self.width, math.floor(xs[i+1] + 0.5))
            for x = xa, xb do
                row[x][1]=c1; row[x][2]=c2; row[x][3]=c3
            end
        end
    end
end

--- Cubic Bézier curve (p0→p1→p2→p3). steps controls smoothness.
function Canvas:bezier(p0, p1, p2, p3, color, thickness, steps)
    steps = steps or 64
    local px, py = p0[1], p0[2]
    for i = 1, steps do
        local t  = i / steps
        local u  = 1 - t
        local t2 = t*t; local t3 = t2*t
        local u2 = u*u; local u3 = u2*u
        local nx = u3*p0[1] + 3*u2*t*p1[1] + 3*u*t2*p2[1] + t3*p3[1]
        local ny = u3*p0[2] + 3*u2*t*p1[2] + 3*u*t2*p2[2] + t3*p3[2]
        self:line(px, py, nx, ny, color, thickness)
        px, py = nx, ny
    end
end

--- Quadratic Bézier curve (p0→p1→p2).
function Canvas:bezier2(p0, p1, p2, color, thickness, steps)
    steps = steps or 48
    local px, py = p0[1], p0[2]
    for i = 1, steps do
        local t = i / steps
        local u = 1 - t
        local nx = u*u*p0[1] + 2*u*t*p1[1] + t*t*p2[1]
        local ny = u*u*p0[2] + 2*u*t*p1[2] + t*t*p2[2]
        self:line(px, py, nx, ny, color, thickness)
        px, py = nx, ny
    end
end

--- Draw an arc (portion of a circle). angles in radians.
function Canvas:arc(cx, cy, r, a1, a2, color, thickness, steps)
    steps = steps or math.max(16, math.floor(r * math.abs(a2-a1)))
    local px = cx + r * math.cos(a1)
    local py = cy + r * math.sin(a1)
    for i = 1, steps do
        local a  = a1 + (a2-a1) * i / steps
        local nx = cx + r * math.cos(a)
        local ny = cy + r * math.sin(a)
        self:line(px, py, nx, ny, color, thickness)
        px, py = nx, ny
    end
end

--- Draw text starting at pixel (x,y) – top-left of first character.
-- scale=1 → 5×8 px per glyph, scale=2 → 10×16, etc.
function Canvas:text(x, y, str, color, scale)
    scale = scale or 1
    local cx = x
    for i = 1, #str do
        local c = str:byte(i)
        if c == 10 then  -- newline
            cx = x
            y  = y + (FONT_H + 1) * scale
        else
            local glyph = font_glyph(c)
            for col = 0, FONT_W-1 do
                local bits = glyph[col+1] or 0
                for row = 0, FONT_H-1 do
                    if bits & (1 << row) ~= 0 then
                        if scale == 1 then
                            self:pixel(cx+col, y+row, color)
                        else
                            self:filled_rect(cx+col*scale, y+row*scale,
                                             cx+col*scale+scale-1, y+row*scale+scale-1,
                                             color)
                        end
                    end
                end
            end
            cx = cx + (FONT_W + 1) * scale
        end
    end
end

--- Measure text width and height in pixels.
function Canvas:text_size(str, scale)
    scale = scale or 1
    local max_w, w, lines = 0, 0, 1
    for i = 1, #str do
        if str:byte(i) == 10 then
            if w > max_w then max_w = w end
            w = 0; lines = lines + 1
        else
            w = w + (FONT_W + 1) * scale
        end
    end
    if w > max_w then max_w = w end
    return max_w, lines * (FONT_H + 1) * scale
end

--- Draw a horizontal dashed line.
function Canvas:dashed_line(x1, y1, x2, y2, color, dash, gap)
    dash = dash or 6; gap = gap or 4
    local len = math.sqrt((x2-x1)^2 + (y2-y1)^2)
    if len == 0 then return end
    local dx, dy = (x2-x1)/len, (y2-y1)/len
    local pos, on = 0, true
    local step = on and dash or gap
    while pos < len do
        local seg = math.min(step, len - pos)
        local bx = x1 + dx * pos
        local by = y1 + dy * pos
        if on then
            self:line(bx, by, x1+dx*(pos+seg), y1+dy*(pos+seg), color)
        end
        pos = pos + seg
        on  = not on
        step = on and dash or gap
    end
end

--- Save canvas as PNG.
function Canvas:save(filename, alpha)
    png.save(filename, self.pixels, self.width, self.height, alpha)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SECTION 4 – Figure (high-level matplotlib-like API)
-- ═══════════════════════════════════════════════════════════════════════════

local Figure = {}
Figure.__index = Figure

-- Default colour cycle (similar to matplotlib)
local COLOR_CYCLE = {
    {31,  119, 180}, {255, 127,  14}, {44,  160,  44}, {214,  39,  40},
    {148, 103, 189}, {140,  86,  75}, {227, 119, 194}, {127, 127, 127},
    {188, 189,  34}, {23,  190, 207},
}

--- Create a new Figure.
-- @param width   canvas width in pixels (default 640)
-- @param height  canvas height in pixels (default 480)
-- @param opts    table: bg, margin_left, margin_right, margin_top, margin_bottom
function M.figure(width, height, opts)
    width  = width  or 640
    height = height or 480
    opts   = opts   or {}
    local ml = opts.margin_left   or 75
    local mr = opts.margin_right  or 30
    local mt = opts.margin_top    or 50
    local mb = opts.margin_bottom or 60
    local bg = opts.bg or M.WHITE
    local canvas = M.new_canvas(width, height, bg)
    return setmetatable({
        canvas  = canvas,
        width   = width,
        height  = height,
        ml = ml, mr = mr, mt = mt, mb = mb,
        -- plot area pixel bounds
        px1 = ml,          py1 = mt,
        px2 = width - mr,  py2 = height - mb,
        -- data series and limits
        series  = {},
        _xmin   = nil, _xmax = nil,
        _ymin   = nil, _ymax = nil,
        _title  = nil, _xlabel = nil, _ylabel = nil,
        _color_idx = 0,
        _grid         = false,
        _legend       = false,
        _equal_aspect = false,
    }, Figure)
end

--- Set title.
function Figure:title(t)  self._title  = t  return self end
--- Set x-axis label.
function Figure:xlabel(t) self._xlabel = t  return self end
--- Set y-axis label.
function Figure:ylabel(t) self._ylabel = t  return self end
--- Set x-axis data limits.
function Figure:xlim(lo, hi) self._xmin = lo; self._xmax = hi  return self end
--- Set y-axis data limits.
function Figure:ylim(lo, hi) self._ymin = lo; self._ymax = hi  return self end
--- Control axis behaviour.
-- axis("equal")            – equal x/y scale (1 data unit = same pixel length on both axes)
-- axis({xmin,xmax,ymin,ymax}) – set all four limits at once
function Figure:axis(arg)
    if arg == "equal" then
        self._equal_aspect = true
    elseif type(arg) == "table" then
        self._xmin = arg[1]; self._xmax = arg[2]
        self._ymin = arg[3]; self._ymax = arg[4]
    end
    return self
end
--- Show grid lines.
function Figure:grid(on) self._grid = (on ~= false)  return self end
--- Show legend.
function Figure:legend(on) self._legend = (on ~= false)  return self end

-- Pick next colour from cycle
function Figure:_next_color()
    self._color_idx = (self._color_idx % #COLOR_CYCLE) + 1
    return COLOR_CYCLE[self._color_idx]
end

-- Expand auto data limits
function Figure:_expand(xs, ys)
    for _,v in ipairs(xs) do
        if self._xmin == nil or v < self._xmin then self._xmin = v end
        if self._xmax == nil or v > self._xmax then self._xmax = v end
    end
    for _,v in ipairs(ys) do
        if self._ymin == nil or v < self._ymin then self._ymin = v end
        if self._ymax == nil or v > self._ymax then self._ymax = v end
    end
end

--- Line plot.
-- opts: color, linewidth, label, marker (bool), marker_size
function Figure:plot(xs, ys, opts)
    opts  = opts or {}
    local color = opts.color or self:_next_color()
    self:_expand(xs, ys)
    table.insert(self.series, {
        kind   = "line",
        xs=xs, ys=ys,
        color  = color,
        lw     = opts.linewidth or opts.lw or 1,
        marker = opts.marker,
        msz    = opts.marker_size or opts.msz or 4,
        label  = opts.label,
    })
    return self
end

--- Scatter plot.
-- opts: color, size, label
function Figure:scatter(xs, ys, opts)
    opts  = opts or {}
    local color = opts.color or self:_next_color()
    self:_expand(xs, ys)
    table.insert(self.series, {
        kind  = "scatter",
        xs=xs, ys=ys,
        color = color,
        size  = opts.size or 5,
        label = opts.label,
    })
    return self
end

--- Bar chart. xs = category centres, ys = heights, width = bar width in data units.
function Figure:bar(xs, ys, opts)
    opts  = opts or {}
    local color = opts.color or self:_next_color()
    -- For y-limits include 0
    self:_expand(xs, ys)
    if self._ymin == nil or self._ymin > 0 then self._ymin = 0 end
    table.insert(self.series, {
        kind   = "bar",
        xs=xs, ys=ys,
        color  = color,
        bw     = opts.width or opts.bar_width or 0.8,
        label  = opts.label,
        edge   = opts.edge_color or M.DARK_GRAY,
    })
    return self
end

--- Area fill under a line (filled_between 0 and ys).
function Figure:fill(xs, ys, opts)
    opts  = opts or {}
    local color = opts.color or self:_next_color()
    self:_expand(xs, ys)
    if self._ymin == nil or self._ymin > 0 then self._ymin = 0 end
    table.insert(self.series, {
        kind  = "fill",
        xs=xs, ys=ys,
        color = color,
        alpha = opts.alpha or 0.4,
        label = opts.label,
    })
    return self
end

-- Compute "nice" tick positions for range [lo,hi] with ~n_ticks ticks.
local function nice_ticks(lo, hi, n_ticks)
    n_ticks = n_ticks or 5
    if lo == hi then return {lo} end
    local range = hi - lo
    local step  = range / n_ticks
    local mag   = 10 ^ math.floor(math.log(step, 10))
    local norm  = step / mag
    local nice
    if     norm <= 1.5 then nice = 1
    elseif norm <= 3   then nice = 2
    elseif norm <= 7   then nice = 5
    else                    nice = 10
    end
    step = nice * mag
    local first = math.ceil(lo / step) * step
    local ticks = {}
    local t = first
    while t <= hi + step * 1e-9 do
        ticks[#ticks+1] = t
        t = t + step
    end
    return ticks
end

-- Format a number for axis labels (compact).
local function fmt_num(v)
    if v == 0 then return "0" end
    local av = math.abs(v)
    if av >= 1000 or av < 0.01 then
        return string.format("%.2g", v)
    elseif av >= 100 then
        return string.format("%d", math.floor(v+0.5))
    elseif av >= 10 then
        return string.format("%.1f", v)
    else
        return string.format("%.2f", v)
    end
end

--- Render and save the figure to a PNG file.
function Figure:save(filename)
    local c  = self.canvas
    local W  = self.width
    local H  = self.height

    -- Ensure data limits are set
    local xmin = self._xmin or 0;  local xmax = self._xmax or 1
    local ymin = self._ymin or 0;  local ymax = self._ymax or 1
    -- Add 5% padding
    local xpad = (xmax - xmin) * 0.05
    local ypad = (ymax - ymin) * 0.05
    if xpad == 0 then xpad = 0.5 end
    if ypad == 0 then ypad = 0.5 end
    xmin = xmin - xpad;  xmax = xmax + xpad
    ymin = ymin - ypad;  ymax = ymax + ypad

    local px1,py1,px2,py2 = self.px1, self.py1, self.px2, self.py2
    local pw = px2 - px1
    local ph = py2 - py1

    -- Equal-aspect: expand the narrower data range so 1 unit = same pixel count
    if self._equal_aspect then
        local x_scale = pw / (xmax - xmin)   -- pixels per data unit, x-axis
        local y_scale = ph / (ymax - ymin)   -- pixels per data unit, y-axis
        if x_scale > y_scale then
            -- x axis is "zoomed in" too much; expand x range
            local x_center = (xmin + xmax) / 2
            local half = (ph / y_scale) / 2
            xmin = x_center - half
            xmax = x_center + half
        else
            -- y axis is "zoomed in" too much; expand y range
            local y_center = (ymin + ymax) / 2
            local half = (pw / x_scale) / 2
            ymin = y_center - half
            ymax = y_center + half
        end
    end

    -- Data-to-pixel transform
    local function tx(x) return px1 + (x - xmin) / (xmax - xmin) * pw end
    local function ty(y) return py2 - (y - ymin) / (ymax - ymin) * ph end

    -- ── Background + border ──
    c:filled_rect(px1, py1, px2, py2, {248, 248, 248})
    c:rect(px1, py1, px2, py2, M.DARK_GRAY)

    -- ── Grid lines ──
    local xticks = nice_ticks(xmin, xmax, 6)
    local yticks = nice_ticks(ymin, ymax, 6)
    if self._grid then
        for _,xv in ipairs(xticks) do
            local px = math.floor(tx(xv)+0.5)
            if px > px1 and px < px2 then
                for py = py1+1, py2-1 do
                    c:pixel(px, py, {220,220,220})
                end
            end
        end
        for _,yv in ipairs(yticks) do
            local py = math.floor(ty(yv)+0.5)
            if py > py1 and py < py2 then
                for px = px1+1, px2-1 do
                    c:pixel(px, py, {220,220,220})
                end
            end
        end
    end

    -- ── Clip helper: draw within plot area only ──
    -- (We do simple clipping by checking bounds inside drawing)

    -- ── Data series ──
    for _, s in ipairs(self.series) do
        if s.kind == "line" then
            -- Fill area first (so line goes on top)
            -- Draw line segments
            local prev_px, prev_py
            for i, xv in ipairs(s.xs) do
                local yv = s.ys[i] or 0
                local px = tx(xv); local py = ty(yv)
                if prev_px then
                    -- Clip to plot area (simple bbox clip)
                    c:line(math.max(px1, math.min(px2, prev_px)),
                           math.max(py1, math.min(py2, prev_py)),
                           math.max(px1, math.min(px2, px)),
                           math.max(py1, math.min(py2, py)),
                           s.color, s.lw)
                end
                prev_px, prev_py = px, py
                if s.marker then
                    local r = math.floor(s.msz / 2)
                    fill_circle_raw(c, math.floor(px+0.5), math.floor(py+0.5), r, s.color)
                end
            end

        elseif s.kind == "scatter" then
            for i, xv in ipairs(s.xs) do
                local yv = s.ys[i] or 0
                local px = math.floor(tx(xv)+0.5)
                local py = math.floor(ty(yv)+0.5)
                if px >= px1 and px <= px2 and py >= py1 and py <= py2 then
                    fill_circle_raw(c, px, py, math.floor(s.size/2), s.color)
                end
            end

        elseif s.kind == "bar" then
            for i, xv in ipairs(s.xs) do
                local yv = s.ys[i] or 0
                local bw2 = s.bw / 2
                local bx1 = math.floor(tx(xv - bw2)+0.5)
                local bx2 = math.floor(tx(xv + bw2)+0.5)
                local by1 = math.floor(ty(math.max(ymin, 0))+0.5)
                local by2 = math.floor(ty(yv)+0.5)
                if by2 > by1 then by1, by2 = by2, by1 end
                bx1 = math.max(px1, bx1); bx2 = math.min(px2, bx2)
                by1 = math.max(py1, by1); by2 = math.min(py2, by2)
                c:filled_rect(bx1, by2, bx2, by1, s.color)
                c:rect(bx1, by2, bx2, by1, s.edge)
            end

        elseif s.kind == "fill" then
            local y0 = math.floor(ty(0)+0.5)
            -- Build polygon: top edge = data, bottom = y=0
            local poly = {}
            for i, xv in ipairs(s.xs) do
                local yv = s.ys[i] or 0
                poly[#poly+1] = { tx(xv), ty(yv) }
            end
            for i = #s.xs, 1, -1 do
                poly[#poly+1] = { tx(s.xs[i]), y0 }
            end
            -- Blend fill colour (simulate alpha with lighter colour)
            local fc = {
                math.floor(s.color[1]*s.alpha + 248*(1-s.alpha)),
                math.floor(s.color[2]*s.alpha + 248*(1-s.alpha)),
                math.floor(s.color[3]*s.alpha + 248*(1-s.alpha)),
            }
            c:filled_polygon(poly, fc)
        end
    end

    -- Re-draw border on top of series
    c:rect(px1, py1, px2, py2, M.DARK_GRAY)

    -- ── X ticks and labels ──
    local tick_len = 5
    for _,xv in ipairs(xticks) do
        local px = math.floor(tx(xv)+0.5)
        if px >= px1 and px <= px2 then
            -- Tick mark
            c:line(px, py2, px, py2 + tick_len, M.DARK_GRAY)
            -- Label (centred)
            local lbl = fmt_num(xv)
            local tw, _ = c:text_size(lbl, 1)
            c:text(px - math.floor(tw/2), py2 + tick_len + 3, lbl, M.BLACK, 1)
        end
    end

    -- ── Y ticks and labels ──
    for _,yv in ipairs(yticks) do
        local py = math.floor(ty(yv)+0.5)
        if py >= py1 and py <= py2 then
            c:line(px1 - tick_len, py, px1, py, M.DARK_GRAY)
            local lbl = fmt_num(yv)
            local tw, th = c:text_size(lbl, 1)
            c:text(px1 - tick_len - tw - 3, py - math.floor(th/2), lbl, M.BLACK, 1)
        end
    end

    -- ── Title ──
    if self._title then
        local tw, _ = c:text_size(self._title, 2)
        c:text(math.floor(W/2 - tw/2), 12, self._title, M.BLACK, 2)
    end

    -- ── X label ──
    if self._xlabel then
        local tw, _ = c:text_size(self._xlabel, 1)
        c:text(math.floor(W/2 - tw/2), H - 18, self._xlabel, M.BLACK, 1)
    end

    -- ── Y label (rotated 90° by drawing column by column) ──
    if self._ylabel then
        local lbl   = self._ylabel
        local tw, _ = c:text_size(lbl, 1)
        local cx    = 8
        local cy    = math.floor((py1 + py2) / 2 + tw / 2)
        -- Draw each character top-to-bottom to simulate rotation
        for i = 1, #lbl do
            local ch = lbl:sub(i,i)
            c:text(cx, cy - (i-1)*(FONT_W+1), ch, M.BLACK, 1)
        end
    end

    -- ── Legend ──
    if self._legend then
        local entries = {}
        for _,s in ipairs(self.series) do
            if s.label then entries[#entries+1] = s end
        end
        if #entries > 0 then
            local lx, ly = px2 - 20, py1 + 10
            local lw_box = 80
            local lh_box = #entries * 14 + 8
            lx = lx - lw_box
            c:filled_rect(lx, ly, lx+lw_box, ly+lh_box, M.WHITE)
            c:rect(lx, ly, lx+lw_box, ly+lh_box, M.GRAY)
            for i, s in ipairs(entries) do
                local ey = ly + 4 + (i-1)*14
                c:filled_rect(lx+4, ey+2, lx+18, ey+8, s.color)
                c:text(lx+22, ey, s.label, M.BLACK, 1)
            end
        end
    end

    c:save(filename)
end

-- ─── Module exports ──────────────────────────────────────────────────────────

M.Canvas = Canvas

return M
