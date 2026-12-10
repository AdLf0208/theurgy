#!/usr/bin/env python3
"""Assemble Theurgy's content half from the jar, deterministically.

Reads the ATM10 jar (read-only, kept as evidence) and writes the package root, `assets/`
and `data/` (the flat SDK `.hmod` carries content and code in one package):

  * carried byte for byte — the brazier's two Blockbench models and their two
    textures, the brazier's item model, `alchemical_salt`'s model and texture,
    the two crafting recipes and the two loot tables (rewritten to 26.3's
    singular typed condition);
  * written by this port — the block declarations (`horizon/block/`, on the
    `minecraft:copper_block` template with a declared `lit` property), the five
    salt item declarations, the 26.3 item definitions, the blockstates, the
    lang subset, the creative tab and the `c:` item tags whose members
    `tools/tag_members.json` resolved.

The oven's model is a vanilla placeholder: upstream draws it with a GeckoLib
block-entity renderer, so its jar block model holds only a particle texture.

    python3 tools/assemble_content.py           # write assets/ + data/
    python3 tools/assemble_content.py --check   # fail if assets/ or data/ drifted
"""
import argparse
import json
from pathlib import Path
import shutil
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
JAR = ROOT.parent / "_shared/licence-cache/theurgy-1.21.1-neoforge-1.78.0.jar"
TAGS = ROOT / "tools/tag_members.json"
CONTENT = ROOT

SALTS = ["alchemical_salt", "alchemical_salt_creature", "alchemical_salt_mineral",
         "alchemical_salt_plant", "alchemical_salt_strata"]
BLOCKS = ["calcination_oven", "pyromantic_brazier", "distiller", "liquefaction_cauldron"]
MERCURY = ["mercury_shard"]
# The 284 distinct sulfurs liquefaction produces (from the generated table,
# `tools/liquefaction_recipes.json`), in id order.
SULFURS = sorted({entry["output"].removeprefix("theurgy:")
                  for entry in json.loads((ROOT / "tools/liquefaction_recipes.json").read_text())})
ITEMS = SALTS + BLOCKS + MERCURY + SULFURS

BLOCK_STATES = {
    # `lit` follows the heat (upstream's `HeatConsumerBehaviour` writes it).
    "calcination_oven": {"lit": {"type": "boolean"}},
    "pyromantic_brazier": {"lit": {"type": "boolean"}},
    "distiller": {"lit": {"type": "boolean"}},
    "liquefaction_cauldron": {"lit": {"type": "boolean"}},
}
# Upstream: `Properties.of().mapColor(MapColor.METAL).noOcclusion()
# .sound(SoundType.COPPER).strength(1.0f)`, and 14 light when the brazier is lit
# (the content schema's `light` is constant, so it stays 0: recorded gap).
BLOCK_PROPERTIES = {
    "calcination_oven": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                         "requires_tool": False, "sounds": "minecraft:copper_block",
                         "occludes": False, "map_color": 6},
    "pyromantic_brazier": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                           "requires_tool": False, "sounds": "minecraft:copper_block",
                           "occludes": False, "map_color": 6},
    "distiller": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                  "requires_tool": False, "sounds": "minecraft:copper_block",
                  "occludes": False, "map_color": 6},
    "liquefaction_cauldron": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                              "requires_tool": False, "sounds": "minecraft:copper_block",
                              "occludes": False, "map_color": 6},
}
ITEM_TEMPLATE = "minecraft:gunpowder"


def carried_files():
    """Jar paths copied byte for byte into the content mod."""
    files = [
        "assets/theurgy/models/block/pyromantic_brazier.json",
        "assets/theurgy/models/block/pyromantic_brazier_template.json",
        "assets/theurgy/models/block/pyromantic_brazier_lit.json",
        "assets/theurgy/models/block/pyromantic_brazier_lit_template.json",
        "assets/theurgy/models/item/pyromantic_brazier.json",
        "assets/theurgy/models/item/alchemical_salt.json",
        "assets/theurgy/textures/block/pyromantic_brazier.png",
        "assets/theurgy/textures/block/pyromantic_brazier_lit.png",
        "assets/theurgy/textures/item/alchemical_salt.png",
        # The distiller's jar block model holds only a particle texture and its
        # body is a GeckoLib renderer, like the oven's; the shard's generated
        # item model and texture carry byte for byte.
        "assets/theurgy/models/item/mercury_shard.json",
        "assets/theurgy/textures/item/mercury_shard.png",
    ]
    return files


def written_json(document):
    return (json.dumps(document, indent=2, sort_keys=True) + "\n").encode()


def dialect_recipe(document):
    """A jar crafting recipe in 26.3's plain-string ingredient form."""
    out = dict(document)
    key = out.get("key") or {}
    converted = {}
    for symbol, ingredient in key.items():
        if isinstance(ingredient, dict) and set(ingredient) == {"tag"}:
            converted[symbol] = "#" + ingredient["tag"]
        elif isinstance(ingredient, dict) and set(ingredient) == {"item"}:
            converted[symbol] = ingredient["item"]
        else:
            converted[symbol] = ingredient
    out["key"] = converted
    return out


def content_files():
    """Every file the content mod holds, by its path inside `content/`."""
    files = {}
    with zipfile.ZipFile(JAR) as jar:
        for name in carried_files():
            files[name] = jar.read(name)
        lang = json.loads(jar.read("assets/theurgy/lang/en_us.json"))
        recipes = {name: json.loads(jar.read(f"data/theurgy/recipe/crafting/shaped/{name}.json"))
                   for name in BLOCKS}
        loot = {name: json.loads(jar.read(f"data/theurgy/loot_table/blocks/{name}.json"))
                for name in BLOCKS}

    for block in BLOCKS:
        block_doc = {
            "template": "minecraft:copper_block",
            "state_properties": BLOCK_STATES[block],
            "default_state": {"lit": "false"},
            "properties": dict(BLOCK_PROPERTIES[block]),
        }
        if block == "pyromantic_brazier":
            # Per-state light at this pin: lit emits 14 (0.2.4), not a constant.
            block_doc["properties"].pop("light")
            block_doc["state_light"] = {"properties": ["lit"],
                                        "values": {"true": 14}, "default": 0}
        files[f"data/theurgy/horizon/block/{block}.json"] = written_json(block_doc)
        # 26.3 item definitions. The oven and distiller bodies are GeckoLib
        # renderers upstream (their jar block models hold only a particle
        # texture), so they take the vanilla furnace placeholder like the oven.
        model = ("minecraft:block/furnace" if block in ("calcination_oven", "distiller", "liquefaction_cauldron")
                 else f"theurgy:block/{block}")
        files[f"assets/theurgy/items/{block}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": model}})
        # Loot in the 26.3 form: upstream's table with the two-block `half`
        # condition folded away, the singular typed condition, no
        # `bonus_rolls`, integer `rolls` (the 0.2.3 dialect sweep).
        files[f"data/theurgy/loot_table/blocks/{block}.json"] = written_json({
            "type": "minecraft:block",
            "pools": [{
                "entries": [{"type": "minecraft:item", "name": f"theurgy:{block}"}],
                "rolls": 1,
                "condition": {"type": "minecraft:survives_explosion"},
            }],
            "random_sequence": f"theurgy:blocks/{block}",
        })
        # The crafting recipes in the 26.3 dialect: a jar `{"tag": "c:..."}` or
        # `{"item": "..."}` ingredient becomes the plain string form. Their
        # `c:` tags are declared below, since 26.3 ships no convention tags.
        files[f"data/theurgy/recipe/{block}.json"] = written_json(dialect_recipe(recipes[block]))

    files["assets/theurgy/blockstates/calcination_oven.json"] = written_json({
        "variants": {
            "lit=false": {"model": "minecraft:block/furnace"},
            "lit=true": {"model": "minecraft:block/furnace_on"},
        }
    })
    files["assets/theurgy/blockstates/pyromantic_brazier.json"] = written_json({
        "variants": {
            "lit=false": {"model": "theurgy:block/pyromantic_brazier"},
            "lit=true": {"model": "theurgy:block/pyromantic_brazier_lit"},
        }
    })
    # The distiller is a single block here (deviation as the oven's), so the
    # jar's `half=lower|upper` variants fold to the `lit` pair on the same
    # vanilla placeholder the oven uses.
    files["assets/theurgy/blockstates/distiller.json"] = written_json({
        "variants": {
            "lit=false": {"model": "minecraft:block/furnace"},
            "lit=true": {"model": "minecraft:block/furnace_on"},
        }
    })
    # The cauldron likewise: a single block here (deviation as the oven's),
    # its jar `half=lower|upper` variants folded to the `lit` pair.
    files["assets/theurgy/blockstates/liquefaction_cauldron.json"] = written_json({
        "variants": {
            "lit=false": {"model": "minecraft:block/furnace"},
            "lit=true": {"model": "minecraft:block/furnace_on"},
        }
    })

    for salt in SALTS:
        files[f"data/theurgy/horizon/item/{salt}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{salt}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": "theurgy:item/alchemical_salt"}})

    for mercury in MERCURY:
        files[f"data/theurgy/horizon/item/{mercury}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{mercury}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{mercury}"}})

    # The sulfurs: upstream renders each from a `builtin/entity` model (no jar
    # texture or flat model ships), so like the salts they share the one
    # carried salt look here; the per-sulfur renderer is a recorded gap.
    for sulfur in SULFURS:
        files[f"data/theurgy/horizon/item/{sulfur}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{sulfur}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": "theurgy:item/alchemical_salt"}})

    names = {f"block.theurgy.{block}": lang[f"block.theurgy.{block}"] for block in BLOCKS}
    for salt in SALTS:
        # Upstream's item name is the `%s` template `item.theurgy.<salt>` with
        # the `.source` suffix; 26.3 content lang has no format arguments, so
        # the template is expanded per item (the generic salt has no upstream
        # key at all and gets the bare name).
        key = f"item.theurgy.{salt}"
        if f"{key}.source" in lang:
            names[key] = lang[key].replace("%s", lang[f"{key}.source"])
        else:
            names[key] = "Alchemical Salt"
    for mercury in MERCURY:
        names[f"item.theurgy.{mercury}"] = lang[f"item.theurgy.{mercury}"]
    for sulfur in SULFURS:
        # `item.theurgy.<sulfur>` is `Alchemical Sulfur %s` with a `.source`
        # suffix — expanded like the salts. Twenty sulfurs ship a null
        # `.source` in the jar; those take the title-cased id stem
        # (`alchemical_sulfur_dragon_egg` → "Dragon Egg"), recorded in notes.
        key = f"item.theurgy.{sulfur}"
        source = lang.get(f"{key}.source")
        if not isinstance(source, str):
            stem = sulfur.removeprefix("alchemical_sulfur_")
            source = " ".join(word.capitalize() for word in stem.split("_"))
        names[key] = lang[key].replace("%s", source)
    files["assets/theurgy/lang/en_us.json"] = written_json(names)

    files["data/theurgy/horizon/creative_tab/theurgy.json"] = written_json({
        "title": "Theurgy",
        "icon": "theurgy:calcination_oven",
        "items": [f"theurgy:{item}" for item in ITEMS],
    })

    # The `c:` item tags the recipes name, with the members resolved once in
    # tools/tag_members.json (26.3 vanilla tags, NeoForge's generated c: tags
    # and the jar's own tags).
    tags = json.loads(TAGS.read_text())
    for tag, entry in tags.items():
        if not entry["known"]:
            continue
        namespace, path = tag.split(":", 1)
        files[f"data/{namespace}/tags/item/{path}.json"] = written_json(
            {"values": entry["members"]})
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    files = content_files()
    if args.check:
        stale = []
        for name, data in files.items():
            path = CONTENT / name
            if not path.is_file() or path.read_bytes() != data:
                stale.append(name)
        if stale:
            print("stale content: " + ", ".join(sorted(stale)[:8]) +
                  (" ..." if len(stale) > 8 else ""), file=sys.stderr)
            return 1
        print(f"{len(files)} content files match the jar", file=sys.stderr)
        return 0
    for directory in ["assets", "data"]:
        shutil.rmtree(CONTENT / directory, ignore_errors=True)
    for name, data in files.items():
        path = CONTENT / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    print(f"{len(files)} content files written", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
