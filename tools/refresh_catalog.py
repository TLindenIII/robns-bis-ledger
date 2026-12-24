"""Audit a Forever catalog refresh and prepare a release from verified changes only."""

import argparse
from collections import defaultdict
import json
from pathlib import Path
import re

from drop_observations import Observation, collect_observations, encounter_npcs, fetch_npc_pages, fetch_public
from generate_item_catalog import (
    CORRECTIONS_FILE, EQUIP_TYPES, FACTIONS, INVENTORY_TYPES, QUALITY,
    RaidLootPage, catalog_snapshot, generate, lua_string, method_raid_loot, read_npc_factions,
    tier_token_ids, with_zone,
)


ROOT = Path(__file__).resolve().parents[1]
EVERLOOK = "https://everlookdb.com/downloads/"
KB = "https://gblaku.github.io/wow-forever-kb/api/"
METHOD = "https://www.method.gg/wow-forever/"
INPUTS = {
    "items.json": EVERLOOK + "items.json",
    "npcs.json": EVERLOOK + "npcs.json",
    "quests.json": EVERLOOK + "quests.json",
    "meta.json": KB + "meta.json",
    "current-items.json": KB + "items.json",
    "item_sources.json": KB + "item_sources.json",
    "raid-loot.html": "https://wowforeverraid.com/raid-loot",
    "dungeon-loot.html": "https://wowforeverraid.com/dungeon-loot",
    "method-raid.html": METHOD + "all-wow-forever-phase-1-raid-loot-hyjal-summit-the-barrow-deeps-and-onyxias-lair",
    "tier-sets.html": METHOD + "all-wow-forever-tier-one-raid-sets-sources-and-quests",
}


def read_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def source_parts(source: str | None) -> set[str]:
    return set(re.sub(r" \(\+\d+ more\)$", "", source).split(" / ")) if source else set()


def source_location(part: str) -> tuple[str, str] | None:
    name, separator, zone = part.partition(" — ")
    if not separator or (":" in name and not name.startswith(("Drop: ", "Chest: "))):
        return None
    zone = re.sub(r" \([^()]*\)$", "", zone)
    name = name.removeprefix("Drop: ").removeprefix("Chest: ")
    return name, zone


def location_key(name: str, zone: str) -> str:
    return with_zone(name, zone).casefold().replace("’", "'").replace(" — the ", " — ")


def confirmed_item(base: dict, current: dict) -> bool:
    visible = base and base.get("obtainable") and not base.get("internal")
    exact = current and not current.get("estimated") and not current.get("hidden")
    if visible and exact:
        # If both live exports expose the record, conflicting attributes require review.
        from_base = (base["name"], EQUIP_TYPES.get(base.get("slot")), QUALITY.get(base.get("quality"), 1),
                     int(base.get("ilvl") or 0), int(base.get("reqlevel") or 0))
        from_current = (current["name"], INVENTORY_TYPES.get(current.get("inventory_type")), int(current.get("quality", 1)),
                        int(current.get("item_level") or 0), int(current.get("required_level") or 0))
        return from_base == from_current
    return bool(visible or exact)


def source_evidence(folder: Path, items: dict, npcs: dict, encounters: dict,
                    observed: dict, corrections: dict) -> tuple[dict, dict, dict]:
    bosses, vendors, other = defaultdict(lambda: defaultdict(set)), defaultdict(dict), defaultdict(set)
    factions = read_npc_factions(None)

    def add_boss(item, name, zone, evidence):
        if name and zone:
            bosses[item][location_key(name, zone)].add(evidence)

    def add_vendor(item, npc, side=None):
        name, zone = npc.get("name"), npc.get("zone")
        side = side or factions.get(int(npc.get("id") or 0))
        if name and zone and side:
            vendors[item]["Vendor: " + with_zone(name, zone)] = side

    # Count EverlookDB's bulk joins and its observed feeds as one evidence family.
    for item_id, item in items.items():
        add_boss(item_id, item.get("boss"), item.get("instance"), "EverlookDB")
        for kind, npc_id in re.findall(r"(drop|vendor):(\d+)", item.get("source_ids") or ""):
            npc = npcs.get(int(npc_id), {})
            if kind == "drop":
                add_boss(item_id, npc.get("name"), npc.get("zone") or item.get("instance"), "EverlookDB")
            else:
                add_vendor(item_id, npc)
        if profession := item.get("profession"):
            other[item_id].add("Crafted: " + profession)
        if quest := item.get("reward_quest"):
            other[item_id].add("Quest: " + quest)
    for quest in read_json(folder / "quests.json")["data"]:
        quests = (quest.get("reward_ids") or "") + "," + (quest.get("choice_ids") or "")
        for item in set(re.findall(r"\d+", quests)):
            other[int(item)].add("Quest: " + with_zone(quest["name"], quest.get("zone") or ""))
    for npc, loot in observed.items():
        for zone, name in encounters[npc]:
            for item in loot:
                add_boss(item, name, zone, "EverlookDB")
    for page in ("raid-loot.html", "dungeon-loot.html"):
        parser = RaidLootPage()
        parser.feed((folder / page).read_text(encoding="utf-8"))
        for item, entries in parser.loot.items():
            for name, zone in entries:
                add_boss(item, name, zone, "WoWForeverRaid")
    for item, entries in method_raid_loot(folder / "method-raid.html").items():
        for name, zone in entries:
            add_boss(item, name, zone, "Method")
    for inventory in corrections["vendor_inventories"]:
        for item in inventory["items"]:
            for npc in inventory["vendors"]:
                add_vendor(item, npc, npc["faction"])
    return bosses, vendors, other


def source_verified(item: int, old: dict, new: dict, evidence: tuple[dict, dict, dict],
                    tokens: dict, corrections: dict) -> bool:
    bosses, vendors, other = evidence
    if corrections["sources"].get(str(item), {}).get("source") == new["source"] and not new["variants"]:
        return True
    before, after = source_parts(old.get("source")), source_parts(new["source"])
    if not after:
        return False
    # An absence in a new export is not evidence that an old source was removed.
    if any(part not in ("Vendor", "Drop") and "unconfirmed" not in part for part in before - after):
        return False
    token = tokens.get(item) if "tier token" in (new["source"] or "") else None
    if "tier token" in (new["source"] or "") and not token:
        return False
    for part in after - before:
        if part in vendors.get(item, {}) or part in other.get(item, set()):
            continue
        location = source_location(part)
        families = bosses.get(token or item, {}).get(location_key(*location), ()) if location else ()
        if "EverlookDB" not in families or len(families) < 2:
            return False
    if new["variants"] and new["variants"] != old.get("variants"):
        variants = dict(re.findall(r'(Alliance|Horde) = ("(?:[^"\\]|\\.)*")', new["variants"]))
        for faction in FACTIONS:
            if faction not in variants:
                return False
            allowed = {label for label, side in vendors.get(item, {}).items() if side in (faction, "Both")}
            for part in source_parts(json.loads(variants[faction])):
                if part.startswith("Vendor: ") and part not in allowed:
                    return False
                if part == f"No {faction} vendor recorded" and allowed:
                    return False
    return True


def merge_catalog(old: dict, candidate: dict, base: dict, current: dict, evidence: tuple,
                  tokens: dict, corrections: dict) -> tuple[dict, dict, list]:
    merged = dict(old)
    changes = {"added": 0, "attributes": 0, "sources": 0}
    review = [(item, old[item]["name"], "Missing from the latest export; retained") for item in sorted(old.keys() - candidate.keys())]
    for item, row in sorted(candidate.items()):
        previous = old.get(item, {})
        identity_changed = row["attributes"] != previous.get("attributes")
        if identity_changed and not confirmed_item(base.get(item, {}), current.get(item, {})):
            review.append((item, row["name"], "Live item attributes are missing or disagree"))
            if not previous:
                continue
            identity_changed = False
        if identity_changed:
            changes["attributes" if previous else "added"] += 1
        source_changed = (source_parts(row["source"]) != source_parts(previous.get("source"))
                          or row["variants"] != previous.get("variants"))
        if source_changed and not source_verified(item, previous, row, evidence, tokens, corrections):
            review.append((item, row["name"], f"Source needs review: {row['source'] or 'missing'}"))
            source_changed = False
        if source_changed:
            changes["sources"] += 1
        if identity_changed or source_changed:
            record = dict(row if identity_changed else previous)
            source = row if source_changed else previous
            record.update(source=source.get("source"), variants=source.get("variants"))
            merged[item] = record
    return merged, changes, review


def render_catalog(records: dict, candidate_path: Path) -> str:
    header = candidate_path.read_text(encoding="utf-8").split("Ledger.catalog = {", 1)[0]
    lines = [header + "Ledger.catalog = {"]
    for item, record in sorted(records.items()):
        source = lua_string(record["source"]) if record["source"] else "nil"
        variant = ", " + record["variants"] if record["variants"] else ""
        lines.append(f"    [{item}] = {{ {record['attributes']}, {source}{variant} }},")
    return "\n".join(lines + ["}", ""])


def read_rates(path: Path) -> dict[tuple[int, int], Observation]:
    if not path.exists():
        return {}
    pattern = r'^    \["(\d+):(\d+)"\] = \{ (\d+), (\d+), ("(?:[^"\\]|\\.)*") \},$'
    return {(int(npc), int(item)): Observation(int(drops), int(samples), json.loads(source))
            for npc, item, drops, samples, source in re.findall(pattern, path.read_text(encoding="utf-8"), re.M)}


def read_token_mappings(path: Path) -> dict[int, int]:
    if not path.exists():
        return {}
    return {int(item): int(token) for item, token in re.findall(r"^    \[(\d+)\] = (\d+),$", path.read_text(encoding="utf-8"), re.M)}


def merge_rates(records: dict, encounters: dict, observed: dict, tokens: dict, previous: dict) -> tuple[dict, dict]:
    by_location = defaultdict(set)
    for npc, locations in encounters.items():
        for zone, name in locations:
            by_location[location_key(name, zone)].add(npc)
    rates, mapped_tokens = {}, {}
    for item, record in records.items():
        is_token = "tier token" in (record["source"] or "")
        token = tokens.get(item) if is_token else None
        if is_token and not token:
            continue
        for part in source_parts(record["source"]):
            location = source_location(part)
            if not location:
                continue
            for npc in by_location[location_key(*location)]:
                loot = token or item
                key = (npc, loot)
                current, old = observed.get(npc, {}).get(loot), previous.get(key)
                # Keep the larger observed sample and do not accept conflicting counts at the same n.
                result = current if current and (not old or current.samples > old.samples) else old
                if result:
                    rates[key] = result
                    if token:
                        mapped_tokens[item] = token
    return rates, mapped_tokens


def render_rates(rates: dict, tokens: dict) -> str:
    lines = ["-- Measured Forever loot windows, collected via EverlookDB's NPC JSON pages.",
             "-- Data from ForeverDB.net (https://foreverdb.net), via EverlookDB, where applicable.",
             "-- See THIRD_PARTY_NOTICES.md. Fields: drop windows, observed windows, source.",
             "local _, Ledger = ...", "Ledger.dropRates = {"]
    for (npc, item), observation in sorted(rates.items()):
        lines.append(f'    ["{npc}:{item}"] = {{ {observation.drops}, {observation.samples}, {lua_string(observation.source)} }},')
    lines += ["}", "Ledger.tierTokenItems = {"]
    lines.extend(f"    [{item}] = {token}," for item, token in sorted(tokens.items()))
    return "\n".join(lines + ["}", ""])


def prepare_release(root: Path, changes: dict, rate_changes: int, build: str) -> str:
    toc = root / "BiSLedger.toc"
    contents = toc.read_text(encoding="utf-8")
    match = re.search(r"^## Version: (\d+)\.(\d+)\.(\d+)$", contents, re.M)
    if not match:
        raise ValueError("Could not read addon version from TOC")
    version = f"{match[1]}.{match[2]}.{int(match[3]) + 1}"
    toc.write_text(contents[:match.start()] + f"## Version: {version}" + contents[match.end():], encoding="utf-8")
    changelog = root / "CHANGELOG.md"
    top, rest = changelog.read_text(encoding="utf-8").split("\n", 1)
    notes = [f"## {version} — Verified Forever data refresh", "",
             f"- Reviewed Forever client build {build}. Accepted {changes['added']} new items, {changes['attributes']} item attribute updates and {changes['sources']} source updates."]
    if rate_changes:
        notes.append(f"- Updated {rate_changes} observed drop-rate records from measured Forever loot windows.")
    changelog.write_text(top + "\n\n" + "\n".join(notes) + "\n" + rest, encoding="utf-8")
    return "v" + version


def run(folder: Path, offline: bool, apply: bool, root: Path = ROOT) -> dict:
    folder.mkdir(parents=True, exist_ok=True)
    if not offline:
        for filename, url in INPUTS.items():
            (folder / filename).write_bytes(fetch_public(url))
    metadata = read_json(folder / "meta.json")
    build = metadata["client_build"]
    everlook = read_json(folder / "items.json")
    if metadata.get("game") != "World of Warcraft: Forever" or not re.fullmatch(r"1\.60\.\d+\.\d+", build):
        raise ValueError("Unrecognized Forever client metadata")
    if everlook.get("build") != build:
        raise ValueError(f"Export build mismatch: EverlookDB {everlook.get('build')} and WoW Forever KB {build}")
    current_rows = read_json(folder / "current-items.json")
    source_rows = read_json(folder / "item_sources.json")
    if (len(everlook["data"]) != everlook.get("rows") or len(current_rows) != metadata["counts"].get("items")
            or len(source_rows) != metadata["counts"].get("item_sources")):
        raise ValueError("Public export counts do not match their metadata")
    catalog = root / "ItemCatalog.lua"
    shipped = re.search(r'Ledger\.catalogBuild = "([\d.]+)"', catalog.read_text(encoding="utf-8"))[1]
    if tuple(map(int, build.split("."))) < tuple(map(int, shipped.split("."))):
        raise ValueError(f"Public exports are older than the shipped build {shipped}")
    candidate_path = folder / "candidate.lua"
    generate(folder / "items.json", candidate_path, folder / "current-items.json", build,
             folder / "npcs.json", folder / "item_sources.json", folder / "quests.json",
             [folder / "raid-loot.html", folder / "dungeon-loot.html"], folder / "method-raid.html", folder / "tier-sets.html")
    old, candidate = catalog_snapshot(catalog), catalog_snapshot(candidate_path)
    encounters = encounter_npcs(root / "EncounterData.lua")
    tokens = tier_token_ids(folder / "tier-sets.html")
    if not tokens or not method_raid_loot(folder / "method-raid.html"):
        raise ValueError("The raid loot or tier-token source did not contain any item records")
    rate_path = root / "DropRates.lua"
    tokens |= read_token_mappings(rate_path)
    pages = fetch_npc_pages(encounters, folder / "npcs-observed", offline)
    matching_pages = {npc: page for npc, page in pages.items() if page.get("build") == build}
    if not matching_pages and not offline:
        raise ValueError("EverlookDB has no encounter observations on the matching client build")
    observed = collect_observations(matching_pages, set(old) | set(candidate) | set(tokens.values()))
    base = {int(item["id"]): item for item in everlook["data"]}
    current = {int(item["id"]): item for item in current_rows if not item.get("estimated") and not item.get("hidden")}
    npcs = {int(npc["id"]): npc for npc in read_json(folder / "npcs.json")["data"]}
    corrections = read_json(CORRECTIONS_FILE)
    evidence = source_evidence(folder, base, npcs, encounters, observed, corrections)
    records, changes, review = merge_catalog(old, candidate, base, current, evidence, tokens, corrections)
    previous = read_rates(rate_path)
    rates, mapped_tokens = merge_rates(records, encounters, observed, tokens, previous)
    rate_changes = sum(rates.get(key) != previous.get(key) for key in rates.keys() | previous.keys())
    catalog_changed = any(changes.values())
    changed = catalog_changed or rate_changes > 0
    if catalog_changed:
        rendered = render_catalog(records, candidate_path)
        (folder / "verified-catalog.lua").write_text(rendered, encoding="utf-8", newline="\n")
        if apply:
            catalog.write_text(rendered, encoding="utf-8", newline="\n")
    rendered_rates = render_rates(rates, mapped_tokens)
    (folder / "verified-rates.lua").write_text(rendered_rates, encoding="utf-8", newline="\n")
    tag = None
    if apply and changed:
        rate_path.write_text(rendered_rates, encoding="utf-8", newline="\n")
        tag = prepare_release(root, changes, rate_changes, build)
    report = {"build": build, "verified": changes, "rate_changes": rate_changes, "observations": len(rates),
              "changes": changed, "tag": tag, "pending": [{"id": i, "name": n, "reason": r} for i, n, r in review]}
    (folder / "report.json").write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Forever {build}: {changes}, {rate_changes} observed rate changes, {len(review)} catalog records for review.")
    print(f"Verified rate coverage: {len(rates)} item/encounter pairs.")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input-dir", type=Path, default=ROOT / ".build" / "daily-catalog")
    parser.add_argument("--offline", action="store_true", help="Use previously downloaded inputs")
    parser.add_argument("--apply", action="store_true", help="Apply verified changes and bump the local addon version")
    args = parser.parse_args()
    run(args.input_dir, args.offline, args.apply)
