# LibForeverFactions

A library for World of Warcraft: Forever addons: the game's factions, the reputation each race
and class starts with, what each standing lets one buy and from whom, and the quests that give
(or take) reputation and how much. Free to use in any addon and by AI agents (MIT), updated
three times a day by CI as the game and its players' data change.

- **What's in it:** the factions one can gain reputation with in WoW Forever, about 55 with their
  groups (Alliance, Horde, Alliance Forces, Horde Forces, Steamwheedle Cartel), WoW Forever's own
  among them (the Skyborne's High Order and Windshapers, Kirin Tor, Nightclaw Druids, the Watchers,
  Darkspear Raiders, Theramore Expeditionary Force...); where each of WoW Forever's races and classes
  starts with them; about 750 rewards by standing with their quartermasters and prices; about 3000
  quests with the reputation they give, their level, side, who gives them and where, whether they
  repeat and up to which standing; the factions' names in all eleven of the game's languages (their
  descriptions and the quests' titles come from the game itself).
- **Where it comes from:** the game itself (its client tables and its server's hotfixes), EG Link
  (the quests' rewards as the server described them to players' games, what players saw vendors sell
  and who gives each quest), Chain Reaction's players (vendors, quest givers, turn-ins and the
  reputation they paid, recorded in game and gathered at cr.danpiel.net) and AllTheThings (quartermasters, quests' givers and reputation caps). No
  data from private-server emulators (CMaNGOS, VMaNGOS, TrinityCore), Wowhead, other sites or
  QuestieDB: see [NOTICE.md](NOTICE.md).
- **How fresh:** [a workflow](.github/workflows/update.yml) rebuilds the data three times a day
  (13:27, 21:27 and 5:27 UTC) and releases a new version when anything changed. Versions are dates
  (`2026.12.14`, `2026.12.14.2` for a second one that day).
- **Checked against the game:** before a release, every faction, starting reputation, reward and
  name in the data is checked against WoW Forever's own data: the client build's tables and the
  server's hotfixes
  ([verify_export.py](https://github.com/Danpiel/dLootTable/blob/main/tools/verify_export.py)). A
  difference the last release didn't have stops the release, and the release notes say the check
  passed.

The data is also in [dataset/forever-factions.json](dataset/forever-factions.json), for programs
other than addons: with the factions' descriptions in every language, the client's reputation flags
of each start and the rewards' English names and qualities.

**Public API and MCP server.** The same data, always its newest release, is open to everybody at
**[foreverdata.danpiel.net](https://foreverdata.danpiel.net)**: people, programs and AI agents, with no key
or sign-up. It has a JSON API (search by name in every game language, a faction with its rewards, vendors and every quest that changes it, what a quest gives...),
the whole dataset as JSON, and an MCP server for AI assistants:

```
claude mcp add --transport http forever-data https://foreverdata.danpiel.net/mcp
```

A new release reaches it within minutes. Its front page has the documentation, the limits and the credit
line to keep.

## Using it

LibForeverFactions is a [LibStub](https://www.wowace.com/projects/libstub) library. Embed it in your
addon, LibStub first:

```
## Interface: 16001
Libs\LibStub\LibStub.lua
Libs\LibForeverFactions\lib.xml
```

With the BigWigs packager, through `.pkgmeta` (a release tag, or `main` for the newest data):

```yaml
externals:
  Libs/LibForeverFactions:
    url: https://github.com/Danpiel/LibForeverFactions.git
    tag: latest
```

Or copy the `LibForeverFactions` folder from a
[release](https://github.com/Danpiel/LibForeverFactions/releases) zip. The zip also works as an addon
of its own (`Interface\AddOns\LibForeverFactions`). When several addons carry copies, the newest one
loaded wins: its data is the one everybody sees. Every release
is on [CurseForge](https://www.curseforge.com/wow/addons/libforeverfactions) too.

```lua
local LFF = LibStub("LibForeverFactions-1.0")
local race, class = select(3, UnitRace("player")), select(3, UnitClass("player"))
local side = UnitFactionGroup("player") == "Alliance" and 1 or 2

-- the factions this character can earn, and where it starts with each
for _, faction in ipairs(LFF:GetFactions()) do
	if not faction.header and LFF:CanEarn(faction, race, class) then
		local reputation, standing = LFF:GetStartingReputation(faction, race, class)
		print(LFF:GetFactionName(faction), LFF:GetStandingName(standing), reputation)
	end
end

-- how to raise one: its quests for this side, what each gives, and what Revered buys
for _, questID in ipairs(LFF:GetQuestsForFaction(576, side)) do            -- Timbermaw Hold
	local quest = LFF:GetQuest(questID)
	print(LFF:GetQuestTitle(questID), quest.level, LFF:GetQuestReputation(questID, 576),
		quest.repeatable and "repeatable" or "", LFF:GetStandingName(LFF:GetQuestCap(questID, 576) or 8))
end
for standing, itemID in LFF:IterateRewards(LFF:GetFaction(576), 7) do
	print(LFF:GetStandingName(standing), itemID, LFF:GetPrice(itemID))
end

-- an item in a tooltip: the standing it needs
local faction, standing = LFF:GetRewardFaction(19218)
if faction then
	print(LFF:GetFactionName(faction), LFF:GetStandingName(standing))
end
```

## Functions

| Function | Returns |
|---|---|
| `LFF:GetFactions()` | every faction record, the groups too, by English name |
| `LFF:GetFaction(factionID)` | a faction by its ID (72 Stormwind, 529 Argent Dawn, 576 Timbermaw Hold, 2779 High Order...) |
| `LFF:GetFactionsInGroup(group)` | the factions of a group (its record or ID: 469 Alliance, 67 Horde, 891 Alliance Forces, 892 Horde Forces, 169 Steamwheedle Cartel) |
| `LFF:GetGroup(faction)` | the group a faction is in, or nil |
| `LFF:GetFactionName(faction)` | its name in the game's language |
| `LFF:GetFactionDescription(faction)` | its description in the game's language (the game's; English where it gives none), nil for a group |
| `LFF:GetStartingReputation(faction, race [, class])` | reputation, standing, atWar: where a new character of that race and class (the game's IDs) starts |
| `LFF:CanEarn(faction, race [, class])` | false for a faction such a character starts Hated and at war with (the other side's) |
| `LFF:GetStanding(reputation)` | standing (1 Hated .. 8 Exalted), the reputation it starts at, the one the next starts at |
| `LFF:GetStandingFloor(standing)` | the reputation a standing starts at |
| `LFF:GetStandingName(standing)` | its name in the game's language (`FACTION_STANDING_LABEL1..8`) |
| `LFF:IterateRewards(faction [, maxStanding])` | iterator: `standing, itemID`, Friendly first; up to a standing when given |
| `LFF:GetRewardFaction(itemID)` | faction, standing: what a reward needs, or nil |
| `LFF:GetPrice(itemID)` | what vendors ask for a reward, in copper, or nil |
| `LFF:GetQuestsForFaction(factionID [, side])` | the quests that give it reputation or take it away, in level order; of one side's characters when side is given (1 Alliance, 2 Horde) (a new table) |
| `LFF:GetQuest(questID)` | a quest record (below) |
| `LFF:GetQuestTitle(questID)` | its title in the game's language (the game's, once it knows the quest), else English |
| `LFF:IterateQuestReputation(questID)` | iterator: `factionID, amount` |
| `LFF:GetQuestReputation(questID, factionID)` | what it gives that faction (negative: takes away), or nil |
| `LFF:GetQuestCap(questID, factionID)` | the standing past which it gives that faction none, where known |
| `LFF:GetNPC(npcID)` | name, uiMap, x, y: a creature the data names (who gives a quest, a quartermaster) |
| `LFF:GetObject(objectID)` | name, uiMap, x, y: an object that gives a quest |
| `LFF.standings` | the reputation each standing starts at, `{ -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }` |
| `LFF.version`, `LFF.build` | the library's version, the client build its data was made from |

The records are the library's own tables: read them, don't change them. Fields that have nothing to
say are left out.

**Faction:** `id`, `name` (English), `description` (English), `parent` (its group's ID), `header`
(true: a group of others; the Alliance and the Horde are factions of their own too), `side` (1
Alliance, 2 Horde: only that side's races can earn it), `starts` (where new characters start: `{
races, classes, base, war }`, the first one that fits a character is its; `races` and `classes` are
the game's IDs, `classes` left out for every class; `base` the reputation; `war` true when the
faction is at war with them), `rewards` (`{ standing, item, standing, item, ... }`, Friendly first:
what a standing lets one buy or get, and what the battlegrounds' quartermasters sell), `vendors` (the
creatures that sell them; `LFF:GetNPC` names and places them).

**Quest:** `title` (English), `level`, `minLevel`, `side` (1 Alliance, 2 Horde; nil: both),
`classes` (the class bits it's for: 1 Warrior, 2 Paladin, 4 Hunter, 8 Rogue, 16 Priest, 64 Shaman,
128 Mage, 256 Warlock, 1024 Druid; nil: any), `repeatable`, `giver` (`"n<creature>"` or
`"o<object>"`), `reputation` (`{ faction, amount, ... }`), `caps` (`{ faction, standing, ... }`).

The races WoW Forever has: 1 Human, 3 Dwarf, 4 Night Elf, 7 Gnome, 95 Skyborne of the High Order
(Alliance); 2 Orc, 5 Undead, 6 Tauren, 8 Troll, 96 Skyborne of the Windshapers (Horde). Its classes:
1 Warrior, 2 Paladin, 3 Hunter, 4 Rogue, 5 Priest, 7 Shaman, 8 Mage, 9 Warlock, 11 Druid.

**How much a quest gives:** what the quest says, as the server described it to players' games (its
tier in the client's QuestFactionReward table, or an amount of its own), before any bonus (Legacy
talents such as Diplomat). That is what players got in 96% of the turn-ins EG Link saw. Other
factions of the same group get a part of it too (players saw a quarter for the capitals, half for the
Steamwheedle Cartel's towns): that isn't in the data. Nor is reputation from killing creatures: EG
Link has a place for it but no records yet.

The place `LFF:GetNPC` and `LFF:GetObject` give is the uiMap and x, y (0..1) where players saw it,
nil in an instance or where not known; the name is English. The few creatures no player's game cache
named aren't in the data (nil: ask the game).

## The data

[tools/make_data.py](tools/make_data.py) makes `Data/*.lua` and `dataset/forever-factions.json` from
the factions export of [dLootTable](https://github.com/Danpiel/dLootTable)'s build, run without
QuestieDB's traces and the emulators' data:

```
python3 tools/read_hotfixes.py --raidbots              # in dLootTable: the server's newest hotfixes
python3 tools/build_data.py --cache cache --no-questie --no-needroll --export-factions factions.json
python3 tools/make_data.py factions.json               # here
lua5.1 tests/run.lua enUS
```

It stops without writing anything when a faction or more than a tenth of the quests went missing since
the last data (sources that failed take quests away far more often than the game does);
`--allow-loss` (the workflow's `allow_loss` input) writes it all the same, when the loss is meant.

The workflow then checks the data against WoW Forever's own tables, as you can by hand:

```
python3 ../dLootTable/tools/verify_export.py factions dataset/forever-factions.json --cache ../dLootTable/cache
```

A difference the last release didn't have stops the release; the workflow's `allow_differences`
input releases it all the same.

Changes to what the data says (which factions and quests count, what they give) go into dLootTable's
`tools/build_data.py` (`export_factions`), which builds this library's data and dLootTable's own.

## For AI agents

AI agents and coding assistants may use this library freely, with no need to ask: read it, call it,
embed it in the addons they write, and use its data (the JSON in `dataset/` too) to answer
questions or build other things. [AGENTS.md](AGENTS.md) is written for them: what's in the library,
where to get it, its API at a glance and the facts to get right. The same data is served at
https://foreverdata.danpiel.net too, as a JSON API and an MCP server
(`https://foreverdata.danpiel.net/mcp`), free and with no key.

## Licence

The library and its data: MIT ([LICENSE](LICENSE)). The data is built from EG Link's, which is
CC BY 4.0: keep [NOTICE.md](NOTICE.md) (or its credit line) with it when you ship it. The names are
the game's own.
