-- demo.lua: Demonstrates png.lua and plot.lua
-- Run:  lua demo.lua
-- Produces several PNG files in the current directory.

local plot = require("plot")
local png  = require("png")

-- ─────────────────────────────────────────────────────────────────────────────
-- Demo 1 – Raw canvas: all low-level primitives
-- ─────────────────────────────────────────────────────────────────────────────
do
    local c = plot.new_canvas(600, 500, plot.WHITE)

    -- ── Title text ──
    c:text(10, 10, "Canvas Primitives Demo", plot.BLACK, 2)

    -- ── Lines ──
    c:text(10, 45, "Lines", plot.DARK_GRAY, 1)
    for i = 0, 5 do
        local y = 60 + i * 12
        c:line(10, y, 180, y, {i*40, 80, 200 - i*30}, i+1)
    end
    -- Diagonal lines (all colours)
    local colours = {plot.RED, plot.GREEN, plot.BLUE, plot.ORANGE, plot.PURPLE}
    for i, col in ipairs(colours) do
        c:line(200 + (i-1)*20, 55, 200 + (i-1)*20 + 60, 130, col, 2)
    end
    -- Dashed line
    c:dashed_line(10, 140, 580, 140, plot.GRAY, 8, 5)

    -- ── Rectangles ──
    c:text(10, 155, "Rectangles", plot.DARK_GRAY, 1)
    c:rect(10,  170, 90,  240, plot.RED,   2)
    c:rect(100, 170, 180, 240, plot.BLUE,  1)
    c:filled_rect(190, 170, 270, 240, plot.GREEN)
    c:filled_rect(280, 170, 360, 240, plot.ORANGE)
    c:rect(280, 170, 360, 240, plot.DARK_GRAY, 1)  -- border on top

    -- ── Circles ──
    c:text(10, 255, "Circles & Ellipses", plot.DARK_GRAY, 1)
    c:circle(50,  300, 35, plot.RED,    1)
    c:circle(140, 300, 35, plot.BLUE,   3)
    c:filled_circle(230, 300, 35, plot.GREEN)
    c:ellipse(330, 300, 60, 30, plot.PURPLE, 2)
    c:filled_ellipse(450, 300, 40, 55, plot.CYAN)

    -- ── Polygons ──
    c:text(10, 355, "Polygons", plot.DARK_GRAY, 1)
    -- Triangle
    c:polygon({{10,400},{60,370},{110,400}}, plot.RED, 2)
    -- Pentagon
    local function reg_poly(cx,cy,r,n)
        local pts={}; for i=0,n-1 do
            local a=2*math.pi*i/n - math.pi/2
            pts[#pts+1]={cx+r*math.cos(a), cy+r*math.sin(a)}
        end; return pts
    end
    c:filled_polygon(reg_poly(180,400,35,5), plot.ORANGE)
    c:polygon(reg_poly(270,400,35,6), plot.BLUE, 2)
    -- Star
    local function star(cx,cy,r1,r2,n)
        local pts={}
        for i=0,2*n-1 do
            local a=math.pi*i/n - math.pi/2
            local r = (i%2==0) and r1 or r2
            pts[#pts+1]={cx+r*math.cos(a), cy+r*math.sin(a)}
        end; return pts
    end
    c:filled_polygon(star(370,400,38,16,5), plot.YELLOW)
    c:polygon(star(370,400,38,16,5), plot.DARK_GRAY, 1)

    -- ── Bézier curves ──
    c:text(420, 155, "Bezier curves", plot.DARK_GRAY, 1)
    c:bezier({430,180},{480,160},{530,220},{580,180}, plot.BLUE, 2)
    c:bezier2({430,210},{510,170},{580,210}, plot.RED, 2)

    -- ── Arc ──
    c:text(420, 240, "Arcs", plot.DARK_GRAY, 1)
    c:arc(490, 295, 45, 0,  math.pi,       plot.GREEN,  2)
    c:arc(490, 295, 45, math.pi, 2*math.pi, plot.ORANGE, 2)
    c:arc(490, 295, 28, 0, 2*math.pi*0.75,  plot.PURPLE, 3)

    -- ── Text at different scales ──
    c:text(420, 355, "Text sizes:", plot.DARK_GRAY, 1)
    c:text(420, 370, "size 1", plot.BLACK, 1)
    c:text(420, 385, "size 2", plot.BLUE,  2)
    c:text(420, 415, "sz3", plot.RED,   3)

    c:save("demo_canvas.png")
    print("Saved: demo_canvas.png")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Demo 2 – Figure: line plots with grid & legend
-- ─────────────────────────────────────────────────────────────────────────────
do
    local fig = plot.figure(700, 500)
    fig:title("Line Plots with Grid")
    fig:xlabel("x")
    fig:ylabel("f(x)")
    fig:grid(true)
    fig:legend(true)

    local xs = {}
    for i = 0, 100 do xs[i+1] = i * 2 * math.pi / 100 end

    local sin_y, cos_y, tan_clamp = {}, {}, {}
    for i,x in ipairs(xs) do
        sin_y[i] = math.sin(x)
        cos_y[i] = math.cos(x)
        tan_clamp[i] = math.max(-1.5, math.min(1.5, math.tan(x/2)))
    end

    fig:plot(xs, sin_y,    {color=plot.BLUE,   lw=2, label="sin(x)"})
    fig:plot(xs, cos_y,    {color=plot.RED,    lw=2, label="cos(x)"})
    fig:plot(xs, tan_clamp,{color=plot.ORANGE, lw=1, label="tan(x/2)"})

    fig:ylim(-1.6, 1.6)
    fig:save("demo_lines.png")
    print("Saved: demo_lines.png")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Demo 3 – Figure: scatter plot
-- ─────────────────────────────────────────────────────────────────────────────
do
    math.randomseed(42)
    local fig = plot.figure(640, 480)
    fig:title("Scatter Plot")
    fig:xlabel("X value")
    fig:ylabel("Y value")
    fig:legend(true)

    -- Cluster A
    local ax, ay = {}, {}
    for _ = 1, 60 do
        ax[#ax+1] = math.random() * 3 + 1
        ay[#ay+1] = math.random() * 3 + 1
    end
    -- Cluster B
    local bx, by = {}, {}
    for _ = 1, 60 do
        bx[#bx+1] = math.random() * 3 + 5
        by[#by+1] = math.random() * 3 + 4
    end
    -- Cluster C
    local cx2, cy2 = {}, {}
    for _ = 1, 40 do
        cx2[#cx2+1] = math.random() * 4 + 3
        cy2[#cy2+1] = math.random() * 2 + 0.5
    end

    fig:scatter(ax, ay,   {color=plot.BLUE,   size=8, label="Group A"})
    fig:scatter(bx, by,   {color=plot.RED,    size=8, label="Group B"})
    fig:scatter(cx2, cy2, {color=plot.GREEN,  size=6, label="Group C"})
    fig:legend(true)
    fig:grid(true)
    fig:save("demo_scatter.png")
    print("Saved: demo_scatter.png")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Demo 4 – Figure: bar chart
-- ─────────────────────────────────────────────────────────────────────────────
do
    local fig = plot.figure(640, 480)
    fig:title("Bar Chart")
    fig:xlabel("Category")
    fig:ylabel("Value")

    local xs     = {1, 2, 3, 4, 5, 6}
    local ys     = {42, 78, 55, 91, 63, 48}
    local colors = {plot.BLUE, plot.RED, plot.GREEN, plot.ORANGE, plot.PURPLE, plot.CYAN}

    -- Draw each bar individually with its own colour
    for i, x in ipairs(xs) do
        fig:bar({x}, {ys[i]}, {color=colors[i], width=0.7})
    end

    -- Overlay a line for the trend
    fig:plot(xs, ys, {color=plot.DARK_GRAY, lw=1, marker=true, marker_size=6})

    fig:grid(true)
    fig:save("demo_bar.png")
    print("Saved: demo_bar.png")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Demo 5 – Figure: fill-under-curve (area chart)
-- ─────────────────────────────────────────────────────────────────────────────
do
    local fig = plot.figure(640, 480)
    fig:title("Area Chart")
    fig:xlabel("Time")
    fig:ylabel("Value")
    fig:grid(true)
    fig:legend(true)

    local xs = {}
    for i = 1, 50 do xs[i] = i end

    local ys1, ys2 = {}, {}
    math.randomseed(7)
    local v1, v2 = 5, 8
    for i = 1, 50 do
        v1 = v1 + (math.random() - 0.48) * 1.2
        v2 = v2 + (math.random() - 0.52) * 1.0
        ys1[i] = math.max(0, v1)
        ys2[i] = math.max(0, v2)
    end

    fig:fill(xs, ys1, {color=plot.BLUE,  alpha=0.5, label="Series A"})
    fig:fill(xs, ys2, {color=plot.RED,   alpha=0.5, label="Series B"})
    fig:plot(xs, ys1, {color=plot.BLUE,  lw=2})
    fig:plot(xs, ys2, {color=plot.RED,   lw=2})
    fig:save("demo_area.png")
    print("Saved: demo_area.png")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Demo 6 – xlim / ylim / axis("equal")
-- ─────────────────────────────────────────────────────────────────────────────
do
    -- 6a: xlim + ylim to zoom into a portion of a sine wave
    local fig = plot.figure(640, 480)
    fig:title("xlim / ylim zoom")
    fig:xlabel("x"); fig:ylabel("sin(x)")
    fig:grid(true)

    local xs, ys = {}, {}
    for i = 0, 200 do
        xs[i+1] = i * 2 * math.pi / 200
        ys[i+1] = math.sin(xs[i+1])
    end
    fig:plot(xs, ys, {color=plot.BLUE, lw=2})
    fig:xlim(math.pi/2, 3*math.pi/2)  -- zoom into [π/2, 3π/2]
    fig:ylim(-1.1, 1.1)
    fig:save("demo_xlim_ylim.png")
    print("Saved: demo_xlim_ylim.png")

    -- 6b: axis("equal") – a circle should look circular
    local fig2 = plot.figure(640, 480)
    fig2:title("axis(\"equal\") – circle looks circular")
    fig2:xlabel("x"); fig2:ylabel("y")
    fig2:grid(true)
    fig2:axis("equal")

    local cx_pts, cy_pts = {}, {}
    for i = 0, 100 do
        local a = 2 * math.pi * i / 100
        cx_pts[i+1] = math.cos(a)
        cy_pts[i+1] = math.sin(a)
    end
    fig2:plot(cx_pts, cy_pts, {color=plot.RED, lw=2, label="unit circle"})
    fig2:legend(true)
    fig2:save("demo_axis_equal.png")
    print("Saved: demo_axis_equal.png")

    -- 6c: axis({xmin,xmax,ymin,ymax}) – set all four limits at once
    local fig3 = plot.figure(640, 480)
    fig3:title("axis({xmin,xmax,ymin,ymax})")
    fig3:xlabel("x"); fig3:ylabel("y")
    fig3:grid(true)
    fig3:plot(xs, ys, {color=plot.GREEN, lw=2})
    fig3:axis({0, math.pi, -0.5, 1.1})
    fig3:save("demo_axis_limits.png")
    print("Saved: demo_axis_limits.png")
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Demo 7 – Direct PNG API (minimal, no plot.lua dependency)
-- ─────────────────────────────────────────────────────────────────────────────
do
    local W, H = 256, 256
    local pixels = {}
    for y = 1, H do
        pixels[y] = {}
        for x = 1, W do
            pixels[y][x] = {
                math.floor((x-1) / (W-1) * 255),   -- R  increases left→right
                math.floor((y-1) / (H-1) * 255),   -- G  increases top→bottom
                128,                                  -- B  constant
            }
        end
    end
    png.save("demo_gradient.png", pixels, W, H)
    print("Saved: demo_gradient.png")
end

print("\nAll demos complete.")
