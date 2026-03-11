-- png.lua: Pure Lua PNG writer
-- Supports RGB (color_type=2) and RGBA (color_type=6) images
-- Usage:
--   local png = require("png")
--   png.save("out.png", pixels, width, height)         -- RGB
--   png.save("out.png", pixels, width, height, true)   -- RGBA
--
-- pixels[y][x] = {r, g, b} or {r, g, b, a}  (1-indexed, y=1 is top row)
-- r,g,b,a are integers 0-255

local M = {}

-- ─── CRC-32 (IEEE polynomial) ────────────────────────────────────────────────

local crc_table = {}
do
    for i = 0, 255 do
        local c = i
        for _ = 1, 8 do
            if c & 1 ~= 0 then
                c = 0xEDB88320 ~ (c >> 1)
            else
                c = c >> 1
            end
        end
        crc_table[i] = c
    end
end

local function crc32(data, init)
    local crc = init ~= nil and init or 0xFFFFFFFF
    for i = 1, #data do
        crc = crc_table[(crc ~ data:byte(i)) & 0xFF] ~ (crc >> 8)
    end
    return crc ~ 0xFFFFFFFF
end

-- ─── Adler-32 checksum ───────────────────────────────────────────────────────

local function adler32(data)
    local s1, s2 = 1, 0
    for i = 1, #data do
        s1 = (s1 + data:byte(i)) % 65521
        s2 = (s2 + s1) % 65521
    end
    return (s2 << 16) | s1
end

-- ─── Helpers ─────────────────────────────────────────────────────────────────

local function u32be(n)
    n = n & 0xFFFFFFFF
    return string.char((n>>24)&0xFF, (n>>16)&0xFF, (n>>8)&0xFF, n&0xFF)
end

local function u16le(n)
    return string.char(n & 0xFF, (n >> 8) & 0xFF)
end

-- ─── Zlib wrapper (uncompressed / stored deflate blocks) ─────────────────────
-- No compression; valid PNG per spec. Max block size = 65535 bytes.

local function zlib_store(data)
    local MAX_BLOCK = 65535
    local blocks   = {}
    local pos, n   = 1, #data

    -- Handle empty data: emit one empty stored block
    if n == 0 then
        blocks[1] = "\x01\x00\x00\xFF\xFF"
    else
        repeat
            local blen = math.min(MAX_BLOCK, n - pos + 1)
            local last  = (pos + blen > n) and 1 or 0
            blocks[#blocks+1] = string.char(last)
            blocks[#blocks+1] = u16le(blen)
            blocks[#blocks+1] = u16le(0xFFFF - blen)   -- ones-complement
            blocks[#blocks+1] = data:sub(pos, pos + blen - 1)
            pos = pos + blen
        until pos > n
    end

    -- zlib header: CMF=0x78 (deflate, 32K window), FLG=0x01
    -- (0x78*256 + 0x01) = 30721, and 30721 % 31 = 0  ✓
    return "\x78\x01" .. table.concat(blocks) .. u32be(adler32(data))
end

-- ─── PNG chunk ───────────────────────────────────────────────────────────────

local function png_chunk(ctype, data)
    return u32be(#data) .. ctype .. data .. u32be(crc32(ctype .. data))
end

-- ─── Public API ──────────────────────────────────────────────────────────────

--- Encode a pixel table as a PNG binary string.
-- @param pixels  table: pixels[y][x] = {r,g,b} or {r,g,b,a}
-- @param width   integer
-- @param height  integer
-- @param alpha   boolean (optional) – include alpha channel
-- @return        string containing raw PNG data
function M.encode(pixels, width, height, alpha)
    local color_type = alpha and 6 or 2   -- RGBA=6, RGB=2
    local channels   = alpha and 4 or 3

    -- Build raw (unfiltered) scanlines; each starts with filter byte 0x00
    local rows = {}
    for y = 1, height do
        local buf = { "\0" }
        local row = pixels[y] or {}
        for x = 1, width do
            local p = row[x] or {}
            buf[#buf+1] = string.char(p[1] or 0, p[2] or 0, p[3] or 0)
            if alpha then
                buf[#buf+1] = string.char(p[4] or 255)
            end
        end
        rows[y] = table.concat(buf)
    end

    local raw  = table.concat(rows)
    local ihdr = u32be(width) .. u32be(height)
                 .. "\x08"               -- bit depth = 8
                 .. string.char(color_type)
                 .. "\x00\x00\x00"       -- compression, filter, interlace

    return "\137PNG\r\n\26\n"
        .. png_chunk("IHDR", ihdr)
        .. png_chunk("IDAT", zlib_store(raw))
        .. png_chunk("IEND", "")
end

--- Save pixel table as a PNG file.
-- @param filename  string
-- @param pixels    table: pixels[y][x] = {r,g,b[,a]}
-- @param width     integer
-- @param height    integer
-- @param alpha     boolean (optional)
function M.save(filename, pixels, width, height, alpha)
    local f = assert(io.open(filename, "wb"), "Cannot open file: " .. filename)
    f:write(M.encode(pixels, width, height, alpha))
    f:close()
end

return M
