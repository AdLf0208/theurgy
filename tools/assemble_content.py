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
BLOCKS = ["calcination_oven", "pyromantic_brazier", "distiller", "liquefaction_cauldron",
          "fermentation_vat", "digestion_vat", "incubator", "incubator_mercury_vessel",
          "incubator_salt_vessel", "incubator_sulfur_vessel",
          "reformation_source_pedestal", "reformation_target_pedestal",
          "reformation_result_pedestal", "sulfuric_flux_emitter", "mercury_catalyst",
          "sal_ammoniac_accumulator", "sal_ammoniac_tank", "caloric_flux_emitter",
          "logistics_connector_node", "logistics_item_extractor",
          "logistics_item_inserter", "logistics_fluid_extractor",
          "logistics_fluid_inserter"]
# Accumulation's solute items (jar `ItemRegistry`: sal_ammoniac_crystal,
# crystallized_water, crystallized_lava), registered so the accumulation
# recipes' solutes exist and the `c:gems/sal_ammoniac` tag holds its member.
SOLUTES = ["sal_ammoniac_crystal", "crystallized_water", "crystallized_lava"]
# `mercury_crystal` is registered so the `theurgy:alchemical_mercuries` tag
# (the mercury vessel's gate) holds only registered members here, like the
# three extra category sulfurs above.
MERCURY = ["mercury_shard", "mercury_crystal"]
# The 284 distinct sulfurs liquefaction produces (from the generated table,
# `tools/liquefaction_recipes.json`), in id order.
SULFURS = sorted({entry["output"].removeprefix("theurgy:")
                  for entry in json.loads((ROOT / "tools/liquefaction_recipes.json").read_text())})
# Three more sulfur items the jar registers and its fermentation category
# tags name (antimony, titanium, tungsten), which no liquefaction recipe
# produces: declared so those tags hold only registered members here.
_TAG_TABLE = json.loads(TAGS.read_text()) if TAGS.is_file() else {}
EXTRA_SULFURS = sorted({
    member.removeprefix("theurgy:")
    for tag, entry in _TAG_TABLE.items() if tag.startswith("theurgy:alchemical_sulfurs/")
    for member in entry["members"] if member.startswith("theurgy:alchemical_sulfur_")
} - set(SULFURS))
SULFURS = sorted(set(SULFURS) | set(EXTRA_SULFURS))
# The 23 niters fermentation produces plus its starter item (from the
# generated table, `tools/fermentation_recipes.json`), in id order.
_FERM_OUTPUTS = {entry["output"].removeprefix("theurgy:")
                 for entry in json.loads((ROOT / "tools/fermentation_recipes.json").read_text())}
NITERS = sorted(_FERM_OUTPUTS - {"fermentation_starter"})
STARTER = ["fermentation_starter"]
# Digestion's own product (its other 21 outputs are niters above):
# `purified_gold`, a plain item upstream with a carried flat model/texture.
PURIFIED = ["purified_gold"]
# The copper wire item (`ItemRegistry.COPPER_WIRE`): joins logistics blocks.
WIRE = ["copper_wire"]
# The sal ammoniac ores (0.2.15): plain content blocks on the vanilla ore
# templates (jar strength 3.0/4.5, `requiresCorrectToolForDrops`, stone
# tier per the jar's `needs_stone_tool` tag); no crafting recipe upstream,
# so they are not in BLOCKS (whose loop reads one). Their drops are the
# jar loot tables in the 26.3 form, and their experience is the
# `exp_drop` Part's.
ORES = ["sal_ammoniac_ore", "deepslate_sal_ammoniac_ore"]
ORE_TEMPLATES = {"sal_ammoniac_ore": "minecraft:iron_ore",
                 "deepslate_sal_ammoniac_ore": "minecraft:deepslate_iron_ore"}
# The nine divination rods (0.2.16), in jar registration order, with the
# uses each carries upstream (`DivinationRodItem` max-damage setting:
# t1 8, t2 16, t3 32, t4 128, abundant/common/amethyst 16, rare/precious
# 32). There are no mercury/salt/niter rods in the jar: four generic
# tiers, four sulfur-attuned tiers and the amethyst rod.
RODS = ["divination_rod_t1", "divination_rod_t2", "divination_rod_t3",
        "divination_rod_t4", "sulfur_attuned_divination_rod_abundant",
        "sulfur_attuned_divination_rod_common",
        "sulfur_attuned_divination_rod_rare",
        "sulfur_attuned_divination_rod_precious", "amethyst_divination_rod"]
ROD_USES = {"divination_rod_t1": 8, "divination_rod_t2": 16,
            "divination_rod_t3": 32, "divination_rod_t4": 128,
            "sulfur_attuned_divination_rod_abundant": 16,
            "sulfur_attuned_divination_rod_common": 16,
            "sulfur_attuned_divination_rod_rare": 32,
            "sulfur_attuned_divination_rod_precious": 32,
            "amethyst_divination_rod": 16}
# The mercurial filters (0.2.17): plain items upstream
# (`ItemRegistry.LIST_FILTER`/`ATTRIBUTE_FILTER`, `Item.Properties`), each
# with a shaped crafting recipe in the jar and a flat generated model.
FILTERS = ["list_filter", "attribute_filter"]
# The mercurial wand (0.2.19): a plain item upstream
# (`ItemRegistry.MERCURIAL_WAND`) with a shaped recipe and a handheld
# model; its mode state rides stack custom data in the port.
WAND = ["mercurial_wand"]
# The nine jar advancements (0.2.25): `data/theurgy/advancement/*.json`, carried
# byte for byte. Every criterion names a **vanilla** trigger only -
# `minecraft:tick` (book_root) and `minecraft:inventory_changed` (the eight item
# ones) - and the pin stamps both, so no advancement is `blocked(<trigger>)`.
# Their shape is already 26.3's: the prepared 26.3 vanilla data keeps
# `sends_telemetry_event` and the list item predicates unchanged (the one known
# advancement dialect rename, 1.21.1's `enter_block` `block` -> `blocks`, is not
# used by any of them).
ADVANCEMENTS = (
    "book_root",
    "has_amethyst_rod",
    "has_basic_rod",
    "has_liquefaction_cauldron",
    "has_precious_rod",
    "has_rare_rod",
    "has_t2_rod",
    "has_t3_rod",
    "has_t4_rod",
)

# The jar helper icons (0.2.17): dummy render items upstream
# (`ItemRegistry.java:34-56`, "Dummy item for rendering") — the derivative
# items' jar-stack look, with no recipe, capacity or use semantics in the
# artefact (see the gate log). Icon id -> jar texture stem (the model
# files are `models/item/<icon>.json`, their layer0 the stem texture).
JAR_ICONS = {
    "empty_jar_icon": "empty_jar",
    "empty_jar_iron_band_icon": "empty_jar_iron_band",
    "empty_jar_labeled_icon": "empty_jar_labeled",
    "empty_ceramic_jar_icon": "empty_ceramic_jar",
    "empty_ceramic_jar_labeled_icon": "empty_ceramic_jar_labeled",
    "jar_label_icon": "jar_label",
    "jar_label_frame_abundant_icon": "jar_label_frame_abundant",
    "jar_label_frame_common_icon": "jar_label_frame_common",
    "jar_label_frame_rare_icon": "jar_label_frame_rare",
    "jar_label_frame_precious_icon": "jar_label_frame_precious",
}
ITEMS = SALTS + BLOCKS + MERCURY + SULFURS + NITERS + STARTER + PURIFIED + SOLUTES + WIRE + ORES + RODS + FILTERS + WAND + list(JAR_ICONS)

# `DirectionalBlock.FACING` for the five logistics nodes (six values in
# `Direction`, the upstream default UP), and `HAS_FILTER` on the four
# connector blocks (`LogisticsItemConnectorBlock`/`LogisticsFluidConnectorBlock`,
# default false; the connection node is a graph hop with no filter).
LOGISTICS_FACING = {"facing": {"type": "enum",
                               "values": ["down", "up", "north", "south", "west", "east"]}}
LOGISTICS_FILTER = dict(LOGISTICS_FACING, has_filter={"type": "boolean"})

BLOCK_STATES = {
    # `lit` follows the heat (upstream's `HeatConsumerBehaviour` writes it).
    "calcination_oven": {"lit": {"type": "boolean"}},
    "pyromantic_brazier": {"lit": {"type": "boolean"}},
    "distiller": {"lit": {"type": "boolean"}},
    "liquefaction_cauldron": {"lit": {"type": "boolean"}},
    # The vat has no heat: its lid `open` state (upstream defaults it open).
    "fermentation_vat": {"open": {"type": "boolean"}},
    "digestion_vat": {"open": {"type": "boolean"}},
    # The incubator and its vessels declare no state of their own upstream
    # (the incubator's `half`/`north`/`east`/`south`/`west` fold away with
    # the single-block deviation; heat is read, not declared).
    "incubator": {},
    "incubator_mercury_vessel": {},
    "incubator_salt_vessel": {},
    "incubator_sulfur_vessel": {},
    # The pedestals, emitter and catalyst declare no state this port writes;
    # the emitter's `facing` folds away with the single-variant blockstate.
    "reformation_source_pedestal": {},
    "reformation_target_pedestal": {},
    "reformation_result_pedestal": {},
    "sulfuric_flux_emitter": {},
    "mercury_catalyst": {},
    # The accumulator declares no state of its own upstream (its jar
    # blockstate is the single variant).
    "sal_ammoniac_accumulator": {},
    # The tank likewise: one variant, no state, only its fluid contents.
    "sal_ammoniac_tank": {},
    # The caloric emitter likewise folds its `facing`/`enabled` variants to
    # one state here; the redstone gate is read live in its tick.
    "caloric_flux_emitter": {},
    # The logistics blocks are `DirectionalBlock`s upstream: `facing`
    # (six values, default UP) is the face they were placed against, and the
    # leaf targets the block behind it (the `BlockItem` records that at
    # placement; the tick reads it back here). The four connector blocks also
    # carry `HAS_FILTER` (boolean, default false), synced to the applied
    # filter by the block entity (0.2.23).
    "logistics_connector_node": LOGISTICS_FACING,
    "logistics_item_extractor": LOGISTICS_FILTER,
    "logistics_item_inserter": LOGISTICS_FILTER,
    "logistics_fluid_extractor": LOGISTICS_FILTER,
    "logistics_fluid_inserter": LOGISTICS_FILTER,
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
    "fermentation_vat": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                         "requires_tool": False, "sounds": "minecraft:copper_block",
                         "occludes": False, "map_color": 6},
    "digestion_vat": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                      "requires_tool": False, "sounds": "minecraft:copper_block",
                      "occludes": False, "map_color": 6},
    "incubator": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                  "requires_tool": False, "sounds": "minecraft:copper_block",
                  "occludes": False, "map_color": 6},
    "incubator_mercury_vessel": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                                 "requires_tool": False, "sounds": "minecraft:copper_block",
                                 "occludes": False, "map_color": 6},
    "incubator_salt_vessel": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                              "requires_tool": False, "sounds": "minecraft:copper_block",
                              "occludes": False, "map_color": 6},
    "incubator_sulfur_vessel": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                                "requires_tool": False, "sounds": "minecraft:copper_block",
                                "occludes": False, "map_color": 6},
    "reformation_source_pedestal": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                                    "requires_tool": False, "sounds": "minecraft:copper_block",
                                    "occludes": False, "map_color": 6},
    "reformation_target_pedestal": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                                    "requires_tool": False, "sounds": "minecraft:copper_block",
                                    "occludes": False, "map_color": 6},
    "reformation_result_pedestal": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                                    "requires_tool": False, "sounds": "minecraft:copper_block",
                                    "occludes": False, "map_color": 6},
    "sulfuric_flux_emitter": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                              "requires_tool": False, "sounds": "minecraft:copper_block",
                              "occludes": False, "map_color": 6},
    "mercury_catalyst": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                         "requires_tool": False, "sounds": "minecraft:copper_block",
                         "occludes": False, "map_color": 6},
    "sal_ammoniac_accumulator": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                                 "requires_tool": False, "sounds": "minecraft:copper_block",
                                 "occludes": False, "map_color": 6},
    "sal_ammoniac_tank": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                          "requires_tool": False, "sounds": "minecraft:copper_block",
                          "occludes": False, "map_color": 6},
    "caloric_flux_emitter": {"hardness": 1.0, "explosion_resistance": 1.0, "light": 0,
                             "requires_tool": False, "sounds": "minecraft:copper_block",
                             "occludes": False, "map_color": 6},
    # The logistics blocks are strength 0.1 upstream (`BlockRegistry`);
    # declared here as the jar says.
    "logistics_connector_node": {"hardness": 0.1, "explosion_resistance": 0.1, "light": 0,
                                 "requires_tool": False, "sounds": "minecraft:copper_block",
                                 "occludes": False, "map_color": 6},
    "logistics_item_extractor": {"hardness": 0.1, "explosion_resistance": 0.1, "light": 0,
                                 "requires_tool": False, "sounds": "minecraft:copper_block",
                                 "occludes": False, "map_color": 6},
    "logistics_item_inserter": {"hardness": 0.1, "explosion_resistance": 0.1, "light": 0,
                                "requires_tool": False, "sounds": "minecraft:copper_block",
                                "occludes": False, "map_color": 6},
    "logistics_fluid_extractor": {"hardness": 0.1, "explosion_resistance": 0.1, "light": 0,
                                  "requires_tool": False, "sounds": "minecraft:copper_block",
                                  "occludes": False, "map_color": 6},
    "logistics_fluid_inserter": {"hardness": 0.1, "explosion_resistance": 0.1, "light": 0,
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
        "assets/theurgy/models/item/mercury_crystal.json",
        "assets/theurgy/textures/item/mercury_crystal.png",
        # The vat is a plain cube upstream (jar models/textures carry),
        # unlike the GeckoLib-rendered oven/distiller/cauldron bodies; its
        # open variant differs only in the top texture. The starter's flat
        # generated item model/texture carry too.
        "assets/theurgy/models/block/fermentation_vat.json",
        "assets/theurgy/models/block/fermentation_vat_open.json",
        "assets/theurgy/models/block/fermentation_vat_active.json",
        "assets/theurgy/models/block/fermentation_vat_open_active.json",
        "assets/theurgy/models/item/fermentation_vat.json",
        "assets/theurgy/models/item/fermentation_starter.json",
        "assets/theurgy/textures/block/fermentation_vat_bottom.png",
        "assets/theurgy/textures/block/fermentation_vat_side.png",
        "assets/theurgy/textures/block/fermentation_vat_side_front.png",
        "assets/theurgy/textures/block/fermentation_vat_side_front_active.png",
        "assets/theurgy/textures/block/fermentation_vat_top.png",
        "assets/theurgy/textures/block/fermentation_vat_top_open.png",
        "assets/theurgy/textures/item/fermentation_starter.png",
        # The digestion vat's jar block model holds only a particle texture
        # and its body is a GeckoLib renderer (like the oven's), so it takes
        # the vanilla furnace placeholder below; purified gold's flat
        # generated item model and texture carry byte for byte.
        "assets/theurgy/models/item/purified_gold.json",
        "assets/theurgy/textures/item/purified_gold.png",
        # The reformation pedestals, the emitter and the catalyst are plain
        # Blockbench bodies upstream (no GeckoLib renderer), so their jar
        # models, templates and textures carry like the brazier's.
        "assets/theurgy/models/block/reformation_source_pedestal.json",
        "assets/theurgy/models/block/reformation_source_pedestal_template.json",
        "assets/theurgy/models/item/reformation_source_pedestal.json",
        "assets/theurgy/textures/block/reformation_source_pedestal.png",
        "assets/theurgy/models/block/reformation_target_pedestal.json",
        "assets/theurgy/models/block/reformation_target_pedestal_template.json",
        "assets/theurgy/models/item/reformation_target_pedestal.json",
        "assets/theurgy/textures/block/reformation_target_pedestal.png",
        "assets/theurgy/models/block/reformation_result_pedestal.json",
        "assets/theurgy/models/block/reformation_result_pedestal_template.json",
        "assets/theurgy/models/item/reformation_result_pedestal.json",
        "assets/theurgy/textures/block/reformation_result_pedestal.png",
        "assets/theurgy/models/block/sulfuric_flux_emitter.json",
        "assets/theurgy/models/block/sulfuric_flux_emitter_template.json",
        "assets/theurgy/models/item/sulfuric_flux_emitter.json",
        "assets/theurgy/textures/block/sulfuric_flux_emitter.png",
        "assets/theurgy/textures/block/emitter_socket.png",
        "assets/theurgy/models/block/mercury_catalyst.json",
        "assets/theurgy/models/block/mercury_catalyst_template.json",
        "assets/theurgy/models/item/mercury_catalyst.json",
        "assets/theurgy/textures/block/mercury_catalyst.png",
        # The accumulator's jar block model holds only a particle texture
        # and its body is a GeckoLib renderer (like the oven's), so it takes
        # the vanilla furnace placeholder below; the three solutes carry
        # their flat generated item models and textures byte for byte.
        "assets/theurgy/models/item/sal_ammoniac_crystal.json",
        "assets/theurgy/textures/item/sal_ammoniac_crystal.png",
        "assets/theurgy/models/item/crystallized_water.json",
        "assets/theurgy/textures/item/crystallized_water.png",
        "assets/theurgy/models/item/crystallized_lava.json",
        "assets/theurgy/textures/item/crystallized_lava.png",
        # The caloric flux emitter is a plain Blockbench body upstream (no
        # GeckoLib renderer), so its jar models, template and textures carry
        # like the sulfuric emitter's.
        "assets/theurgy/models/block/caloric_flux_emitter.json",
        "assets/theurgy/models/block/caloric_flux_emitter_template.json",
        "assets/theurgy/models/item/caloric_flux_emitter.json",
        "assets/theurgy/textures/block/caloric_flux_emitter.png",
        # The logistics blocks are plain Blockbench bodies upstream (no
        # GeckoLib renderer), so their jar models, templates and textures
        # carry byte for byte — the connector node's block model is the
        # connection-node model its blockstate names, and the copper
        # wire's flat generated item model and texture carry too.
        "assets/theurgy/models/block/logistics_connection_node.json",
        "assets/theurgy/models/block/logistics_node_template.json",
        "assets/theurgy/models/block/logistics_connector_template.json",
        "assets/theurgy/models/block/logistics_item_extractor.json",
        "assets/theurgy/models/block/logistics_item_inserter.json",
        "assets/theurgy/models/block/logistics_fluid_extractor.json",
        "assets/theurgy/models/block/logistics_fluid_inserter.json",
        "assets/theurgy/models/item/logistics_connector_node.json",
        "assets/theurgy/models/item/logistics_item_extractor.json",
        "assets/theurgy/models/item/logistics_item_inserter.json",
        "assets/theurgy/models/item/logistics_fluid_extractor.json",
        "assets/theurgy/models/item/logistics_fluid_inserter.json",
        "assets/theurgy/models/item/copper_wire.json",
        "assets/theurgy/textures/block/logistics_node_base.png",
        "assets/theurgy/textures/block/logistics_node_connector.png",
        "assets/theurgy/textures/block/logistics_node.png",
        "assets/theurgy/textures/block/logistics_item_extractor.png",
        "assets/theurgy/textures/block/logistics_item_inserter.png",
        "assets/theurgy/textures/block/logistics_fluid_extractor.png",
        "assets/theurgy/textures/block/logistics_fluid_inserter.png",
        "assets/theurgy/textures/item/copper_wire.png",
        # The ores: plain cube models/textures upstream (`cube_all`), carried
        # byte for byte with their blockstates and item models (0.2.15).
        "assets/theurgy/blockstates/sal_ammoniac_ore.json",
        "assets/theurgy/blockstates/deepslate_sal_ammoniac_ore.json",
        "assets/theurgy/models/block/sal_ammoniac_ore.json",
        "assets/theurgy/models/block/deepslate_sal_ammoniac_ore.json",
        "assets/theurgy/models/item/sal_ammoniac_ore.json",
        "assets/theurgy/models/item/deepslate_sal_ammoniac_ore.json",
        "assets/theurgy/textures/block/sal_ammoniac_ore.png",
        "assets/theurgy/textures/block/deepslate_sal_ammoniac_ore.png",
    ]
    # The rods' frame-0 pose models/textures (jar `models/item/<rod>/0.json`,
    # parent `minecraft:item/handheld`): the distance-tinted poses 1-7 and
    # the searching pose are keyed on the custom `theurgy:divination_distance`
    # predicate, which has no port-side surface (recorded gap in notes.md),
    # so the rods ship their frame-0 pose like the sulfurs ship one look.
    for rod in RODS:
        files.append(f"assets/theurgy/models/item/{rod}/0.json")
        files.append(f"assets/theurgy/textures/item/{rod}/divination_rod_0.png")
    # The filters' and jar icons' flat generated item models and textures
    # carry byte for byte (0.2.17).
    for name in FILTERS + WAND:
        files.append(f"assets/theurgy/models/item/{name}.json")
        files.append(f"assets/theurgy/textures/item/{name}.png")
    for icon, stem in JAR_ICONS.items():
        files.append(f"assets/theurgy/models/item/{icon}.json")
        files.append(f"assets/theurgy/textures/item/{stem}.png")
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
        # The caloric emitter ships two shaped variants (campfire and lava
        # bucket), read below; every other block has its `{block}.json`.
        recipes = {name: json.loads(jar.read(f"data/theurgy/recipe/crafting/shaped/{name}.json"))
                   for name in BLOCKS if name != "caloric_flux_emitter"}
        caloric_recipes = {
            name: json.loads(jar.read(
                f"data/theurgy/recipe/crafting/shaped/caloric_flux_emitter_from_{name}.json"))
            for name in ("campfire", "lava_bucket")
        }
        loot = {name: json.loads(jar.read(f"data/theurgy/loot_table/blocks/{name}.json"))
                for name in BLOCKS}
        solute_recipes = {
            "sal_ammoniac_crystal": json.loads(jar.read(
                "data/theurgy/recipe/crafting/shapeless/sal_ammoniac_crystal_from_sal_ammoniac_bucket.json")),
            "crystallized_water": json.loads(jar.read(
                "data/theurgy/recipe/crafting/shapeless/crystallized_water.json")),
            "crystallized_lava": json.loads(jar.read(
                "data/theurgy/recipe/crafting/shapeless/crystallized_lava.json")),
        }
        wire_recipe = json.loads(jar.read(
            "data/theurgy/recipe/crafting/shaped/copper_wire.json"))
        logistics_shapeless = {
            name: json.loads(jar.read(
                f"data/theurgy/recipe/crafting/shapeless/logistics_item_{name}_from_{other}.json"))
            for name, other in (("inserter", "extractor"), ("extractor", "inserter"))
        }
        ore_loot = {name: json.loads(jar.read(f"data/theurgy/loot_table/blocks/{name}.json"))
                    for name in ORES}
        ore_configured = json.loads(jar.read(
            "data/theurgy/worldgen/configured_feature/sal_ammoniac_ore.json"))
        ore_placed = json.loads(jar.read(
            "data/theurgy/worldgen/placed_feature/sal_ammoniac_ore.json"))
        ore_biome_modifier = json.loads(jar.read(
            "data/theurgy/neoforge/biome_modifier/add_sal_ammoniac_ore.json"))
        rod_recipes = {rod: json.loads(jar.read(
            f"data/theurgy/recipe/crafting/shaped/{rod}.json")) for rod in RODS}
        filter_recipes = {name: json.loads(jar.read(
            f"data/theurgy/recipe/crafting/shaped/{name}.json")) for name in FILTERS + WAND}
        rod_block_tags = {}
        for tier in ("t1", "t2", "t3", "t4"):
            for kind in ("allowed_blocks", "disallowed_blocks"):
                tag = f"divination_rod_{tier}_{kind}"
                rod_block_tags[tag] = json.loads(jar.read(
                    f"data/theurgy/tags/block/{tag}.json"))
        sulfur_tier_tags = {
            tier: json.loads(jar.read(
                f"data/theurgy/tags/item/alchemical_sulfurs/{tier}.json"))
            for tier in ("abundant", "common", "rare", "precious")
        }
        advancements = {name: jar.read(f"data/theurgy/advancement/{name}.json")
                        for name in ADVANCEMENTS}
        # The mercury crystal's compression recipe (4 shards -> 1 crystal) and
        # its reverse (1 crystal -> 4 shards), carried as data-pack files in
        # the 26.3 dialect below.
        mercury_crystal_recipe = json.loads(jar.read(
            "data/theurgy/recipe/crafting/shapeless/mercury_crystal.json"))
        mercury_shard_recipe = json.loads(jar.read(
            "data/theurgy/recipe/crafting/shapeless/mercury_shard.json"))
        # The remaining crafting-table conversions (0.2.28): the jar's
        # shapeless files that turn a crystallized solute back into its
        # vanilla bucket (crystallized_lava + bucket -> lava bucket,
        # crystallized_water likewise). The jar's `the_hermetica` shapeless
        # file stays out: its result modonomicon:modonomicon is not
        # registered while Modonomicon is unported (dead data).
        bucket_recipes = {
            name: json.loads(jar.read(
                f"data/theurgy/recipe/crafting/shapeless/{name}.json"))
            for name in ("lava_bucket", "water_bucket")
        }

    for block in BLOCKS:
        block_doc = {
            "template": "minecraft:copper_block",
            "properties": dict(BLOCK_PROPERTIES[block]),
        }
        if BLOCK_STATES[block]:
            block_doc["state_properties"] = BLOCK_STATES[block]
            # The vats default open (upstream's `OPEN` default), the heated
            # ones lit=false; the logistics nodes default facing up
            # (`registerDefaultState`).
            defaults = {}
            if "open" in BLOCK_STATES[block]:
                defaults["open"] = "true"
            if "lit" in BLOCK_STATES[block]:
                defaults["lit"] = "false"
            if "facing" in BLOCK_STATES[block]:
                defaults["facing"] = "up"
            if "has_filter" in BLOCK_STATES[block]:
                defaults["has_filter"] = "false"
            block_doc["default_state"] = defaults
        if block == "pyromantic_brazier":
            # Per-state light at this pin: lit emits 14 (0.2.4), not a constant.
            block_doc["properties"].pop("light")
            block_doc["state_light"] = {"properties": ["lit"],
                                        "values": {"true": 14}, "default": 0}
        files[f"data/theurgy/horizon/block/{block}.json"] = written_json(block_doc)
        # 26.3 item definitions. The oven and distiller bodies are GeckoLib
        # renderers upstream (their jar block models hold only a particle
        # texture), so they take the vanilla furnace placeholder like the oven.
        model = ("minecraft:block/furnace" if block in ("calcination_oven", "distiller", "liquefaction_cauldron", "digestion_vat",
                                                       "incubator", "incubator_mercury_vessel",
                                                       "incubator_salt_vessel", "incubator_sulfur_vessel",
                                                       "sal_ammoniac_accumulator", "sal_ammoniac_tank")
                 else f"theurgy:block/{block}")
        # The vat's item model is upstream's own block model (its jar
        # `models/item/fermentation_vat.json` parent), carried above.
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
        if block == "caloric_flux_emitter":
            for variant, document in caloric_recipes.items():
                files[f"data/theurgy/recipe/caloric_flux_emitter_from_{variant}.json"] = \
                    written_json(dialect_recipe(document))
        else:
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
    # The vat's jar variants also carry `has_output` (the active front);
    # this port folds that away, leaving the open/closed lid pair on
    # upstream's own carried models (recorded deviation in notes.md).
    files["assets/theurgy/blockstates/fermentation_vat.json"] = written_json({
        "variants": {
            "open=true": {"model": "theurgy:block/fermentation_vat_open"},
            "open=false": {"model": "theurgy:block/fermentation_vat"},
        }
    })
    # The digestion vat likewise takes the vanilla placeholder (its jar
    # block model is particle-only, the body a GeckoLib renderer), folded
    # to the open/closed pair.
    files["assets/theurgy/blockstates/digestion_vat.json"] = written_json({
        "variants": {
            "open=true": {"model": "minecraft:block/furnace"},
            "open=false": {"model": "minecraft:block/furnace_on"},
        }
    })
    # The incubator and its vessels likewise take the vanilla placeholder:
    # the incubator's jar model is a two-half Blockbench body folded to one
    # block here, and the vessels' bodies are GeckoLib Geo renderers whose
    # jar block model holds only a particle texture.
    for block in ("incubator", "incubator_mercury_vessel",
                  "incubator_salt_vessel", "incubator_sulfur_vessel",
                  "sal_ammoniac_accumulator", "sal_ammoniac_tank"):
        files[f"assets/theurgy/blockstates/{block}.json"] = written_json({
            "variants": {
                "": {"model": "minecraft:block/furnace"},
            }
        })
    # The pedestals, emitter and catalyst take their carried jar models; the
    # emitter's `facing` variants fold to the one state (no facing written).
    for block in ("reformation_source_pedestal", "reformation_target_pedestal",
                  "reformation_result_pedestal", "sulfuric_flux_emitter",
                  "mercury_catalyst", "caloric_flux_emitter"):
        files[f"assets/theurgy/blockstates/{block}.json"] = written_json({
            "variants": {
                "": {"model": f"theurgy:block/{block}"},
            }
        })
    # The logistics blocks take their carried jar models, one variant per
    # `facing` with the jar's own rotations (the table is identical for all
    # five in the generated jar blockstates); the connector node's model is
    # upstream's connection-node model. The four connector blocks also vary
    # by `has_filter` (upstream renders a filter overlay on true; that model
    # is not carried, so both values use the node model - recorded in
    # notes.md).
    logistics_rotations = {
        "up": {},
        "down": {"x": 180},
        "north": {"x": 90},
        "south": {"x": 90, "y": 180},
        "west": {"x": 90, "y": 270},
        "east": {"x": 90, "y": 90},
    }
    for block, model in (
            ("logistics_connector_node", "theurgy:block/logistics_connection_node"),
            ("logistics_item_extractor", "theurgy:block/logistics_item_extractor"),
            ("logistics_item_inserter", "theurgy:block/logistics_item_inserter"),
            ("logistics_fluid_extractor", "theurgy:block/logistics_fluid_extractor"),
            ("logistics_fluid_inserter", "theurgy:block/logistics_fluid_inserter")):
        # BTreeMap property order: facing < has_filter.
        suffixes = [""] if block == "logistics_connector_node" else [
            ",has_filter=false", ",has_filter=true"]
        variants = {}
        for facing, rotation in logistics_rotations.items():
            for suffix in suffixes:
                variant = {"model": model}
                variant.update(rotation)
                variants[f"facing={facing}{suffix}"] = variant
        files[f"assets/theurgy/blockstates/{block}.json"] = written_json(
            {"variants": variants})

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

    # The mercury crystal's compression recipe (0.2.26): the jar's shapeless
    # file with its ingredients in 26.3's plain-string form (as the solute
    # recipes above). Four shards make one crystal.
    mercury_crystal_recipe["ingredients"] = [
        ("#" + ingredient["tag"]) if "tag" in ingredient else ingredient["item"]
        for ingredient in mercury_crystal_recipe["ingredients"]]
    files["data/theurgy/recipe/mercury_crystal.json"] = \
        written_json(mercury_crystal_recipe)

    # The mercury crystal's reverse recipe (0.2.27): the same carry shape.
    # One crystal splits into four shards.
    mercury_shard_recipe["ingredients"] = [
        ("#" + ingredient["tag"]) if "tag" in ingredient else ingredient["item"]
        for ingredient in mercury_shard_recipe["ingredients"]]
    files["data/theurgy/recipe/mercury_shard.json"] = \
        written_json(mercury_shard_recipe)

    # The remaining crafting-table conversions (0.2.28): a crystallized
    # solute plus a bucket becomes the vanilla bucket, ingredients in 26.3's
    # plain-string form (as the mercury recipes above).
    for name, document in bucket_recipes.items():
        document = dict(document)
        document["ingredients"] = [
            ("#" + ingredient["tag"]) if "tag" in ingredient else ingredient["item"]
            for ingredient in document["ingredients"]]
        files[f"data/theurgy/recipe/{name}.json"] = written_json(document)

    # The niters share the salts' carried look here, like the sulfurs
    # (upstream renders each derivative from a `builtin/entity` model).
    for niter in NITERS:
        files[f"data/theurgy/horizon/item/{niter}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{niter}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": "theurgy:item/alchemical_salt"}})

    for starter in STARTER:
        files[f"data/theurgy/horizon/item/{starter}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{starter}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{starter}"}})

    for purified in PURIFIED:
        files[f"data/theurgy/horizon/item/{purified}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{purified}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{purified}"}})

    # The solutes: plain items upstream with carried flat models/textures,
    # and their shapeless crafting recipes in the 26.3 dialect (an
    # ingredient's `{"tag": ...}` / `{"item": ...}` becomes the plain
    # string form, as `dialect_recipe` does for shaped keys).
    for solute in SOLUTES:
        files[f"data/theurgy/horizon/item/{solute}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{solute}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{solute}"}})
        document = dict(solute_recipes[solute])
        document["ingredients"] = [
            ("#" + ingredient["tag"]) if "tag" in ingredient else ingredient["item"]
            for ingredient in document["ingredients"]
        ]
        files[f"data/theurgy/recipe/{solute}.json"] = written_json(document)

    # The sulfurs: upstream renders each from a `builtin/entity` model (no jar
    # texture or flat model ships), so like the salts they share the one
    # carried salt look here; the per-sulfur renderer is a recorded gap.
    for sulfur in SULFURS:
        files[f"data/theurgy/horizon/item/{sulfur}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{sulfur}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": "theurgy:item/alchemical_salt"}})

    names = {f"block.theurgy.{block}": lang[f"block.theurgy.{block}"] for block in BLOCKS + ORES}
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
    for niter in NITERS:
        # `item.theurgy.<niter>` is `Alchemical Niter %s` with a `.source`
        # suffix — expanded like the sulfurs above.
        key = f"item.theurgy.{niter}"
        source = lang.get(f"{key}.source")
        if not isinstance(source, str):
            stem = niter.removeprefix("alchemical_niter_")
            source = " ".join(word.capitalize() for word in stem.split("_"))
        names[key] = lang[key].replace("%s", source)
    for starter in STARTER:
        names[f"item.theurgy.{starter}"] = lang[f"item.theurgy.{starter}"]
    for purified in PURIFIED:
        names[f"item.theurgy.{purified}"] = lang[f"item.theurgy.{purified}"]
    for solute in SOLUTES:
        names[f"item.theurgy.{solute}"] = lang[f"item.theurgy.{solute}"]
    for wire in WIRE:
        names[f"item.theurgy.{wire}"] = lang[f"item.theurgy.{wire}"]
    for rod in RODS:
        names[f"item.theurgy.{rod}"] = lang[f"item.theurgy.{rod}"]
    for name in FILTERS + WAND:
        names[f"item.theurgy.{name}"] = lang[f"item.theurgy.{name}"]
    for icon in JAR_ICONS:
        names[f"item.theurgy.{icon}"] = lang[f"item.theurgy.{icon}"]
    files["assets/theurgy/lang/en_us.json"] = written_json(names)

    # The copper wire: a plain item upstream with its carried flat model,
    # its shaped crafting recipe in the 26.3 dialect, and the two shapeless
    # logistics conversions (item extractor <-> inserter) likewise.
    for wire in WIRE:
        files[f"data/theurgy/horizon/item/{wire}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{wire}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{wire}"}})
    files["data/theurgy/recipe/copper_wire.json"] = written_json(dialect_recipe(wire_recipe))
    for name, document in logistics_shapeless.items():
        document = dict(document)
        document["ingredients"] = [
            ("#" + ingredient["tag"]) if "tag" in ingredient else ingredient["item"]
            for ingredient in document["ingredients"]
        ]
        files[f"data/theurgy/recipe/logistics_item_{name}.json"] = written_json(document)

    # The filters and jar icons (0.2.17): plain items on the gunpowder
    # template with their carried flat models; the filters carry their
    # shaped crafting recipes in the 26.3 dialect. The jar icons have no
    # recipe upstream (dummy render items — see the gate log).
    for name in FILTERS + WAND:
        files[f"data/theurgy/horizon/item/{name}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{name}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{name}"}})
        files[f"data/theurgy/recipe/{name}.json"] = written_json(
            dialect_recipe(filter_recipes[name]))
    for icon in JAR_ICONS:
        files[f"data/theurgy/horizon/item/{icon}.json"] = written_json({
            "template": ITEM_TEMPLATE,
        })
        files[f"assets/theurgy/items/{icon}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{icon}"}})

    # The ores (0.2.15): vanilla-ore templates (the deeperdarker precedent:
    # template class, hardness 3.0/4.5 and the correct-tool gate ride on
    # the template; our own `needs_stone_tool`/`mineable/pickaxe` block
    # tags below carry the jar's), the jar loot tables in the 26.3 form
    # (singular string condition for the silk-touch alternative, the
    # fortune/explosion functions as one `modifier` list, integer rolls,
    # no `bonus_rolls` — vanilla 26.3's own ore tables verbatim in shape),
    # and the worldgen trio: the configured feature flattened to 26.3's
    # `worldgen/feature/` form (no `config` wrapper, plain-string states),
    # the placed feature as shipped, and the `neoforge:add_features`
    # biome modifier (`#minecraft:is_overworld`, `underground_ores`).
    def ore_loot_263(document):
        pool = dict(document["pools"][0])
        pool.pop("bonus_rolls", None)
        pool["rolls"] = 1
        children = []
        for child in pool["entries"][0]["children"]:
            child = dict(child)
            if "conditions" in child:
                # The jar's match_tool silk-touch predicate, kept inline
                # as one typed condition object (the dialect checker's
                # 26.3 form; the engine's match_tool arm reads the
                # enchantments predicate).
                predicate = child.pop("conditions")[0]
                child["condition"] = {"type": predicate["condition"],
                                      "predicate": predicate["predicate"]}
            if "functions" in child:
                functions = child.pop("functions")
                child["modifier"] = [
                    {"type": fn["function"], **{k: v for k, v in fn.items() if k != "function"}}
                    for fn in functions]
            children.append(child)
        pool["entries"] = [{"type": "minecraft:alternatives", "children": children}]
        return {"type": "minecraft:block", "pools": [pool],
                "random_sequence": document.get("random_sequence")}

    for ore in ORES:
        files[f"data/theurgy/horizon/block/{ore}.json"] = written_json({
            "template": ORE_TEMPLATES[ore],
            "properties": {},
            "item": True,
        })
        files[f"assets/theurgy/items/{ore}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:block/{ore}"}})
        files[f"data/theurgy/loot_table/blocks/{ore}.json"] = written_json(ore_loot_263(ore_loot[ore]))
    configured = dict(ore_configured["config"])
    configured["type"] = ore_configured["type"]
    configured["targets"] = [
        {"state": target["state"]["Name"], "target": target["target"]}
        for target in configured["targets"]]
    files["data/theurgy/worldgen/feature/sal_ammoniac_ore.json"] = written_json(configured)
    files["data/theurgy/worldgen/placed_feature/sal_ammoniac_ore.json"] = written_json(ore_placed)
    files["data/theurgy/neoforge/biome_modifier/add_sal_ammoniac_ore.json"] = \
        written_json(ore_biome_modifier)

    # The ores' block tags, from the jar's own tag files (0.2.15): the
    # `c:ores/sal_ammoniac` pair and its `c:ores` parent, the
    # `ores_in_ground` pair, and the two vanilla tags the jar appends to
    # (`mineable/pickaxe` and `needs_stone_tool`, each just the ore tag).
    ore_block_tags = {
        "data/c/tags/block/ores/sal_ammoniac.json": ORES,
        "data/c/tags/block/ores.json": ["#c:ores/sal_ammoniac"],  # replaced below (0.2.16)
        "data/c/tags/block/ores_in_ground/stone.json": ["sal_ammoniac_ore"],
        "data/c/tags/block/ores_in_ground/deepslate.json": ["deepslate_sal_ammoniac_ore"],
        "data/minecraft/tags/block/mineable/pickaxe.json": ["#c:ores/sal_ammoniac"],
        "data/minecraft/tags/block/needs_stone_tool.json": ["#c:ores/sal_ammoniac"],
    }
    for path, members in ore_block_tags.items():
        files[path] = written_json(
            {"values": [m if m.startswith("#") else f"theurgy:{m}" for m in members]})

    # The convention block tags the rods' allowed tags nest (0.2.16):
    # 26.3 ships no `c:` block tags at all, so `c:ores` above would hold
    # only the sal ammoniac nest and no vanilla ore could ever attune a
    # rod. Ship the resolved member lists (every member is a block id;
    # the sal ores ride along in `c:ores` as the nest had them).
    resolved_tags = json.loads(TAGS.read_text())
    for tag in ("ores", "stones", "sandstone/blocks", "obsidians"):
        entry = resolved_tags.get(f"c:{tag}")
        members = entry["members"] if entry and entry["known"] else []
        files[f"data/c/tags/block/{tag}.json"] = written_json({"values": members})

    # The divination rods (0.2.16): items on the gunpowder template with
    # upstream's max damage (the `uses` setting) and a stack size of one,
    # the frame-0 handheld pose, and their shaped crafting recipes in the
    # 26.3 dialect. Two recipe deviations, recorded in notes.md: the four
    # sulfur rods ship as `minecraft:crafting_shaped` (upstream's custom
    # `theurgy:divination_rod` type only stamps the attunement component
    # at assembly, which the port's `item_crafted` hook does instead), and
    # the amethyst rod's result component is dropped for the same reason.
    for rod in RODS:
        # Template stick (not the salts' gunpowder): the timed-use precedents
        # (BHC hearts, coffee cup) are stick-template items, and the engine's
        # synthesized timed use keys on the template item (attempts 37-44
        # of 0.2.16 never started a search on gunpowder).
        # The 40-tick search rides a consumable component (2.0 s, bow
        # animation, no effects): the engine answers a definition's
        # consumable duration on both logical sides, while a Part's
        # use_duration answer never started the use client-side in
        # attempts 37-83 (the use ran with duration 0 and never
        # completed). Recorded deviation in notes.md.
        files[f"data/theurgy/horizon/item/{rod}.json"] = written_json({
            "template": "minecraft:stick",
            "max_stack_size": 1,
            "components": {
                "minecraft:max_damage": ROD_USES[rod],
                "minecraft:consumable": {
                    "consume_seconds": 2.0,
                    "animation": "bow",
                    "sound": "minecraft:item.spyglass.use",
                    "has_consume_particles": False,
                    "on_consume_effects": [],
                },
            },
        })
        files[f"assets/theurgy/items/{rod}.json"] = written_json(
            {"model": {"type": "minecraft:model", "model": f"theurgy:item/{rod}/0"}})
        document = dialect_recipe(rod_recipes[rod])
        if document.get("type") == "theurgy:divination_rod":
            document["type"] = "minecraft:crafting_shaped"
        if rod == "amethyst_divination_rod":
            document["result"] = {k: v for k, v in document["result"].items()
                                  if k != "components"}
        files[f"data/theurgy/recipe/{rod}.json"] = written_json(document)
    # The rods' allowed/disallowed block tags (jar files verbatim, nesting
    # included), and the four sulfur tier tags the sulfur rods' recipes
    # name (the jar's nested family refs verbatim; the resolved flat
    # members stay in `tag_members.json` for the runtime tables).
    for tag, document in rod_block_tags.items():
        files[f"data/theurgy/tags/block/{tag}.json"] = written_json(document)
    for tier, document in sulfur_tier_tags.items():
        files[f"data/theurgy/tags/item/alchemical_sulfurs/{tier}.json"] = \
            written_json(document)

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
    # The nine advancements, the jar's own bytes (no dialect change needed:
    # every trigger is vanilla and every predicate is already 26.3's shape).
    # Each named item must be registered by the package, or the criterion
    # could never pass (dead data).
    for name, raw in advancements.items():
        for criterion in json.loads(raw).get("criteria", {}).values():
            for predicate in criterion.get("conditions", {}).get("items", []) or []:
                named = predicate.get("items")
                for item in ([named] if isinstance(named, str) else named or []):
                    path = item.split(":", 1)[-1]
                    if (f"assets/theurgy/items/{path}.json" not in files
                            and f"data/theurgy/horizon/item/{path}.json" not in files):
                        raise SystemExit(
                            f"advancement {name} names {item}, which the package does not register")
        files[f"data/theurgy/advancement/{name}.json"] = raw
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
