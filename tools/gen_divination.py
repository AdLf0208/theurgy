#!/usr/bin/env python3
"""Generate the sulfur-to-link table for the pre-attuned divination rods.

Upstream's `DivinationRodRecipe.assemble` reads the sulfur stack's source
component (the liquefaction ingredient it was made from) and translates it
to a linked block or block tag. Our sulfur items carry no such component,
so the port derives the same table statically: group the jar's liquefaction
recipes by their sulfur output, translate each recipe's ingredient
(`translateToBlock` for an item, `translateTagToBlock` for a tag, config
mapping default empty), and keep the translation — when a sulfur's recipes
disagree, the first by recipe file wins and the disagreement is recorded
in `tools/divination_links.json` (upstream's answer there depends on which
physical sulfur stack was crafted, which the id alone cannot know).

    python3 tools/gen_divination.py           # rewrite divination_links.json + src/divination.rs section
    python3 tools/gen_divination.py --check   # fail if either drifted from the jar
"""
import argparse
import json
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
JAR = ROOT.parent / "_shared/licence-cache/theurgy-1.21.1-neoforge-1.78.0.jar"
TAGS = ROOT / "tools/tag_members.json"
OUT_JSON = ROOT / "tools/divination_links.json"
OUT_RS = ROOT / "src/divination.rs"
BEGIN = "// BEGIN GENERATED SULFUR_LINKS"
END = "// END GENERATED SULFUR_LINKS"


def item_stem(path):
    """Upstream `translateToBlock`'s stripping chain, in its order."""
    if "raw_" in path:
        return path.replace("raw_", "")
    if "_nugget" in path:
        return path.replace("_nugget", "")
    if "_ingot" in path:
        return path.replace("_ingot", "")
    if "_ore" in path:
        stem = path.replace("_ore", "")
        return stem.replace("deepslate_", "") if "deepslate_" in path else stem
    if "_dust" in path:
        return path.replace("_dust", "")
    if "_block" in path:
        return path.replace("_block", "")
    return path


def translate_tag(tag):
    """Upstream `translateTagToBlock` (empty config mapping)."""
    if tag == "minecraft:coals":
        return "c:ores/coal"
    namespace, _, path = tag.partition(":")
    for segment in ("ingots/", "nuggets/", "raw_materials/", "dusts/",
                    "storage_blocks/", "gems/"):
        if segment in path:
            path = path.replace(segment, "ores/")
            break
    if "/netherite" in path:
        path = path.replace("/netherite", "/netherite_scrap")
    return f"{namespace}:{path}"


def translate_item(source, known_blocks):
    """Candidate `<ns>:<stem>_ore`, else the same-path block in any
    namespace (upstream's registry fallback), else None."""
    namespace, _, path = source.partition(":")
    candidate = f"{namespace}:{item_stem(path)}_ore"
    if candidate in known_blocks:
        return candidate
    same_path = sorted(b for b in known_blocks if b.partition(":")[2] == candidate.partition(":")[2]
                       and b.partition(":")[2] != "")
    return same_path[0] if same_path else None


def derive():
    with zipfile.ZipFile(JAR) as jar:
        recipes = []
        for name in sorted(jar.namelist()):
            if "/recipe/liquefaction/" in name and name.endswith(".json"):
                doc = json.loads(jar.read(name))
                recipes.append((name.rsplit("/", 1)[-1], doc))
        jar_blocks = {
            "theurgy:" + p[len("assets/theurgy/blockstates/"):-len(".json")]
            for p in jar.namelist()
            if p.startswith("assets/theurgy/blockstates/") and p.endswith(".json")
        }
    tag_table = json.loads(TAGS.read_text())
    known_blocks = set(jar_blocks)
    for entry in tag_table.values():
        known_blocks.update(entry["members"])

    by_sulfur = {}
    for filename, doc in recipes:
        output = doc["result"]["id"]
        ingredient = doc["ingredient"]
        if "item" in ingredient:
            block = translate_item(ingredient["item"], known_blocks)
            link = f"block:{block}" if block else None
        else:
            link = "tag:" + translate_tag(ingredient["tag"])
        by_sulfur.setdefault(output, []).append((filename, link))

    links, ambiguous, untranslated = {}, {}, []
    for sulfur in sorted(by_sulfur):
        entries = by_sulfur[sulfur]
        distinct = sorted({link for _, link in entries if link})
        if not distinct:
            untranslated.append(sulfur)
            continue
        chosen = next(link for _, link in entries if link)
        links[sulfur] = chosen
        if len(distinct) > 1:
            ambiguous[sulfur] = {"chosen": chosen, "candidates": distinct}
    return {"links": links, "ambiguous": ambiguous, "untranslated": untranslated}


def rust_section(table):
    # Emit each tuple in the form rustfmt keeps (measured on the formatted
    # file: one-line up to 67 columns, expanded above it), so the section
    # survives `cargo fmt` byte-for-byte and --check stays green after
    # formatting. The plain one-line form drifted on fmt.
    lines = []
    for sulfur in sorted(table["links"]):
        kind, _, target = table["links"][sulfur].partition(":")
        variant = "Block" if kind == "block" else "Tag"
        one_line = f'    ("{sulfur}", Link::{variant}("{target}")),'
        if len(one_line) <= 67:
            lines.append(one_line)
        else:
            lines.append(f'    (\n        "{sulfur}",\n'
                         f'        Link::{variant}("{target}"),\n    ),')
    return "\n".join(lines)


def render_rs(table):
    text = OUT_RS.read_text()
    head, sep, rest = text.partition(BEGIN)
    if not sep:
        raise SystemExit(f"{OUT_RS}: generated-section marker not found")
    _, _, tail = rest.partition(END)
    return (head + BEGIN + "\n"
            "/// Each sulfur item's link, derived from the liquefaction recipe that\n"
            "/// makes it (its source item or source tag, translated).\n"
            "pub static SULFUR_LINKS: &[(&str, Link)] = &[\n"
            + rust_section(table) + "\n];\n" + END + tail)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    table = derive()
    rendered_json = json.dumps(table, indent=2, sort_keys=True) + "\n"
    rendered_rs = render_rs(table)
    if args.check:
        stale = []
        if not OUT_JSON.is_file() or OUT_JSON.read_text() != rendered_json:
            stale.append(str(OUT_JSON.relative_to(ROOT)))
        if OUT_RS.read_text() != rendered_rs:
            stale.append(str(OUT_RS.relative_to(ROOT)) + " (SULFUR_LINKS section)")
        if stale:
            print("stale divination tables: " + ", ".join(stale), file=sys.stderr)
            return 1
        print(f"divination links match the jar ({len(table['links'])} sulfurs, "
              f"{len(table['ambiguous'])} ambiguous, {len(table['untranslated'])} untranslated)",
              file=sys.stderr)
        return 0
    OUT_JSON.write_text(rendered_json)
    OUT_RS.write_text(rendered_rs)
    print(f"wrote {len(table['links'])} sulfur links "
          f"({len(table['ambiguous'])} ambiguous, {len(table['untranslated'])} untranslated)",
          file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
