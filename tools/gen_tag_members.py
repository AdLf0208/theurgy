#!/usr/bin/env python3
"""Resolve the item tags the Theurgy calcination recipes name, once, into JSON.

The pinned engine exposes no item-tag membership helper, so the port's runtime
carries explicit member lists. This script builds them and records where each
came from:

  * ``minecraft:*`` — the prepared 26.3 tag files (authoritative for 26.3),
  * ``c:*``         — NeoForge's generated ``c:`` tags for 1.21.x (the mod's own
                      runtime: ``theurgy`` depends on NeoForge, which ships them),
  * ``theurgy:*``   — the jar's own ``data/theurgy/tags/item/*.json``.

Nested ``#tag`` members are followed recursively. Output: ``tools/tag_members.json``
committed next to this script, so later runs (and the build) need no network.

    python3 tools/gen_tag_members.py            # resolve, write the JSON
    python3 tools/gen_tag_members.py --check    # re-resolve and diff, no write
"""
import argparse
import json
from pathlib import Path
import sys
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
JAR = ROOT.parent / "_shared/licence-cache/theurgy-1.21.1-neoforge-1.78.0.jar"
RES_263 = Path("/home/adlf/Desktop/horizon/.local/horizon-client/26.3")
NEOFORGE = "https://raw.githubusercontent.com/neoforged/NeoForge/1.21.x/src/generated/resources/data"
OUT = ROOT / "tools/tag_members.json"

# The tags the calcination recipes name (jar `data/theurgy/recipe/calcination/`).
REQUESTED = [
    "minecraft:leaves",
    "minecraft:logs",
    "minecraft:saplings",
    "minecraft:sand",
    "minecraft:dirt",
    "c:gems",
    "c:ingots",
    "c:ores",
    "c:raw_materials",
    "c:cobblestones",
    "c:concretes",
    "c:stones",
    "c:netherracks",
    "c:sandstone/blocks",
    "c:crops",
    "theurgy:other_minerals",
    # Named by the two crafting recipes (`data/theurgy/recipe/{calcination_oven,
    # pyromantic_brazier}.json`), not by a calcination recipe.
    "c:ingots/copper",
    "c:ingots/iron",
    "c:storage_blocks/copper",
    # Named by the accumulator's crafting recipe (0.2.11).
    "c:rods/wooden",
    # Named by the logistics blocks' crafting recipes (0.2.14): the
    # connector node's bricks and the fluid nodes' blue dye.
    "c:bricks/normal",
    "c:dyes/blue",
    # Distillation (jar `data/theurgy/recipe/distillation/*.json`, 45 recipes):
    # the plain vanilla and `c:` tags they name, plus the jar's own
    # `<family>/mercury/<tier>` tags, whose nested `#c:` members resolve to the
    # vanilla members that exist in 26.3 (modded members stay absent, recorded
    # in notes.md; three jar tags are empty even upstream and resolve empty).
    "minecraft:planks",
    "minecraft:flowers",
    "minecraft:wool",
    "minecraft:stone_bricks",
    "c:dyes",
    "c:glass_blocks",
    "c:gravels",
    "c:sands",
    "c:seeds",
    "theurgy:gems/mercury/high",
    "theurgy:gems/mercury/low",
    "theurgy:gems/mercury/medium",
    "theurgy:metals/mercury/high",
    "theurgy:metals/mercury/low",
    "theurgy:metals/mercury/medium",
    "theurgy:ores/mercury/high",
    "theurgy:ores/mercury/low",
    "theurgy:ores/mercury/medium",
    "theurgy:other_minerals/mercury/high",
    "theurgy:other_minerals/mercury/low",
    "theurgy:other_minerals/mercury/medium",
    "theurgy:raw_materials/mercury/high",
    "theurgy:raw_materials/mercury/low",
    "theurgy:raw_materials/mercury/medium",
    # Named by the divination rods' crafting recipes (0.2.16):
    # the blaze rod (t4), the purple dye (amethyst rod) and the gold
    # nugget (t2).
    "c:rods/blaze",
    "c:dyes/purple",
    "c:nuggets/gold",
    # Named (as a block tag) by the rods' t2 allowed-blocks tag (0.2.16);
    # resolved here as an item tag and shipped as the block tag too.
    "c:obsidians",
]


def _jar_liquefaction_tags():
    """Every tag the jar's 358 liquefaction recipes name (265 distinct, most
    of them modded `c:` tags that resolve empty in vanilla — recorded, as
    distillation's tier tags are)."""
    tags = set()
    with zipfile.ZipFile(JAR) as jar:
        for name in jar.namelist():
            if name.startswith("data/theurgy/recipe/liquefaction/") and name.endswith(".json"):
                ingredient = json.loads(jar.read(name)).get("ingredient", {})
                if "tag" in ingredient:
                    tags.add(ingredient["tag"])
    return sorted(tags)


REQUESTED += _jar_liquefaction_tags()


def _jar_fermentation_tags():
    """Every tag the jar's 286 fermentation recipes name, in either of their
    two ingredient slots: the jar's own `theurgy:alchemical_sulfurs/<family>/
    <tier>` categories (their members are the sulfur items this port already
    registers), `theurgy:fermentation_starters`, and the plain `c:`/`minecraft:`
    tags (`c:sugars`, `c:eggs`, `c:crops`, ...)."""
    tags = set()
    with zipfile.ZipFile(JAR) as jar:
        for name in jar.namelist():
            if name.startswith("data/theurgy/recipe/fermentation/") and name.endswith(".json"):
                for ingredient in json.loads(jar.read(name)).get("ingredients", []):
                    if "tag" in ingredient:
                        tags.add(ingredient["tag"])
    return sorted(tags)


REQUESTED += _jar_fermentation_tags()


def _jar_digestion_tags():
    """Every tag the jar's 31 digestion recipes name: `c:ingots/gold` and
    the jar's own `theurgy:alchemical_salts` (the purified-gold recipe)."""
    tags = set()
    with zipfile.ZipFile(JAR) as jar:
        for name in jar.namelist():
            if name.startswith("data/theurgy/recipe/digestion/") and name.endswith(".json"):
                for ingredient in json.loads(jar.read(name)).get("ingredients", []):
                    inner = ingredient.get("ingredient", {})
                    if "tag" in inner:
                        tags.add(inner["tag"])
    return sorted(tags)


REQUESTED += _jar_digestion_tags()


def _jar_incubation_tags():
    """Every tag the jar's 287 incubation recipes name as a *result* (188
    distinct `c:` tags, each also its recipe's `neoforge:not` `tag_empty`
    condition) — the tag results the generator resolves to their preferred
    member, plus the two vessel tags the incubator's slots accept."""
    tags = set()
    with zipfile.ZipFile(JAR) as jar:
        for name in jar.namelist():
            if name.startswith("data/theurgy/recipe/incubation/") and name.endswith(".json"):
                result = json.loads(jar.read(name)).get("result", {})
                if result.get("type") == "theurgy:tag" and "tag" in result:
                    tags.add(result["tag"])
    return sorted(tags)


REQUESTED += _jar_incubation_tags()
REQUESTED += ["theurgy:alchemical_mercuries", "theurgy:alchemical_sulfurs"]


def _jar_reformation_tags():
    """Every tag the jar's 631 reformation recipes name in a source or the
    target — the jar's own `theurgy:alchemical_sulfurs/<family>/<tier>`
    source tags — plus the pedestals' sulfurs-and-niters gate tag (its jar
    file nests `#theurgy:alchemical_sulfurs` and `#theurgy:alchemical_niters`)."""
    tags = set()
    with zipfile.ZipFile(JAR) as jar:
        for name in jar.namelist():
            if name.startswith("data/theurgy/recipe/reformation/") and name.endswith(".json"):
                document = json.loads(jar.read(name))
                ingredients = [entry["ingredient"] for entry in document.get("sources", [])]
                ingredients.append(document.get("target", {}))
                for ingredient in ingredients:
                    if "tag" in ingredient:
                        tags.add(ingredient["tag"])
    return sorted(tags)


REQUESTED += _jar_reformation_tags()
REQUESTED += ["theurgy:alchemical_sulfurs_and_niters", "theurgy:alchemical_niters"]


def _jar_accumulation_tags():
    """Every tag the jar's 4 accumulation recipes name: the `c:gems/
    sal_ammoniac` solute tag (the jar ships its own
    `data/c/tags/item/gems/sal_ammoniac.json` naming the crystal)."""
    tags = set()
    with zipfile.ZipFile(JAR) as jar:
        for name in jar.namelist():
            if name.startswith("data/theurgy/recipe/accumulation/") and name.endswith(".json"):
                solute = json.loads(jar.read(name)).get("solute", {})
                if "tag" in solute:
                    tags.add(solute["tag"])
    return sorted(tags)


REQUESTED += _jar_accumulation_tags()

# The sal ammoniac ores' own `c:` tags (0.2.15): the jar ships
# `data/c/tags/item/ores/sal_ammoniac.json` and the two `ores_in_ground`
# files naming the ore blocks, and nests `#c:ores/sal_ammoniac` into its
# `data/c/tags/item/ores.json` — so `#c:ores` (the calcination ore recipe)
# takes the sal ammoniac ores too, as upstream.
REQUESTED += ["c:ores/sal_ammoniac", "c:ores_in_ground/stone", "c:ores_in_ground/deepslate"]


def values_of(document):
    """The ids a tag file's ``values`` list names, in order (§ tags are kept)."""
    out = []
    for entry in document.get("values", []):
        if isinstance(entry, str):
            out.append(entry)
        elif isinstance(entry, dict) and "id" in entry:
            if entry.get("required", True):
                out.append(entry["id"])
    return out


def vanilla_tag(name):
    path = RES_263 / "data/minecraft/tags/item" / (name.removeprefix("minecraft:") + ".json")
    if not path.is_file():
        return None
    return values_of(json.loads(path.read_text()))


def jar_tag(name):
    with zipfile.ZipFile(JAR) as jar:
        try:
            raw = jar.read(f"data/{name.split(':')[0]}/tags/item/{name.split(':', 1)[1]}.json")
        except KeyError:
            return None
    return values_of(json.loads(raw))


_cache = {}


def neoforge_tag(name):
    if name in _cache:
        return _cache[name]
    namespace, path = name.split(":", 1)
    url = f"{NEOFORGE}/{namespace}/tags/item/{path}.json"
    try:
        with urllib.request.urlopen(url, timeout=30) as reply:
            document = json.loads(reply.read())
    except Exception:  # a tag NeoForge does not ship: an empty list, recorded
        _cache[name] = None
        return None
    _cache[name] = values_of(document)
    return _cache[name]


def members(name, seen):
    if name in seen:
        return []
    seen = seen | {name}
    namespace = name.split(":", 1)[0]
    if namespace == "minecraft":
        listed = vanilla_tag(name)
        source = "26.3 vanilla tag"
    elif namespace == "c":
        listed = neoforge_tag(name)
        source = "NeoForge 1.21.x generated c: tag"
        if listed is None and name == "c:sugars":
            # NeoForge ships no generated `c:sugars`; the mod jar ships its
            # own `data/c/tags/item/sugars.json` (`minecraft:sugar` only).
            listed = jar_tag(name)
            source = "jar data/c/tags/item/sugars.json"
        if not listed and name == "c:gems/sal_ammoniac":
            # NeoForge's generated tag resolves empty; the mod jar ships
            # its own `data/c/tags/item/gems/sal_ammoniac.json` naming
            # `theurgy:sal_ammoniac_crystal` (the accumulation solute).
            listed = jar_tag(name)
            source = "jar data/c/tags/item/gems/sal_ammoniac.json"
        if name in ("c:ores/sal_ammoniac", "c:ores_in_ground/stone",
                    "c:ores_in_ground/deepslate"):
            # The sal ammoniac ores' own tags (0.2.15): NeoForge's
            # generated files name no such ores; the jar ships its own
            # `data/c/tags/item/ores/...` files naming the ore blocks,
            # appended (tag files merge across packs) to any generated
            # members the `ores_in_ground` pair already has.
            jar_listed = jar_tag(name) or []
            if listed:
                listed = list(listed) + [m for m in jar_listed
                                         if m.startswith("theurgy:")]
                source = "NeoForge 1.21.x generated c: tag + jar append"
            else:
                listed = jar_listed
                source = f"jar data/c/tags/item/{name.split(':', 1)[1]}.json"
        if name == "c:ores" and listed is not None:
            # The jar's `data/c/tags/item/ores.json` appends
            # `#c:ores/sal_ammoniac` to NeoForge's generated `c:ores`, so
            # the calcination ore recipe takes the sal ammoniac ores.
            listed = list(listed) + ["#c:ores/sal_ammoniac"]
            source = "NeoForge 1.21.x generated c: tag + jar ores.json nesting"
    elif name == "theurgy:alchemical_sulfurs_and_niters":
        # The jar file nests `#theurgy:alchemical_sulfurs` and
        # `#theurgy:alchemical_niters`, both marked `required: false` (so
        # `values_of` drops them and the tag resolves empty). The pedestals'
        # gate is exactly that union, so follow the two nested refs here;
        # other tags keep the established resolution.
        listed = ["#theurgy:alchemical_sulfurs", "#theurgy:alchemical_niters"]
        source = "jar data/theurgy/tags/item (nested refs, required:false upstream)"
    else:
        listed = jar_tag(name)
        source = "jar data/theurgy/tags/item"
    if listed is None:
        return [], source, False
    out = []
    for entry in listed:
        if entry.startswith("#"):
            deeper, _, _ = members(entry[1:], seen)
            out.extend(deeper)
        else:
            out.append(entry)
    return out, source, True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    table = {}
    for tag in REQUESTED:
        resolved, source, known = members(tag, frozenset())
        table[tag] = {"source": source, "known": known,
                      "members": sorted(set(resolved))}
        print(f"{tag:28} {len(table[tag]['members']):3} members  ({source})", file=sys.stderr)
    text = json.dumps(table, indent=1, sort_keys=True) + "\n"
    if args.check:
        current = OUT.read_text() if OUT.is_file() else ""
        if current != text:
            print(f"{OUT} is stale: re-run without --check", file=sys.stderr)
            return 1
        return 0
    OUT.write_text(text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
