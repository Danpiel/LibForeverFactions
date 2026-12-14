-- LibForeverFactions' tests: the library and its data over a stand-in of the game's API, in a client
-- language, and embedded in several addons at once (an older, the same and a newer copy).
--
--   lua5.1 tests/run.lua [locale]      (enUS by default; ruRU checks the names in Russian)
local locale = arg[1] or "enUS"
local root = (arg[0]:match("^(.*)[/\\]tests[/\\][^/\\]*$") or ".") .. "/"

local failures = 0
local function Check(ok, what)
	if not ok then
		failures = failures + 1
		print("FAIL " .. what)
	end
end

local function Read(path)
	local f = assert(io.open(root .. path, "rb"))
	local text = f:read("*a")
	f:close()
	return text
end

-- the game's API the library uses: a quest the client knows and a faction it describes, in its
-- language, and the standings' names
local QUESTS = { [7] = { enUS = "Kobold Camp Cleanup", ruRU = "Очистка лагеря кобольдов" } }
local DESCRIPTIONS = { [529] = { enUS = "The game's own words.", ruRU = "Организация, защищающая Азерот от Плети." } }
strmatch = string.match
if locale == "ruRU" then
	FACTION_STANDING_LABEL1, FACTION_STANDING_LABEL2, FACTION_STANDING_LABEL4, FACTION_STANDING_LABEL8 =
		"Ненависть", "Враждебность", "Равнодушие", "Превознесение"
end
function GetLocale()
	return locale
end
C_QuestLog = {
	GetTitleForQuestID = function(id)
		local q = QUESTS[id]
		return q and (q[locale] or q.enUS)
	end,
}
C_Reputation = {
	GetFactionDataByID = function(id)
		local d = DESCRIPTIONS[id]
		return d and { factionID = id, description = d[locale] or d.enUS } or nil
	end,
}

local function Run(path, source)
	local chunk = assert(loadstring(source or Read(path), "@" .. path))
	chunk("SomeAddon", {})
end

-- the toc: LibStub, then lib.xml's scripts in their order
local toc = Read("LibForeverFactions.toc")
Check(("\n" .. toc):find("\n## Interface: 16001\n", 1, true), "the toc is WoW Forever's (Interface 16001)")
local files = {}
for line in toc:gmatch("[^\n]+") do
	if not line:find("^#") and line:find("%S") then
		files[#files + 1] = line:gsub("\\", "/")
	end
end
Check(files[1] == "LibStub/LibStub.lua" and files[2] == "lib.xml" and #files == 2, "the toc loads LibStub, then lib.xml")
local scripts = {}
for f in Read("lib.xml"):gmatch('<Script file="([^"]+)"/>') do
	scripts[#scripts + 1] = (f:gsub("\\", "/"))
end
Check(scripts[1] == "LibForeverFactions.lua" and scripts[#scripts] == "Loaded.lua", "lib.xml: the library first, Loaded.lua last")

Run("LibStub/LibStub.lua")
for _, f in ipairs(scripts) do
	Run(f)
end
local LFF = LibStub("LibForeverFactions-1.0")

-- the version: the toc's, and LibStub's minor made of it (YYYY.MM.DD[.N] -> YYYYMMDDNN)
local MINOR = tonumber(Read("LibForeverFactions.lua"):match('"LibForeverFactions%-1%.0", (%d+)'))
local version = toc:match("\n## Version: ([^\n]+)\n")
Check(LFF.version == version, "the library's version is the toc's: " .. tostring(LFF.version))
local y, m, d, n = version:match("^(%d%d%d%d)%.(%d%d)%.(%d%d)%.?(%d*)$")
Check(y and MINOR == tonumber(y .. m .. d) * 100 + (tonumber(n) or 1), "LibStub's minor is the version's: " .. tostring(MINOR))
Check(select(2, LibStub("LibForeverFactions-1.0")) == MINOR, "LibStub has that minor")
Check(LFF.loading == nil, "the data is loaded and the loading is over")

-- the data
local RACES = { [1] = 1, [3] = 1, [4] = 1, [7] = 1, [95] = 1, [2] = 2, [5] = 2, [6] = 2, [8] = 2, [96] = 2 }
local CLASSES = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [7] = true, [8] = true, [9] = true, [11] = true }
local factions = LFF:GetFactions()
Check(#factions >= 45, "factions: " .. #factions)
Check(type(LFF.build) == "string" and LFF.build:find("^1%.60%."), "the client build it was made from: " .. tostring(LFF.build))
local ids, last, withRewards, rewardRows, vendors, unnamedVendors = {}, "", 0, 0, 0, 0
for _, f in ipairs(factions) do
	local where = f.name or "?"
	Check(type(f.id) == "number" and type(f.name) == "string" and f.name ~= "", "a faction's ID and name: " .. where)
	Check(not ids[f.id], "a faction once: " .. where)
	ids[f.id] = f
	Check(f.name >= last, "factions by English name: " .. where)
	last = f.name
	Check(f.side == nil or f.side == 1 or f.side == 2, "a side: " .. where)
	Check(type(f.starts) == "table" and #f.starts > 0, "where characters start: " .. where)
	for _, s in ipairs(f.starts) do
		Check(type(s.base) == "number" and s.base >= -42000 and s.base < 43000, "a start's reputation: " .. where)
		for _, r in ipairs(s.races) do
			Check(RACES[r], ("a race of WoW Forever's: %s, %d"):format(where, r))
		end
		for _, c in ipairs(s.classes or {}) do
			Check(CLASSES[c], ("a class of WoW Forever's: %s, %d"):format(where, c))
		end
	end
	-- (a side's faction: the other side's races start it Hated and at war)
	for race, side in pairs(RACES) do
		if f.side and f.side ~= side then
			Check(not LFF:CanEarn(f, race, 1), ("the other side can't earn it: %s, race %d"):format(where, race))
		end
	end
	local rewards = f.rewards or {}
	Check(#rewards % 2 == 0, "rewards are standing, item pairs: " .. where)
	local prev = 0
	for i = 1, #rewards, 2 do
		Check(rewards[i] >= 4 and rewards[i] <= 8 and rewards[i] >= prev and rewards[i + 1] > 0, "a reward row, in standing order: " .. where)
		prev = rewards[i]
		rewardRows = rewardRows + 1
	end
	withRewards = withRewards + (#rewards > 0 and 1 or 0)
	for _, npc in ipairs(f.vendors or {}) do
		-- (a few quartermasters only AllTheThings lists, whose names no player's cache had: the game names them)
		vendors = vendors + 1
		unnamedVendors = unnamedVendors + (LFF:GetNPC(npc) and 0 or 1)
	end
end
for _, f in ipairs(factions) do
	Check(not f.parent or (ids[f.parent] and ids[f.parent].header), "a faction's group is one, a header: " .. f.name)
end
Check(withRewards >= 25 and rewardRows >= 600 and vendors >= 20, ("factions with rewards %d, reward rows %d, vendors %d"):format(withRewards, rewardRows, vendors))
Check(unnamedVendors <= vendors * 0.1, ("vendors with no name: %d of %d"):format(unnamedVendors, vendors))
local quests, repRows, capped, repeatable, givers, named = 0, 0, 0, 0, 0, 0
for questID, q in pairs(LFF.quests) do
	quests = quests + 1
	local where = ("%s (%d)"):format(tostring(q.title), questID)
	Check(type(q.title) == "string" and q.title ~= "" and type(q.level) == "number", "a quest's title and level: " .. where)
	Check(q.side == nil or q.side == 1 or q.side == 2, "a quest's side: " .. where)
	local rep = q.reputation or {}
	Check(#rep >= 2 and #rep % 2 == 0, "a quest's reputation: faction, amount pairs: " .. where)
	for i = 1, #rep, 2 do
		Check(ids[rep[i]] and rep[i + 1] ~= 0, "a faction the quest gives reputation with, not 0: " .. where)
		repRows = repRows + 1
	end
	local caps = q.caps or {}
	for i = 1, #caps, 2 do
		Check(ids[caps[i]] and caps[i + 1] >= 1 and caps[i + 1] <= 8, "a cap: a faction and a standing: " .. where)
	end
	capped = capped + (#caps > 0 and 1 or 0)
	repeatable = repeatable + (q.repeatable and 1 or 0)
	if q.giver then
		givers = givers + 1
		local kind, id = q.giver:match("^([no])(%d+)$")
		Check(kind, "a giver: n<creature> or o<object>: " .. where)
		if kind and (kind == "n" and LFF:GetNPC(tonumber(id)) or kind == "o" and LFF:GetObject(tonumber(id))) then
			named = named + 1
		end
	end
end
Check(quests >= 2500 and repRows >= quests, ("quests %d, reputation rows %d"):format(quests, repRows))
Check(capped >= 30 and repeatable >= 80, ("quests with a cap %d, repeatable %d"):format(capped, repeatable))
Check(givers >= quests * 0.9 and named >= givers * 0.9, ("quests with a giver %d, named %d"):format(givers, named))

-- looking things up
local stormwind = LFF:GetFaction(72)
local alliance = LFF:GetFaction(469)
Check(stormwind and stormwind.name == "Stormwind" and stormwind.side == 1, "a faction by its ID, its side")
Check(LFF:GetGroup(stormwind) == alliance and alliance.header, "its group: the Alliance, a header")
local inAlliance = LFF:GetFactionsInGroup(469)
local found = false
for _, f in ipairs(inAlliance) do
	found = found or f == stormwind
end
Check(found and #inAlliance >= 4 and LFF:GetFactionsInGroup(alliance) == inAlliance, "a group's factions")
Check(#LFF:GetFactionsInGroup(72) == 0 and LFF:GetFaction(1) == nil, "nothing for a faction that isn't a group, or isn't one")
Check(LFF:GetGroup(LFF:GetFaction(529)) == nil, "no group: Argent Dawn")

-- where characters start: a Human (1) Friendly with Stormwind, 4000; a Gnome (7) 3100; an Orc (2) Hated
-- and at war; a druid (11) of the Night Elves (4) Neutral with the Cenarion Circle at 2000, a warrior 0;
-- everyone Hostile with Timbermaw Hold, -3500
local rep, standing, war = LFF:GetStartingReputation(stormwind, 1, 2)
Check(rep == 4000 and standing == 5 and not war, "a Human's start with Stormwind: " .. tostring(rep))
Check(LFF:GetStartingReputation(stormwind, 7) == 3100, "a Gnome's")
rep, standing, war = LFF:GetStartingReputation(stormwind, 2, 1)
Check(rep == -42000 and standing == 1 and war and not LFF:CanEarn(stormwind, 2, 1), "an Orc's: Hated, at war, can't earn it")
Check(LFF:CanEarn(stormwind, 95, 11), "a High Order Skyborne can earn Stormwind")
local cenarion = LFF:GetFaction(609)
Check(LFF:GetStartingReputation(cenarion, 4, 11) == 2000 and LFF:GetStartingReputation(cenarion, 4, 1) == 0, "the Cenarion Circle: a druid's start")
local timbermaw = LFF:GetFaction(576)
rep, standing = LFF:GetStartingReputation(timbermaw, 6, 11)
Check(rep == -3500 and standing == 2 and LFF:CanEarn(timbermaw, 6, 11), "Timbermaw Hold: Hostile, and anyone can earn it")
Check(LFF:CanEarn(LFF:GetFaction(910), 1, 1), "the Brood of Nozdormu starts Hated but isn't at war")

-- standings
local function Standing(reputation)
	return table.concat({ LFF:GetStanding(reputation) }, " ")
end
Check(Standing(-42000) == "1 -42000 -6000", "Hated")
Check(Standing(-50000) == "1 -42000 -6000", "below Hated: Hated")
Check(Standing(2999) == "4 0 3000" and Standing(3000) == "5 3000 9000", "Neutral ends at 2999")
Check(Standing(42999) == "8 42000 43000", "Exalted: " .. Standing(42999))
Check(LFF:GetStandingFloor(6) == 9000 and LFF:GetStandingFloor(9) == nil, "a standing's floor")

-- rewards
local argent = LFF:GetFaction(529)
local rows, friendly = 0, 0
for st, item in LFF:IterateRewards(argent) do
	rows = rows + 1
	friendly = friendly + (st <= 5 and 1 or 0)
end
local upTo = 0
for _ in LFF:IterateRewards(argent, 5) do
	upTo = upTo + 1
end
Check(rows * 2 == #argent.rewards and upTo == friendly and upTo >= 1, "IterateRewards, and up to a standing")
local none = 0
for _ in LFF:IterateRewards(nil) do
	none = none + 1
end
Check(none == 0, "IterateRewards(nil) gives nothing")
local f, st = LFF:GetRewardFaction(argent.rewards[2])
Check(f == argent and st == argent.rewards[1], "the faction and standing a reward needs")
Check(LFF:GetRewardFaction(1) == nil, "no faction for an item that isn't a reward")
local priced = 0
for _, fac in ipairs(factions) do
	for _, item in LFF:IterateRewards(fac) do
		priced = priced + (LFF:GetPrice(item) and 1 or 0)
	end
end
Check(priced >= 200 and LFF:GetPrice(1) == nil, "rewards with a price: " .. priced)
local name, uiMap, x = LFF:GetNPC(argent.vendors[1])
Check(type(name) == "string" and (uiMap == nil or x > 0), "a quartermaster's name and place")

-- quests
local q7 = LFF:GetQuest(7)
Check(q7 and q7.title == "Kobold Camp Cleanup" and q7.side == 1 and q7.giver == "n197", "a quest: its title, side and giver")
Check(LFF:GetQuestReputation(7, 72) == 100 and LFF:GetQuestReputation(7, 469) == nil, "what it gives Stormwind, and nothing else")
local pairsSeen = 0
for fac, amount in LFF:IterateQuestReputation(7) do
	pairsSeen = pairsSeen + 1
	Check(fac == 72 and amount == 100, "IterateQuestReputation")
end
Check(pairsSeen == 1, "one faction for Kobold Camp Cleanup")
local bounty = LFF:GetQuest(2881)
Check(bounty and bounty.repeatable and LFF:GetQuestCap(2881, 471) == 7 and LFF:GetQuestCap(2881, 72) == nil, "Troll Necklace Bounty: repeatable, Wildhammer up to Revered")
local swQuests = LFF:GetQuestsForFaction(72)
local lastLevel, has7 = -1, false
for _, id in ipairs(swQuests) do
	Check(LFF:GetQuest(id).level >= lastLevel, "a faction's quests in level order")
	lastLevel = LFF:GetQuest(id).level
	has7 = has7 or id == 7
end
Check(#swQuests >= 200 and has7, "the quests that give Stormwind reputation: " .. #swQuests)
local hordeOnly = LFF:GetQuestsForFaction(72, 2)
for _, id in ipairs(hordeOnly) do
	Check(LFF:GetQuest(id).side ~= 1, "a side's quests: no other side's")
end
Check(#hordeOnly < #swQuests, "fewer of Stormwind's quests for the Horde")
local losing = 0
for _, id in ipairs(LFF:GetQuestsForFaction(87)) do
	losing = losing + ((LFF:GetQuestReputation(id, 87) or 0) < 0 and 1 or 0)
end
Check(losing >= 1, "quests that take Bloodsail Buccaneers' reputation away")

-- names in the player's language
if locale == "ruRU" then
	Check(LFF:GetFactionName(stormwind) == "Штормград", "a faction's name in Russian: " .. LFF:GetFactionName(stormwind))
	Check(LFF:GetStandingName(8) == "Превознесение" and LFF:GetStandingName(5) == "Friendly", "a standing's name, the game's")
	Check(LFF:GetQuestTitle(7) == "Очистка лагеря кобольдов", "a quest's title, the game's")
	Check(LFF:GetFactionDescription(argent) == DESCRIPTIONS[529].ruRU, "a description, the game's")
elseif locale == "enUS" then
	Check(LFF:GetFactionName(stormwind) == "Stormwind" and LFF:GetStandingName(8) == "Exalted", "English names")
end
Check(LFF:GetQuestTitle(2881) == "Troll Necklace Bounty", "a quest the game doesn't know yet: its English title")
Check(LFF:GetFactionDescription(stormwind) == stormwind.description and #stormwind.description > 20, "a description the game doesn't give: English")
Check(LFF:GetFactionDescription(alliance) == nil, "a group with no description")

-- embedded in other addons too: a copy loaded later replaces the data only when it is newer
local source = Read("LibForeverFactions.lua")
local function Copy(minor, fake)
	Run("LibForeverFactions.lua", (source:gsub('("LibForeverFactions%-1%.0", )%d+', "%1" .. minor)))
	Run("Data/Fake.lua", [[
		local lib = LibStub and LibStub("LibForeverFactions-1.0", true)
		if not (lib and lib.loading) then return end
		lib.factions = { { id = 72, name = "]] .. fake .. [[", starts = { { races = { 1 }, base = 0 } } } }
		lib.quests = { [7] = { title = "]] .. fake .. [[ quest", level = 1, reputation = { 72, 1 } } }
	]])
	Run("Loaded.lua")
end
Copy(MINOR - 1, "Older")
Check(LFF:GetFaction(72) == stormwind and #LFF:GetFactions() == #factions, "an older copy loaded later: the data stays")
Copy(MINOR, "Same")
Check(LFF:GetFaction(72) == stormwind, "the same copy again: the data stays")
Copy(MINOR + 1, "Newer")
local newer = LFF:GetFaction(72)
Check(newer and newer.name == "Newer" and #LFF:GetFactions() == 1 and #LFF:GetQuestsForFaction(72) == 1, "a newer copy: its data, looked up afresh")
Check(LibStub("LibForeverFactions-1.0") == LFF and LFF.loading == nil, "the same library table, done loading")

print(("%s: %d factions, %d with rewards, %d reward rows, %d quests"):format(locale, #factions, withRewards, rewardRows, quests))
if failures > 0 then
	print(failures .. " failed")
	os.exit(1)
end
print("ok")
