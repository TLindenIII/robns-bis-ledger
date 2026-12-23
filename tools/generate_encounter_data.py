"""Join native NPC identifiers to dungeon and raid encounter order.

NPC export: https://everlookdb.com/downloads/npcs.json
Classic and Forever encounter order: https://forever.wowcoach.gg/dungeons/
https://legacyofwarcraft.com/db/forever/dungeons/index.html
Hyjal's wings can be taken in any order; use the east, north, south route:
https://wowcalc.net/en/forever/guides/raids/hyjal-summit
"""

import argparse
from collections import defaultdict
import json
import math
from pathlib import Path
import re
import struct


ORDER = {
    "Ragefire Chasm": "Oggleflint|Taragaman the Hungerer|Jergosh the Invoker|Bazzalan",
    "Hall of Thanes": "Faldrim Anvilmar|Infurnus|Plunder|Durgen Dirgehammer",
    "Ruins of Lordaeron": "Witherfang|The Abandoned|The Butcher|The Baron|Lordaeron Captain|Viktor the Vile|Bjork|Rath'mael",
    "Deadmines": "Rhahk'Zor|Sneed|Miner Johnson|Gilnid|Captain Greenskin|Mr. Smite|Cookie|Edwin VanCleef",
    "Wailing Caverns": "Lady Anacondra|Lord Cobrahn|Kresh|Lord Pythas|Skum|Lord Serpentis|Verdan the Everliving|Mutanus the Devourer",
    "Shadowfang Keep": "Rethilgore|Razorclaw the Butcher|Baron Silverlaine|Commander Springvale|Odo the Blindwatcher|Fenrus the Devourer|Wolf Master Nandos|Archmage Arugal",
    "Blackfathom Deeps": "Ghamoo-ra|Lady Sarevess|Gelihast|Lorgus Jett|Old Serra'kis|Twilight Lord Kelris|Aku'mai",
    "Stormwind Stockades": "Targorr the Dread|Kam Deepfury|Hamhock|Dextren Ward|Bazil Thredd",
    "Razorfen Kraul": "Roogug|Aggem Thorncurse|Death Speaker Jargba|Overlord Ramtusk|Agathelos the Raging|Charlga Razorflank",
    "Gnomeregan": "Grubbis|Viscous Fallout|Electrocutioner 6000|Crowd Pummeler 9-60|Mekgineer Thermaplugg",
    "Excavation Site: Wetlands": "Saltspine|Shadetooth|Highland Horror|Relic Guardian",
    "City of Dalaran": "Arcane Anomaly|Fel Ancient|Mana Devourer|Mana Elemental|Unstable Sentinel|Lyn the Ignored|Atrexis the Grave Knight|Mana Wraith|Shade of the Archmage",
    "Scarlet Monastery": "Interrogator Vishas|Bloodmage Thalnos|Houndmaster Loksey|Arcanist Doan|Herod|High Inquisitor Fairbanks|Scarlet Commander Mograine|High Inquisitor Whitemane",
    "Scarlet Monastery - Graveyard": "Interrogator Vishas|Bloodmage Thalnos|Ironspine|Fallen Champion|Azshir the Sleepless",
    "Scarlet Monastery - Library": "Houndmaster Loksey|Arcanist Doan",
    "Scarlet Monastery - Armory": "Herod",
    "Scarlet Monastery - Cathedral": "High Inquisitor Fairbanks|Scarlet Commander Mograine|High Inquisitor Whitemane",
    "Razorfen Downs": "Tuten'kash|Plaguemaw the Rotting|Mordresh Fire Eye|Ragglesnout|Glutton|Amnennar the Coldbringer",
    "The Drowned City": "Zul'Alai|Var'Taka|Captain Dreadrise|Deathless Guardians|Deathless Marrow|Primeval Elemental|Min'loth the Serpent",
    "Uldaman": "Revelosh|Baelog|Eric \"The Swift\"|Olaf|Ironaya|Obsidian Sentinel|Ancient Stone Keeper|Galgann Firehammer|Grimlok|Archaedas",
    "Krol'dok Stronghold": "Slavecrusher Grox|Twilight Commander Zarmok|War Handler Ashka|Nar'gurk|Overlord Mugg",
    "Maraudon": "Noxxion|Razorlash|Tinkerer Gizlock|Lord Vyletongue|Celebras the Cursed|Landslide|Rotgrip|Princess Theradras",
    "Zul'Farrak": "Hydromancer Velratha|Gahz'rilla|Antu'sul|Theka the Martyr|Witch Doctor Zum'rah|Nekrum Gutchewer|Shadowpriest Sezz'ziz|Chief Ukorz Sandscalp",
    "Sunken Temple": "Avatar of Hakkar|Atal'alarion|Jammal'an the Prophet|Ogom the Wretched|Dreamscythe|Weaver|Shade of Eranikus|Hazzas|Morphaz",
    "Alcaz Prison": "Overseer Wrex|Tidemistress Ca'zass|Katerina the Cleaner|The Questioner|Blazeroar",
    "Blackrock Depths": "High Interrogator Gerstahn|Lord Roccor|Houndmaster Grebmar|Ring of Law|Pyromancer Loregrain|Lord Incendius|Warder Stilgiss|Fineous Darkvire|Bael'Gar|General Angerforge|Golem Lord Argelmach|Hurley Blackbreath|Phalanx|Ribbly Screwspigot|Plugger Spazzring|The Vault|Ambassador Flamelash|The Seven|Anger'rel|Magmus|Princess Moira Bronzebeard|Emperor Dagran Thaurissan",
    "Lower Blackrock Spire": "Highlord Omokk|Shadow Hunter Vosh'gajin|War Master Voone|Mother Smolderweb|Urok Doomhowl|Quartermaster Zigris|Halycon|Gizrul the Slavener|Overlord Wyrmthalak",
    "Upper Blackrock Spire": "Pyroguard Emberseer|Jed Runewatcher|Goraluk Anvilcrack|Warchief Rend Blackhand|The Beast|General Drakkisath|Lord Valthalak",
    "Blackrock Spire": "Mor Grayhoof|Lord Valthalak",
    "Dire Maul": "Zevrim Thornhoof|Hydrospawn|Lethtendris|Pusillin|Alzzin the Wildshaper|Tendris Warpwood|Illyanna Ravenoak|Magister Kalendris|Immol'thar|Prince Tortheldrin|Guard Mol'dar|Stomper Kreeg|Guard Fengus|Guard Slip'kik|Captain Kromcrush|Cho'Rush the Observer|King Gordok|King Gordok (tribute)|Lord Hel'nurath|Tsu'zee",
    "Blackmaw Hold": "Withermaw|Impaan the Imprisoner|Elder Shaman Bloodmane|Bonesnout the Unbroken|Varrox Bleakhoof|Blackmaw Behemoth|Unbound Spirit",
    "Stratholme": "Hearthsinger Forresten|Timmy the Cruel|Malor the Zealous|Cannon Master Willey|Archivist Galford|Balnazzar|The Unforgiven|Baroness Anastari|Nerub'enkan|Maleki the Pallid|Magistrate Barthilas|Ramstein the Gorger|Baron Rivendare|Black Guard Swordsmith|Crimson Hammersmith|Ezra Grimm|Postmaster Malown|Skul|Stonespine",
    "Scholomance": "Kirtonos the Herald|Jandice Barov|Rattlegore|Marduk Blackpool|Vectus|Kormok|Ras Frostwhisper|Instructor Malicia|Doctor Theolen Krastinov|Lorekeeper Polkelt|The Ravenian|Lord Alexei Barov|Lady Illucia Barov|Darkmaster Gandling",
    "The Shaper's Terrace": "Titanosaur|Ravasaur Hunter|Thunderhoof|Venomridge|Direhorn Matriarch|Cinder|King Op|Snowtalon|Bolt|Vitrix|Nanaya",
    "Hyjal Summit": "Bandalar, Summit Guardian|Ancient of Decay|Time-Lost Battalion|Sylvestris Dusksong|Old Gloomlurker|Gharalis the Abyssal|Kathris the Haunted|Anara Chillwind|Elder Minderel|Tracker Stillwind|Council of Thorns|Nythus the Dreambound|The Wild King",
    "The Barrow Deeps": "Chillhowl|Khalith the Dreadspinner|Amethrax|Elder Tangleclaw|Well of Sorrow|Ravus and Darlissa|Del'lynar Songwood|Sonya Darkhallow|Umbrinoth",
    "Onyxia's Lair": "Onyxia",
    "Molten Core": "Lucifron|Magmadar|Gehennas|Garr|Shazzrah|Baron Geddon|Sulfuron Harbinger|Golemagg the Incinerator|Majordomo Executus (cache)|Ragnaros",
    "Blackwing Lair": "Razorgore the Untamed|Vaelastrasz the Corrupt|Broodlord Lashlayer|Firemaw|Ebonroc|Flamegor|Chromaggus|Nefarian",
    "Ahn'Qiraj Ruins": "Kurinnaxx|General Rajaxx|Moam|Buru the Gorger|Ayamiss the Hunter|Ossirian the Unscarred",
    "Ahn'Qiraj Temple": "The Prophet Skeram|Lord Kri|Princess Yauj|Vem|Battleguard Sartura|Fankriss the Unyielding|Viscidus|Princess Huhuran|Emperor Vek'lor|Emperor Vek'nilash|Ouro|C'Thun",
    "Zul'Gurub": "High Priestess Jeklik|High Priest Venoxis|High Priestess Mar'li|Bloodlord Mandokir|Edge of Madness|High Priest Thekal|Gahz'ranka|High Priestess Arlokk|Jin'do the Hexxer|Hakkar",
    "Naxxramas": "Anub'Rekhan|Grand Widow Faerlina|Maexxna|Noth the Plaguebringer|Heigan the Unclean|Loatheb|Instructor Razuvious|Gothik the Harvester|The Four Horsemen|Patchwerk|Grobbulus|Gluth|Thaddius|Sapphiron|Kel'Thuzad",
    "Nightmare Grove": "Emeriss|Lethon|Taerar|Ysondre",
    "The Tainted Scar": "Lord Kazzak", "Storm Cliffs": "Azuregos", "The Crystal Vale": "Prince Thunderaan",
    "Demon Fall Canyon": "Grimroot|Destructor's Wraith|Zilbagob|Pyranis|Diathorus the Seeker|Hellscream's Phantom|Azgaloth",
    "Karazhan Crypts": "Harbinger of Sin|Creeping Malison|Three Little Wolves|Dark Rider|Kharon|Unk'omon|Hans and Greta|The Ugly Goblin|Kaigy Maryla|Sairuh Maryla|Barian Maryla",
    "Scarlet Enclave": "Balnazzar|Beatrix|Beastmaster|Solistrasza|Mason|Reborn Council|Lillian Voss|Caldoran",
}

# Encounters that use a different creature name or several creatures.
REPRESENTATIVE = {
    "Time-Lost Battalion": "Basaltus", "Ravus and Darlissa": "Darlissa",
    "The Wild King": "Valdrus Blackthorne", "King Gordok (tribute)": "King Gordok",
    "Majordomo Executus (cache)": "Majordomo Executus", "The Four Horsemen": "Highlord Mograine",
    "Kathris the Haunted": "Kathris", "Deathless Guardians": "Deathless Marrow",
    "The Seven": "Anger'rel", "Ring of Law": "Gorosh the Dervish",
}
# Confirmed newer NPCs absent from the current EverlookDB export.
# https://riverglades.de/npc/250074-tracker-stillwind
# https://riverglades.de/npc/250077-kathris
# https://umbralmarket.com/forever/guides/hyjal-summit/council-of-thorns
# https://daybreakforever.com/discoveries
OVERRIDES = {"Tracker Stillwind": 250074, "Kathris the Haunted": 250077,
             "Council of Thorns": 250082, "Sonya Darkhallow": 259912, "Umbrinoth": 259913}


def lua_string(value):
    return json.dumps(value, ensure_ascii=False)


def read_cached_displays(path):
    """Read display IDs from verified single-name Forever 71542 cache records."""
    data = path.read_bytes()
    if len(data) < 32 or data[:4] != b"BOMW" or struct.unpack_from("<I", data, 4)[0] != 71542:
        raise ValueError("Unsupported creature-cache build; verify its layout before importing")
    position, displays, seen = 24, {}, set()
    while position + 8 <= len(data):
        npc, length = struct.unpack_from("<II", data, position)
        position += 8
        if npc == length == 0:
            if position != len(data):
                raise ValueError("Unexpected data after the creature-cache terminator")
            return displays
        if npc in seen:
            raise ValueError(f"Duplicate creature-cache record for {npc}")
        seen.add(npc)
        if length > len(data) - position:
            raise ValueError("Incomplete creature-cache record")
        record = data[position:position + length]
        position += length
        # The verified build's single-name payload has a 15-byte string-length
        # header, the terminated name, then 26 fixed bytes before its model list.
        if len(record) < 61 or not record[4] or any(record[5:15]):
            continue
        end = 15 + record[4]
        offset = end + 26
        if offset + 20 > len(record) or record[end - 1] != 0:
            continue
        count, total = struct.unpack_from("<If", record, offset)
        if not 1 <= count <= 8 or offset + 8 + count * 12 > len(record) or not 0 <= total <= 1000:
            continue
        models = [struct.unpack_from("<Iff", record, offset + 8 + index * 12) for index in range(count)]
        if not all(20 <= display < 500000 and .05 <= scale <= 100 and 0 <= probability <= 1000
                   for display, scale, probability in models):
            continue
        if math.isclose(sum(model[2] for model in models), total, rel_tol=1e-4, abs_tol=1e-4):
            displays[npc] = models[0][0]
    raise ValueError("Missing creature-cache terminator")


def generate(npcs_path, catalog_path, destination, creature_cache=None, portrait_data=None):
    npcs = defaultdict(list)
    for npc in json.loads(npcs_path.read_text(encoding="utf-8-sig"))["data"]:
        npcs[npc["name"].casefold()].append(npc)
    order = {zone: names.split("|") for zone, names in ORDER.items()}
    native_displays = read_cached_displays(creature_cache) if creature_cache else {}
    portrait_data = portrait_data or Path(__file__).with_name("portrait_display_ids.json")
    portraits = json.loads(portrait_data.read_text(encoding="utf-8")) if portrait_data.exists() else {}
    portrait_ids = portraits.get("displayIDs", {})
    portrait_npcs = portraits.get("representativeNPCs", {})
    fallback_icons = portraits.get("fallbackIcons", {})
    # Include optional encounters already identified by the loot catalog.
    optional = defaultdict(set)
    for line in catalog_path.read_text(encoding="utf-8").splitlines():
        match = re.search(r', ("(?:\\.|[^"\\])*") \},$', line)
        if not match:
            continue
        for part in json.loads(match[1]).split(" / "):
            if " — " not in part:
                continue
            name, zone = part.rsplit(" — ", 1)
            zone = zone.split(" (")[0]
            if zone not in order or any(name.startswith(prefix) for prefix in ("Quest: ", "Vendor: ", "Crafted: ", "Chest: ")):
                continue
            if name.startswith("Drop: "):
                name = name[6:]
                if not any(npc.get("classification") in ("boss", "rareelite", "rare") for npc in npcs[name.casefold()]):
                    continue
            if name not in order[zone] and npcs[name.casefold()]:
                optional[zone].add(name)
    with destination.open("w", encoding="utf-8", newline="\n") as output:
        output.write("-- Encounter order and native creature IDs. Generated by tools/generate_encounter_data.py.\n")
        output.write("-- Data: ForeverDB.net (https://foreverdb.net), via EverlookDB where applicable.\n")
        output.write("-- See THIRD_PARTY_NOTICES.md for upstream credits and data licenses.\n")
        if portraits:
            output.write("-- Native display IDs: Forever client creature cache and model reference IDs; legacy IDs from ClickMorph (MIT).\n")
            output.write("-- See README.md for attribution and coverage.\n")
            if portraits.get("notice"):
                output.write("--[[\n" + portraits["notice"] + "\n]]\n")
        elif creature_cache:
            output.write("-- Display IDs verified against the Forever 1.60.1.71542 client creature cache.\n")
        output.write("local _, Ledger = ...\nLedger.encounters = {\n")
        for zone, names in sorted(order.items()):
            output.write(f"    [{lua_string(zone)}] = {{\n")
            for index, name in enumerate(names + sorted(optional[zone]), 1):
                candidates = npcs[REPRESENTATIVE.get(name, name).casefold()]
                candidates = sorted(candidates, key=lambda npc: (npc.get("zone") != zone, not npc.get("display"), npc.get("classification") != "boss", npc["id"]))
                npc = candidates[0] if candidates else {}
                npc_id = portrait_npcs.get(name, OVERRIDES.get(name, npc.get("id", 0)))
                display = npc.get("display", 0) if npc.get("id") == npc_id else 0
                display = native_displays.get(npc_id, portrait_ids.get(str(npc_id), display))
                order_index = index if index <= len(names) else 999
                fallback = ", " + lua_string(fallback_icons.get(name, "INV_Misc_QuestionMark")) if not display else ""
                output.write(f"        [{lua_string(name)}] = {{ {order_index}, {npc_id}, {display}{fallback} }},\n")
            output.write("    },\n")
        output.write("}\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("npcs", type=Path)
    parser.add_argument("catalog", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--creature-cache", type=Path, help="Optional verified Forever WDB creature cache")
    parser.add_argument("--portrait-data", type=Path, help="Optional reviewed creature-display ID reference JSON")
    args = parser.parse_args()
    generate(args.npcs, args.catalog, args.destination, args.creature_cache, args.portrait_data)
