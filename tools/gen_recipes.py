#!/usr/bin/env python3
"""Generate the calcination recipe table from the jar, and check it has not drifted.

The pinned content schema has no custom recipe types (docs/modpacks.md: machine
recipes arrive later), so the port carries the jar's `theurgy:calcination`
recipes as data in `src/runtime.rs`, between the two marker lines
this script owns. Every value comes from `data/theurgy/recipe/calcination/*.json`;
nothing is typed by hand.

    python3 tools/gen_recipes.py            # write tools/recipes.json + runtime.rs
    python3 tools/gen_recipes.py --check    # fail if either is stale
"""
import argparse
import json
from pathlib import Path
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
JAR = ROOT.parent / "_shared/licence-cache/theurgy-1.21.1-neoforge-1.78.0.jar"
TAGS = ROOT / "tools/tag_members.json"
OUT = ROOT / "tools/recipes.json"
RUNTIME = ROOT / "src/runtime.rs"
BEGIN = "// BEGIN GENERATED CALCINATION RECIPES (tools/gen_recipes.py)"
END = "// END GENERATED CALCINATION RECIPES"
DISTILLATION_OUT = ROOT / "tools/distillation_recipes.json"
DISTILLATION_RS = ROOT / "src/distillation.rs"
DISTILLATION_BEGIN = "// BEGIN GENERATED DISTILLATION RECIPES (tools/gen_recipes.py)"
DISTILLATION_END = "// END GENERATED DISTILLATION RECIPES"
LIQUEFACTION_OUT = ROOT / "tools/liquefaction_recipes.json"
LIQUEFACTION_RS = ROOT / "src/liquefaction.rs"
LIQUEFACTION_BEGIN = "// BEGIN GENERATED LIQUEFACTION RECIPES (tools/gen_recipes.py)"
LIQUEFACTION_END = "// END GENERATED LIQUEFACTION RECIPES"
FERMENTATION_OUT = ROOT / "tools/fermentation_recipes.json"
FERMENTATION_RS = ROOT / "src/fermentation.rs"
FERMENTATION_BEGIN = "// BEGIN GENERATED FERMENTATION RECIPES (tools/gen_recipes.py)"
FERMENTATION_END = "// END GENERATED FERMENTATION RECIPES"
DIGESTION_OUT = ROOT / "tools/digestion_recipes.json"
DIGESTION_RS = ROOT / "src/digestion.rs"
DIGESTION_BEGIN = "// BEGIN GENERATED DIGESTION RECIPES (tools/gen_recipes.py)"
DIGESTION_END = "// END GENERATED DIGESTION RECIPES"
INCUBATION_OUT = ROOT / "tools/incubation_recipes.json"
INCUBATION_RS = ROOT / "src/incubation.rs"
INCUBATION_BEGIN = "// BEGIN GENERATED INCUBATION RECIPES (tools/gen_recipes.py)"
INCUBATION_END = "// END GENERATED INCUBATION RECIPES"
REFORMATION_OUT = ROOT / "tools/reformation_recipes.json"
REFORMATION_RS = ROOT / "src/reformation.rs"
REFORMATION_BEGIN = "// BEGIN GENERATED REFORMATION RECIPES (tools/gen_recipes.py)"
REFORMATION_END = "// END GENERATED REFORMATION RECIPES"
ACCUMULATION_OUT = ROOT / "tools/accumulation_recipes.json"
ACCUMULATION_RS = ROOT / "src/accumulation.rs"
ACCUMULATION_BEGIN = "// BEGIN GENERATED ACCUMULATION RECIPES (tools/gen_recipes.py)"
ACCUMULATION_END = "// END GENERATED ACCUMULATION RECIPES"


def recipes():
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/calcination/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:calcination":
                raise SystemExit(f"{name} is not a theurgy:calcination recipe")
            ingredient = document["ingredient"]
            inner = ingredient["ingredient"]
            if "item" in inner:
                source = {"kind": "item", "items": [inner["item"]]}
            elif "tag" in inner:
                tag = inner["tag"]
                if tag not in members:
                    raise SystemExit(f"{name} names tag {tag}, not in tools/tag_members.json")
                source = {"kind": "tag", "tag": tag, "items": members[tag]["members"]}
            else:
                raise SystemExit(f"{name} has an ingredient this script does not read: {inner}")
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "input": source,
                "count": ingredient["count"],
                "output": document["result"]["id"],
                "output_count": document["result"]["count"],
                "time": document.get("time", 100),
            })
    return out


def rust(table):
    """The `pub static RECIPES` block, deterministic, one recipe per line."""
    lines = [BEGIN, "", "/// Every `theurgy:calcination` recipe the jar ships, from",
             "/// `data/theurgy/recipe/calcination/*.json` (86 files, all `time: 100`).",
             "/// A tag ingredient keeps the tag the jar names; the engine's merged item tags",
             "/// answer its membership (`native_server_item_in_tag`, API 63).",
             "#[rustfmt::skip]",
             "pub static RECIPES: &[Recipe] = &["]
    for entry in table:
        source = entry["input"]
        if source["kind"] == "item":
            ingredient = f'Ingredient::Item("{source["items"][0]}")'
        else:
            ingredient = f'Ingredient::Tag("{source["tag"]}")'
        lines.append(
            f'    Recipe {{ input: {ingredient}, count: {entry["count"]}, '
            f'output: "{entry["output"]}", output_count: {entry["output_count"]}, '
            f'time: {entry["time"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(END)
    return "\n".join(lines) + "\n"


def distillation_recipes():
    """The jar's 45 `theurgy:distillation` recipes, same shape as calcination."""
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/distillation/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:distillation":
                raise SystemExit(f"{name} is not a theurgy:distillation recipe")
            if document["result"]["id"] != "theurgy:mercury_shard":
                raise SystemExit(f"{name} does not produce a mercury shard")
            ingredient = document["ingredient"]
            inner = ingredient["ingredient"]
            if "item" in inner:
                source = {"kind": "item", "items": [inner["item"]]}
            elif "tag" in inner:
                tag = inner["tag"]
                if tag not in members:
                    raise SystemExit(f"{name} names tag {tag}, not in tools/tag_members.json")
                source = {"kind": "tag", "tag": tag, "items": members[tag]["members"]}
            else:
                raise SystemExit(f"{name} has an ingredient this script does not read: {inner}")
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "input": source,
                "count": ingredient["count"],
                "output": document["result"]["id"],
                "output_count": document["result"]["count"],
                "time": document.get("time", 100),
            })
    return out


def liquefaction_recipes():
    """The jar's 358 `theurgy:liquefaction` recipes: a plain (unsized) item or
    tag ingredient — one item per craft (`LiquefactionCraftingBehaviour
    .getIngredientCount` is 1) — a sulfur result, and a sized sal-ammoniac
    solvent."""
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/liquefaction/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:liquefaction":
                raise SystemExit(f"{name} is not a theurgy:liquefaction recipe")
            ingredient = document["ingredient"]
            if "item" in ingredient:
                source = {"kind": "item", "items": [ingredient["item"]]}
            elif "tag" in ingredient:
                tag = ingredient["tag"]
                if tag not in members:
                    raise SystemExit(f"{name} names tag {tag}, not in tools/tag_members.json")
                source = {"kind": "tag", "tag": tag, "items": members[tag]["members"]}
            else:
                raise SystemExit(f"{name} has an ingredient this script does not read: {ingredient}")
            solvent = document["solvent"]
            if solvent.get("ingredient", {}).get("fluid") != "theurgy:sal_ammoniac":
                raise SystemExit(f"{name} names a solvent this script does not read: {solvent}")
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "input": source,
                "output": document["result"]["id"],
                "output_count": document["result"]["count"],
                "time": document.get("time", 100),
                "solvent_mb": solvent["amount"],
            })
    return out


def liquefaction_rust(table):
    lines = [LIQUEFACTION_BEGIN, "", "/// Every `theurgy:liquefaction` recipe the jar ships, from",
             "/// `data/theurgy/recipe/liquefaction/*.json` (358 files, all `time: 100`, all",
             "/// solvent `theurgy:sal_ammoniac`).",
             "#[rustfmt::skip]",
             "pub static LIQUEFACTION_RECIPES: &[LiquefactionRecipe] = &["]
    for entry in table:
        source = entry["input"]
        if source["kind"] == "item":
            ingredient = f'Ingredient::Item("{source["items"][0]}")'
        else:
            ingredient = f'Ingredient::Tag("{source["tag"]}")'
        lines.append(
            f'    LiquefactionRecipe {{ input: {ingredient}, '
            f'output: "{entry["output"]}", output_count: {entry["output_count"]}, '
            f'time: {entry["time"]}, solvent_mb: {entry["solvent_mb"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(LIQUEFACTION_END)
    return "\n".join(lines) + "\n"


def _fermentation_ingredient(ingredient, members, name):
    if "item" in ingredient:
        return {"kind": "item", "items": [ingredient["item"]]}
    if "tag" in ingredient:
        tag = ingredient["tag"]
        if tag not in members:
            raise SystemExit(f"{name} names tag {tag}, not in tools/tag_members.json")
        return {"kind": "tag", "tag": tag, "items": members[tag]["members"]}
    raise SystemExit(f"{name} has an ingredient this script does not read: {ingredient}")


def fermentation_recipes():
    """The jar's 286 `theurgy:fermentation` recipes: exactly two plain
    ingredients (one item each per craft, `FermentationCraftingBehaviour
    .getIngredientCount` is 1 per matched slot), a sized fluid (water, or
    sal ammoniac for the seven starter batches), a result, 200 ticks."""
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/fermentation/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:fermentation":
                raise SystemExit(f"{name} is not a theurgy:fermentation recipe")
            ingredients = document["ingredients"]
            if len(ingredients) != 2:
                raise SystemExit(f"{name} has {len(ingredients)} ingredients, not two")
            fluid = document["fluid"]
            fluid_id = fluid.get("ingredient", {}).get("fluid")
            if fluid_id not in ("minecraft:water", "theurgy:sal_ammoniac"):
                raise SystemExit(f"{name} names a fluid this script does not read: {fluid}")
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "first": _fermentation_ingredient(ingredients[0], members, name),
                "second": _fermentation_ingredient(ingredients[1], members, name),
                "fluid": fluid_id,
                "fluid_mb": fluid["amount"],
                "output": document["result"]["id"],
                "output_count": document["result"]["count"],
                "time": document.get("time", 200),
            })
    return out


def fermentation_rust(table):
    def ingredient(source):
        if source["kind"] == "item":
            return f'Ingredient::Item("{source["items"][0]}")'
        return f'Ingredient::Tag("{source["tag"]}")'

    lines = [FERMENTATION_BEGIN, "", "/// Every `theurgy:fermentation` recipe the jar ships, from",
             "/// `data/theurgy/recipe/fermentation/*.json` (286 files, all `time: 200`,",
             "/// water 125-1000 mB or sal ammoniac 100 mB for the starter batches).",
             "#[rustfmt::skip]",
             "pub static FERMENTATION_RECIPES: &[FermentationRecipe] = &["]
    for entry in table:
        lines.append(
            f'    FermentationRecipe {{ first: {ingredient(entry["first"])}, '
            f'second: {ingredient(entry["second"])}, fluid: "{entry["fluid"]}", '
            f'fluid_mb: {entry["fluid_mb"]}, output: "{entry["output"]}", '
            f'output_count: {entry["output_count"]}, time: {entry["time"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(FERMENTATION_END)
    return "\n".join(lines) + "\n"


def digestion_recipes():
    """The jar's 31 `theurgy:digestion` recipes: one or two sized
    ingredients (niter items by id, or the two tags of the purified-gold
    recipe), a sized fluid (sal ammoniac for the niter conversions, water
    for purified gold), a result, 200 or 400 ticks."""
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/digestion/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:digestion":
                raise SystemExit(f"{name} is not a theurgy:digestion recipe")
            ingredients = []
            for entry in document["ingredients"]:
                inner = entry["ingredient"]
                if "item" in inner:
                    source = {"kind": "item", "items": [inner["item"]]}
                elif "tag" in inner:
                    tag = inner["tag"]
                    if tag not in members:
                        raise SystemExit(f"{name} names tag {tag}, not in tools/tag_members.json")
                    source = {"kind": "tag", "tag": tag, "items": members[tag]["members"]}
                else:
                    raise SystemExit(f"{name} has an ingredient this script does not read: {inner}")
                source["count"] = entry["count"]
                ingredients.append(source)
            if not 1 <= len(ingredients) <= 2:
                raise SystemExit(f"{name} has {len(ingredients)} ingredients, not one or two")
            fluid = document["fluid"]
            fluid_id = fluid.get("ingredient", {}).get("fluid")
            if fluid_id not in ("minecraft:water", "theurgy:sal_ammoniac"):
                raise SystemExit(f"{name} names a fluid this script does not read: {fluid}")
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "ingredients": ingredients,
                "fluid": fluid_id,
                "fluid_mb": fluid["amount"],
                "output": document["result"]["id"],
                "output_count": document["result"]["count"],
                "time": document.get("time", 200),
            })
    return out


def digestion_rust(table):
    def sized(source):
        if source["kind"] == "item":
            ingredient = f'Ingredient::Item("{source["items"][0]}")'
        else:
            ingredient = f'Ingredient::Tag("{source["tag"]}")'
        return f'SizedDigestionIngredient {{ ingredient: {ingredient}, count: {source["count"]} }}'

    lines = [DIGESTION_BEGIN, "", "/// Every `theurgy:digestion` recipe the jar ships, from",
             "/// `data/theurgy/recipe/digestion/*.json` (31 files; sal ammoniac 10-50 mB",
             "/// for the niter conversions, water 1000 mB for purified gold).",
             "#[rustfmt::skip]",
             "pub static DIGESTION_RECIPES: &[DigestionRecipe] = &["]
    for entry in table:
        joined = ", ".join(sized(source) for source in entry["ingredients"])
        lines.append(
            f'    DigestionRecipe {{ ingredients: &[{joined}], fluid: "{entry["fluid"]}", '
            f'fluid_mb: {entry["fluid_mb"]}, output: "{entry["output"]}", '
            f'output_count: {entry["output_count"]}, time: {entry["time"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(DIGESTION_END)
    return "\n".join(lines) + "\n"


def incubation_recipes():
    """The jar's 287 `theurgy:incubation` recipes: a mercury, a salt and a
    sulfur ingredient (one item each per craft, extracted one from each
    vessel), a result and 100 heated ticks. Item results carry their id; a
    tag result resolves to its tag's preferred member (the first of the
    resolved members, `tools/tag_members.json`), or stays inert (`output:
    ""`) when the tag resolves empty in 26.3 — upstream's `neoforge:not`
    `tag_empty` condition on the same tag keeps it unloaded there too."""
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/incubation/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:incubation":
                raise SystemExit(f"{name} is not a theurgy:incubation recipe")
            result = document["result"]
            if result.get("type") == "theurgy:item":
                output, result_tag = result["id"], None
            elif result.get("type") == "theurgy:tag":
                result_tag = result["tag"]
                resolved = members.get(result_tag, {}).get("members", [])
                output = resolved[0] if resolved else ""
            else:
                raise SystemExit(f"{name} has a result this script does not read: {result}")
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "mercury": _fermentation_ingredient(document["mercury"], members, name),
                "salt": _fermentation_ingredient(document["salt"], members, name),
                "sulfur": _fermentation_ingredient(document["sulfur"], members, name),
                "output": output,
                "result_tag": result_tag,
                "output_count": result["count"],
                "time": document.get("time", 100),
            })
    return out


def incubation_rust(table):
    def ingredient(source):
        if source["kind"] == "item":
            return f'Ingredient::Item("{source["items"][0]}")'
        return f'Ingredient::Tag("{source["tag"]}")'

    lines = [INCUBATION_BEGIN, "", "/// Every `theurgy:incubation` recipe the jar ships, from",
             "/// `data/theurgy/recipe/incubation/*.json` (287 files, all `time: 100`; a tag",
             "/// result resolves to its first resolved member, or `output: \"\"` (inert) when",
             "/// its tag resolves empty in 26.3).",
             "#[rustfmt::skip]",
             "pub static INCUBATION_RECIPES: &[IncubationRecipe] = &["]
    for entry in table:
        lines.append(
            f'    IncubationRecipe {{ mercury: {ingredient(entry["mercury"])}, '
            f'salt: {ingredient(entry["salt"])}, sulfur: {ingredient(entry["sulfur"])}, '
            f'output: "{entry["output"]}", output_count: {entry["output_count"]}, '
            f'time: {entry["time"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(INCUBATION_END)
    return "\n".join(lines) + "\n"


def reformation_recipes():
    """The jar's 631 `theurgy:reformation` recipes: one to sixteen sized
    source entries (a distinct pedestal each at craft time), a plain target
    ingredient (never consumed), an item result, a `mercuryFlux` cost the
    emitter's store must cover, and 100 ticks. The jar's
    `neoforge:conditions` keep a recipe unloaded while a source tag resolves
    empty; matching does that here too (no member ever satisfies it), and
    every source tag the recipes name resolves in `tools/tag_members.json`."""
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/reformation/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:reformation":
                raise SystemExit(f"{name} is not a theurgy:reformation recipe")
            sources = []
            for entry in document["sources"]:
                source = _fermentation_ingredient(entry["ingredient"], members, name)
                source["count"] = entry["count"]
                sources.append(source)
            result = document["result"]
            if result.get("type") != "theurgy:item":
                raise SystemExit(f"{name} has a result this script does not read: {result}")
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "sources": sources,
                "target": _fermentation_ingredient(document["target"], members, name),
                "output": result["id"],
                "output_count": result["count"],
                "mercury_flux": document["mercuryFlux"],
                "time": document.get("time", 100),
            })
    return out


def reformation_rust(table):
    def ingredient(source):
        if source["kind"] == "item":
            return f'Ingredient::Item("{source["items"][0]}")'
        return f'Ingredient::Tag("{source["tag"]}")'

    def sized(source):
        return f'SizedSource {{ ingredient: {ingredient(source)}, count: {source["count"]} }}'

    lines = [REFORMATION_BEGIN, "", "/// Every `theurgy:reformation` recipe the jar ships, from",
             "/// `data/theurgy/recipe/reformation/*.json` (631 files, all `time: 100`,",
             "/// all item targets and results; mercury flux 50/100/150/200).",
             "#[rustfmt::skip]",
             "pub static REFORMATION_RECIPES: &[ReformationRecipe] = &["]
    for entry in table:
        joined = ", ".join(sized(source) for source in entry["sources"])
        lines.append(
            f'    ReformationRecipe {{ sources: &[{joined}], '
            f'target: {ingredient(entry["target"])}, output: "{entry["output"]}", '
            f'output_count: {entry["output_count"]}, mercury_flux: {entry["mercury_flux"]}, '
            f'time: {entry["time"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(REFORMATION_END)
    return "\n".join(lines) + "\n"


def accumulation_recipes():
    """The jar's 4 `theurgy:accumulation` recipes: an optional sized water
    evaporant (1000 mB), an optional solute (one item either by id or the
    `c:gems/sal_ammoniac` tag), a result fluid and amount, 100 ticks."""
    members = json.loads(TAGS.read_text())
    out = []
    with zipfile.ZipFile(JAR) as jar:
        names = sorted(n for n in jar.namelist()
                       if n.startswith("data/theurgy/recipe/accumulation/") and n.endswith(".json"))
        for name in names:
            document = json.loads(jar.read(name))
            if document.get("type") != "theurgy:accumulation":
                raise SystemExit(f"{name} is not a theurgy:accumulation recipe")
            evaporant = None
            if "evaporant" in document:
                raw = document["evaporant"]
                inner = raw.get("ingredient", {})
                if inner.get("tag") != "minecraft:water":
                    raise SystemExit(f"{name} names an evaporant this script does not read: {raw}")
                evaporant = {"fluid": "minecraft:water", "fluid_mb": raw["amount"]}
            solute = None
            if "solute" in document:
                solute = _fermentation_ingredient(document["solute"], members, name)
            out.append({
                "file": name.rsplit("/", 1)[-1],
                "evaporant": evaporant,
                "solute": solute,
                "output": document["result"]["id"],
                "output_mb": document["result"]["amount"],
                "time": document.get("time", 100),
            })
    return out


def accumulation_rust(table):
    def ingredient(source):
        if source["kind"] == "item":
            return f'Ingredient::Item("{source["items"][0]}")'
        return f'Ingredient::Tag("{source["tag"]}")'

    lines = [ACCUMULATION_BEGIN, "", "/// Every `theurgy:accumulation` recipe the jar ships, from",
             "/// `data/theurgy/recipe/accumulation/*.json` (4 files, all `time: 100`).",
             "#[rustfmt::skip]",
             "pub static ACCUMULATION_RECIPES: &[AccumulationRecipe] = &["]
    for entry in table:
        evaporant = "None"
        if entry["evaporant"] is not None:
            evaporant = f'Some(("{entry["evaporant"]["fluid"]}", {entry["evaporant"]["fluid_mb"]}))'
        solute = "None" if entry["solute"] is None else f'Some({ingredient(entry["solute"])})'
        lines.append(
            f'    AccumulationRecipe {{ evaporant: {evaporant}, solute: {solute}, '
            f'result: "{entry["output"]}", result_mb: {entry["output_mb"]}, '
            f'time: {entry["time"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(ACCUMULATION_END)
    return "\n".join(lines) + "\n"


def distillation_rust(table):
    lines = [DISTILLATION_BEGIN, "", "/// Every `theurgy:distillation` recipe the jar ships, from",
             "/// `data/theurgy/recipe/distillation/*.json` (45 files, all `time: 100`, all",
             "/// producing `theurgy:mercury_shard`).",
             "#[rustfmt::skip]",
             "pub static DISTILLATION_RECIPES: &[Recipe] = &["]
    for entry in table:
        source = entry["input"]
        if source["kind"] == "item":
            ingredient = f'Ingredient::Item("{source["items"][0]}")'
        else:
            ingredient = f'Ingredient::Tag("{source["tag"]}")'
        lines.append(
            f'    Recipe {{ input: {ingredient}, count: {entry["count"]}, '
            f'output: "{entry["output"]}", output_count: {entry["output_count"]}, '
            f'time: {entry["time"]} }}, // {entry["file"]}')
    lines.append("];")
    lines.append(DISTILLATION_END)
    return "\n".join(lines) + "\n"


def splice(text, block, begin_mark=BEGIN, end_mark=END):
    begin = text.index(begin_mark)
    end = text.index(end_mark) + len(end_mark) + 1
    return text[:begin] + block + text[end:]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    table = recipes()
    document = json.dumps(table, indent=1) + "\n"
    runtime = RUNTIME.read_text() if RUNTIME.is_file() else ""
    spliced = splice(runtime, rust(table)) if BEGIN in runtime else None
    dist_table = distillation_recipes()
    dist_document = json.dumps(dist_table, indent=1) + "\n"
    distillation_rs = DISTILLATION_RS.read_text() if DISTILLATION_RS.is_file() else ""
    dist_spliced = (splice(distillation_rs, distillation_rust(dist_table),
                           DISTILLATION_BEGIN, DISTILLATION_END)
                    if DISTILLATION_BEGIN in distillation_rs else None)
    liq_table = liquefaction_recipes()
    liq_document = json.dumps(liq_table, indent=1) + "\n"
    liquefaction_rs = LIQUEFACTION_RS.read_text() if LIQUEFACTION_RS.is_file() else ""
    liq_spliced = (splice(liquefaction_rs, liquefaction_rust(liq_table),
                          LIQUEFACTION_BEGIN, LIQUEFACTION_END)
                   if LIQUEFACTION_BEGIN in liquefaction_rs else None)
    ferm_table = fermentation_recipes()
    ferm_document = json.dumps(ferm_table, indent=1) + "\n"
    fermentation_rs = FERMENTATION_RS.read_text() if FERMENTATION_RS.is_file() else ""
    ferm_spliced = (splice(fermentation_rs, fermentation_rust(ferm_table),
                           FERMENTATION_BEGIN, FERMENTATION_END)
                    if FERMENTATION_BEGIN in fermentation_rs else None)
    dig_table = digestion_recipes()
    dig_document = json.dumps(dig_table, indent=1) + "\n"
    digestion_rs = DIGESTION_RS.read_text() if DIGESTION_RS.is_file() else ""
    dig_spliced = (splice(digestion_rs, digestion_rust(dig_table),
                          DIGESTION_BEGIN, DIGESTION_END)
                   if DIGESTION_BEGIN in digestion_rs else None)
    inc_table = incubation_recipes()
    inc_document = json.dumps(inc_table, indent=1) + "\n"
    incubation_rs = INCUBATION_RS.read_text() if INCUBATION_RS.is_file() else ""
    inc_spliced = (splice(incubation_rs, incubation_rust(inc_table),
                          INCUBATION_BEGIN, INCUBATION_END)
                   if INCUBATION_BEGIN in incubation_rs else None)
    ref_table = reformation_recipes()
    ref_document = json.dumps(ref_table, indent=1) + "\n"
    reformation_rs = REFORMATION_RS.read_text() if REFORMATION_RS.is_file() else ""
    ref_spliced = (splice(reformation_rs, reformation_rust(ref_table),
                          REFORMATION_BEGIN, REFORMATION_END)
                   if REFORMATION_BEGIN in reformation_rs else None)
    acc_table = accumulation_recipes()
    acc_document = json.dumps(acc_table, indent=1) + "\n"
    accumulation_rs = ACCUMULATION_RS.read_text() if ACCUMULATION_RS.is_file() else ""
    acc_spliced = (splice(accumulation_rs, accumulation_rust(acc_table),
                          ACCUMULATION_BEGIN, ACCUMULATION_END)
                   if ACCUMULATION_BEGIN in accumulation_rs else None)
    if args.check:
        stale = []
        if not OUT.is_file() or OUT.read_text() != document:
            stale.append(str(OUT))
        if spliced is None or spliced != runtime:
            stale.append(str(RUNTIME))
        if not DISTILLATION_OUT.is_file() or DISTILLATION_OUT.read_text() != dist_document:
            stale.append(str(DISTILLATION_OUT))
        if dist_spliced is None or dist_spliced != distillation_rs:
            stale.append(str(DISTILLATION_RS))
        if not LIQUEFACTION_OUT.is_file() or LIQUEFACTION_OUT.read_text() != liq_document:
            stale.append(str(LIQUEFACTION_OUT))
        if liq_spliced is None or liq_spliced != liquefaction_rs:
            stale.append(str(LIQUEFACTION_RS))
        if not FERMENTATION_OUT.is_file() or FERMENTATION_OUT.read_text() != ferm_document:
            stale.append(str(FERMENTATION_OUT))
        if ferm_spliced is None or ferm_spliced != fermentation_rs:
            stale.append(str(FERMENTATION_RS))
        if not DIGESTION_OUT.is_file() or DIGESTION_OUT.read_text() != dig_document:
            stale.append(str(DIGESTION_OUT))
        if dig_spliced is None or dig_spliced != digestion_rs:
            stale.append(str(DIGESTION_RS))
        if not INCUBATION_OUT.is_file() or INCUBATION_OUT.read_text() != inc_document:
            stale.append(str(INCUBATION_OUT))
        if inc_spliced is None or inc_spliced != incubation_rs:
            stale.append(str(INCUBATION_RS))
        if not REFORMATION_OUT.is_file() or REFORMATION_OUT.read_text() != ref_document:
            stale.append(str(REFORMATION_OUT))
        if ref_spliced is None or ref_spliced != reformation_rs:
            stale.append(str(REFORMATION_RS))
        if not ACCUMULATION_OUT.is_file() or ACCUMULATION_OUT.read_text() != acc_document:
            stale.append(str(ACCUMULATION_OUT))
        if acc_spliced is None or acc_spliced != accumulation_rs:
            stale.append(str(ACCUMULATION_RS))
        if stale:
            print("stale: " + ", ".join(stale) + " (re-run without --check)", file=sys.stderr)
            return 1
        print(f"{len(table)} calcination + {len(dist_table)} distillation + {len(liq_table)} liquefaction + {len(ferm_table)} fermentation + {len(dig_table)} digestion + {len(inc_table)} incubation + {len(ref_table)} reformation + {len(acc_table)} accumulation recipes match the jar",
              file=sys.stderr)
        return 0
    OUT.write_text(document)
    DISTILLATION_OUT.write_text(dist_document)
    LIQUEFACTION_OUT.write_text(liq_document)
    FERMENTATION_OUT.write_text(ferm_document)
    DIGESTION_OUT.write_text(dig_document)
    INCUBATION_OUT.write_text(inc_document)
    REFORMATION_OUT.write_text(ref_document)
    ACCUMULATION_OUT.write_text(acc_document)
    if spliced is None:
        print(f"{RUNTIME} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    if dist_spliced is None:
        print(f"{DISTILLATION_RS} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    if liq_spliced is None:
        print(f"{LIQUEFACTION_RS} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    if ferm_spliced is None:
        print(f"{FERMENTATION_RS} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    if dig_spliced is None:
        print(f"{DIGESTION_RS} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    if inc_spliced is None:
        print(f"{INCUBATION_RS} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    if ref_spliced is None:
        print(f"{REFORMATION_RS} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    if acc_spliced is None:
        print(f"{ACCUMULATION_RS} has no generated-recipe markers yet", file=sys.stderr)
        return 1
    RUNTIME.write_text(spliced)
    DISTILLATION_RS.write_text(dist_spliced)
    LIQUEFACTION_RS.write_text(liq_spliced)
    FERMENTATION_RS.write_text(ferm_spliced)
    DIGESTION_RS.write_text(dig_spliced)
    INCUBATION_RS.write_text(inc_spliced)
    REFORMATION_RS.write_text(ref_spliced)
    ACCUMULATION_RS.write_text(acc_spliced)
    print(f"{len(table)} calcination + {len(dist_table)} distillation + {len(liq_table)} liquefaction + {len(ferm_table)} fermentation + {len(dig_table)} digestion + {len(inc_table)} incubation + {len(ref_table)} reformation + {len(acc_table)} accumulation recipes written",
          file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
