-- FriendGlow: a list of names, each with a colour. Those players (or creatures) get a border
-- in that colour on Blizzard's raid and party frames and around their nameplate, so
-- friends are easy to find in a battleground or anywhere else. Only you need the addon:
-- nothing is sent to anyone, and nobody else sees the border.
--
-- Names are matched without spaces and capital letters, on any realm, so "Fader Tom" finds
-- Fadertom. The list is saved for your whole account (FriendGlowDB.names).
-- Friendly nameplates can be forbidden to addons in instances; then only the raid frame shows it.
--
-- /fglow add Fader Tom green    add a name, or change its colour
-- /fglow remove Fader Tom       take a name off the list
-- /fglow list | colors          show the list, or the colour names
-- Right-click menus on players (unit frames, raid frames, names in chat) get "Highlight" and
-- "Remove highlight" too (Menu.lua).
-- Colours: a name from COLORS, or a hex code like ff8800.

local _, ns = ...

-- The highlight is a frame of even thickness on all four sides, built from four strips per
-- ring, so it never stretches the way one scaled texture does: a solid line plus a fainter
-- band next to it that reads as a soft glow. Sizes are UI units, at least one pixel each.
local LINE = 2 -- solid line
local SOFT = 3 -- fainter band
local SOFT_ALPHA = 0.35
local PLATE_GAP = 1 -- space between the nameplate health bar and the line

-- Colour names for the commands, in the order new names get them.
local COLOR_ORDER = { "green", "blue", "pink", "orange", "cyan", "purple", "yellow", "red", "white" }
local COLORS = {
    green = { 0.2, 1, 0.3 },
    blue = { 0.25, 0.55, 1 },
    pink = { 1, 0.4, 0.8 },
    orange = { 1, 0.55, 0.1 },
    cyan = { 0.2, 0.95, 1 },
    purple = { 0.7, 0.35, 1 },
    yellow = { 1, 0.9, 0.15 },
    red = { 1, 0.2, 0.2 },
    white = { 1, 1, 1 },
}

local plates = {} -- nameplate unit token -> nameplate frame, while shown
local unitFrames = setmetatable({}, { __mode = "k" })

-- "Fader Tom" -> "fadertom": how names are compared.
local function Key(name)
    return (tostring(name or ""):gsub("%s", ""):lower())
end

local function List()
    FriendGlowDB = FriendGlowDB or {}
    FriendGlowDB.names = FriendGlowDB.names or {}
    return FriendGlowDB.names
end

local function Say(msg)
    print("|cff66ff99FriendGlow|r: " .. tostring(msg))
end

local function Find(name)
    local key = Key(name)
    for i, entry in ipairs(List()) do
        if Key(entry.name) == key then return i, entry end
    end
end

-- { r, g, b } for a colour name or a hex code ("ff8800", "#ff8800"), or nil.
local function ParseColor(text)
    text = tostring(text or ""):lower()
    if COLORS[text] then return COLORS[text] end
    local hex = text:match("^#?(%x%x%x%x%x%x)$")
    if hex then
        return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
    end
end

-- The highlight colour for `unit` (a player or a creature), or nil.
local function ColorFor(unit)
    if not unit or not UnitExists(unit) then return nil end
    local name = UnitName(unit)
    if not name or (issecretvalue and issecretvalue(name)) then return nil end
    local _, entry = Find(name)
    return entry and ParseColor(entry.color)
end

local function ColorText(entry)
    local c = ParseColor(entry.color) or COLORS.white
    return ("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, entry.name)
end

---------------------------------------------------------------- display

-- One ring: four strips around `anchor`. `outer` is how far the ring's outer edge sits outside
-- the anchor's edge (negative: inside it), `size` its thickness. The strips don't overlap at
-- the corners, so a see-through ring is evenly bright all the way round.
local function NewRing(parent, layer, sublevel, anchor, outer, size)
    local inner = outer - size
    local ring = {}
    for i = 1, 4 do
        local tex = parent:CreateTexture(nil, layer, nil, sublevel)
        tex:SetColorTexture(1, 1, 1, 1)
        ring[i] = tex
    end
    local top, bottom, left, right = ring[1], ring[2], ring[3], ring[4]
    top:SetPoint("TOPLEFT", anchor, "TOPLEFT", -outer, outer)
    top:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", outer, outer)
    PixelUtil.SetHeight(top, size, 1)
    bottom:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", -outer, -outer)
    bottom:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", outer, -outer)
    PixelUtil.SetHeight(bottom, size, 1)
    left:SetPoint("TOPLEFT", anchor, "TOPLEFT", -outer, inner)
    left:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", -outer, -inner)
    PixelUtil.SetWidth(left, size, 1)
    right:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", outer, inner)
    right:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", outer, -inner)
    PixelUtil.SetWidth(right, size, 1)
    return ring
end

-- A solid ring and a soft one. On a nameplate both sit outside the health bar, the soft one
-- outermost; on a raid frame both sit inside the frame's edge, the soft one innermost, so
-- neighbouring frames don't cover them.
local function NewBorder(parent, layer, anchor, outside)
    local border = {}
    if outside then
        border.line = NewRing(parent, layer, 2, anchor, PLATE_GAP + LINE, LINE)
        border.soft = NewRing(parent, layer, 1, anchor, PLATE_GAP + LINE + SOFT, SOFT)
    else
        border.line = NewRing(parent, layer, 2, anchor, 0, LINE)
        border.soft = NewRing(parent, layer, 1, anchor, -LINE, SOFT)
    end
    return border
end

local function ShowBorder(border, color)
    for _, tex in ipairs(border.line) do
        if color then
            tex:SetVertexColor(color[1], color[2], color[3], 1)
            tex:Show()
        else
            tex:Hide()
        end
    end
    for _, tex in ipairs(border.soft) do
        if color then
            tex:SetVertexColor(color[1], color[2], color[3], SOFT_ALPHA)
            tex:Show()
        else
            tex:Hide()
        end
    end
end

-- Around the health bar of Blizzard's nameplate (or Plater's).
local function UpdatePlate(unit)
    local plate = plates[unit]
    if not plate then return end
    local border = plate.FriendGlowBorder
    if not border then
        local uf = plate.UnitFrame
        local anchor = (uf and (uf.HealthBarsContainer or uf.healthBar))
            or (plate.unitFrame and plate.unitFrame.healthBar) or plate
        border = NewBorder(plate, "ARTWORK", anchor, true)
        plate.FriendGlowBorder = border
    end
    ShowBorder(border, ColorFor(unit))
end

-- Blizzard's raid and party frames (CompactUnitFrame): a border just inside the frame's edge.
-- Nameplates use the same frame type; they are handled by UpdatePlate instead.
local function UpdateUnitFrame(frame)
    if frame:IsForbidden() then return end
    local unit = frame.unit
    if type(unit) == "string" and unit:find("^nameplate") then return end
    unitFrames[frame] = true
    local border = frame.FriendGlowBorder
    if not border then
        if not unit then return end
        border = NewBorder(frame, "OVERLAY", frame, false)
        frame.FriendGlowBorder = border
    end
    ShowBorder(border, unit and ColorFor(unit))
end

local function UpdateAll()
    for unit in pairs(plates) do UpdatePlate(unit) end
    for frame in pairs(unitFrames) do UpdateUnitFrame(frame) end
end

---------------------------------------------------------------- command

local function ShowList()
    local list = List()
    if #list == 0 then
        Say("nobody on the list. Add someone: /fglow add Fader Tom green, or right-click them and choose Highlight.")
        return
    end
    local names = {}
    for i, entry in ipairs(list) do names[i] = ColorText(entry) .. " (" .. entry.color .. ")" end
    Say("highlighted: " .. table.concat(names, ", "))
end

local function NextColor()
    local used = {}
    for _, entry in ipairs(List()) do used[entry.color] = true end
    for _, name in ipairs(COLOR_ORDER) do
        if not used[name] then return name end
    end
    return COLOR_ORDER[1]
end

-- "Fader Tom green" -> "Fader Tom", "green". The colour is the last word, if it is one.
local function SplitNameColor(text)
    local name, last = text:match("^(.-)%s+(%S+)$")
    if last and ParseColor(last) then return strtrim(name), (last:lower():gsub("^#", "")) end
    return strtrim(text), nil
end

---------------------------------------------------------------- list changes (also for Menu.lua)

-- Adds `name` (or changes its colour). Without a colour a new name gets the next unused one.
function ns.Add(name, color)
    local _, entry = Find(name)
    if entry then
        entry.color = color or entry.color
        entry.name = name
    else
        entry = { name = name, color = color or NextColor() }
        table.insert(List(), entry)
    end
    UpdateAll()
    Say("highlighting " .. ColorText(entry) .. " (" .. entry.color .. ").")
end

function ns.Remove(name)
    local index, entry = Find(name)
    if not index then return false end
    table.remove(List(), index)
    UpdateAll()
    Say("stopped highlighting " .. entry.name .. ".")
    return true
end

function ns.Find(name) return select(2, Find(name)) end
ns.COLOR_ORDER = COLOR_ORDER
ns.ColorText = ColorText

local function Command(text)
    local action, rest = tostring(text or ""):match("^%s*(%S*)%s*(.-)%s*$")
    action = action:lower()
    if action == "add" or action == "color" or action == "colour" then
        local name, color = SplitNameColor(rest)
        if name == "" then
            Say("which name? For example: /fglow add Fader Tom green")
            return
        end
        ns.Add(name, color)
    elseif action == "remove" or action == "del" then
        if not ns.Remove(rest) then Say("'" .. rest .. "' isn't on the list.") end
    elseif action == "list" then
        ShowList()
    elseif action == "colors" or action == "colours" then
        local names = {}
        for i, name in ipairs(COLOR_ORDER) do names[i] = ColorText({ name = name, color = name }) end
        Say("colours: " .. table.concat(names, ", ") .. ", or a hex code like ff8800.")
    else
        Say("a coloured border on raid frames and nameplates for the names on your list:")
        print("  /fglow add Fader Tom green - add a name (or change its colour)")
        print("  /fglow remove Fader Tom - take it off the list")
        print("  /fglow list, /fglow colors")
        print("  Or right-click a player's portrait, raid frame or name in chat: Highlight / Remove highlight.")
        print("  Spaces and capital letters in names don't matter. Turn on friendly nameplates with Shift+V.")
        ShowList()
    end
end

SLASH_FRIENDGLOW1 = "/fglow"
SLASH_FRIENDGLOW2 = "/friendglow"
SlashCmdList.FRIENDGLOW = Command

---------------------------------------------------------------- events

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        plates[unit] = C_NamePlate.GetNamePlateForUnit(unit)
        UpdatePlate(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local plate = plates[unit]
        if plate and plate.FriendGlowBorder then ShowBorder(plate.FriendGlowBorder, nil) end
        plates[unit] = nil
    elseif event == "GROUP_ROSTER_UPDATE" then
        -- A raid slot can get a new player without its frame changing unit.
        C_Timer.After(0, UpdateAll)
    elseif event == "PLAYER_LOGIN" then
        if CompactUnitFrame_UpdateAll then
            hooksecurefunc("CompactUnitFrame_UpdateAll", UpdateUnitFrame)
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        wipe(plates)
    end
end)
