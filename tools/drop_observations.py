"""Read measured Forever loot counts from EverlookDB's public NPC JSON pages."""

from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
import json
from pathlib import Path
import re
from threading import Lock
import time
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


USER_AGENT = "RobnsBiSLedgerCatalog/2.11 (+https://github.com/TLindenIII/robns-bis-ledger)"
OBSERVED_SOURCES = {"ForeverDB.net": "ForeverDB.net (via EverlookDB)", "EG Link": "EG Link (via EverlookDB)"}
REQUEST_GAP = 0.27  # EverlookDB's public API allows five requests per second.
_request_lock = Lock()
_last_request = 0.0


@dataclass(frozen=True)
class Observation:
    drops: int
    samples: int
    source: str


def encounter_npcs(path: Path) -> dict[int, list[tuple[str, str]]]:
    """The generated encounter index lists zone, encounter name, and native NPC ID."""
    result = {}
    zone = None
    for line in path.read_text(encoding="utf-8").splitlines():
        if match := re.match(r'^    \[("(?:[^"\\]|\\.)*")\] = \{$', line):
            zone = json.loads(match[1])
        elif zone and (match := re.match(r'^        \[("(?:[^"\\]|\\.)*")\] = \{ \d+, (\d+),', line)):
            npc = int(match[2])
            if npc:
                result.setdefault(npc, []).append((zone, json.loads(match[1])))
    if not result:
        raise ValueError(f"No encounter NPC IDs found in {path}")
    return result


def fetch_public(url: str) -> bytes:
    global _last_request
    for attempt in range(3):
        with _request_lock:
            time.sleep(max(0, REQUEST_GAP - (time.monotonic() - _last_request)))
            _last_request = time.monotonic()
        try:
            with urlopen(Request(url, headers={"User-Agent": USER_AGENT}), timeout=45) as response:
                return response.read()
        except HTTPError as error:
            if error.code == 404 or error.code not in (429, 500, 502, 503, 504) or attempt == 2:
                raise
            try:
                delay = max(2 ** (attempt + 1), min(60, int(error.headers.get("Retry-After", "0"))))
            except ValueError:
                delay = 2 ** (attempt + 1)
        except (URLError, TimeoutError):
            if attempt == 2:
                raise
            delay = 2 ** (attempt + 1)
        time.sleep(delay)
    raise RuntimeError("Unexpected download retry state")


def fetch_npc_pages(npcs: dict, directory: Path, offline: bool = False) -> dict[int, dict]:
    directory.mkdir(parents=True, exist_ok=True)

    def load(npc):
        path = directory / f"npc-{npc}.json"
        if not offline:
            try:
                data = json.loads(fetch_public(f"https://everlookdb.com/npc/{npc}.json"))
            except HTTPError as error:
                if error.code != 404:
                    raise
                data = {"id": npc, "missing": True}
            if data.get("id") != npc:
                raise ValueError(f"Unexpected NPC document for {npc}")
            path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        else:
            data = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {"id": npc, "missing": True}
        if data.get("id") != npc:
            raise ValueError(f"Invalid NPC data in {path}")
        return npc, data

    with ThreadPoolExecutor(max_workers=4) as executor:
        return dict(executor.map(load, sorted(npcs)))


def observed_loot(document: dict, allowed_items: set[int]) -> dict[int, Observation]:
    """Use counted observations only; never sum datasets that may overlap."""
    result = {}

    def add(item, drops, samples, source):
        if item not in allowed_items or type(drops) is not int or type(samples) is not int:
            return
        if not 0 < drops <= samples:
            return
        previous = result.get(item)
        if not previous or samples > previous.samples:
            result[item] = Observation(drops, samples, source)

    for row in (document.get("classic_db") or {}).get("loot", []):
        source = next((label for key, label in OBSERVED_SOURCES.items() if key in (row.get("src") or "")), None)
        if source and not row.get("est"):
            add(row.get("item"), row.get("drops"), row.get("n"), source)
    corpse = ((document.get("players") or {}).get("loot") or {}).get("corpse") or {}
    for row in corpse.get("items", []):
        add(row.get("id"), row.get("drops"), corpse.get("n"), "EverlookDB Collector")
    return result


def collect_observations(pages: dict[int, dict], allowed_items: set[int]) -> dict[int, dict[int, Observation]]:
    return {npc: observed for npc, document in pages.items() if (observed := observed_loot(document, allowed_items))}
