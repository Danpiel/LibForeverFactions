# Notice

LibForeverFactions' data is made from the sources below by dLootTable's build
(https://github.com/Danpiel/dLootTable, `tools/build_data.py --no-questie --export-factions`) and this
repository's `tools/make_data.py`. Each value in it comes from at least one of them.

## Sources

- **World of Warcraft: Forever's client tables** (Faction, QuestFactionReward, ChrRaces, ItemSparse,
  Map and others), read through wago.tools (https://wago.tools), and **the game server's hotfixes**
  to its items, read from the hotfix caches raidbots verifies and keeps
  (https://www.raidbots.com/api/dbcache/verified): the factions, their groups, names and descriptions
  in every language, where each race and class starts with them, the reputation each quest tier
  gives, the items that need a standing. The names and the game's data are Blizzard Entertainment's.
- **EG Link** output for WoW Forever (https://github.com/JIVESCORP/eg-link-output-wowf): the quests'
  reputation rewards as the server described them to players' games, who players saw offer and take
  each quest, what vendors sell and ask, the creatures' and objects' names and where players saw
  them; what players got for the quests they turned in and the standings' ranges their games gave
  (to check the data). Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0
  (https://creativecommons.org/licenses/by/4.0/). Changed: combined per faction and quest with the
  sources here, filtered, rounded.
- **Chain Reaction's players** (the guild Chain Reaction, https://cr.danpiel.net): what they saw in
  WoW Forever themselves, recorded by the addon Chain Reaction Companion
  (https://github.com/Danpiel/ChainReactionCompanion) and gathered by CR Sidekick
  (https://github.com/Danpiel/cr-sidekick) into the guild site's staging database, whose merged export
  (https://cr.danpiel.net/api/gamedata/export.tar.gz) the build reads beside EG Link's: the vendors, what
  they sell and the prices seen at each standing, who offers and takes each quest, and the reputation
  quest turn-ins and kills paid.
  Only WoW Forever's (its client builds and realms). Their own observations, given under the MIT
  licence. Changed: combined with the sources here, filtered, rounded.
- **AllTheThings**' WoW Forever database (https://github.com/ATTWoWAddon/AllTheThings,
  `.contrib/.db/forever`): the battlegrounds' quartermasters and what they sell, the quests: who gives
  them, their side, whether they repeat and the standing past which they give no reputation
  (maxReputation). MIT licence:

      Copyright (c) 2026 AllTheThings WoW Addon

      Permission is hereby granted, free of charge, to any person obtaining a copy
      of this software and associated documentation files (the "Software"), to deal
      in the Software without restriction, including without limitation the rights
      to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
      copies of the Software, and to permit persons to whom the Software is
      furnished to do so, subject to the following conditions:

      The above copyright notice and this permission notice shall be included in all
      copies or substantial portions of the Software.

      THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
      IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
      FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
      AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
      LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
      OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
      SOFTWARE.

## Not used

- Private-server emulators' databases and what is made from them: CMaNGOS, VMaNGOS, TrinityCore
  (ForeverTDB), and so pfQuest's database and forever-db, which carry their values.
- Wowhead, its copies and other fan sites; QuestieDB's traces (no licence).
