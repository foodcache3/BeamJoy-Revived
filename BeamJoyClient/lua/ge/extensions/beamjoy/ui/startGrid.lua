--- The race editor's start grid tool (direct request) : a whole grid of start positions laid out at
--- once, so many of them, in columns, along a line or a curve. The author clicks the front of the
--- grid on the ground, then points back along the track ; the grid follows the curve through them,
--- drawn live. Points are dragged to move them, right-clicked to remove them. "Apply" hands the
--- positions to the race editor, where each can still be moved by hand.
---
--- Required by raceEditor.lua (as propEditor.lua is), not an extension : it's given a host with
--- `apply(positions, append)`.
local M = {
    ---@type vec3[]? the points clicked, the front of the grid first ; nil : the tool's closed
    nodes = nil,
    ---@type BJStartGridOptions
    options = nil,
    ---@type integer? the point being dragged
    dragging = nil,
    ---@type integer? the point under the mouse
    hovered = nil,
    MAX_SLOTS = 64,
}

---@class BJStartGridOptions
---@field count integer
---@field columns integer cars side by side
---@field rowSpacing number metres between two rows
---@field columnSpacing number metres between two columns
---@field stagger number metres each column sits behind the one before it
---@field flip boolean the first slot on the left instead of the right

local MAX_NODES = 20
local STEP = .5          -- metres between two samples of the curve
local RAY = 1000         -- how far the mouse reaches, metres
local GRAB_RADIUS = .7   -- a point's, metres ; more from far away (GRAB_PER_METRE)
local GRAB_PER_METRE = .015

local host = nil
local slots = nil        -- the grid as it'd be applied, worked out again when something changes
local facing = nil       -- the way a single point's grid faces (the camera's as it was clicked)
local clickedAtMs = 0
local nodeColor, hotColor, slotColor

local function clamp(v, min, max, default)
    v = tonumber(v)
    if not v or v ~= v then return default end
    return math.max(min, math.min(max, v))
end

---@param o table?
---@return BJStartGridOptions
local function cleanOptions(o)
    o = type(o) == "table" and o or {}
    return {
        count = math.floor(clamp(o.count, 1, M.MAX_SLOTS, 10)),
        columns = math.floor(clamp(o.columns, 1, 8, 2)),
        rowSpacing = clamp(o.rowSpacing, 2, 50, 10),
        columnSpacing = clamp(o.columnSpacing, 1.5, 20, 4),
        stagger = clamp(o.stagger, 0, 25, 5),
        flip = o.flip == true,
    }
end
M.cleanOptions = cleanOptions

-- ---------------------------------------------------------------------------------------------
-- the layout : nothing of the game in it but vec3

---@param a vec3
---@param b vec3
---@param c vec3
---@param d vec3
---@param t number 0 to 1, from b to c
---@return vec3
local function catmullRom(a, b, c, d, t)
    local t2, t3 = t * t, t * t * t
    return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t2 + (b * 3 - a - c * 3 + d) * t3) * .5
end

--- the point before the first (or after the last), which isn't there : the bend goes on past the end as
--- it does inside, so the front row faces along the track. `far` mirrored across the middle of the end
--- segment ; without one, a straight line carried on
---@param last vec3 the end
---@param inner vec3 the point next to it
---@param far vec3? the one after that
---@return vec3
local function beyond(last, inner, far)
    local l = (inner - last):length()
    if not far or l < 1e-3 then return last * 2 - inner end
    local u = (inner - last) * (1 / l)
    return far - u * (2 * (far - (last + inner) * .5):dot(u))
end

--- the curve through the points, as a line of short steps. Two points : a straight line
---@param nodes vec3[]
---@return vec3[]
local function curveOf(nodes)
    local out = { nodes[1] }
    for i = 1, #nodes - 1 do
        local b, c = nodes[i], nodes[i + 1]
        local a = nodes[i - 1] or beyond(b, c, nodes[i + 2])
        local d = nodes[i + 2] or beyond(c, b, nodes[i - 1])
        local n = math.max(1, math.ceil((c - b):length() / STEP))
        for k = 1, n do out[#out + 1] = catmullRom(a, b, c, d, k / n) end
    end
    return out
end
M.curveOf = curveOf

---@param v vec3
---@return vec3? flat, unit
local function flatUnit(v)
    local f = vec3(v.x, v.y, 0)
    local l = f:length()
    return l > 1e-4 and f * (1 / l) or nil
end

--- a point `distance` metres back along the curve, and the way to the front there. Past its end, the
--- grid carries on straight
---@param curve vec3[]
---@param back vec3 the way back when the curve has no length (a single point)
---@param distance number
---@return vec3 pos, vec3 dir
local function along(curve, back, distance)
    local dir = back
    for i = 1, #curve - 1 do
        local a, b = curve[i], curve[i + 1]
        local l = (b - a):length()
        dir = flatUnit(b - a) or dir
        if l > 0 and distance <= l then return a + (b - a) * (distance / l), dir * -1 end
        distance = distance - l
    end
    return curve[#curve] + dir * distance, dir * -1
end

--- where every slot goes, slot 1 at the front
---@param nodes vec3[]
---@param o BJStartGridOptions
---@param front vec3? the way a single point's grid faces
---@return {pos: vec3, dir: vec3}[]
local function layout(nodes, o, front)
    if #nodes == 0 then return {} end
    local curve = curveOf(nodes)
    local back = (front and flatUnit(front) or vec3(0, 1, 0)) * -1
    local out = {}
    for i = 1, o.count do
        local row, column = math.floor((i - 1) / o.columns), (i - 1) % o.columns
        local pos, dir = along(curve, back, row * o.rowSpacing + column * o.stagger)
        local right = vec3(dir.y, -dir.x, 0)
        -- the first slot on the right (seen from the cars), the next ones to its left
        local side = ((o.columns - 1) / 2 - column) * o.columnSpacing * (o.flip and -1 or 1)
        out[i] = { pos = pos + right * side, dir = dir }
    end
    return out
end
M.layout = layout

-- ---------------------------------------------------------------------------------------------

--- down on the track beside the curve : the first solid thing under a point just above it (not the
--- terrain's height, a grid on a bridge would drop off it)
---@param pos vec3
---@return vec3
local function grounded(pos)
    local from = pos + vec3(0, 0, 3)
    local d = castRayStatic(from, vec3(0, 0, -1), 12)
    return d and d > 0 and d < 12 and vec3(pos.x, pos.y, from.z - d) or pos
end

local function pushState()
    local length = 0
    if M.nodes and #M.nodes > 1 then
        local curve = curveOf(M.nodes)
        for i = 1, #curve - 1 do length = length + (curve[i + 1] - curve[i]):length() end
    end
    beamjoy_communications_ui.send("BJEditorRaceGrid",
        { open = M.nodes ~= nil, points = M.nodes and #M.nodes or 0, length = math.floor(length + .5) })
end

local function changed()
    slots = nil
    pushState()
end

---@param h {apply: fun(positions: table[], append: boolean)}
function M.attach(h) host = h end

function M.isOpen() return M.nodes ~= nil end

--- whether a click now is this tool's (or was, a moment ago : the editor's own click selection may
--- hear it after)
---@return boolean
function M.ownsClick()
    return M.nodes ~= nil or GetCurrentTimeMillis() - clickedAtMs < 300
end

---@param options table?
function M.open(options)
    M.nodes, M.dragging, M.hovered, facing = {}, nil, nil, nil
    M.options = cleanOptions(options)
    changed()
end

function M.close()
    if not M.nodes then return end
    M.nodes, M.dragging, M.hovered, slots = nil, nil, nil, nil
    pushState()
end

---@param options table?
function M.setOptions(options)
    M.options = cleanOptions(options)
    slots = nil
end

function M.clear()
    if not M.nodes then return end
    M.nodes, M.dragging, M.hovered = {}, nil, nil
    changed()
end

---@return {pos: vec3, dir: vec3}[]
local function currentSlots()
    if not slots then
        slots = layout(M.nodes, M.options, facing)
        for _, s in ipairs(slots) do s.pos = grounded(s.pos) end
    end
    return slots
end

---@param append boolean? after the positions there, instead of in their place
function M.apply(append)
    if not M.nodes or #M.nodes == 0 or not host then return end
    local positions = {}
    for i, s in ipairs(currentSlots()) do
        positions[i] = { pos = { x = s.pos.x, y = s.pos.y, z = s.pos.z }, dir = { x = s.dir.x, y = s.dir.y, z = 0 } }
    end
    M.close()
    host.apply(positions, append == true)
end

---@param camPos vec3
---@param ray vec3 unit
---@return integer? the point under the mouse
local function nodeUnder(camPos, ray)
    local best, bestAt
    for i, n in ipairs(M.nodes) do
        local to = n + vec3(0, 0, .3) - camPos
        local t = to:dot(ray)
        if t > 0 and (to - ray * t):length() <= math.max(GRAB_RADIUS, t * GRAB_PER_METRE) and
            (not bestAt or t < bestAt) then
            best, bestAt = i, t
        end
    end
    return best
end

local function draw()
    nodeColor = nodeColor or BJColor(1, 1, 1, .9)
    hotColor = hotColor or BJColor(1, .4, 0, 1)

    slotColor = slotColor or BJColor(.3, 1, .4, .9)
    local up = vec3(0, 0, .3)
    for i, n in ipairs(M.nodes) do
        shape.Sphere(n + up, .4, (i == M.hovered or i == M.dragging) and hotColor or nodeColor)
    end
    if #M.nodes > 1 then
        local curve = curveOf(M.nodes)
        -- every fourth sample is smooth enough to look at
        local from = curve[1]
        for i = 2, #curve do
            if i % 4 == 1 or i == #curve then
                debugDrawer:drawLineInstance(from + up, curve[i] + up, 3, ColorF(1, 1, 1, .7))
                from = curve[i]
            end
        end
    end
    for i, s in ipairs(currentSlots()) do
        shape.Arrow(s.pos + vec3(0, 0, .5) + s.dir * 1.5, s.dir, 1.5, slotColor)
        shape.Text(tostring(i), s.pos + vec3(0, 0, 1.6))
    end
end

--- per frame, from the race editor ; false when the tool's closed
---@return boolean
function M.onUpdate()
    if not M.nodes then return false end
    local io = ui_imgui.GetIO()
    local overUI = (getCEFFocusMouse and getCEFFocusMouse() == true) or (io ~= nil and io.WantCaptureMouse == true)
    local camPos, ray = camera.mouseRay()
    if M.dragging and not ui_imgui.IsMouseDown(ui_imgui.MouseButton_Left) then
        M.dragging = nil
        pushState()
    end
    M.hovered = nil
    if camPos and not overUI then
        local dist = castRayStatic(camPos, ray, RAY)
        local hit = dist and dist > 0 and dist < RAY and camPos + ray * dist or nil
        if M.dragging then
            if hit then
                M.nodes[M.dragging] = hit
                slots = nil
            end
        else
            M.hovered = nodeUnder(camPos, ray)
            if ui_imgui.IsMouseClicked(ui_imgui.MouseButton_Left) then
                clickedAtMs = GetCurrentTimeMillis()
                if M.hovered then
                    M.dragging = M.hovered
                elseif hit and #M.nodes < MAX_NODES then
                    if #M.nodes == 0 then
                        local _, dir = camera.getPositionRotation(false)
                        facing = dir and flatUnit(dir) or nil
                    end
                    M.nodes[#M.nodes + 1] = hit
                    changed()
                end
            end
        end
    end
    draw()
    return true
end

--- a right-click takes away the point under the mouse. On the click (not the press) : the right
--- button held turns the camera
function M.onRightClick()
    if not M.nodes then return end
    local camPos, ray = camera.mouseRay()
    local i = camPos and nodeUnder(camPos, ray)
    if not i then return end
    table.remove(M.nodes, i)
    M.dragging, M.hovered = nil, nil
    changed()
end

return M
