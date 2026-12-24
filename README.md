# Robn's BiS Ledger

<img src="Media/Logo.png" width="120" alt="Robn's BiS Ledger logo">

An in-game gear collection tracker for World of Warcraft: Forever (interface 16001).

## Screenshots

### Gear planning

![BiS Ledger Resto gear set with chest armor ranks, tied alternatives, equipped gear, overall progress and currency costs](Screenshots/resto-gear-overview.png)

Track your own ranked gear priorities, including tied alternatives, equipped gear and remaining currency costs.

### Boss Loot

![Standalone Boss Loot panel showing Hyjal Summit upgrades across all gear sets](Screenshots/standalone-hyjal-summit.png) ![Standalone Boss Loot panel showing Blackrock Depths upgrades across all gear sets](Screenshots/standalone-blackrock-depths.png)

See which encounters drop missing upgrades for one or all gear sets. Inside a battleground, click the ledger's skull to browse dungeons and raids for the selected gear set. When opened inside a dungeon or raid, the standalone panel starts on that instance and the dropdown stays available to browse other instances with missing gear. A Boss Loot row shows an observed drop rate when the data includes verified Forever counts for that encounter. Hover the rate for its sample and source.

### PvP Rewards

![Standalone PvP Rewards panel showing Honor rank progress and rewards across all gear sets](Screenshots/standalone-honor-ranks.png) ![Standalone PvP Rewards panel showing Alterac Valley reputation progress and rewards across all gear sets](Screenshots/standalone-alterac-valley.png)

Follow Honor rank and battleground reputation progress and reward requirements for one or all gear sets.

## Open and use

Download the install ZIP from [Releases](https://github.com/TLindenIII/robns-bis-ledger/releases), extract the `BiSLedger` addon folder into `_forever_/Interface/AddOns`, then use `/bisledger`, `/bis`, or the Robn's BiS Ledger minimap/addon-compartment icon in game. It also registers with LibDataBroker/LibDBIcon if they are loaded, so supported button trays can collect it.

1. Select a character and gear set in the center of the equipment overview. The character selector shows each character's class icon. The three native specialization icons below the gear set assign one optional specialization to that set. The selected icon is colored and outlined, and clicking it again clears the selection. Each logged-in character gets separate account-saved sets. The gear set dropdown lists existing sets first, followed by separate create, rename, and delete actions. Deletion requires confirmation.
2. Choose an equipment slot and type part of an item name in **Search gear by name**. Click a result or use the up/down keys and Enter to add it. Scroll to see more matches. The **Owned** picker lists only owned gear that is still unranked in the selected slot, with up to five visible choices. Opening it closes the boss or settings side panel. Item IDs, links, Wowhead URLs and dragged items also work.
3. Drag a ranked row to the highlighted gap between ranks. The moved item receives its own rank, and other tied items stay together. Click the rank badge to tie with another rank or create a new lowest rank. Rank #1 is strongest. Use Skip/Include to change whether an option is pursued, or X to remove it after confirmation.
4. Item acquisition sources are shown on ranked rows and item tooltips. Shift-click a ranked item's icon to link it in chat, or Ctrl-click to preview it in the dressing room. The **Wowhead** button opens a selected URL you can copy with Ctrl+C. The link dialog closes after the game's native copy command. The URL is constructed locally from the item ID. The addon uses its own UI and the game's icons, without bundled Wowhead graphics or requests to Wowhead's service.
5. Ownership is read from the game's equipment, bag, and character-bank APIs. When Baganator/Syndicator is present, BiS Ledger also reads the same saved bank slots as Baganator's remote bank window. Game-reported bank counts supplement missing ranked items in either snapshot without counting the same copy twice.
6. BiS Ledger uses the dark Field Ledger appearance. The cog opens the settings panel, which docks to the right of the main window when space permits and follows it as it moves. Drag the grip in the bottom-right corner to scale the ledger. Its scale is saved and shared by the reward panels.
7. Click the skull for **Boss Loot** or the crossed swords for **PvP Rewards**. Both panels dock on the right of the ledger and share its scale and movement. Right-click the launcher to open the appropriate standalone view for the current instance, or the last selected view outside instances. The standalone swap button preserves the top-left position when space permits, and both views can be resized vertically. The standalone gear-set dropdown selects one set or all sets. Attached panels follow the main ledger's selected set. Shared missing items appear once, with their distinct ranks shown together for each slot. Hover a specialization icon to see all matching gear-set names. Rank-one items display BiS beside the slot name. The Boss Loot instance picker groups dungeons and raids, with item counts aligned to the right. The PvP picker offers Honor ranks and individual battlegrounds that award missing gear. Its pinned progress bar shows cumulative reputation or Rank Points proportionally. Rewards are grouped vertically by standing or Honor rank, with Mark of Honor icons or native rank badges masked inside each tier's circular portrait. Both reward lists scroll with the mouse wheel when content exceeds the visible area.
8. The **BiS costs** footer shows the selected character's Undermine Reals, four battleground marks and Honor Points owned versus the recorded costs of the highest pursued ranks across the selected gear set. At 20,000 Honor or more, the Honor tracker flashes and its hover tooltip warns of the 25,000 cap. Equal-ranked alternatives produce a range if their costs differ. PvP epic upgrades include the rare piece and seal costs for components still missing. Individual unowned currency-priced items display their cost under the source. Type `/bisicons` to browse the current client's macro icons and named PvP and boss icon candidates. Click an icon to select its ID for copying.

Each distinct rank has one progress segment. Owning any alternative at that rank reaches the tier, along with lower ranks. A rank turns gray only when all its unowned alternatives are skipped. The target is the highest rank still being pursued or already owned. The overall bar has one segment per active target slot and fills proportionally to the average rank progress across those slots. Each slot contributes equally, with skipped ranks excluded and equal-ranked alternatives counted once. For example, reaching the lowest of four pursued ranks contributes 25% of that slot's segment. Shared rings and trinkets require separate physical copies to complete both slots. A two-handed weapon target excludes the off hand from overall progress while preserving its list.

## Item matching

Plain item IDs match all copies of that item. Item links with a specific random suffix or bonus ID require that variation. Character-bank count-only results match base IDs. Visit a bank to identify exact item variants in its slots. Account-wide and guild banks are outside the character inventory scope.

## Item name database

Name search uses an offline equipment index generated from public WoW Forever exports. The base index comes from [EverlookDB](https://everlookdb.com/data.html), with exact client rows from the [WoW Forever item data API](https://github.com/gBlaku/wow-forever-kb). The catalog records the client build used for the refresh. It excludes Classic estimates from the latter. Item icons and tooltips come from the live client, with exported icon file IDs as a fallback. Recent cached or owned item names can also appear. No other addon or Internet connection is required for item lookup or source data in game.

Acquisition data is joined automatically by item, creature and token ID. It uses the EverlookDB NPC and quest exports, the WoW Forever item-source export, public boss lists at [WoWForeverRaid](https://wowforeverraid.com/raid-loot) and [its dungeon finder](https://wowforeverraid.com/dungeon-loot), plus Method's [raid loot](https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair) and [tier set](https://www.method.gg/wow-forever/all-wow-forever-tier-one-raid-sets-sources-and-quests) tables. Vendor records are joined by NPC ID before applying faction filters from offline QuestieDB data and verified vendor inventories. The selected character's faction determines the source shown in search, ranked rows and tooltips. When no matching vendor is recorded, the addon reports that gap. Game item data belongs to Blizzard Entertainment.

Boss loot groups the catalog's existing source records by instance and encounter, using instance classifications from the [Forever client encounter index](https://legacyofwarcraft.com/db/forever/dungeons/index.html) and [Blizzard's dungeon overview](https://worldofwarcraft.blizzard.com/en-us/news/24301455/). Encounter order comes from client encounter lists and raid route guides. Hyjal Summit's three wings use an east, north, south route, although groups can clear them in any order.

Observed drop data comes from the [EverlookDB NPC JSON API](https://everlookdb.com/api.html), using measured Forever loot windows from its Collector, ForeverDB.net and EG Link. Each observation is tied to the exact loot NPC and item or tier-token ID. The largest available sample is used because the datasets can overlap. The row shows a percentage and grays it out below 30 observations. The tooltip shows the drop count, sample size, a 95% Wilson confidence interval, and a sample reliability label. Low is fewer than 30, moderate is 30–99, and higher is 100 or more. Classic estimates and rates without observed sample counts are excluded.

EverlookDB imports ForeverDB.net's measured drops from its addon data files. ForeverDB's raid loot samples come from [player submissions](https://foreverdb.net/send) that include observed loot, with each recorded boss kill counted once. The sample measures the loot observations available through that source. The ledger's daily check uses the latest counts available in EverlookDB's public export. [EverlookDB source credits](https://everlookdb.com/credits.html) · [ForeverDB raid data example](https://foreverdb.net/dungeon/2981-hyjal-summit)

PvP reward requirements are indexed by faction, standing and rank using item IDs from the ForeverDungeonJournal 3.0.14 reward catalog, checked against the equipment index and [Blizzard's Forever PvP progression rules](https://worldofwarcraft.blizzard.com/en-gb/news/24303316). The game supplies Mark of Honor icons, combat swords and rank badges. The panel reads reputation and Rank Points from the game APIs and caches the most recently available values per character. Rank thresholds come from the client's renown API when available, with [Forever's published game-data thresholds](https://wowhonor.com/guides/pvp-ranks/) as a fallback.

The currency price index retains factual item IDs, amounts, and upgrade component IDs from the installed GearQuestForever generated vendor and seal-upgrade data, consistent with the ForeverDungeonJournal prices. Balances come from the live currency and inventory APIs. The 401 native filename/ID pairs selected for the icon gallery were independently checked against the [WoW community listfile](https://github.com/wowdev/wow-listfile). The full local development icon catalog sourced from Gargul is excluded from the public repository. The `/bisicons` gallery enumerates the actual macro icon APIs in game to establish availability.

The portrait inventory contains native display IDs for 400 of 427 encounter entries, including the two newly requested Barrow Deeps bosses. The remaining entries have a native icon fallback, mostly for unreleased encounters, multi-enemy events and rare creatures with an unavailable model ID. When possible, the game resolves their native portraits from creature models or the player's actual target. Creature IDs and display IDs are game data referenced from the verified Forever 1.60.1.71542 client creature cache, [ClickMorph's Classic creature-cache reference](https://github.com/ketho-wow/ClickMorph/blob/master/Data/Classic/Npc.lua) (MIT, copyright 2019 Ketho and Icesythe7), ForeverDungeonJournal 3.0.13's native display identifier reference, and the [Forever Guide Magmatus model](https://guide.wow4ever.se/en/npc/261316). The checked-in `tools/portrait_display_ids.json` retains these identifiers and source notes for the generator. The game renders the portraits itself, with no external images or dungeon journal dependency. The optional `--creature-cache` argument to `tools/generate_encounter_data.py` imports display IDs from the verified WDB layout.

### Catalog update process

The [daily catalog workflow](https://github.com/TLindenIII/robns-bis-ledger/actions/workflows/catalog-refresh.yml) runs at 10:17 UTC. It downloads the current public exports and measured NPC loot records, compares them to the shipped data and saves a verification report. It accepts visible live item data, boss sources backed by EverlookDB data and a matching loot guide, vendor stock with a known faction, and reviewed corrections. Conflicting source changes and missing records remain in the report. A new release requires at least one verified catalog or observed-rate change and a passing smoke test of the packaged addon. The same tested ZIP goes to GitHub and CurseForge. Manual runs default to a dry run.

To reproduce a check using the same inputs, run `python tools/refresh_catalog.py`. To audit downloaded inputs locally, add `--offline --input-dir path/to/downloads`. The normal check writes to `.build/daily-catalog`; `--apply` writes verified changes to the working tree and prepares a patch version for testing. It does not publish locally.

To rebuild and review the full catalog during development, use the following process.

1. Download the current EverlookDB `items.json`, `npcs.json` and `quests.json` exports and WoW Forever KB `items.json`, `item_sources.json` and `meta.json`. Record the client build from `meta.json`. Save the two WoWForeverRaid loot pages, the Method raid page and the Method tier set page as HTML. Use the same filenames as the command below.
2. Review newly confirmed drop and vendor reports against current loot tables or NPC inventories. Record verified corrections and their references in `tools/source_overrides.json` so later rebuilds retain them.
3. Generate a candidate catalog and audit it against the currently shipped `ItemCatalog.lua`. The generator defaults to the checked-in QuestieDB vendor-faction snapshot. The optional `--questie-toc` input reads a newer NPC-friendly faction table for development and requires Python's `cbor2` package. Neither QuestieDB nor Python is required in game.
4. Review added and removed item IDs, changed acquisition labels, and entries whose source is still unconfirmed. Replace the shipped catalog with the reviewed candidate, update the build and changelog, and run `tests/smoke.lua` before packaging the addon.

```sh
python tools/generate_item_catalog.py items.json candidate-catalog.lua --current current-items.json --current-build 1.60.1.71619 --npcs npcs.json --sources item_sources.json --quests quests.json --loot-page raid-loot.html --loot-page dungeon-loot.html --method-raid method-raid.html --tier-sets tier-sets.html --questie-toc path/to/QuestieDB_Forever.toc --compare ItemCatalog.lua
```

## Development

Run `tests/smoke.lua` using Lua 5.1 from this directory. The test stubs the WoW APIs and exercises item variants, tied ranks, ownership, physical copies, skip state, list isolation, gear-set specialization selection, shared loot icons, boss scrolling, portrait coverage, Baganator's bank cache, sources, the minimap launcher, and UI construction.

## License and credits

Robn's original addon code is released under the [MIT License](LICENSE). The generated data retains applicable upstream terms and attribution. See [Third-party notices](THIRD_PARTY_NOTICES.md) and the [upstream license texts](licenses/) for details. Data from ForeverDB.net (https://foreverdb.net), via EverlookDB where applicable. World of Warcraft and its native game artwork belong to Blizzard Entertainment. This is an independent community addon.

## Releasing updates

Update the TOC `Version` and add a matching new section at the top of `CHANGELOG.md`. Commit and push the changes to `main`, then create and push an annotated `vX.Y.Z` tag using the same version. For example, for a new version `X.Y.Z`:

```sh
git push origin main
git tag -a vX.Y.Z -m "Release X.Y.Z"
git push origin vX.Y.Z
```

The [Build and release workflow](https://github.com/TLindenIII/robns-bis-ledger/actions) packages the TOC-listed files and `tools/release-files.txt`, then runs the Lua 5.1 smoke tests against the extracted ZIP. A matching version tag publishes that validated ZIP to GitHub Releases and the CurseForge project identified in the TOC. CurseForge receives the same archive, current changelog and exact Forever game version from the TOC, with automatic publication upon moderator approval. Pushes to `main` build and test. A manual workflow run on `main` also verifies the CurseForge API connection.

The repository needs an Actions secret named `CF_API_TOKEN`. If an upload fails after a CurseForge attempt has been recorded, check the author dashboard before rerunning. The release includes `curseforge-upload.json` with the accepted CurseForge file ID when successful. If a pending `curseforge-attempt.json` exists with no receipt, confirm whether CurseForge received the file before removing the pending marker and retrying.
