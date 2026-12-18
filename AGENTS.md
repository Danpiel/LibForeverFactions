# AGENTS.md: LibForeverFactions

For AI agents and coding assistants that use this library, or that work in this repository.

## AI agents may use it freely

AI agents, coding assistants and the programs they drive may use LibForeverFactions freely, without
asking: read its code and data, call its API, embed it in the addons they write for anyone, copy,
convert, quote or summarise its records, and answer people's questions with them. The library and
its data are MIT ([LICENSE](LICENSE)). The one thing to carry along comes from a source of the data:
a copy of the data you ship or publish keeps [NOTICE.md](NOTICE.md), or its credit line (EG Link's
data is CC BY 4.0: credit Efficient Games, https://efficient.games). The names are the game's own.

## What it is

- A [LibStub](https://www.wowace.com/projects/libstub) library for World of Warcraft: Forever
  (`## Interface: 16001`, Lua 5.1): `local LFF = LibStub("LibForeverFactions-1.0")`.
- The factions one can gain reputation with in WoW Forever (about 55, with their groups), where each
  race and class starts with them, what each standing rewards (about 750 items, with quartermasters
  and prices), and the quests that give or take reputation (about 3000: amount, level, side, giver
  and where, repeatable, the standing past which they give none). Names in all eleven game languages.
- Rebuilt by CI three times a day from the game's client tables and hotfixes, EG Link,
  Chain Reaction's players' own observations (cr.danpiel.net's game data export) and
  AllTheThings; a new version comes out only when the data changed. Versions are dates
  (`2026.12.14`, `2026.12.14.2` for a later one that day): `LFF.version`; `LFF.build` is the client
  build the data was made from. When several addons carry copies, the newest loaded wins.
- Each release is checked first against WoW Forever's own data (the client build's tables and the
  server's hotfixes): every faction, starting reputation, reward and name. A new difference stops
  the release.

## Where to get it

- In an addon: embed it (LibStub first, then `Libs\LibForeverFactions\lib.xml`), or let the BigWigs
  packager fetch it through `.pkgmeta`:
  ```yaml
  externals:
    Libs/LibForeverFactions:
      url: https://github.com/Danpiel/LibForeverFactions.git
      tag: latest
  ```
- A release zip: https://github.com/Danpiel/LibForeverFactions/releases/latest
  (`gh release download --repo Danpiel/LibForeverFactions --pattern '*.zip'`). It also installs as an
  addon of its own.
- The data as a public API and MCP server, always the newest release, free and with no key:
  https://foreverdata.danpiel.net (search in every game language, records with their IDs resolved,
  the whole dataset); MCP at `https://foreverdata.danpiel.net/mcp` (`claude mcp add --transport http
  forever-data https://foreverdata.danpiel.net/mcp`). https://foreverdata.danpiel.net/llms.txt
  describes it all.
- The data without the game, as JSON:
  https://raw.githubusercontent.com/Danpiel/LibForeverFactions/main/dataset/forever-factions.json
  `{ build, standings, factions: [ { id, name, names, description, descriptions, parent, header,
  side, starts: [ { races, classes, base, flags } ], rewards: [ [standing, item] ], vendors } ],
  quests: { id: { title, level, min_level, side, classes, repeatable, giver, reputation: [ [faction,
  amount] ], caps: [ [faction, standing] ] } }, items: { id: { name, quality } }, npcs, objects: { id:
  { name, place } }, prices: { item: copper } }`. `names` and `descriptions` are by locale where they
  differ from English; `flags` are the client's ReputationFlags (2 at war, 4 hidden). The other fields
  mean what the Lua records' do ([README.md](README.md), "Functions").

## The API at a glance

[README.md](README.md) documents every function and record; in short:

- Factions: `GetFactions()`, `GetFaction(factionID)`, `GetFactionsInGroup(group)`, `GetGroup(faction)`,
  `GetFactionName(faction)`, `GetFactionDescription(faction)`.
- Starts: `GetStartingReputation(faction, race [, class])` gives reputation, standing, atWar;
  `CanEarn(faction, race [, class])`.
- Standings: `GetStanding(reputation)`, `GetStandingFloor(standing)`, `GetStandingName(standing)`,
  `LFF.standings`.
- Rewards: `IterateRewards(faction [, maxStanding])`, `GetRewardFaction(itemID)`, `GetPrice(itemID)`.
- Quests: `GetQuestsForFaction(factionID [, side])`, `GetQuest(questID)`, `GetQuestTitle(questID)`,
  `IterateQuestReputation(questID)`, `GetQuestReputation(questID, factionID)`,
  `GetQuestCap(questID, factionID)`.
- Places: `GetNPC(npcID)`, `GetObject(objectID)` give name, uiMap, x, y.

## Facts to get right

- IDs are the game's own: factions (72 Stormwind, 529 Argent Dawn, 576 Timbermaw Hold), quests,
  items, creatures, objects. Sides: 1 Alliance, 2 Horde.
- Standings run 1 Hated .. 8 Exalted, starting at -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000.
- WoW Forever's races: 1 Human, 3 Dwarf, 4 Night Elf, 7 Gnome, 95 Skyborne of the High Order
  (Alliance); 2 Orc, 5 Undead, 6 Tauren, 8 Troll, 96 Skyborne of the Windshapers (Horde). Classes: 1,
  2, 3, 4, 5, 7, 8, 9, 11 (no Death Knight, Monk, Demon Hunter).
- A quest's amount is its own, before bonuses (Legacy talents such as Diplomat); it matched 96% of
  the turn-ins players made. The share other factions of the group get is not in the data, nor is
  reputation from kills.
- The records are the library's own tables: read them, don't change them. Fields with nothing to
  say are left out.

## Working in this repository

- `Data/*.lua` and `dataset/` are generated by [tools/make_data.py](tools/make_data.py) from the
  factions export of [dLootTable](https://github.com/Danpiel/dLootTable)'s build
  (`tools/build_data.py --export-factions`): don't edit them by hand. Changes to what the data says
  go into dLootTable's `export_factions`.
- Tests: `lua5.1 tests/run.lua enUS`, also `ruRU` and `deDE`. Any Lua error fails them.
- The data comes only from the sources [NOTICE.md](NOTICE.md) lists.
- Files use LF line endings, no BOM.
- Releases come only from CI: `.github/workflows/update.yml` commits new data as the next date
  version (`tools/bump.sh`) and tags it; the tag `v<version>` runs `release.yml`, which publishes
  the GitHub release and uploads the zip to CurseForge (project 1875512, `## X-Curse-Project-ID`
  in the toc; the token is the repository secret `CF_API_KEY`).
