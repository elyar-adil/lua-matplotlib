# lua-matplotlib

A pure-Lua, zero-dependency plotting and canvas drawing library inspired by Python's matplotlib.

## Installation

### Via LuaRocks

```bash
luarocks install lua-matplotlib
```

### Local install from source

```bash
git clone https://github.com/elyar-adil/lua-matplotlib.git
cd lua-matplotlib
luarocks make lua-matplotlib-0.1.0-1.rockspec
```

## Usage

After installation, require the main module as `"matplotlib"`:

```lua
local plot = require("matplotlib")
```

### High-level Figure API

```lua
local plot = require("matplotlib")

local fig = plot.figure(640, 480)
fig:title("My Chart")
fig:xlabel("X"); fig:ylabel("Y")
fig:grid(true)

fig:plot({1,2,3,4,5}, {1,4,2,5,3}, {color=plot.RED,   label="series A"})
fig:scatter({1,3,5},  {2,4,1},      {color=plot.BLUE,  label="series B"})
fig:bar({1,2,3},      {3,1,2},      {color=plot.GREEN, label="bars"})

fig:legend(true)
fig:save("chart.png")
```

### Low-level Canvas API

```lua
local plot = require("matplotlib")

local c = plot.new_canvas(400, 300, plot.WHITE)

-- Shapes
c:line(10, 10, 390, 290, plot.RED, 2)
c:rect(20, 20, 380, 280, plot.BLUE)
c:filled_circle(200, 150, 60, plot.GREEN)
c:ellipse(200, 150, 80, 40, plot.ORANGE, 2)
c:arc(200, 150, 100, 0, math.pi, plot.PURPLE, 2)

-- Polygon / filled polygon
c:filled_polygon({{50,200},{100,120},{150,200}}, plot.CYAN)

-- Bézier curves
c:bezier({10,50},{100,10},{200,90},{300,50}, plot.MAGENTA, 2)

-- Text  (scale 1 → 5×8 px per char, scale 2 → 10×16, …)
c:text(10, 10, "Hello!", plot.BLACK, 2)

c:save("canvas.png")
```

### Direct PNG API

```lua
local png = require("matplotlib.png")

local W, H = 256, 256
local pixels = {}
for y = 1, H do
   pixels[y] = {}
   for x = 1, W do
      pixels[y][x] = { x - 1, y - 1, 128 }   -- {R, G, B}
   end
end

png.save("gradient.png", pixels, W, H)
```

## API Reference

### Colors

Pre-defined color constants (tables of `{R, G, B}`):

`BLACK` `WHITE` `RED` `GREEN` `BLUE` `YELLOW` `CYAN` `MAGENTA`
`ORANGE` `PURPLE` `GRAY` `LIGHT_GRAY` `DARK_GRAY`

```lua
plot.color(r, g, b)          -- from components
plot.color("#FF8800")        -- from hex string
plot.color("red")            -- from name
```

### Canvas

| Method | Description |
|--------|-------------|
| `plot.new_canvas(w, h [,bg])` | Create a new canvas |
| `c:fill(color)` | Fill entire canvas |
| `c:pixel(x, y, color)` | Set one pixel |
| `c:point(x, y, color [,size])` | Dot or filled circle |
| `c:line(x1,y1, x2,y2, color [,thickness])` | Bresenham line |
| `c:rect(x1,y1, x2,y2, color [,thickness])` | Rectangle outline |
| `c:filled_rect(x1,y1, x2,y2, color)` | Filled rectangle |
| `c:circle(cx,cy, r, color [,thickness])` | Circle outline |
| `c:filled_circle(cx,cy, r, color)` | Filled circle |
| `c:ellipse(cx,cy, rx,ry, color [,thickness])` | Ellipse outline |
| `c:filled_ellipse(cx,cy, rx,ry, color)` | Filled ellipse |
| `c:polygon(points, color [,thickness] [,closed])` | Polygon outline |
| `c:filled_polygon(points, color)` | Filled polygon |
| `c:bezier(p0,p1,p2,p3, color [,thickness] [,steps])` | Cubic Bézier |
| `c:bezier2(p0,p1,p2, color [,thickness] [,steps])` | Quadratic Bézier |
| `c:arc(cx,cy, r, a1,a2, color [,thickness] [,steps])` | Arc (radians) |
| `c:dashed_line(x1,y1, x2,y2, color [,dash] [,gap])` | Dashed line |
| `c:text(x, y, str, color [,scale])` | Bitmap text |
| `c:text_size(str [,scale])` | Measure text (w, h) |
| `c:save(filename [,alpha])` | Save to PNG |

### Figure

| Method | Description |
|--------|-------------|
| `plot.figure(w, h [,opts])` | Create figure |
| `fig:title(str)` | Chart title |
| `fig:xlabel(str)` | X-axis label |
| `fig:ylabel(str)` | Y-axis label |
| `fig:xlim(lo, hi)` | X-axis data range |
| `fig:ylim(lo, hi)` | Y-axis data range |
| `fig:axis("equal")` | Equal x/y scale (circles appear round) |
| `fig:axis({xmin,xmax,ymin,ymax})` | Set all four limits at once |
| `fig:grid(bool)` | Show/hide grid |
| `fig:legend(bool)` | Show/hide legend |
| `fig:plot(xs, ys [,opts])` | Line plot |
| `fig:scatter(xs, ys [,opts])` | Scatter plot |
| `fig:bar(xs, ys [,opts])` | Bar chart |
| `fig:fill(xs, ys [,opts])` | Area fill |
| `fig:save(filename)` | Render and save PNG |

## License

MIT
