--[[
LibForeverFactions-1.0: WoW Forever's factions, who starts where with each, what their standings let
one buy, and the quests that give reputation with them and how much.
https://github.com/Danpiel/LibForeverFactions - MIT licence; where the data comes from: NOTICE.md.

	local LFF = LibStub("LibForeverFactions-1.0")
	local faction = LFF:GetFaction(576)                                -- Timbermaw Hold
	local race, class = select(3, UnitRace("player")), select(3, UnitClass("player"))
	print(LFF:GetFactionName(faction), LFF:GetStandingName(select(2, LFF:GetStartingReputation(faction, race, class))))
	for _, questID in ipairs(LFF:GetQuestsForFaction(576)) do
		print(LFF:GetQuestTitle(questID), LFF:GetQuestReputation(questID, 576))
	end

The data files (Data/*.lua) are rebuilt three times a day by the repository's CI from the game's own tables,
EG Link (the quests' rewards players' games got, vendors players saw) and AllTheThings; a release is
made when they change. README.md documents every function and the records they return. The records
are the library's own tables: read them, don't change them.
]]

local MAJOR, MINOR = "LibForeverFactions-1.0", 2026122303
assert(LibStub, MAJOR .. " needs LibStub")
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then
	return
end

lib.version = "2026.12.23.3"

-- The data files lib.xml loads after this one fill these tables, but only while this copy is
-- loading, which Loaded.lua ends: an older copy, or the same one, embedded in another addon and
-- loaded after this one leaves the data as this copy put it.
lib.loading = true
lib.factions = {}
lib.quests = {}
lib.npcs = {}
lib.objects = {}
lib.prices = {}
lib.names = {}
lib.build = nil
lib.index = nil

local ipairs, pairs, type, sort = ipairs, pairs, type, table.sort
local EMPTY = {}

-- The reputation each standing starts at, 1 Hated .. 8 Exalted (the game's: Exalted ends at 42999),
-- and the standings' English names.
local FLOOR = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
local TOP = 43000
local STANDING_NAMES = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
lib.standings = FLOOR

local function Add(map, key, value)
	local list = map[key]
	if not list then
		list = {}
		map[key] = list
	end
	list[#list + 1] = value
end

-- (built on first use, again after a newer copy loaded: the factions by ID, each group's factions, the
-- quests that give each faction reputation, in level order, and the standing and faction each reward
-- item needs)
local function Index()
	local index = lib.index
	if index then
		return index
	end
	index = { faction = {}, group = {}, quests = {}, reward = {} }
	for _, faction in ipairs(lib.factions) do
		index.faction[faction.id] = faction
		if faction.parent then
			Add(index.group, faction.parent, faction)
		end
		local rewards = faction.rewards or EMPTY
		for i = 1, #rewards, 2 do
			local item = rewards[i + 1]
			if not index.reward[item] then
				index.reward[item] = { faction, rewards[i] }
			end
		end
	end
	for questID, quest in pairs(lib.quests) do
		local rep = quest.reputation or EMPTY
		for i = 1, #rep, 2 do
			Add(index.quests, rep[i], questID)
		end
	end
	local quests = lib.quests
	local function ByLevel(a, b)
		local la, lb = quests[a].level or 0, quests[b].level or 0
		if la ~= lb then
			return la < lb
		end
		return a < b
	end
	for _, list in pairs(index.quests) do
		sort(list, ByLevel)
	end
	lib.index = index
	return index
end

--- Every faction one can gain or lose reputation with, and the groups they're in (Alliance, Horde,
--- Alliance Forces, Horde Forces, Steamwheedle Cartel), by English name.
--- @return table[] factions
function lib:GetFactions()
	return lib.factions
end

--- A faction by its ID (the game's: 72 Stormwind, 529 Argent Dawn, 576 Timbermaw Hold...).
--- @param factionID number
--- @return table|nil faction
function lib:GetFaction(factionID)
	return Index().faction[factionID]
end

--- The factions of a group (a faction record whose header is true, or its ID), by English name.
--- @param group table|number
--- @return table[] factions (empty if none)
function lib:GetFactionsInGroup(group)
	return Index().group[type(group) == "table" and group.id or group] or EMPTY
end

--- The group a faction is in (Stormwind: Alliance), or nil.
--- @param faction table
--- @return table|nil group
function lib:GetGroup(faction)
	return faction.parent and Index().faction[faction.parent] or nil
end

--- A faction's name in the game's language (English where the game has no other).
--- @param faction table
--- @return string
function lib:GetFactionName(faction)
	local names = lib.names.faction
	return names and names[faction.id] or faction.name
end

-- (the game's own description of a faction, in its language, where the client has one)
local function GameDescription(id)
	local C = C_Reputation
	if C and C.GetFactionDataByID then
		local ok, data = pcall(C.GetFactionDataByID, id)
		if ok and type(data) == "table" and type(data.description) == "string" and data.description ~= "" then
			return data.description
		end
	end
	if GetFactionInfoByID then
		local ok, _, description = pcall(GetFactionInfoByID, id)
		if ok and type(description) == "string" and description ~= "" then
			return description
		end
	end
	return nil
end

--- A faction's description in the game's language (the game's own; English where the game gives
--- none); nil for a group and the few the game doesn't describe.
--- @param faction table
--- @return string|nil
function lib:GetFactionDescription(faction)
	return GameDescription(faction.id) or faction.description
end

--- The standing a reputation is at, and the reputation that standing starts at and the next one does.
--- @param reputation number (-42000 .. 42999)
--- @return number standing (1 Hated .. 8 Exalted), number bottom, number top
function lib:GetStanding(reputation)
	local standing = 1
	for i = 8, 1, -1 do
		if reputation >= FLOOR[i] then
			standing = i
			break
		end
	end
	return standing, FLOOR[standing], FLOOR[standing + 1] or TOP
end

--- The reputation a standing starts at (5 Friendly: 3000).
--- @param standing number 1 Hated .. 8 Exalted
--- @return number|nil reputation
function lib:GetStandingFloor(standing)
	return FLOOR[standing]
end

--- A standing's name in the game's language (FACTION_STANDING_LABEL1..8), English where it has none.
--- @param standing number 1 Hated .. 8 Exalted
--- @return string|nil
function lib:GetStandingName(standing)
	local label = _G and _G["FACTION_STANDING_LABEL" .. tostring(standing)]
	if type(label) == "string" and label ~= "" then
		return label
	end
	return STANDING_NAMES[standing]
end

local function Has(list, value)
	for _, v in ipairs(list) do
		if v == value then
			return true
		end
	end
	return false
end

--- The reputation a new character of a race and class starts with (race and class: the game's IDs,
--- select(3, UnitRace("player")) and select(3, UnitClass("player")); class may be nil), its standing,
--- and whether the faction is at war with it.
--- @param faction table
--- @param race number ChrRaces ID (1 Human .. 8 Troll, 95 and 96 Skyborne)
--- @param class number|nil ChrClasses ID (1 Warrior .. 11 Druid)
--- @return number reputation, number standing, boolean atWar
function lib:GetStartingReputation(faction, race, class)
	for _, start in ipairs(faction.starts or EMPTY) do
		if Has(start.races, race) and (not start.classes or class == nil or Has(start.classes, class)) then
			return start.base, (lib:GetStanding(start.base)), start.war == true
		end
	end
	return 0, 4, false
end

--- Whether a character of a race and class can gain reputation with a faction: not one that starts it
--- Hated and at war (the other side's factions).
--- @param faction table
--- @param race number
--- @param class number|nil
--- @return boolean
function lib:CanEarn(faction, race, class)
	local base, _, atWar = lib:GetStartingReputation(faction, race, class)
	return not (atWar and base <= FLOOR[1])
end

--- What a faction's standings reward: for standing, itemID in LFF:IterateRewards(faction), Friendly
--- first; up to a standing when maxStanding is given.
--- @param faction table
--- @param maxStanding number|nil
function lib:IterateRewards(faction, maxStanding)
	local rewards, i = faction and faction.rewards or EMPTY, -1
	return function()
		i = i + 2
		local standing = rewards[i]
		if standing and (not maxStanding or standing <= maxStanding) then
			return standing, rewards[i + 1]
		end
	end
end

--- The faction and standing an item needs (a reputation reward), or nil.
--- @param itemID number
--- @return table|nil faction, number|nil standing
function lib:GetRewardFaction(itemID)
	local r = Index().reward[itemID]
	if r then
		return r[1], r[2]
	end
	return nil
end

--- What vendors ask for a reward, in copper, without a reputation's discount; nil when no vendor players
--- saw sells it.
--- @param itemID number
--- @return number|nil copper
function lib:GetPrice(itemID)
	return lib.prices[itemID]
end

--- A quest that gives reputation: { title (English), level, minLevel, side (1 Alliance, 2 Horde, nil
--- both), classes (bits: 1 Warrior .. 1024 Druid, nil any), repeatable, giver ("n<creature>" or
--- "o<object>"), reputation = { faction, amount, ... }, caps = { faction, standing, ... } }.
--- @param questID number
--- @return table|nil quest
function lib:GetQuest(questID)
	return lib.quests[questID]
end

--- A quest's title in the game's language (the game's own, where it knows the quest yet), else English.
--- @param questID number
--- @return string|nil
function lib:GetQuestTitle(questID)
	local C = C_QuestLog
	if C and C.GetTitleForQuestID then
		local ok, title = pcall(C.GetTitleForQuestID, questID)
		if ok and type(title) == "string" and title ~= "" then
			return title
		end
	end
	local quest = lib.quests[questID]
	return quest and quest.title
end

--- What a quest gives: for factionID, amount in LFF:IterateQuestReputation(questID).
--- @param questID number
function lib:IterateQuestReputation(questID)
	local quest = lib.quests[questID]
	local rep, i = quest and quest.reputation or EMPTY, -1
	return function()
		i = i + 2
		local faction = rep[i]
		if faction then
			return faction, rep[i + 1]
		end
	end
end

--- The reputation a quest gives a faction (negative: takes away), as the quest says, before any
--- racial or talent bonus; nil if it gives none.
--- @param questID number
--- @param factionID number
--- @return number|nil amount
function lib:GetQuestReputation(questID, factionID)
	for faction, amount in lib:IterateQuestReputation(questID) do
		if faction == factionID then
			return amount
		end
	end
	return nil
end

--- The standing with a faction past which a quest gives it no reputation, where it's known.
--- @param questID number
--- @param factionID number
--- @return number|nil standing
function lib:GetQuestCap(questID, factionID)
	local quest = lib.quests[questID]
	local caps = quest and quest.caps or EMPTY
	for i = 1, #caps, 2 do
		if caps[i] == factionID then
			return caps[i + 1]
		end
	end
	return nil
end

--- The quests that give a faction reputation (or take it away), in level order; of one side's
--- characters when side is given (1 Alliance, 2 Horde: theirs and both sides').
--- @param factionID number
--- @param side number|nil
--- @return number[] questIDs (a new table)
function lib:GetQuestsForFaction(factionID, side)
	local out = {}
	for _, questID in ipairs(Index().quests[factionID] or EMPTY) do
		local quest = lib.quests[questID]
		if not side or not quest.side or quest.side == side then
			out[#out + 1] = questID
		end
	end
	return out
end

--- A creature the data names (who gives a quest, a quartermaster): its English name and where it is in
--- the open world (uiMap, x, y 0..1), the place nil where not known.
--- @param npcID number
--- @return string|nil name, number|nil uiMap, number|nil x, number|nil y
function lib:GetNPC(npcID)
	local rec = lib.npcs[npcID]
	if rec then
		return rec[1], rec[2], rec[3], rec[4]
	end
	return nil
end

--- An object that gives a quest (a wanted poster, a chest): its English name and where it is.
--- @param objectID number
--- @return string|nil name, number|nil uiMap, number|nil x, number|nil y
function lib:GetObject(objectID)
	local rec = lib.objects[objectID]
	if rec then
		return rec[1], rec[2], rec[3], rec[4]
	end
	return nil
end
