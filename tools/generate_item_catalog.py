"""Build BiS Ledger's name index from public Forever client-table exports."""

import argparse
import base64
from collections import defaultdict
from html import unescape
from html.parser import HTMLParser
import json
from pathlib import Path
import re


EQUIP_TYPES = {
    "head": "INVTYPE_HEAD", "neck": "INVTYPE_NECK", "shoulder": "INVTYPE_SHOULDER",
    "chest": "INVTYPE_CHEST", "robe": "INVTYPE_ROBE", "waist": "INVTYPE_WAIST",
    "legs": "INVTYPE_LEGS", "feet": "INVTYPE_FEET", "wrist": "INVTYPE_WRIST",
    "hands": "INVTYPE_HAND", "finger": "INVTYPE_FINGER", "trinket": "INVTYPE_TRINKET",
    "back": "INVTYPE_CLOAK", "onehand": "INVTYPE_WEAPON", "mainhand": "INVTYPE_WEAPONMAINHAND",
    "offhand": "INVTYPE_WEAPONOFFHAND", "twohand": "INVTYPE_2HWEAPON", "shield": "INVTYPE_SHIELD",
    "holdable": "INVTYPE_HOLDABLE", "ranged": "INVTYPE_RANGED", "wand": "INVTYPE_RANGEDRIGHT",
    "thrown": "INVTYPE_THROWN", "relic": "INVTYPE_RELIC",
}
QUALITY = {name: i for i, name in enumerate((
    "poor", "common", "uncommon", "rare", "epic", "legendary", "artifact", "heirloom",
))}
INVENTORY_TYPES = dict(zip(
    (1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 20, 21, 22, 23, 25, 26, 28),
    (EQUIP_TYPES[slot] for slot in (
        "head", "neck", "shoulder", "chest", "waist", "legs", "feet", "wrist", "hands", "finger",
        "trinket", "onehand", "shield", "ranged", "back", "twohand", "robe", "mainhand", "offhand",
        "holdable", "thrown", "wand", "relic",
    )),
))
# Special quest chains whose final item differs from the direct reward in client tables.
# https://forevermybis.com/items/226785
# https://www.azebott.com/item/227365-menders-boots-legs-and-shoulders-set
# https://wowforeverraid.com/news/wow-forever-raid-loot
# https://www.method.gg/wow-forever/all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair
QUEST_CHAIN_FALLBACKS = {
    226785: "Tier 0.5 quest: Anthion's Parting Words",
    266153: "Legendary questline — starts with Twisted Bough from Nythus, Hyjal Summit",
}

SOURCE_NAMES = {"drop": "Drop", "vendor": "Vendor", "quest": "Quest", "crafted": "Crafted", "object": "Chest", "container": "Container"}
CORRECTIONS_FILE = Path(__file__).with_name("source_overrides.json")
VENDOR_FACTIONS_FILE = Path(__file__).with_name("vendor_factions.json")
FACTIONS = ("Alliance", "Horde")
CAPITAL_FACTIONS = {
    "Ironforge": "Alliance", "Stormwind City": "Alliance", "Stormwind": "Alliance", "Darnassus": "Alliance",
    "Orgrimmar": "Horde", "Undercity": "Horde", "Thunder Bluff": "Horde",
}
LOOT_NAME_ALIASES = {
    ("Hyjal Summit", "Kathris"): "Kathris the Haunted",
    ("Hyjal Summit", "Bandalar"): "Bandalar, Summit Guardian",
    ("Hyjal Summit", "Nythus"): "Nythus the Dreambound",
    ("Hyjal Summit", "Valdrus Blackthorne"): "The Wild King",
}


def clean_html(value: str) -> str:
    return " ".join(unescape(re.sub(r"<[^>]+>", "", value)).split())


def source_list(sources: list[str]) -> str:
    unique = list(dict.fromkeys(source for source in sources if source))
    text = " / ".join(unique[:3])
    if len(unique) > 3:
        text += f" (+{len(unique) - 3} more)"
    return text[:400]


def with_zone(name: str, zone: str) -> str:
    name = LOOT_NAME_ALIASES.get((zone, name), name)
    return f"{name} — {zone}" if name and zone else name or zone


def read_npc_factions(toc: Path | None) -> dict[int, str]:
    """Read the documented friendlyToFaction field of a Forever QuestieDB baked TOC."""
    if not toc:
        return {int(npc): side for npc, side in json.loads(VENDOR_FACTIONS_FILE.read_text(encoding="utf-8"))["factions"].items()}
    import cbor2  # Optional build-time dependency, never loaded by the addon.

    result = {}
    values = {b"A": "Alliance", b"H": "Horde", b"AH": "Both", "A": "Alliance", "H": "Horde", "AH": "Both"}
    with toc.open(encoding="utf-8-sig") as file:
        for line in file:
            match = re.fullmatch(r"## X-Npc-(\d+)-S:\s*(\S+)\s*", line)
            if not match or match[2].startswith("~"):
                continue
            row = cbor2.loads(base64.b64decode(match[2]))
            faction = row.get(13) if isinstance(row, dict) else row[12] if len(row) >= 13 else None
            if faction in values:
                result[int(match[1])] = values[faction]
    if not result:
        raise ValueError(f"No NPC faction rows found in {toc}")
    return result


def vendor_source_variants(item: dict, source_text: str, npcs: dict, sources: dict,
                           factions: dict, supplemental: list[dict]) -> tuple[str, dict[str, str]]:
    """Collect all observed vendors before selecting presentable sources for each faction."""
    parts = re.sub(r" \(\+\d+ more\)$", "", source_text).split(" / ") if source_text else []
    vendor_parts = [part for part in parts if part.startswith("Vendor: ")]
    if not vendor_parts and not supplemental and source_text and source_text != "Vendor":
        return source_text, {}

    vendors = {}

    def add(name, zone, npc_id=None, faction=None):
        if not name:
            return
        label = "Vendor: " + with_zone(name, zone)
        side = faction or factions.get(npc_id) or CAPITAL_FACTIONS.get(zone)
        if label not in vendors or not vendors[label]:
            vendors[label] = side

    # Verified stock lists are ordered first; they fill gaps in the bulk exports.
    for vendor in supplemental:
        add(vendor["name"], vendor["zone"], vendor["id"], vendor["faction"])
    for source_id in re.findall(r"vendor:(\d+)", item.get("source_ids") or ""):
        npc_id = int(source_id)
        npc = npcs.get(npc_id, {})
        add(npc.get("name"), npc.get("zone") or "", npc_id)
    for source in sources.get(int(item["id"]), []):
        if source["kind"] == "vendor":
            npc_id = source.get("source_id")
            npc = npcs.get(npc_id, {})
            add(npc.get("name") or source.get("name"), npc.get("zone") or source.get("zone") or "", npc_id)
    for part in vendor_parts:
        name, _, zone = part.removeprefix("Vendor: ").partition(" — ")
        add(name, zone)
    if not vendors:
        return source_text, {}

    other = [part for part in parts if part not in vendor_parts and part != "Vendor"]
    # The ordinary source remains available when a character's faction is unknown.
    combined = source_list(other + list(vendors))
    if not any(faction in FACTIONS for faction in vendors.values()):
        return (source_text if source_text and source_text != "Vendor" else combined), {}
    variants = {}
    for faction in FACTIONS:
        allowed = [label for label, side in vendors.items() if side == faction]
        allowed += [label for label, side in vendors.items() if side == "Both"]
        if not allowed:
            allowed = [label + " (faction unconfirmed)" for label, side in vendors.items() if side is None]
        variants[faction] = source_list(other + allowed) or f"No {faction} vendor recorded"
    return combined, variants


class RaidLootPage(HTMLParser):
    """Read public raid and dungeon loot HTML using the site's item IDs."""

    def __init__(self):
        super().__init__()
        self.loot = defaultdict(list)
        self.zone = self.boss = ""
        self.in_boss = False
        self.heading = None
        self.heading_parts = []

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if tag == "h2" and attrs.get("class") == "rule":
            self.heading, self.heading_parts = "zone", []
        elif tag == "section" and "data-lf-boss" in attrs:
            self.in_boss = True
        elif tag == "h3" and self.in_boss:
            self.heading, self.heading_parts = "boss", []
        elif tag == "small" and self.heading:
            self.finish_heading()
        elif tag == "tr" and self.in_boss and self.zone and self.boss and attrs.get("data-id", "").isdigit():
            self.loot[int(attrs["data-id"])].append((self.boss, self.zone))
        elif tag == "section" and "data-row" in attrs and attrs.get("data-id", "").isdigit():
            if attrs.get("data-boss") and attrs.get("data-dungeon"):
                self.loot[int(attrs["data-id"])].append((attrs["data-boss"], attrs["data-dungeon"]))

    def handle_data(self, data):
        if self.heading:
            self.heading_parts.append(data)

    def finish_heading(self):
        value = " ".join("".join(self.heading_parts).split())
        if self.heading == "zone":
            self.zone = value.removesuffix(" loot")
        elif self.heading == "boss":
            self.boss = value
        self.heading = None

    def handle_endtag(self, tag):
        if tag in ("h2", "h3") and self.heading:
            self.finish_heading()
        elif tag == "section":
            self.in_boss = False


def method_raid_loot(path: Path) -> dict:
    loot = defaultdict(list)
    document = path.read_text(encoding="utf-8")
    zone = ""
    sections = re.split(r"(<h[23][^>]*>.*?</h[23]>)", document, flags=re.S)
    for heading, body in zip(sections[1::2], sections[2::2]):
        label = clean_html(heading)
        if heading.startswith("<h2"):
            zone = label.removesuffix(" Boss Loot") if label.endswith(" Boss Loot") else ""
        elif zone and label.endswith(" Loot Table"):
            boss = label.removesuffix(" Loot Table")
            for item_id in re.findall(r"wowhead\.com/forever/item=(\d+)", body):
                loot[int(item_id)].append((boss, zone))
    return loot


def tier_rows(path: Path) -> list:
    document = path.read_text(encoding="utf-8")
    rows = re.findall(r"<tr\b[^>]*>(.*?)</tr>", document, flags=re.S)
    return [re.findall(r"<td\b[^>]*>(.*?)</td>", row, flags=re.S) for row in rows]


def tier_token_ids(path: Path) -> dict[int, int]:
    result = {}
    for row in tier_rows(path):
        if len(row) != 3 or not clean_html(row[1]).lower().startswith("corrupted "):
            continue
        equipment = re.search(r"wowhead\.com/forever/item=(\d+)", row[0])
        token = re.search(r"wowhead\.com/forever/item=(\d+)", row[1])
        if equipment and token:
            result[int(equipment[1])] = int(token[1])
    return result


def tier_sources(path: Path, loot: dict) -> dict:
    cells = tier_rows(path)
    quests = {clean_html(c[0]).lower(): clean_html(c[1]) for c in cells if len(c) == 3 and clean_html(c[0]).lower() in ("head", "helm", "shoulders", "chest", "gloves", "legs", "boots")}
    token_slots = {"helm": "head", "pauldrons": "shoulders", "chestguard": "chest", "gloves": "gloves", "leggings": "legs", "boots": "boots"}
    result = {}
    for row in cells:
        if len(row) != 3 or not clean_html(row[1]).lower().startswith("corrupted "):
            continue
        equipment = re.search(r"wowhead\.com/forever/item=(\d+)", row[0])
        token = re.search(r"wowhead\.com/forever/item=(\d+)", row[1])
        if not equipment or not token:
            continue
        token_name = clean_html(row[1])
        token_type = token_name.lower().split()[1]
        quest = quests.get(token_slots.get(token_type, ""), "")
        if token_type == "helm": quest = quest or quests.get("helm", "")
        bosses = loot.get(int(token[1]), [])
        location = source_list([with_zone(boss, zone) for boss, zone in bosses])
        if location:
            result[int(equipment[1])] = location + " (tier token" + (f", {quest}" if quest else "") + ")"
        else:
            result[int(equipment[1])] = f"Quest: {quest} (tier token, drop unconfirmed)" if quest else token_name + " — drop unconfirmed"
    return result


def lua_string(value: str) -> str:
    # Preserve UTF-8 names while escaping Lua's quoted-string characters.
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t") + '"'


def item_source(item: dict, loot: dict, npcs: dict, sources: dict, quests: dict) -> str:
    item_id = int(item["id"])
    boss = item.get("boss")
    instance = item.get("instance")
    kinds = [kind.strip() for kind in (item.get("source") or "").split(",") if kind.strip()]
    names = item.get("source_names") or ""
    if boss and instance:
        return with_zone(boss, instance)
    if item_id in loot:
        entries = list(dict.fromkeys(loot[item_id]))
        # Preserve the exact recorded looting creature for a grouped encounter.
        if len(entries) == 1 and kinds == ["drop"] and names and "," not in names and not instance:
            return with_zone(names, entries[0][1])
        return source_list([with_zone(name, zone) for name, zone in entries])
    if item.get("reward_quest"):
        return "Quest: " + item["reward_quest"]
    if item.get("profession"):
        return "Crafted: " + item["profession"]
    if item_id in quests:
        return source_list(["Quest: " + with_zone(name, zone) for name, zone in quests[item_id]])
    direct = []
    for kind, source_id in re.findall(r"(drop|vendor):(\d+)", item.get("source_ids") or ""):
        npc = npcs.get(int(source_id), {})
        if npc.get("name") and (npc.get("zone") or instance):
            name = with_zone(npc["name"], npc.get("zone") or instance)
            direct.append(name if kind == "drop" and npc.get("classification") == "boss" else f"{SOURCE_NAMES[kind]}: {name}")
    if direct:
        return source_list(direct)
    if boss:
        return with_zone(boss, instance)
    structured = sources.get(item_id, [])
    if structured:
        matching = [source for source in structured if source["kind"] in kinds] if kinds else structured
        matching = matching or ([] if kinds else structured)
        # Use a verified named boss in preference to a broad list of trash drops.
        bosses = [source for source in matching if source["kind"] == "drop" and source.get("extra") == "boss"]
        if bosses:
            matching = bosses
        matching = sorted(matching, key=lambda source: -(source.get("chance") or 0))
        labels = []
        for source in matching:
            kind, name = source["kind"], source.get("name") or ""
            npc = npcs.get(source.get("source_id"), {}) if kind in ("drop", "vendor") else {}
            location = with_zone(name, npc.get("zone") or source.get("zone") or "")
            if location:
                labels.append(location if kind == "drop" and source.get("extra") == "boss" else f"{SOURCE_NAMES.get(kind, kind.title())}: {location}")
        if labels:
            return source_list(labels)
    if names:
        kind = SOURCE_NAMES.get(kinds[0], kinds[0].capitalize()) if kinds else "Source"
        return (f"{kind}: {with_zone(names, instance)}")[:400]
    if instance:
        return f"Drop: {instance} (boss unconfirmed)" if "drop" in kinds else str(instance)
    return ", ".join(kind.capitalize() for kind in kinds)


def generate(source: Path, destination: Path, current: Path | None = None, current_build: str | None = None,
             npc_file: Path | None = None, source_file: Path | None = None, quest_file: Path | None = None,
             loot_pages: list[Path] = (), method_raid: Path | None = None, tier_file: Path | None = None,
             questie_toc: Path | None = None) -> int:
    document = json.loads(source.read_text(encoding="utf-8"))
    npcs = {int(npc["id"]): npc for npc in json.loads(npc_file.read_text(encoding="utf-8"))["data"]} if npc_file else {}
    factions = read_npc_factions(questie_toc)
    corrections = json.loads(CORRECTIONS_FILE.read_text(encoding="utf-8"))
    vendor_supplements = defaultdict(list)
    for inventory in corrections["vendor_inventories"]:
        for item_id in inventory["items"]:
            vendor_supplements[item_id].extend(inventory["vendors"])
    sources, quests, loot = defaultdict(list), defaultdict(list), defaultdict(list)
    if source_file:
        for row in json.loads(source_file.read_text(encoding="utf-8")):
            sources[int(row["item_id"])].append(row)
    if quest_file:
        for quest in json.loads(quest_file.read_text(encoding="utf-8"))["data"]:
            for item_id in set(re.findall(r"\d+", (quest.get("reward_ids") or "") + "," + (quest.get("choice_ids") or ""))):
                quests[int(item_id)].append((quest["name"], quest.get("zone") or ""))
    for page in loot_pages:
        parser = RaidLootPage()
        parser.feed(page.read_text(encoding="utf-8"))
        if not parser.loot:
            raise ValueError(f"No item rows found in {page}")
        for item_id, entries in parser.loot.items():
            loot[item_id].extend(entries)
    if method_raid:
        for item_id, entries in method_raid_loot(method_raid).items():
            loot[item_id].extend(("Trash mobs" if boss == "Raid Trash" else "Shared boss loot" if boss == "Shared" else boss, zone) for boss, zone in entries)
    tiers = tier_sources(tier_file, loot) if tier_file else {}
    records, raw_items = {}, {}
    for item in document["data"]:
        equip_type = EQUIP_TYPES.get(item.get("slot"))
        name = item.get("name")
        if not equip_type or not name or item.get("internal"):
            continue
        item_id = int(item["id"])
        if item_id <= 0 or item_id in records:
            raise ValueError(f"Invalid or duplicate item ID {item_id}")
        raw_items[item_id] = item
        records[item_id] = (
            name, equip_type, QUALITY.get(item.get("quality"), 1), int(item.get("ilvl") or 0),
            int(item.get("reqlevel") or 0), int(item.get("icon") or 0), bool(item.get("obtainable")), item_source(item, loot, npcs, sources, quests),
        )

    if current:
        for item in json.loads(current.read_text(encoding="utf-8")):
            # The second export also contains estimates from original Classic.
            # Only verified Forever rows can replace or extend this index.
            equip_type = INVENTORY_TYPES.get(item.get("inventory_type"))
            if item.get("estimated") or item.get("hidden") or not equip_type or not item.get("name"):
                continue
            item_id = int(item["id"])
            if item_id <= 0:
                raise ValueError(f"Invalid item ID {item_id}")
            raw_items.setdefault(item_id, item)
            previous = records.get(item_id)
            records[item_id] = (
                item["name"], equip_type, int(item.get("quality", 1)), int(item.get("item_level") or 0),
                int(item.get("required_level") or 0), previous[5] if previous else 0,
                previous[6] if previous else False,
                (previous[7] if previous and previous[7] else item_source(item, loot, npcs, sources, quests) or item.get("source_summary") or "")[:400],
            )

    if len(records) < 5000:
        raise ValueError(f"Only {len(records)} equipment records, expected a complete export")
    for item_id, source_text in (QUEST_CHAIN_FALLBACKS | tiers).items():
        if item_id in records:
            records[item_id] = (*records[item_id][:7], source_text)
    for item_id, correction in corrections["sources"].items():
        if int(item_id) in records:
            records[int(item_id)] = (*records[int(item_id)][:7], correction["source"])

    faction_sources = {}
    for item_id, record in records.items():
        default, variants = vendor_source_variants(raw_items[item_id], record[7], npcs, sources, factions, vendor_supplements.get(item_id, []))
        records[item_id] = (*record[:7], default)
        if variants:
            faction_sources[item_id] = variants

    with destination.open("w", encoding="utf-8", newline="\n") as output:
        output.write("-- Generated from https://everlookdb.com/downloads/items.json\n")
        output.write("-- Data: ForeverDB.net (https://foreverdb.net), via EverlookDB where applicable.\n")
        output.write("-- See THIRD_PARTY_NOTICES.md for upstream credits and data licenses.\n")
        if current:
            output.write("-- Updated with exact client rows from https://gblaku.github.io/wow-forever-kb/api/items.json\n")
        if npc_file or source_file or quest_file:
            output.write("-- Acquisition joins: EverlookDB NPC/quest exports and wow-forever-kb item_sources.json.\n")
        if loot_pages:
            output.write("-- Raid and dungeon boss loot: https://wowforeverraid.com/raid-loot and /dungeon-loot.\n")
        if method_raid or tier_file:
            output.write("-- Supplemental raid and tier token sources: https://www.method.gg/wow-forever/\n")
        output.write("-- NPC faction facts: QuestieDB Forever (GPL-3.0), baked TOC friendlyToFaction field.\n")
        output.write("-- Verified source and vendor-stock corrections: tools/source_overrides.json.\n")
        output.write("-- Game item data and icon IDs belong to Blizzard Entertainment.\n")
        output.write("-- Fields: name, inventory type, quality, item level, required level, icon file ID, obtainable, source, optional faction sources.\n")
        output.write("local _, Ledger = ...\n")
        output.write(f"Ledger.catalogBuild = {lua_string(current_build or document['build'])}\n")
        output.write("Ledger.catalog = {\n")
        for item_id, (name, equip_type, quality, level, required, icon, obtainable, source_text) in sorted(records.items()):
            source_value = lua_string(source_text) if source_text else "nil"
            variants = faction_sources.get(item_id)
            faction_value = ", { " + ", ".join(f"{side} = {lua_string(variants[side])}" for side in FACTIONS) + " }" if variants else ""
            output.write(f"    [{item_id}] = {{ {lua_string(name)}, {lua_string(equip_type)}, {quality}, {level}, {required}, {icon}, {str(obtainable).lower()}, {source_value}{faction_value} }},\n")
        output.write("}\n")
    return len(records)


def catalog_snapshot(path: Path) -> dict:
    """Read the generated record format for a refresh audit, including optional faction labels."""
    quoted = r'"(?:[^"\\]|\\.)*"'
    pattern = re.compile(rf"^\s*\[(?P<id>\d+)\] = \{{ (?P<attributes>(?P<name>{quoted}), {quoted}, \d+, \d+, \d+, \d+, (?:true|false)), (?P<source>nil|{quoted})(?:, (?P<variants>\{{.*\}}))? \}},$")
    result = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if match := pattern.match(line):
            result[int(match["id"])] = {"name": json.loads(match["name"]), "attributes": match["attributes"],
                                        "source": None if match["source"] == "nil" else json.loads(match["source"]),
                                        "variants": match["variants"], "line": line}
    if not result:
        raise ValueError(f"No generated equipment records found in {path}")
    return result


def audit_refresh(previous: dict, refreshed: dict) -> None:
    added = sorted(refreshed.keys() - previous.keys())
    removed = sorted(previous.keys() - refreshed.keys())
    shared = previous.keys() & refreshed.keys()
    source_changes = [item_id for item_id in shared if previous[item_id]["source"] != refreshed[item_id]["source"]]
    newly_sourced = [item_id for item_id in source_changes if not previous[item_id]["source"]]
    lost_sources = [item_id for item_id in source_changes if not refreshed[item_id]["source"]]
    print(f"Audit: {len(added)} new items, {len(removed)} removed, {sum(previous[i]['line'] != refreshed[i]['line'] for i in shared)} changed records.")
    print(f"Sources: {sum(bool(row['source']) for row in refreshed.values())} recorded, {len(newly_sourced)} filled, {len(source_changes)} changed, {len(lost_sources)} lost.")
    print(f"Faction-aware sources: {sum(bool(row['variants']) for row in refreshed.values())} items.")
    for label, ids, rows in (("New", added, refreshed), ("Removed", removed, previous), ("Lost source", sorted(lost_sources), previous)):
        for item_id in ids:
            row = rows[item_id]
            print(f"  {label}: {item_id} {row['name']} — {row['source'] or 'source unconfirmed'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path, nargs="?", default=Path(__file__).parents[1] / "ItemCatalog.lua")
    parser.add_argument("--current", type=Path, help="Optional newer wow-forever-kb items.json export")
    parser.add_argument("--current-build", help="Client build from the newer export's meta.json")
    parser.add_argument("--npcs", type=Path, help="EverlookDB npcs.json")
    parser.add_argument("--sources", type=Path, help="wow-forever-kb item_sources.json")
    parser.add_argument("--quests", type=Path, help="EverlookDB quests.json")
    parser.add_argument("--loot-page", type=Path, action="append", default=[], help="Saved public wowforeverraid.com raid-loot or dungeon-loot HTML")
    parser.add_argument("--method-raid", type=Path, help="Method public Phase 1 raid loot page HTML")
    parser.add_argument("--tier-sets", type=Path, help="Method public Tier 1 set sources page HTML")
    parser.add_argument("--questie-toc", type=Path, help="Optional QuestieDB_Forever.toc for offline NPC faction data (requires cbor2)")
    parser.add_argument("--compare", type=Path, help="Previous generated ItemCatalog.lua to audit against the refreshed catalog")
    args = parser.parse_args()
    if bool(args.current) != bool(args.current_build):
        parser.error("--current and --current-build must be supplied together")
    previous = catalog_snapshot(args.compare) if args.compare else None
    print(f"Generated {generate(args.source, args.destination, args.current, args.current_build, args.npcs, args.sources, args.quests, args.loot_page, args.method_raid, args.tier_sets, args.questie_toc):,} equipment records")
    if previous is not None:
        audit_refresh(previous, catalog_snapshot(args.destination))
