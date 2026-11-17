-- PallyPower Bless My Target: one key (or macro) that casts the blessing PallyPower assigns you for a player's class
-- (or that player's own override) on whoever you're pointing at. PallyPower's buttons pick a class or a person from
-- its window, and its Auto Buff key works through the whole group; neither follows your target.
--
-- Who gets it, first match wins (the same order as Bartender4's smart targeting):
--   1. your mouseover, if it's a friendly player (option "mouseover", on by default), unit frames included;
--   2. your target, if you can assist it;
--   3. your target's target, if your target is hostile and is targeting a friendly player (option "tot", on).
-- Action bar add-ons only apply their own mouseover/assist targeting to buttons holding a spell, never to a macro,
-- so this add-on picks the unit itself.
--
-- PallyPower Forever (v1.6.10):
--   PallyPower is a global AceAddon object.
--   PallyPower:GetClassID(token)            -> its class column, or -1.
--   PallyPower:GetSpellID(classID, name)    -> your normal and greater blessing index. A per-player override
--                                              (PallyPower_NormalAssignments) wins over the class assignment.
--   PallyPower:CanBuffBlessing(n, g, unit)  -> the spell to cast: the plain name at level 60+, else
--                                              "Name(Rank N)" for the best rank the unit's level allows; nil for
--                                              Salvation on yourself. PallyPower's own buttons cast this string.
--   Player names are keyed by GetUnitName(unit, true); so are ours.
-- Blizzard's Forever UI source (github.com/Gethe/wow-ui-source, "forever" branch):
--   Blizzard_FrameXML/SecureTemplates.lua: type "spell" calls CastSpellByName(spell, unit). A secure button acts on
--     key down or key up; the "useOnKeyDown" attribute overrides the ActionButtonUseKeyDown CVar. We set it false so
--     a plain "/click PallyPowerBlessMyTargetButton" macro works too.
--
-- Attributes on a secure button can't change in combat. So the unit and blessing are chosen out of combat (on
-- target, target's-target and mouseover changes, and again just before each click). In combat the button keeps
-- its last choice, and a press where a fresh choice would differ says so in chat instead of guessing.

local ADDON = ...

local BUTTON = "PallyPowerBlessMyTargetButton"
local PREFIX = "|cfff5d36bPallyPower Bless My Target:|r"
local DEFAULTS = { mouseover = true, tot = true }

local db, button, eventFrame, category

local function Print(...) print(PREFIX, ...) end

BINDING_HEADER_PALLYPOWERBLESSMYTARGET = "PallyPower Bless My Target"
_G["BINDING_NAME_CLICK " .. BUTTON .. ":LeftButton"] = "Bless my target (PallyPower assignment)"

-------------------------------------------------------------------------------
-- Choosing the unit and the blessing
-------------------------------------------------------------------------------

-- Values that are secret during restricted combat can't be compared; treat them as unreadable.
local function Plain(...)
	if not issecretvalue then return true end
	for i = 1, select("#", ...) do
		if issecretvalue((select(i, ...))) then return false end
	end
	return true
end

local function PallyPowerReady()
	local PP = _G.PallyPower
	return PP and PP.GetClassID and PP.GetSpellID and PP.CanBuffBlessing and PP.Spells and PP.player and PP
end

-- "ok" if the unit is a friendly player we can bless; else a reason.
local function Check(unit)
	local exists = UnitExists(unit)
	if not Plain(exists) then return "unreadable" end
	if not exists then return "none" end
	local isPlayer, canAssist = UnitIsPlayer(unit), UnitCanAssist("player", unit)
	if not Plain(isPlayer, canAssist) then return "unreadable" end
	if not canAssist then return "hostile" end
	if not isPlayer then return "npc" end
	return "ok"
end

-- Which unit gets the blessing: unit, or nil + reason.
local function PickUnit()
	if db.mouseover and Check("mouseover") == "ok" then return "mouseover" end
	local t = Check("target")
	if t == "ok" then return "target" end
	if t == "hostile" and db.tot and Check("targettarget") == "ok" then return "targettarget" end
	if t == "none" then return nil, db.mouseover and "no friendly player under the mouse and no target." or "no target." end
	if t == "npc" then return nil, "target isn't a player." end
	if t == "hostile" then
		return nil, db.tot and "target is hostile and isn't targeting a friendly player." or "target is hostile."
	end
	return nil, "can't read the target right now."
end

-- What to cast and on whom: spell, unit; or nil, nil, reason.
local function Pick()
	local PP = PallyPowerReady()
	if not PP then return nil, nil, "PallyPower isn't loaded." end
	local unit, why = PickUnit()
	if not unit then return nil, nil, why end
	local className, token = UnitClass(unit)
	local name = GetUnitName(unit, true)
	if not (Plain(token, name) and token and name) then return nil, nil, "can't read that player right now." end
	local classID = PP:GetClassID(token)
	if not classID or classID < 1 then return nil, nil, ("PallyPower has no column for %s."):format(className or token) end
	local normal, greater = PP:GetSpellID(classID, name)
	if not normal or normal == 0 then
		return nil, nil, ("PallyPower has no blessing assigned to you for %s."):format(className or token)
	end
	local spell = PP:CanBuffBlessing(normal, greater or 0, unit)
	if not spell or spell == "" then
		return nil, nil, ("you can't cast %s on %s."):format(PP.Spells[normal] or "that blessing", name)
	end
	return spell, unit
end

local UNIT_LABEL = { mouseover = "mouseover", target = "target", targettarget = "target's target" }

local function Describe(spell, unit)
	if not spell then return "nothing" end
	return ("%s on your %s"):format(spell, UNIT_LABEL[unit] or unit)
end

-------------------------------------------------------------------------------
-- The secure button
-------------------------------------------------------------------------------

local function Set(spell, unit)
	if not button or InCombatLockdown() then return end
	button:SetAttribute("spell", spell)
	button:SetAttribute("unit", unit)
	button.current, button.currentUnit = spell, unit
end

local function Refresh()
	if not db then return end
	Set(Pick())
end

local function CreateButton()
	local b = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
	b:Hide()
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetAttribute("useOnKeyDown", false)
	b:SetAttribute("type", "spell")
	b:SetScript("PreClick", function(_, _, down)
		if down then return end -- the cast happens on release (useOnKeyDown false); check once
		local spell, unit, why = Pick()
		if InCombatLockdown() then
			if spell ~= b.current or unit ~= b.currentUnit then
				Print(("in combat the button can't change: it casts %s (now it would be %s)."):format(
					Describe(b.current, b.currentUnit), spell and Describe(spell, unit) or why))
			end
		else
			Set(spell, unit)
			if not spell then Print(why) end
		end
	end)
	return b
end

local EVENTS = {
	"PLAYER_TARGET_CHANGED",
	"UPDATE_MOUSEOVER_UNIT",
	"PLAYER_REGEN_ENABLED", -- catch up on changes made in combat
	"GROUP_ROSTER_UPDATE",
	"PLAYER_LEVEL_UP",
}

-------------------------------------------------------------------------------
-- Settings page and slash command
-------------------------------------------------------------------------------

local function Var(key) return "PALLYPOWERBLESSMYTARGET_" .. key:upper() end

local function BuildSettings()
	category = Settings.RegisterVerticalLayoutCategory("PallyPower Bless My Target")
	local function Checkbox(key, name, tooltip)
		local s = Settings.RegisterAddOnSetting(category, Var(key), key, db, Settings.VarType.Boolean, name, DEFAULTS[key])
		s:SetValueChangedCallback(Refresh)
		Settings.CreateCheckbox(category, s, tooltip)
	end
	Checkbox("mouseover", "Mouseover first",
		"Bless the friendly player under your mouse (in the world or on a unit frame) before your target.")
	Checkbox("tot", "Target's target when hostile",
		"When your target is an enemy, bless the friendly player it's targeting.")
	Settings.RegisterAddOnCategory(category)
end

-- Through Settings.SetValue so an open settings page updates too; falls back to writing the table directly.
local function SetOption(key, value)
	if not pcall(Settings.SetValue, Var(key), value) then db[key] = value end
	Refresh()
end

local HELP = "/bmt check | mouseover on|off | tot on|off. Bind a key in Options > Keybindings > AddOns, "
	.. "or use a macro: /click " .. BUTTON

SLASH_PALLYPOWERBLESSMYTARGET1 = "/bmt"
SLASH_PALLYPOWERBLESSMYTARGET2 = "/ppbmt"
SlashCmdList.PALLYPOWERBLESSMYTARGET = function(msg)
	if not db then
		Print("still loading.")
		return
	end
	local cmd, val = (msg or ""):lower():match("^%s*(%S*)%s*(%S*)")
	if cmd == "" then
		Settings.OpenToCategory(category:GetID())
	elseif cmd == "check" then
		local spell, unit, why = Pick()
		if spell then
			Print(("would cast %s (%s)."):format(Describe(spell, unit), GetUnitName(unit, true)))
		else
			Print(why)
		end
	elseif (cmd == "mouseover" or cmd == "tot") and (val == "on" or val == "off") then
		SetOption(cmd, val == "on")
		Print(("%s %s."):format(cmd == "tot" and "target's target" or "mouseover", val))
	else
		Print(HELP)
	end
end

-------------------------------------------------------------------------------
-- Load
-------------------------------------------------------------------------------

EventUtil.ContinueOnAddOnLoaded(ADDON, function()
	PallyPowerBlessMyTargetDB = PallyPowerBlessMyTargetDB or {}
	db = PallyPowerBlessMyTargetDB
	for k, v in pairs(DEFAULTS) do
		if db[k] == nil then db[k] = v end
	end
	BuildSettings()
	button = CreateButton()
	eventFrame = CreateFrame("Frame")
	eventFrame:SetScript("OnEvent", Refresh)
	for _, e in ipairs(EVENTS) do eventFrame:RegisterEvent(e) end
	eventFrame:RegisterUnitEvent("UNIT_TARGET", "target") -- your target's target changed
	Refresh()
end)
