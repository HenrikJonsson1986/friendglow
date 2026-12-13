-- FriendGlow: "Highlight" and "Remove highlight" in the right-click menus of players and
-- creatures (target, focus and party portraits, raid frames, names in chat, the friends list).
-- Uses Blizzard's menu hook for addons (Menu.ModifyMenu, see Blizzard_Menu's
-- 11_0_0_MenuImplementationGuide.lua): menus are tagged MENU_UNIT_<type>, and adding entries
-- this way doesn't taint the menu's own buttons.
-- Right-clicking a character in the 3D world doesn't open a menu in WoW; use its portrait or
-- raid frame instead.

local _, ns = ...

-- Unit menu types (Blizzard_UnitPopupShared/UnitPopupSharedMenus.lua). SELF is left out:
-- highlighting yourself isn't useful.
local MENU_TYPES = {
    "PLAYER", "ENEMY_PLAYER", "PARTY", "RAID_PLAYER", "RAID", "FRIEND", "CHAT_ROSTER", "TARGET",
}

-- The name the menu is about, without a realm: from its unit, or the name it was opened for
-- (names in chat and the friends list have no unit).
local function MenuName(contextData)
    if type(contextData) ~= "table" then return nil end
    local name = contextData.name
    if contextData.unit and UnitExists(contextData.unit) then
        local unitName = UnitName(contextData.unit)
        if unitName and not (issecretvalue and issecretvalue(unitName)) then name = unitName end
    end
    if type(name) ~= "string" or name == "" then return nil end
    return (name:match("^([^%-]+)")) -- "Name-Realm" -> "Name"
end

local function AddEntries(_, rootDescription, contextData)
    local name = MenuName(contextData)
    if not name then return end
    rootDescription:CreateDivider()
    local entry = ns.Find(name)
    if not entry then
        rootDescription:CreateButton("Highlight", function() ns.Add(name) end)
        return
    end
    local colors = rootDescription:CreateButton("Highlight colour")
    for _, color in ipairs(ns.COLOR_ORDER) do
        colors:CreateButton(ns.ColorText({ name = color, color = color }), function() ns.Add(name, color) end)
    end
    rootDescription:CreateButton("Remove highlight", function() ns.Remove(name) end)
end

if Menu and Menu.ModifyMenu then
    for _, menuType in ipairs(MENU_TYPES) do
        Menu.ModifyMenu("MENU_UNIT_" .. menuType, AddEntries)
    end
end
