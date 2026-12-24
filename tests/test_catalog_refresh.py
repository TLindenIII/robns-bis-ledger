import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

from drop_observations import Observation, observed_loot
from refresh_catalog import confirmed_item, location_key, merge_rates, source_verified


class RefreshVerification(unittest.TestCase):
    def test_live_metadata_excludes_hidden_estimates_and_holds_disagreement(self):
        base = {"name": "Example", "slot": "finger", "quality": "epic", "ilvl": 70, "reqlevel": 60, "obtainable": 1}
        current = {"name": "Example", "inventory_type": 11, "quality": 4, "item_level": 70, "required_level": 60}
        self.assertTrue(confirmed_item(base, current))
        self.assertFalse(confirmed_item(base, {**current, "item_level": 71}))
        self.assertFalse(confirmed_item({}, {**current, "hidden": True}))
        self.assertFalse(confirmed_item({}, {**current, "estimated": True}))

    def test_boss_source_needs_two_families_or_review_and_keeps_prior_sources(self):
        source = "Encounter — Dungeon"
        old = {"source": None, "variants": None}
        new = {"source": source, "variants": None}
        key = location_key("Encounter", "Dungeon")
        bosses = {1: {key: {"EverlookDB"}}}
        corrections = {"sources": {}}
        self.assertFalse(source_verified(1, old, new, (bosses, {}, {}), {}, corrections))
        bosses[1][key] = {"Method", "WoWForeverRaid"}
        self.assertFalse(source_verified(1, old, new, (bosses, {}, {}), {}, corrections))
        bosses[1][key].add("EverlookDB")
        self.assertTrue(source_verified(1, old, new, (bosses, {}, {}), {}, corrections))
        conflicting = {"source": "Prior Boss — Dungeon", "variants": None}
        self.assertFalse(source_verified(1, conflicting, new, (bosses, {}, {}), {}, corrections))
        corrections["sources"]["1"] = {"source": source}
        self.assertTrue(source_verified(1, conflicting, new, (bosses, {}, {}), {}, corrections))
        self.assertFalse(source_verified(1, new, old, (bosses, {}, {}), {}, corrections))

    def test_vendor_variants_require_known_stock_and_correct_faction(self):
        alliance = "Vendor: Deliana — Ironforge"
        horde = "Vendor: Mokvar — Orgrimmar"
        base = {"source": horde, "variants": None}
        new = {"source": f"{alliance} / {horde}", "variants": f'{{ Alliance = "{alliance}", Horde = "{horde}" }}'}
        stock = {226790: {alliance: "Alliance", horde: "Horde"}}
        self.assertTrue(source_verified(226790, base, new, ({}, stock, {}), {}, {"sources": {}}))
        new["variants"] = f'{{ Alliance = "{horde}", Horde = "{alliance}" }}'
        self.assertFalse(source_verified(226790, base, new, ({}, stock, {}), {}, {"sources": {}}))

    def test_verified_rates_use_counts_and_largest_coherent_sample(self):
        npc = {"classic_db": {"loot": [
            {"item": 1, "n": 200, "drops": 99, "est": True, "src": "classic-db"},
            {"item": 1, "n": 14, "drops": 2, "src": "ForeverDB.net (GPL-3.0)"},
            {"item": 2, "n": 5, "drops": 7, "src": "ForeverDB.net (GPL-3.0)"},
        ]}, "players": {"loot": {"corpse": {"n": 4, "items": [{"id": 1, "drops": 1}]}}}}
        measured = observed_loot(npc, {1, 2})
        self.assertEqual(measured, {1: Observation(2, 14, "ForeverDB.net (via EverlookDB)")})
        records = {1: {"source": "Encounter — Dungeon"}, 2: {"source": "Encounter — Dungeon (tier token)"}}
        prior = {(10, 1): Observation(3, 20, "Earlier Forever sample")}
        rates, tokens = merge_rates(records, {10: [("Dungeon", "Encounter")]}, {10: measured}, {2: 1}, prior)
        self.assertEqual(rates, prior)
        self.assertEqual(tokens, {2: 1})


if __name__ == "__main__":
    unittest.main()
