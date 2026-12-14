# Theurgy — port notes (slice 1: calcination)

Ported from **Theurgy 1.78.0** (`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256
`2165c80889e24f30d3351941078247c37de238c59354eaf6bc1bb278af2bc7dd`) for
Minecraft Java 1.21.1 NeoForge, upstream `klikli-dev/theurgy` at tag
`release/v1.21.1-1.78.0` (commit `95c01bbbf9be19b21feea8b1c471e98bccea2a42`).
**MIT code / CC-BY-SA-4.0 assets** — the code is MIT (upstream's `LICENSES/MIT.txt` and the
SPDX headers); the carried assets are **CC-BY-SA-4.0**, because the licence text shipped at
the tag (`LICENSES/CC-BY-4.0.txt`) is the *Attribution-ShareAlike 4.0 International* legal
code and upstream's own README at that tag says so — the `CC-BY-4.0` in `REUSE.toml` and the
jar's `mods.toml` is a label, not terms (see the 2026-11-19 section below and
[`LICENSE-NOTICE.md`](LICENSE-NOTICE.md)). Rank 0 for the code, rank 1 for the share-alike
assets; both publishable. Local-only until the maintainer approves publishing
(ARCHITECTURE.md §8). Pin
**`1d63e0a5`** (`game.rs` `64813cf4…`), mixins **`5a64af93…`** (schema 6).

Status: **ported-partial** — slice 1 (the calcination process: the pyromantic
brazier's burn, the oven's heat-gated progress, all 86 jar recipes, the two
blocks, the five salts and their content) is implemented and verified in game,
distillation (0.2.5, below) adds the mercury distiller, `mercury_shard`
and all 45 jar distillation recipes on the same heat pattern, liquefaction
(0.2.6, below) adds the cauldron, all 358 jar recipes, the 284 sulfurs and the
mod's first fluid (`theurgy:sal_ammoniac`), fermentation (0.2.7, below)
adds the vat, all 286 jar recipes, the 23 niters and fermentation starters —
with no heat at all: the vat processes only while closed — digestion
(0.2.8, below) adds the digestion vat (the same closed, heat-free shape,
but with sized ingredients), all 31 jar recipes and `purified_gold` — and
incubation (0.2.9, below) adds the incubator and its three vessels on a lit
brazier, all 287 jar recipes, recombining one mercury, one salt and one
sulfur from the vessel beside it — reformation (0.2.10, below) adds the
reformation array: source/target/result pedestals linked to a sulfuric flux
emitter fed by a mercury catalyst, all 631 jar recipes and the catalyst's
2 catalysation recipes — and accumulation (0.2.11, below) adds the sal
ammoniac accumulator and all 4 jar recipes, the last process family —
and the sal ammoniac tank (0.2.12, below) completes that family's
topology: the tank below the accumulator, into which the result pushes —
and the caloric flux emitter (0.2.13, below) closes the heat-source gap:
a catalyst-fed emitter keeps a linked oven/distiller/cauldron/incubator
hot within 8 blocks, redstone-gated — and mercurial logistics (0.2.14,
below) joins the tanks and inventories with copper wire: a connection
node and fluid/item extractor and inserter pairs move substance between
any two wired blocks, 5,000 mB or one stack every second — and the sal
ammoniac ores (0.2.15, below) close the apparatus gap: stone and
deepslate ore blocks dropping sal ammoniac crystals (2-5 XP), generated
throughout the overworld — and the divination rods (0.2.16, below) close
the item gap beside them: nine rods that dowse for their attuned block
within 96 blocks.
The gap list below is the rest of the mod.

## Class + tier and the approach

- **Class:** `content`; **tier:** `deep` (`ports/ledger.csv`,
  `ports/_shared/source-map/atm10-sources.csv`). The mod's deep half is its
  GeckoLib apparatus renderers, the flux emitters' networks and the
  divination/divination-rod systems.
- **Approach** (`horizon/docs/modpacks.md`, "Tiers" and "What packs need, and
  what runs today"): a **machines-shaped slice of a deep mod** — two block
  entities with item slots, a server tick, a heat link between two blocks and a
  progress counter — carried content plus the agent port of the process. Nothing
  here is an entity, a dimension or a renderer, so nothing here is built as one.
- **Carry-over vs agent port:** the brazier's models/textures, the salt
  model/texture, the two crafting recipes, the two loot tables and the lang are
  **carried** from the jar; the block declarations, item declarations, blockstates,
  the `c:` tags, the process, the block entities, the clicks and the commands are
  the **agent port** ([`CONTENT.md`](CONTENT.md)).
- **Licence:** code MIT, carried assets CC-BY-SA-4.0 (the text shipped at the tag governs —
  see the 2026-11-19 section) → rank 0 / rank 1, publishable. Ported now because
  it is the rank-0 `content`/`deep` core mod the queue offers (`precheck-mod.py
  theurgy` → `DISPATCHABLE`), the first real alchemy machine chain in the pack,
  and the parent of `theurgy_kubejs`.
- **Why calcination** (`FINDINGS.md`): of the mod's ten processes it is the only
  one that needs no fluid, no second block entity and no item component — one
  block on a heat source, one input, one output, one counter, 86 recipes — and it
  is the first step the mod's own book teaches and the salts incubation consumes.

## What the slice does

- **`theurgy:pyromantic_brazier`** (`minecraft:copper_block` template, declared
  `lit`): one fuel slot; `PyromanticBrazierBlockEntity.tickServer` exactly — burn
  down first (`remainingLitTime -= 1`), then, only when out, load the next item's
  burn time and consume one (a crafting remainder such as a lava bucket's bucket
  replaces it). `lit = remaining > 0`, written to the block state only when it
  changes. One coal/charcoal is **1,600 ticks = 16 calcination crafts**.
- **`theurgy:calcination_oven`** (`copper_block` template, declared `lit`): input
  slot 0, output slot 1; heat is the block **below** being a lit brazier, sampled
  once every **20 game ticks** and cached (`HeatConsumerBehaviour`, including its
  own `lit` write); the progress advances **1 per heated tick**, and at the
  recipe's `time` (**every jar recipe says 100**) the result goes into the output
  and the recipe's `count` is taken from the input. Anything else — cold, no
  input, no recipe, too few items, no room for the whole result — resets the
  progress to 0 (`stopProcessing`).
- **The 86 recipes** (`data/theurgy/recipe/calcination/*.json`, generated into
  `runtime.rs`): 70 by item, 16 by tag. The ratios are the jar's —
  blackstone 1:1, packed ice 1:9, blue ice 1:64, clay 1:4, obsidian 1:2, gems 1:2,
  ores 1:3, ingots 1:2, raw materials 1:1, plant salt **2**:1 creature salt,
  dragon egg 1:5.
- **Clicks** (`TwoSlotItemHandlerBehaviour`): an item goes into the input (onto a
  stack of the same item); an empty hand takes the output first and the input
  second; the brazier takes fuel and gives a stored item back.
- **`/theurgy info <pos>`**, **`/theurgy recipe <item>`**, **`/theurgy recipes`**:
  readouts for players and the harness (upstream has no commands; precedent
  `/charginggadgets info`, `/powah info`).

## Upstream files read (behaviour only; the Rust is a clean-room rewrite)

`src/main/java/com/klikli_dev/theurgy/`:

| File | What it settled |
|---|---|
| `content/recipe/CalcinationRecipe.java` | `DEFAULT_TIME = 100`, `SizedIngredient` + result + time, `matches` by ingredient |
| `content/apparatus/calcinationoven/CalcinationOvenBlockEntity.java`, `…CraftingBehaviour.java`, `…StorageBehaviour.java`, `…CachedCheck.java` | the tick's `(heated, hasInput)`, the two slots, `PreventInsertWrapper`, the output-room rule, `getIngredientCount` |
| `content/behaviour/crafting/CraftingBehaviour.java` | `progress++` per heated tick, reset to 0 otherwise, `extractItem(0, count)`, `insertItemStacked(…, true)` |
| `content/behaviour/heat/HeatConsumerBehaviour.java` | the 20-tick heat cache and the `lit` state write |
| `content/behaviour/itemhandler/TwoSlotItemHandlerBehaviour.java` | output-then-input on an empty hand, insert with the remainder left in hand |
| `content/apparatus/pyromanticbrazier/PyromanticBrazierBlockEntity.java`, `…Block.java` | burn-down-then-refuel, the crafting remainder, the `lit` state, the click |
| `registry/BlockRegistry.java`, `registry/CapabilityRegistry.java` | `strength(1.0f)`, `noOcclusion`, `SoundType.COPPER`, METAL map colour, the brazier's light 14, the brazier's item handler on every side |
| `data/theurgy/recipe/calcination/*.json` (86), `data/theurgy/tags/item/*.json`, `data/theurgy/loot_table/blocks/*`, `assets/theurgy/lang/en_us.json` | every number in the table, the tags and the content |
| `…/modonomicon/books/the_hermetica/entries/apparatus/{calcination_oven,pyromantic_brazier}.json` + the lang text | that the oven sits **on top of** the brazier and that a hopper may feed either |

## Hooks (all stamped; no pending hook is named)

| Hook (API) | Helper | What it does |
|---|---|---|
| `block_entity` (15) | `block_entity.rs` | both blocks get a block entity |
| `block_entity_ticks` (15) | `block_entity_ticks.rs` | both tick on the server |
| `block_entity_container` (16) | `block_entity_container.rs` | oven: input 0 / output 1, fills reach 0, drains take 0 and 1; brazier: one slot both ways |
| `block_entity_tick` (17) | `block_entity_tick.rs` | the oven's heat + progress, the brazier's burn |
| `use_item_on` (13) | `use_on.rs` | insert with an item |
| `right_click_block` (21) | `right_click.rs` | take with an empty hand |
| `register_commands` (8) | `register_commands.rs` | the three `/theurgy` usages |
| `perform_command` (8) | `perform_command.rs` | their bodies |
| `content_root` (raw target) | `embedded_content.rs` | writes the embedded `.hmod` out and appends it to the dev list |

9 injections (8 named hook points + one raw `content_root` target), 2 modules,
**0 unstamped**.

## Pin facts that shaped this slice

1. **`use_item_on` (API 13) does not run for an empty hand** — `Game::use_hand`
   returns before the hook when `held()` is `None` — so upstream's empty-hand take
   lives in `right_click_block` (API 21), which hears every right click on a block.
   Found in game: the first e2e took nothing until the second hook was added.
2. **A programmatic click can deliver two uses in one tick.** `ctl interact`'s
   press and release can both start a use (vanilla's 4-tick use delay makes that
   impossible for a player), so an insert could be undone by the second click's
   empty-hand take. The port records the tick an insert happened in and skips the
   take in that same tick (a deviation, below); the e2e also feeds fuel through
   the container path, which is what the mod's own tooltip says a hopper does.
3. **The engine's item tags answer a native hook** at this pin
   (`native_server_item_in_tag`, API 63, and the server's merged tags), so the
   runtime keeps the jar's tag names and the content declares the `c:` tags 26.3
   lacks; a tag ingredient works in game (e2e phase E2: one diamond → two
   Mineral Salts through `#c:gems`).
4. **A block's block entity may exist on any template** (API 129), so both blocks
   sit on `minecraft:copper_block` — a full cube with no vanilla block entity of
   its own — and keep their own states and entities.
5. **The `heatCache`/`lit` write inside a tick works** (`native_set_block_property`,
   API 18); the block entity survives it.

## Deviations (deliberate, recorded)

1. **One block, not two.** Upstream's oven and brazier are `half=lower|upper`
   2-block structures with the entity in the lower half. The port ships each as a
   single block (as `waystones` did). The furnace-style model of the oven is a
   vanilla placeholder (`minecraft:block/furnace` / `furnace_on`): upstream draws
   it with a GeckoLib block-entity renderer, so its jar block model holds only a
   particle texture. The brazier's model is upstream's own.
2. **No per-state light.** The content schema's `light` is constant, so the
   brazier's lit-light 14 cannot follow `lit`; both blocks declare 0 (as unlit).
3. **The input slot accepts any item.** Upstream's `InputInventory.isItemValid`
   refuses an item no recipe takes; the port lets it in and lets the tick refuse
   to process it. The click hook runs on the client too, where the engine's item
   tags answer `NotServer`, so a tag-gated insert would refuse every gem, ore and
   log on that side.
4. **A same-tick take is skipped after an insert** (pin fact 2). No player can
   click twice in one tick, so this changes nothing in real play.
5. **No tooltips, no GUI, no animation.** Upstream's item/block tooltips (a big
   part of its guidance), its GeckoLib bobbing/ring animations, sounds and
   particles are not carried or written.
6. **`theurgy:alchemical_salt` is named plainly.** Upstream has no lang key for
   the generic salt; the four typed ones are upstream's `%s` template + `.source`
   expanded ("Alchemical Salt Strata", …).
7. **The oven's loot table drops from any state.** Upstream's table drops only
   from `half=lower`, which a single block does not have.

## Gaps (the rest of the mod)

- **The other processes**: none left — all ten shipped (distillation in
  0.2.5, liquefaction in 0.2.6, fermentation in 0.2.7, digestion in 0.2.8,
  incubation in 0.2.9, reformation in 0.2.10 with catalysation's two recipes,
  and accumulation in 0.2.11, below).
- **The other items**:
  jars, filters, ceramic jars. (The nine divination rods shipped in
  0.2.16, below — four generic tiers, the amethyst rod and four
  sulfur-attuned rods; there are no mercury/salt/niter rods in the jar.)
  (The 284 liquefaction sulfurs and the
  generated sal ammoniac bucket shipped in 0.2.6, below; purified gold in 0.2.8;
  mercury crystal registered in 0.2.9 so the mercuries tag holds only
  registered members; sal ammoniac crystal, crystallized water and
  crystallized lava registered in 0.2.11 as accumulation's solutes.)
- **The apparatus not carried**: none left — the sal ammoniac ores
  shipped in 0.2.15 (below). (The five logistics blocks and copper wire
  shipped in 0.2.14, below — the jar registers five logistics blocks,
  not six; see the count correction there. The caloric flux emitter
  shipped in 0.2.13, below.)
  (The three reformation pedestals, the sulfuric emitter and the
  mercury catalyst shipped in 0.2.10, below; the accumulator in 0.2.11,
  below, and the sal ammoniac tank with the tank-below topology in
  0.2.12, below — the 0.2.11 one-tank deviation is fixed there.)
- **Heat beyond the brazier**: the Capability-based heat receiver for
  foreign providers (upstream's `HEAT_PROVIDER` capability; the brazier
  below and the caloric emitter within 8 blocks are the shipped sources).
- **Client half**: GeckoLib renderers (the oven's animated body, the lit rings),
  sounds, particles, the JEI/EMI category pages, Jade, the Hermetica book (100
  Modonomicon pages).
- **Advancements** (9). (The block tags the jar declares for its ores —
  `c:ores/sal_ammoniac`, `c:ores`, `c:ores_in_ground/*`, the appended
  `mineable/pickaxe` and `needs_stone_tool` — shipped with the ores in
  0.2.15, below.)
- **Modded tag members**: only vanilla members exist in 26.3, so a tag ingredient
  cannot match another mod's ingot/ore/log (`#c:ingots` has the four vanilla
  ingots, not Mekanism's).
- **Hoppers pulling from the oven's input** are allowed (upstream's combined
  wrapper allows it too); a hopper can also insert an item the tick will not
  process (deviation 3).

## Verification

| Step | Result | Evidence |
|---|---|---|
| `cargo test` (standalone, red) | `1 passed; 16 failed` — every engine function `unimplemented!` | `ports/_shared/evidence/theurgy/cargo-test-red.log` |
| `cargo test` (standalone, green) | **17 passed; 0 failed** | `…/cargo-test-green.log` |
| `cargo clippy --all-targets -- -D warnings` | exit 0 | `…/cargo-clippy.log` |
| `cargo fmt --check` | clean | run in session |
| `horizon.py stage` | exit 0, `stage_changed: true` | `…/horizon-check.log` (same lease family) |
| `horizon.py check` | `cargo_exit 0`, **0 warnings** | `…/horizon-check.log` |
| `horizon.py test` (embedded) | **17 passed**, 1240 filtered | `…/horizon-test.log` |
| `horizon.py build` (fast) | `cargo_exit 0` | the e2e's own rebuild |
| `cargo horizon-mod build` / `check` | `.hmod` **22,938 B**, SHA-256 `c2d085d69189cb629fd1139495cb32abcc7fbc52e8dcc23a858057a75c2d8318`, 51 entries, "no code: content only" | `…/package-hmod.log` |
| `tools/package.py` (twice) | `.hnmod` **33,517 B**, SHA-256 `9ff2af0fc32aa199021c9bc197627cc6d98f458e378eb2d73be90fd25b523638`, 14 entries, byte-identical on a second run | `…/package-hnmod.log` |
| `cargo horizon-mod check theurgy.hnmod --kind native-mod` | `native-mod`, format `native-1/1d63e0a…/5a64af9…`, for 26.3 | `…/check-native.log` |
| `tools/e2e.sh` (default) | **PASS**, `EXIT:0` — 8 phases: cold control, heat, 1:1 craft, take, 1→9 ratio, `#c:gems` tag 1→2, counted 2→1, stick's 100 ticks | `…/e2e-default.log` |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL**, `EXIT:1` (asserts 8 instead of 9) — the scenario can fail | `…/e2e-selftest.log` |
| `tools/e2e.sh` `EMBEDDED=1 CONTROL=1` | **PASS**, `EXIT:0` with no `--dev-mod`; the control (unusable `.horizon-cache`) has no oven item and the block id is unknown; the written file is byte-identical to `content/theurgy.hmod` | `…/e2e-embedded.log` |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | `logs=3 ok=3 missing-exit=0 bad-exit=0` | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy` | `SKILLS GATE: PASS` | run in session |
| `python3 ports/tools/upstream_ready.py theurgy` | exit 1, **one blocker only**: `status is pending, not ported` — the ledger row is the orchestrator's to write (the brief reserves `ports/ledger.csv`), and every other gate it reads passes: the jar licence is reviewable (MIT, rank 0), `theurgy.hnmod` sits in the port root, `notes.md` has the `Skills:` line, an e2e log ends `PASS` + `EXIT:0`, and `compatibility.json` pins `1d63e0a5…` with `game.rs` `64813cf4…` | run in session |

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Review repairs (PR #637, 2026-11-11)

Review: `ports/_shared/horizon-mods/reviews/pr-637-theurgy.md` (CHANGES_REQUESTED, 2 items).

| Reviewer's item | This job |
|---|---|
| 1. relative link `(klikli-dev/theurgy)` | was already absolute; re-checked |
| 2. "clarify the licensing before presenting the whole project as MIT" — root LICENSE CC-BY-4.0, LICENSE-MIT MIT, LICENSE-NOTICE not saying which files each covers | **fixed**: the allocation now comes from upstream's own `REUSE.toml` (code MIT with `SPDX-License-Identifier: MIT` headers; `src/main/resources/**`, templates and generated resources CC-BY-4.0; the Gradle wrapper Apache-2.0 and not carried). The publish tree's root `LICENSE` is the port's MIT text, `LICENSE-CC-BY-4.0` keeps the asset licence, `LICENSE-NOTICE.md` is the allocation table, and the registry says `license = "MIT AND CC-BY-4.0"` |

Upstream also mislabels `LICENSES/CC-BY-4.0.txt` (it contains the ShareAlike text); the
notice records that and ships the declared Attribution 4.0 legal code instead.

Artifact: `theurgy.hnmod` **51,021 B** `596ae21ac2cd2e0e244f26d12acad3a719d7799f2d37335d01c6edde9a49bf48`
(content `theurgy.hmod` **37,072 B**, licence files included).

## Migration to the SDK format (2026-11-18)

Migrated from the retired `.hnmod` container (Horizon's mod-API merge #16941, launcher
≥ 0.2.70; PR #17992 cleans up the old files) to the flat SDK package at nightly
**`0b14f8acfd97fa2c750e42795249dcc981178ca4`** / mixins
**`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, launcher 0.2.78. This is the port's **first
publication** — there is no closed PR to supersede. The tables above are the 0.1.0 record
(they describe the retired container); everything below is 0.2.0.

**Done in this order:** the old layout was moved into
`../_shared/evidence/theurgy/retired-hnmod-0.1.0/` **before** the first
`cargo horizon-mod build` (the tool refuses a root holding retired package paths), then
`src/runtime.rs` was copied with `cp` and proved with `cmp` + `sha256sum`, `cargo test` ran on
the new crate **before any glue existed** (17 passed), and only then were `src/lib.rs` and
`src/support.rs` written.

### File map

| Old `.hnmod` layout | New SDK package |
|---|---|
| `horizon-mixin.toml` (`[mod]`, `[compatibility]`, 2 `[[module]]`, 9 `[[injection]]`) | `horizon-mod.toml` (id/name/version/api/side/capabilities + `[native]` game/horizon/mixins) |
| `Cargo.toml` (`[lib] path = "mixins/theurgy/runtime.rs"`, `[workspace]`) | `Cargo.toml` (one dependency: `horizon-mod-api` from `.horizon/sdk/`) |
| `mixins/theurgy/runtime.rs` (module + crate lib) | `src/runtime.rs` — **byte-identical**, `pub mod runtime;` at the crate root |
| `mixins/theurgy/support.rs` (`theurgy_state` module, 552 lines) | `src/support.rs` (the ticks, the clicks, the readouts) |
| 9 per-hook helper `.rs` files | methods of `impl Hooks` or of a Part, or a `Registrar` call (table below) |
| `content/` (`assets/`, `data/`, its own `horizon-mod.toml`, `theurgy.hmod`) | package root: `assets/`, `data/` — the content half of the same `.hmod` |
| `mixins/theurgy/data/theurgy-content.hmod` + `embedded_content.rs` (the AE2 write-out) | **gone**: code and content are one package, so there is nothing to embed |
| `compatibility.json`, `rust-toolchain.toml`, `horizon-native.json` | **gone**: `[native]` in `horizon-mod.toml` is the pin; the launcher's toolchain builds |
| `tools/horizon.py` (stage/check/test/build), `tools/package.py`/`package.sh`, `tools/notice.py`, `PLAN.md` | **gone** (moved to the evidence folder); the SDK ladder is `cargo test` + `cargo horizon-mod build/check/fits` |
| `theurgy.hnmod` (51,021 B) + `content/theurgy.hmod` (31,738 B) | `theurgy.hmod` one file (60,047 B, 61 entries) |

**Kept and updated:** `tools/gen_recipes.py` (now writes `src/runtime.rs`),
`tools/assemble_content.py` (now writes `assets/` + `data/` at the package root and no longer
writes a content-only manifest), `tools/parse_info.py` (docstring path), `tools/e2e.sh`,
`FINDINGS.md`, `CONTENT.md`, `README.md` (rewritten for the flat package), `AGENTS.md`,
`LICENSE*`, this file.

**Retired into evidence:** `mixins/`, `theurgy.hnmod`,
`content/horizon-mod.toml`, `content/theurgy.hmod`, `content/target/`, `compatibility.json`,
`rust-toolchain.toml`, `Cargo.lock`, `PLAN.md`, `tools/horizon.py`, `tools/package.py`,
`tools/package.sh`, `tools/notice.py` — all under
`../_shared/evidence/theurgy/retired-hnmod-0.1.0/`.

### Helper → hook table

| Old `[[injection]]` / helper | New place | Mapping notes |
|---|---|---|
| `[[module]] runtime` (`theurgy`) | `pub mod runtime` | the file is byte-identical; `cargo test` runs its 17 tests |
| `[[module]] state` (`theurgy_state`) | `pub mod support` | the game-side glue, now Part host calls |
| `block_entity` (`block_entity.rs`) | `BlockEntityPart::block_entity` on `Oven`/`Brazier` | upstream created an empty compound; a declared type starts with one, and the Part answers `Some(Compound::new())` |
| `block_entity_ticks` (`block_entity_ticks.rs`) | `BlockEntityPart::block_entity_ticks` | `event.ticks = true` on each Part |
| `block_entity_container` (`block_entity_container.rs`, built a `ModContainer`) | `Registrar::block_container(&block, …)` in `Hooks::register` | a declaration, not a hook: oven 2 slots (fill input 0, drain 0 and 1), brazier 1 slot both ways |
| `block_entity_tick` (`block_entity_tick.rs`, bindings `game`/`pos`/`entity`) | `BlockEntityPart::block_entity_tick` | `event.pos`, `event.entity.nbt`/`.items` (the checked view, saved because the reply stays `Changed`) |
| `use_item_on` (`use_on.rs`) | `BlockPart::use_item_on` | insert from the hand through `ItemPlace::PlayerHand` in a transaction with `set_item_slot` |
| `right_click_block` (`right_click.rs`, the empty hand) | `BlockPart::use_without_item` | the retired pin needed `right_click_block` only because API 13's `use_item_on` never runs for an empty hand; the SDK has the empty-hand method, so the take is where upstream puts it |
| `register_commands` (`register_commands.rs`) | `Hooks::register_commands` (`RegisterCommandsEvent.commands`) | same three usages |
| `perform_command` (`perform_command.rs`, string words) | `Hooks::run_mod_command` (`CommandInvocation`) | typed arguments: `<pos:block_pos>` → `BlockPos([i32;3])`, `<item:item>` → `Item(ItemStack)`; `Flow::Cancel` = handled; the readout text is byte-identical |
| `embedded-content` (`content_root` HEAD) | **none** | one flat `.hmod` carries `assets/` + `data/` itself |

Host calls that replaced the pin's `Game` helpers: `game.native_block(pos)` →
`level.block(host, pos).id(host)`; `game.native_block_property` →
`level.block_property(host, pos, key)`; `game.native_set_block_property` →
`host.set_block_property(pos, key, value)`; `game.world.game_time` →
`level.game_time(host)`; `game.native_server_item_in_tag` →
`host.tags().key(..)` + `Tags::is_in_tag`; `providers.burn_time` →
`host.item_burn_time(item)`; `items().get(..).remainder` →
`host.item_crafting_remainder(stack)`; `native_take_items` + `native_give_stack` →
`ItemPlace::PlayerHand::{extract,insert}` and `PlayerRef::give_stack`; `native_feedback` →
`host.commands().feedback(Text::literal(..))`; `native_with_mod_block_entity` →
`host.block_entity(level, pos)` → `item_slot` / `set_item_slot`.

### Manifest mapping

- identity: `id = "theurgy"` (also the resource namespace), `name`, `version = "0.2.0"`
  (the port's version, not upstream's 1.78.0), `license = "MIT AND CC-BY-4.0"` in
  `Cargo.toml`, `authors = ["klikli-dev (upstream)", "Horizon native mod contributors"]`.
- `api = "0.2"` (exact), `side = "both"` (an integrated server belongs to the client
  installation), `capabilities = ["registries"]` (the schema's one value; this package does
  declare blocks, items and block entity types).
- `[native] game = "26.3"`, `horizon = "0b14f8a…"`, `mixins = "e59da90…"` replace
  `[compatibility] horizon_revision` and the bundle's mixins revision.
- `[mod] priority = 100` and the plan's two modules are gone; nothing in this slice needed
  ordering (`#[listener(priority = …)]` is the new lever).

### Build and verify (measured 2026-11-18)

Every command ran in a `ports/tools/build-slot.sh` lease with `BUILD_LOCAL=1` (job
`theurgy-sdk`; steps `test`, `lint`, `fmt`, `build`, `check`), directly in the port —
`build-slot.sh` speaks the retired `tools/horizon.py` and is used here as the slot guard, not
as the driver. `CARGO_INCREMENTAL=0`, no `--target-dir`.

| Step | Command | Result | Evidence |
|---|---|---|---|
| Runtime tests, before any glue | `cargo test --offline` with only `src/runtime.rs` wired | **17 passed**, 0 failed | `evidence/sdk-test-runtime-only.log` |
| Glue's first run (red) | same, with the helpers as `todo!()` | **18 passed; 5 failed** — `not yet implemented` | `evidence/sdk-test-glue-red.log` |
| Runtime + glue | `cargo test --offline` | **23 passed**, 0 failed (17 runtime + 6 glue) | `evidence/sdk-test.log` |
| Lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings | `evidence/sdk-clippy.log` |
| Format | `cargo fmt --check` | clean; `src/runtime.rs` unchanged by `cargo fmt` (same sha256 before/after) | run in session |
| Package | `rm -f Cargo.lock && cargo horizon-mod build` | `target/horizon-mod/theurgy.hmod`, exit 0 | `evidence/sdk-build.log` |
| Reproducible | the same command a second time | same **60,047 B**, same sha256 `bab2b93c…` | `evidence/sdk-build-second.log` |
| Registry check | `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.0 (native-mod, format native-1/0b14f8ac…/e59da909…, for 26.3)`, **60,047 B**, sha256 `bab2b93c…`, **exit 0** | `evidence/sdk-check.log` |
| Fits the pinned build | `cargo horizon-mod fits theurgy.hmod --build nightly` | `0b14f8a  made for`, exit 0 | `evidence/sdk-fits.log` |
| `runtime.rs` untouched | `cmp` against the retired file **and** `unzip -p theurgy.hmod src/runtime.rs \| sha256sum` | `15d3ab29…3ae7` both, byte for byte | session |
| Carried content | every `assets/`+`data/` entry against the retired 0.1.0 build | **50 files, 0 differ, 0 missing** | `evidence/sdk-runtime-carry.log` |
| What it uses | `unzip -p theurgy.hmod uses.json` | 346 entries: 24 hook, 39 method, 28 trait, 167 type, 78 handle, 5 part, 2 macro, 2 fn, 1 capability | `evidence/sdk-uses.json`, `evidence/sdk-uses-summary.txt` |

`check` output:

```
theurgy 0.2.0 (native-mod, format native-1/0b14f8acfd97fa2c750e42795249dcc981178ca4/e59da9094f0c2fdda6c627fe9eff22dec6a906f0, for 26.3)
  60047 bytes, SHA-256 bab2b93cf4c96a89d037003f665614ba9019d2d1cc18edaeedbdedf1ec2b9cf8, unsigned
```

The artifact is **60,047 B**, sha256 `bab2b93cf4c96a89d037003f665614ba9019d2d1cc18edaeedbdedf1ec2b9cf8`, 61
entries, reproduced byte for byte by a second build of the final tree. (The packer takes
`horizon-mod.toml`, `Cargo.toml`, `LICENSE*`, `README.md`, `assets/`, `data/`, `src/` and the
generated `uses.json`; this `notes.md`, `AGENTS.md`, `FINDINGS.md` and `CONTENT.md` are not
packed, which is why editing them does not change the artifact.)

### Gaps after the migration

1. **No in-game run at `0b14f8a`.** `horizon-launcher` is not installed here and no game
   binary exists at this build (the shared binaries are at `1d63e0a5`/`41f822b6`). The
   behaviour claims are the *mapping* (each retired hook to a typed method/Part at the same
   vanilla call site), the type-checked glue against the pinned SDK API crate, the package
   check, and the carried rules — not a gameplay run. The 0.1.0 run stands as the behaviour's
   evidence (`evidence/e2e-default.log`, `e2e-selftest.log`); `tools/e2e.sh` is updated for a
   launcher-built game and must be run before the port claims `ported` at this pin.
2. **The same-tick take guard is a deviation that survives.** A programmatic click
   (`ctl interact`) can deliver an insert and then an empty-hand use in the same tick; the
   port skips a take in the tick an insert happened in, as 0.1.0 did. No player can click
   twice in one tick (vanilla's 4-tick use delay).
3. **No logger.** The SDK has no `log` bridge for a port; the retired `embedded_content.rs`
   was the only place that logged (`log::warn!` for an unwritable cache) and it has no
   successor, because the package no longer writes a cache file.
4. **`theurgy recipe <item>` now carries an item, not a word.** The argument is the SDK's
   typed `item` argument, so a component-bearing stack resolves to its item id; the answer
   text is unchanged.
5. **A right click no longer reaches the port from other blocks.** `right_click_block` heard
   every right click in the level; the Part hears only its own block's states, which is the
   correct semantics (and drops nothing the slice used).
6. **A block-entity tick's chunk is dirtied every tick** (the reply stays `Changed`, as the
   payload is always written), including an idle oven/brazier. Vanilla furnaces behave the
   same way while lit; an idle machine re-saving each tick is a recorded cost, not a
   behaviour change.
7. **Block entity type ids are `theurgy:calcination_oven` / `theurgy:pyromantic_brazier`.**
   The retired hook matched the *block* id; the Part is attached to the declared type, and the
   readout compares the type id. A save from 0.1.0 has the same block ids and a fresh (empty)
   compound either way.
8. **`/theurgy info` on a *vanilla* block entity names its type.** 0.1.0 printed
   `[..] is not a mod block entity.`; the SDK readout prints
   `[..] is a minecraft:chest, not a Theurgy apparatus.` The two lines the e2e parses (the
   oven's and the brazier's) are byte-identical, and `tools/parse_info.py` answers `ok=0` for
   both, so the harness is unaffected.

### Traps this migration cost

1. **The packer chooses the root documents.** `README.md` and `LICENSE*` are packed,
   `notes.md`/`AGENTS.md`/`FINDINGS.md`/`CONTENT.md`/`tools/` are not — so a note written
   after the build does not change the artifact, but a `README.md` edit does, and the
   recorded sha must be the one of the final tree. Rebuild after every packed change (the
   README rewrite moved it 59,769 → 59,865 B; the empty-hand guard moved it on to 60,047 B)
   and build twice to prove determinism.
2. **`Ok(())` inside `host.transaction` does not infer the error type** (`E0282`, “type
   annotations needed for `Result<(), _>`”). Write `Ok::<(), ()>(())` in the two closures
   whose only failure is an explicit `Err(())`.
3. **Clippy wants `?` over `let Some(x) = y else { return None }`** in a function returning
   `Option` (`clippy::question_mark`, `-D warnings`), even inside an `if` whose other arm
   returns: `let stored = stored?;`.
4. **`BlockEntityPart` is a supertrait pair and needs a declared type.** Both `impl BlockPart`
   and `impl BlockEntityPart` on the same type, and `r.block_entity_type("<path>").blocks(..).build()`
   *before* `r.block_entity_part(..)` — which returns `Result` (`unused_must_use` otherwise).
5. **There is no `item_in_tag`.** The replacement for `native_server_item_in_tag` is
   `host.tags().key(&Identifier::parse(tag))` plus `Tags::is_in_tag(item_key, tag_key)`;
   `Identifier::parse` accepts `c:gems` and defaults the namespace.
6. **`ItemStack` has getters and setters, not a public `count` field**, and `ItemStack::new`
   is fallible: `stack.count()`, `stack.set_count(n)` (returns `Result`), `ItemStack::new(key,
   n) -> Option`, `ItemStack::of(key)`.
7. **A block-entity tick has no level.** `level_in_place(host)` (the level whose block
   entities tick) is needed for the heat read, `game_time` and the `lit` write.
8. **The property write is on the host, the read on the level.** `level.block_property(host,
   pos, key)` reads; `host.set_block_property(pos, key, value)` writes and **keeps** the block
   entity (`LevelRef::set_block` would drop it).
9. **`cargo fmt` (never `--all`) is safe for `runtime.rs` only because it is already
   formatted:** verified with sha256 before and after. `--all` would format the fetched SDK,
   a sibling path dependency.
10. **The generated `uses.json` is the honest summary of the glue**, not the hook list you
    think you wrote: it names `Hooks::blocks`/`Hooks::items`/`Hooks::command` (the collection
    hooks the Parts' traits bring in) beside the twelve hooks the port really implements.
11. **`use_without_item` is also the *fall-through* for a held item.** `BlockState.useItemOn`
    returning `TRY_WITH_EMPTY_HAND` (the default) runs `useWithoutItem` **with the item still
    in the hand**, so the empty-hand take must re-check `click.stack` or a refused item takes
    the output instead of staying. The retired pin checked `game.held()` in
    `right_click_block` for the same reason; the port keeps the guard in `take_from`.
12. **The 0.1.0 content build is the right baseline for the carry check.** Comparing
    `assets/`+`data/` against `retired-hnmod-0.1.0/content-theurgy.hmod` (not against the
    working tree you just moved) is what proves the 50 carried files are unchanged; comparing
    the same directory with itself would prove nothing.

### Changelog for the first publication

> **First publication** — there is no earlier PR for `theurgy` to supersede. This is one flat
> SDK package (`api = "0.2"`, version 0.2.0, `[native]` pinned to Horizon `0b14f8a…` and
> mixins `e59da90…`) that carries both the content (`assets/`, `data/`) and the code
> (`src/`), so the retired `.hnmod` container, the `content_root` embedded-content injection
> and the plan/injection schema are gone. What changed for `api = "0.2"`: the nine `.hnmod`
> injections are typed Parts and host calls — `BlockEntityPart` on the two declared block
> entity types for the entity, its server tick and the 20-tick heat sample; `Registrar::
> block_container` for the oven's two slots and the brazier's one; `BlockPart::use_item_on`
> for an item and `use_without_item` for the empty hand (which the old pin routed through
> `right_click_block`); `Hooks::register_commands`/`run_mod_command` for the three
> `/theurgy` readouts, now with typed `block_pos` and `item` arguments. The hand now moves
> through `ItemPlace::PlayerHand` in a transaction with the block entity's slot, the block's
> `lit` is written with `set_block_property` (which keeps the block entity), and the reads use
> `LevelRef`/`BlockEntityRef`/`Tags` handles. `src/runtime.rs` and its 17 tests are
> **byte-identical** to the retired bundle's, the 86 recipes and all 50 content files are
> carried unchanged, and the artifact is 60,047 B, sha256
> `bab2b93cf4c96a89d037003f665614ba9019d2d1cc18edaeedbdedf1ec2b9cf8`.

## Review fixes (2026-11-18)

`var/review-all/1253-theurgy.md`, findings 1–2 fixed and 3 verified; version **0.2.1**
(61,660 B, sha256 `215974404b1c2edd51cba2dc7e9447151faaa9dfb0d377482087bcc63528ea4f`).

- **Brazier converts the stored fuel into the held type (src/support.rs:352).** An insert with a
  different fuel in the slot rebuilt the stack as `ItemStack::new(held.item(), old + moved)`.
  Now only the same item *and* components merges (`runtime::fuel_merges` plus
  `same_components`); a different stack refuses the click, and the merged stack starts from the
  stored stack (its components preserved), not from the held item id. Tests:
  `only_the_same_fuel_merges_in_the_brazier`.
- **Diagnostic disclosure (src/support.rs:106, :455–471).** `/theurgy info` read an apparatus's
  input/output/fuel and counts at any loaded coordinates. It now needs an operator (permission
  ≥ 2) or a player in the same level within 8 blocks; any other caller gets a generic refusal.
  Rule: `runtime::may_inspect`, pinned by
  `a_readout_needs_an_operator_reach_or_the_same_level`.
- **Licence (mods/theurgy.toml:26) — *superseded on 2026-11-19, see the section below*.** This job
  read only `REUSE.toml`'s label and shipped the CC BY 4.0 text; the next section proves that the
  text and README at the tag both say ShareAlike, so the assets are CC-BY-SA-4.0.
- **The in-game leg found a load refusal:** `r.block_part(oven, Oven)` plus
  `r.block_entity_part(oven_type, Oven)` attached one Part twice, and the game refused the
  package (`… is attached to theurgy:calcination_oven twice`). A block-entity Part is also the
  block's Part at this pin, so the two `block_part` calls are gone; the game loads "content from
  1 mod(s)" and every e2e step passes.

Ladder: `cargo test` 25 passed; `cargo clippy --all-targets -- -D warnings` exit 0;
`cargo fmt --check` clean; `cargo horizon-mod build` twice byte-identical; `check` exit 0 and
`fits --build 0b14f8a` exit 0. In-game: `PASS` + `EXIT:0`
(`ports/_shared/evidence/theurgy-e2e/e2e-launcher.log`); `GAME=$CONTROL_GAME` → `FAIL`
(`Unknown block type 'theurgy:pyromantic_brazier'`) + `EXIT:1`.

## Licence correction (2026-11-19) — the assets are CC-BY-SA-4.0; version 0.2.2

The reviewer of #1253 was right, and the evidence is stronger than the `REUSE.toml` line alone.
At the carried tag `release/v1.21.1-1.78.0` (commit `95c01bbb`, 2026-10-06) **two upstream documents
say ShareAlike**:

| Document | Says |
|---|---|
| `LICENSES/CC-BY-4.0.txt` — the licence **text** shipped for the assets (20,137 B) | **CC-BY-SA-4.0**: line 1 `Attribution-ShareAlike 4.0 International`; "The License Elements of this Public License are Attribution and ShareAlike"; Section 3(b) `ShareAlike.` |
| `README.md` §Licensing, line 61 | **CC-BY-SA-4.0**: "Assets are licensed under the CC-BY-SA-4.0 license, view [LICENSES/CC-BY-SA-4.0](./LICENSES/CC-BY-4.0.txt)." |

Only the **labels** — `REUSE.toml`'s `SPDX-License-Identifier = "CC-BY-4.0"` and the jar's
`mods.toml` string — say CC-BY-4.0. A label names a licence; the text it names supplies the terms,
and here the text and the author's own README both say ShareAlike. **The assets are CC-BY-SA-4.0;
the code stays MIT.** The counter-check that this is not a stray word: the genuine CC BY 4.0 text
(18,657 B, the file 0.2.1 shipped) has **0** "ShareAlike" occurrences and no Section 3(b), while the
tag's file has **5** (lines 1, 57, 62, 111, 273) and the whole Section 3(b) obligation.

**Upstream changed it after the release.** Commit `43a2d99cde46` on `version/1.21.1`
(2026-11-16, "chore: fix licensing info inconsistency") replaced the ShareAlike text with the CC BY
4.0 text (+102 −373) and changed the README line to match. It postdates 1.78.0 by six weeks, so it
does not rewrite what the release shipped; and because ShareAlike *adds* an obligation rather than
removing one, complying with it cannot breach the CC-BY-4.0 label either. A later slice re-cut from a
jar built after 2026-11-16 can declare `CC-BY-4.0` if its own artefact says so — recorded here so
nobody re-derives it. Full evidence (URLs, statuses, quoted clauses, commit diffs):
`var/licence-theurgy.md` in the campaign root.

### What changed in the package

| File | Change |
|---|---|
| `LICENSE-CC-BY-4.0` (18,657 B, the genuine BY text) | **removed** — it is not the text upstream ships for this release |
| `LICENSE-CC-BY-SA-4.0` | **added**, the tag's `LICENSES/CC-BY-4.0.txt` bytes verbatim (20,137 B, SHA-256 `5e436ff8…`), under the licence's real name |
| `LICENSE-NOTICE.md` | rewritten: the allocation table, the two-documents evidence, the share-alike obligation, and the attribution (`© 2024 klikli-dev`; the brazier textures additionally `© 2026 quequn07-sys`, per upstream's later per-file `REUSE.toml`) |
| `Cargo.toml` | `license = "MIT"` — one SPDX expression, the crate's own code; the asset licence is documented in the notice. `version = "0.2.2"` |
| `horizon-mod.toml` | the licence comment states code MIT / assets CC-BY-SA-4.0 and which document governs; `version = "0.2.2"` |
| `README.md`, `FINDINGS.md`, `CONTENT.md` | the same split, so no port document still claims `MIT AND CC-BY-4.0` |

The registry entry should read **`license = "MIT AND CC-BY-SA-4.0"`** (the entry is the
orchestrator's to edit). `MOD-POLICY.md` requires the entry's licence to be the one in the source
repository, and that is what the repository now says.

### A licence change must not change behaviour — it did not

`src/` is byte-identical before and after this job:
`src/lib.rs` `610c9acc…`, `src/runtime.rs` `0d88a37d…`, `src/support.rs` `555ddb45…`
(the same hashes as the 0.2.1 tree). Only licence text, comments, `README.md` and the two version
fields moved; the packed `src/` entries are unchanged, so the package's behaviour is the 0.2.1
behaviour.

### Verification (0.2.2)

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **25 passed**, 0 failed | `ports/_shared/evidence/theurgy/sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings | `…/sdk-clippy.log` |
| `cargo fmt --check` | clean | `…/sdk-fmt.log` |
| `cargo horizon-mod build`, twice | **63,679 B**, SHA-256 `5fe7edbdcb7cc45065727761656a261d646282c8155c8587d3a5d94d588cbc7a`, `cmp` identical | `…/sdk-build.log`, `…/sdk-build-second.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.2 (native-mod, format native-1/0b14f8ac…/e59da909…, for 26.3)`, 63,679 B, exit 0 | `…/sdk-check.log` |
| `cargo horizon-mod fits theurgy.hmod --build 0b14f8a` | `0b14f8a  made for`, exit 0 | `…/sdk-fits.log` |
| `python3 ports/tools/verify-sdk-package.py theurgy` | **1/1**, every check ok (runtime byte-identical `0d88a37d…`, 61 entries, no packed `Cargo.lock`) | run in session |
| in-game leg | **PASS** + `EXIT:0`, control leg inside the same run ("without the package: no oven item, the block stayed minecraft:air") | `ports/_shared/evidence/theurgy-e2e/e2e-launcher.log` |
| control (the same Nightly, no package) | **FAIL** + `EXIT:1` (`Unknown item 'theurgy:calcination_oven'`, `Unknown block type 'theurgy:pyromantic_brazier'`) | `…/e2e-launcher-control.log` |
| `python3 ports/tools/check-e2e-logs.py theurgy-e2e --strict` | `logs=2 ok=2 missing-exit=0 bad-exit=0`, exit 0 | run in session |

The packed licence files are the four `LICENSE*` entries (`LICENSE`, `LICENSE-MIT`,
`LICENSE-CC-BY-SA-4.0`, `LICENSE-NOTICE.md`); the package grew from 61,660 B to 63,679 B because the
ShareAlike text is 20,137 B where the BY text was 18,657 B, plus the longer notice.

Skills: superpowers/using-superpowers,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices

## 26.3 dialect sweep (2026-11-21) — carried recipes and loot tables, proven in game (0.2.3)

The shared checker `ports/tools/check_261_dialect.py` (generalised from `ports/modularrouters/tools/data_shape.py`
and `ports/createaddition/tools/data_shape.py`) found the 1.21.1 forms still in the package that had shipped
at **0.2.2**; `cargo horizon-mod check`, `fits` and every unit test had passed on them, and the content
was dead in game (a recipe returns nothing; a block drops empty).

| Family | Files | 1.21.1 form that shipped | 26.3 form |
|---|---|---|---|
| recipe ingredients | 2 (`calcination_oven`, `pyromantic_brazier`): `{"tag": …}` (`c:storage_blocks/copper`, `c:ingots/iron`, `c:stones`) in `key` | `{"item": "…"}` / `{"tag": "…"}` | `"minecraft:…"` / `"#c:…"` |
| loot pools | 2 (`calcination_oven`, `pyromantic_brazier`): already singular-conditioned, but with `bonus_rolls` and `"rolls": 1.0` | `"conditions": [ … ]`, `bonus_rolls`, `"rolls": 1.0` | one `"condition": {"type": "minecraft:…"}`, no `bonus_rolls`, `"rolls": 1` |

Both loot tables dropped correctly before the sweep (their condition was singular); only the pool fields were normalised, and the loot phase reports n/a because neither table was in the array form.

**Red, kept:** `ports/_shared/evidence/theurgy/dialect-check-red.log` — the checker exits 1 on the pre-fix
package itself (`dialect-prefix-0.2.2.hmod`, 0.2.2, kept in the same folder), naming every file.
A reconstructed fixture carrying all three loot shapes plus a `requires_tool` block with no mineable tag is
red too (`../../morered/dialect-check-fixture-red.log`). The checker's `--selftest` fails when any shape is
accepted.

  `recipe calcination_oven.json: crafting_shaped -> {"count": 1, "item": "theurgy:calcination_oven", "slot": 200}`; `the result reached the inventory (1 theurgy:calcination_oven), the grid emptied, and minecraft:copper_block was consumed`

  `n/a: this port's loot tables were already in the 26.3 form`

The in-game leg is `tools/e2e-dialect.sh` (`ports/_shared/evidence/theurgy/e2e-dialect.log`): `PASS` + `EXIT:0`,
and `SELFTEST=1` inverts the expectation and ends `FAIL` + `EXIT:1` (`e2e-dialect-selftest.log`).
`check-e2e-logs.py theurgy --strict` exits 0.

**Ladder** (all in `build-slot.sh` leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL=1`):

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **25 passed**, 0 failed (`dialect-test.log`) |
| package | `rm -f Cargo.lock && cargo horizon-mod build` (twice) | built against **0a875da** (re-pinned from 0b14f8a), second build `cmp`-identical (`dialect-build-1.log`, `dialect-build-2.log`) |
| registry check | `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.3 (native-mod, format native-1/0a875da…/e59da90…, for 26.3)`, **63,629 B**, sha256 `9e2d1543215a…` (`dialect-check.log`) |
| fits the pin | `cargo horizon-mod fits theurgy.hmod --build 0a875da` | `0a875da  made for`, exit 0 (`dialect-fits-0a875da.log`) |
| fits the previous build | `… --build 0b14f8a` | `does not fit`, exit 1 (`dialect-fits-0b14f8a.log`) |
| the gate | `python3 ports/tools/verify-sdk-package.py theurgy` | **1/1** (`dialect-gate.log`) |

Package 0.2.3: **63,629 B**, SHA-256 `9e2d1543215a32116a2ecc7f435da10390498f2c986657ce030ddeb849f33805`.

Skills: superpowers/using-superpowers,systematic-debugging,test-driven-development,verification-before-completion; BeautifulRust/none (no Rust change)

## Re-pin to `11cd443` and Mininaut PR #1 triage (0.2.4, 2026-12-10)

The port is re-cut to the campaign pin Horizon **`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`** +
mixins `e59da9094f0c2fdda6c627fe9eff22dec6a906f0` (`horizon-mod.toml`), version **0.2.4**. No Rust
changed (`src/runtime.rs` byte-identical, 25 tests). Two content/harness changes ride along:

- **Lit-brazier light (adopted from PR #1):** deviation 2 above said the lit light 14 could not
  follow `lit`. At `11cd443` the content schema has per-state light
  (`crates/horizon-client/src/mod_content/light_rows.rs:2`, `state_light` over `properties.light`),
  so `data/theurgy/horizon/block/pyromantic_brazier.json` now declares
  `"state_light": {"properties": ["lit"], "values": {"true": 14}, "default": 0}` and drops the
  constant `"light": 0`. The block registers and lights in game (e2e phases C/G read `lit=true`
  on the rebuilt package).
- **e2e verdict placement:** `tools/e2e.sh` now repeats its `PASS:`/`FAIL:` verdict in `cleanup`
  before `EXIT:<status>` (`VERDICT` variable), because `fail` dumps game logs after the verdict
  and `check-slice.py` reads the verdict from the log tail. No assertion changed.

**Mininaut PR #1 (`AdLf0208/theurgy` "Full port", head `e2b30b02…`) was triaged and NOT merged.**
Full evidence: `var/migration/theurgy-contribution-review.md`. In short: the PR is a complete
second rewrite (from `ReenkyPig-Studio/theurgy-horizon`, upstream Theurgy 1.120.1), not a delta on
this port — 3,609 files vs this port's 75, 21,109 lines of Rust, a 5.7 MB package. Tested in a
scratch tree at `11cd443` it **compiles, passes its 152 unit tests, and passes `check`/`fits`**
(`evidence/theurgy/pr-repin-build.log`, `pr-repin-lint.log`), so its code is not the blocker.
It is not merged because, as authored: it pins the retired `0a875da` (assets 404);
it mislabels the assets' licence — its `LICENSES/CC-BY-4.0.txt` is byte-identical to the
20,137 B Attribution-ShareAlike text (5 "ShareAlike" hits, line 1) while `LICENSE-NOTICE.md:5,11`
claims CC-BY-4.0, the same defect 0.2.2 corrected here; its own `RECEIPT.md:20,25,72` says
clippy/fmt were not run and the 34 scenario suites were **not re-run on the final bytes** (and
measured here: clippy `-D warnings` fails with 23 lib / 26 test errors, `cargo fmt --check`
reports 484 diff hunks in 30 files — `evidence/theurgy/pr-repin-lint.log`, `pr-repin-fmt.log`);
no scenario suite (`*.mjs`) ships in the tree, so the 34/34 claim is not reproducible from it;
and `notes.md:648` carries a Russian gaps table, against the campaign's English-only rule.
Adopting it would also replace this port's proven single-block calcination behaviour with
double-high halves and drop the generic `theurgy:alchemical_salt` item this port registers.
The one sound, small delta — per-state light — is adopted above. Smallest author fixes are
listed in the review doc.

### Verification (0.2.4, pin `11cd443`)

All in `build-slot.sh` leases, `CARGO_INCREMENTAL=0`, `BUILD_LOCAL=1` for the ladder;
in-game legs via `ports/tools/launcher-game.sh run theurgy` (slot e2e step).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **25 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/repin-11cd443/sdk-ladder2.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | exit 0, `CLIPPY_EXIT:0` | same |
| `cargo fmt --check` | clean, `FMT_EXIT:0` | same |
| `cargo horizon-mod build` (twice) | byte-identical (`cmp`), `BUILD1_EXIT:0` / `BUILD2_EXIT:0` | `evidence/theurgy/repin-11cd443/sdk-package2.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.4 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **63,680 B**, SHA-256 `78689a8154d4aeba1c23f89b578ad4568200be1d1dbf186c9c5bdb350f8378a9`, exit 0 | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, exit 0 | same |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — cold/heat/craft/take/ratio/tag/count/fuel phases on the `state_light` package | `evidence/theurgy/repin-11cd443/e2e-repin-default.log` |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`) — the scenario can fail | `evidence/theurgy/repin-11cd443/e2e-repin-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | `logs=7 ok=7 missing-exit=0 bad-exit=0`, exit 0 | run in session |

Package 0.2.4: **63,680 B**, SHA-256 `78689a8154d4aeba1c23f89b578ad4568200be1d1dbf186c9c5bdb350f8378a9`
(delivered at `ports/theurgy/theurgy.hmod`; the earlier same-day 0.2.4 build at this pin was
63,653 B `16318be9…`, superseded by the `state_light` change).

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-review,rust-port

## Distillation (0.2.5, 2026-12-10)

The mercury distiller: the oven's sibling shape (one input slot, one output
slot, heat sampled from the lit brazier below every 20 ticks, 100-tick craft,
output-then-input on an empty hand) with the jar's **45 distillation recipes**
(`data/theurgy/recipe/distillation/*.json` in
`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256 `2165c808…2bc7dd`), all
producing `theurgy:mercury_shard`, all `time: 100`. Shipped as one block
`theurgy:distiller` (the slice-1 single-block deviation, furnace placeholder
models because upstream's body is a GeckoLib renderer and its jar block model
holds only a particle texture), a crafting recipe carried in the 26.3 dialect,
a loot table, and `theurgy:mercury_shard` (carried item model/texture, jar
lang name).

**Brief correction, recorded:** the dispatch brief said "insert a shard";
the jar says the shard is the *output*. Inputs are ordinary items (bread,
beef, dirt, ores…); in-game phases H/I insert bread/dirt and read the shard
out through `/theurgy info`.

### Jar inventory (all 45, generated — nothing hand-typed)

`tools/gen_recipes.py` now generates both tables from the jar
(`tools/distillation_recipes.json`, `src/distillation.rs` between its
markers; `--check` re-reads the jar). 13 recipes name an item, 32 name a tag:

| Family (jar files) | Input → `mercury_shard` |
|---|---|
| items: `bread` (1→1), `beef`/`chicken`/`cod`/`porkchop`/`rabbit`/`salmon` (2→1), `cooked_beef`/`cooked_chicken`/`cooked_cod`/`cooked_porkchop`/`cooked_rabbit`/`cooked_salmon` (1→1) | 13 files |
| bulk tags: `c:crops` 3, `minecraft:flowers` 3, `minecraft:saplings` 3, `c:seeds` 3, `c:dyes` 3, `minecraft:logs` 2, `minecraft:leaves` 5, `minecraft:planks` 8, `minecraft:dirt` 25, `c:stones` 10, `c:cobblestones` 10, `c:glass_blocks` 10, `c:gravels` 15, `c:sands` 15, `c:sandstone/blocks` 10, `minecraft:stone_bricks` 10, `minecraft:wool` 1 (all →1) | 17 files |
| tier tags `theurgy:{gems,metals,raw_materials}/mercury/{low,medium,high}` (1 → 1/5/10) | 9 files |
| tier tags `theurgy:ores/mercury/{low,medium,high}` (1 → 5/25/50) | 3 files |
| tier tags `theurgy:other_minerals/mercury/{low,medium,high}` (1 → 1/5/10) | 3 files |

Tag members resolve through `tools/gen_tag_members.py` (extended): vanilla
`minecraft:` tags from the prepared 26.3 resources, `c:` tags from NeoForge's
generated 1.21.x tags, `theurgy:` tier tags from the jar's own tag files with
nested `#c:` members followed. Three tier tags resolve **empty** and their
recipes are inert, exactly as upstream leaves them (the jar's
`other_minerals/mercury/high.json` is `[]`; `other_minerals/mercury/medium`
names only the modded `#c:gems/sulfur`; `raw_materials/mercury/high` names
only modded raw materials — none exist in 26.3 vanilla, the same recorded
gap as calcination's modded tag members).

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`, this
port's `AGENTS.md` freeze), so distillation is a second pure module,
`src/distillation.rs`, reusing `runtime`'s `Recipe`/`Step`/`output_fits`:
`DISTILLATION_RECIPES`, `recipe_for_distillation`, and `Distiller`
(progress/total, `input_changed`, `tick` mirror the oven's rule). Glue in
`src/support.rs`/`src/lib.rs` mirrors the oven: a declared block-entity type
and Part, the same two-slot container, heat from the lit brazier below,
insert/take clicks, and `/theurgy info` (`Mercury Distiller at …`) plus
`/theurgy recipe` answering `… distills to theurgy:mercury_shard xN …`.
`tools/assemble_content.py` now also emits the 26.3-dialect crafting recipes
and loot tables it previously left stale (its `--check` was red on the
pre-0.2.3 forms; the regenerated calcination files are semantically
identical, verified against the 0.2.4 package).

### Coverage

| Family | State | Proof |
|---|---|---|
| item recipes (13) | tested | unit: `bread.json` 1→1, `beef.json` count 2; in game phase H (bread→shard, take) |
| bulk tags (17) | tested (dirt in game; rest generator + table tests) | unit: `dirt.json` 25 through the tag; in game phase I (25 dirt → shard) |
| tier tags gems/metals/ores/raw_materials/other_minerals (15) | carried, vanilla members only | unit: `ores.mercury.high` 1→50 fits a slot; generator `--check` against the jar |
| empty tier tags (3 recipes) | inert as upstream | members resolve empty; recorded above |
| cold/no-input control | tested | in game phase H first half (150 cold ticks: input kept, no shard, progress 0); unit `cold_never_progresses` |
| distiller block + crafting recipe + loot | tested | in game: placed from inventory, crafted shape is the carried 26.3 recipe (`check_261_dialect` ok); loot table dialect-checked |

Not ported (unchanged gaps): `mercury_crystal` and its two shapeless
compression recipes, the distiller's GeckoLib animation/rendering and
tooltips, modded members of every tier tag.

### Verification (0.2.5, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 27 passed, 6 distillation failures
(empty table/tick stub). Green after the generator and tick:
**33 passed** (25 calcination/support + 8 distillation).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **33 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/distillation/sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy.log` |
| `cargo fmt --check` | `FMT_EXIT:0` | `…/sdk-fmt.log` |
| generators | `gen_recipes.py --check` (86+45), `gen_tag_members.py`, `assemble_content.py --check` (83 files), `check_261_dialect.py` (6 files ok) | run in session |
| `cargo horizon-mod build` (twice) | byte-identical (`cmp`), `BUILD1_EXIT:0`/`BUILD2_EXIT:0` | `…/sdk-package.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.5 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **76,221 B**, SHA-256 `6fdf922b094aea5fc2d1b02030c4037ec256d10b52da3ea33736f33c7667bee9`, `CHECK_EXIT:0` | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` | same |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–G calcination unchanged, H distiller cold→heat→shard→take via parsed `/theurgy info` (`output theurgy:mercury_shard x1`), I 25 dirt → shard | `…/e2e-default.log` |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`; H's shard expectation flips too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | `logs=9 ok=9`, exit 0 | run in session |

Package 0.2.5: **76,221 B**, SHA-256
`6fdf922b094aea5fc2d1b02030c4037ec256d10b52da3ea33736f33c7667bee9`, 95 entries
(delivered at `ports/theurgy/theurgy.hmod`). Mininaut PR #1 was read for
behaviour reference only (two-slot heat-consumer shape); no code was copied —
the table, tick and content are generated from the 1.78.0 jar in this port's
style, and `runtime.rs` did not move.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Liquefaction (0.2.6, 2026-12-10)

The liquefaction cauldron: the oven's sibling shape (one input slot, one
output slot, heat sampled from the lit brazier below every 20 ticks, 100-tick
craft, output-then-input on an empty hand) plus the mod's first fluid — all
**358 jar liquefaction recipes**
(`data/theurgy/recipe/liquefaction/*.json` in
`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256 `2165c808…2bc7dd`), each one
item (no sized count; upstream's `getIngredientCount` is 1) plus a sized
sal ammoniac solvent (279×10, 37×15, 18×20, 8×50, 16×100 mB), drained on the
craft, into its alchemical sulfur (284 distinct outputs, counts 1–64, mostly
1). Shipped as one block `theurgy:liquefaction_cauldron` (the slice-1
single-block deviation, furnace placeholder models), a crafting recipe and
loot table in the 26.3 dialect, the `theurgy:sal_ammoniac` world fluid with
its generated bucket, and the 284 sulfur items.

**Surface verdict (grepped first, at `11cd443`): present.** `surface.json`
has `FluidsRegistrar::declare_fluid`/`declare_world_fluid`, `Registrar::
block_fluids` with `ModFluidTanks` (contents in the block entity's saved
`fluids`), the `horizon:fluids` capability handler (`insert`/`extract` in a
transaction) and `fluid_util::interact_with_fluid_handler`. Upstream declares
the solvent tank as `SolventTank(FluidType.BUCKET_VOLUME * 2)` accepting the
`theurgy:sal_ammoniac` fluid tag, and sal ammoniac is a world fluid (liquid
block, filled bucket, still/flow textures), so the port declares it with
`declare_world_fluid("sal_ammoniac", WorldFluid::default())` — the engine
brings its block, its flowing form and the `theurgy:sal_ammoniac_bucket`
item. One measured limit: that generated bucket carries **no item fluid
handler**, so `interact_with_fluid_handler` moved nothing in game (the first
0.2.6 e2e leg failed exactly there); the bucket click therefore drives the
tank capability directly and swaps the hand with `ItemPlace::exchange`
(vanilla's `createFilledResult`), the enderstorage pattern, with
`interact_with_fluid_handler` kept as the fallback for other containers.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`), so
liquefaction is a third pure module, `src/liquefaction.rs`, reusing
`runtime`'s `Ingredient`/`InTag`/`SLOT_LIMIT`: `LIQUEFACTION_RECIPES`
(generated by `tools/gen_recipes.py` from the jar into
`tools/liquefaction_recipes.json`), `Cauldron` (progress/total; `tick`
requires heat, a matching recipe, one item, covering solvent and room for
the whole result), `solvent_covers`, and `bucket_move` (whole-bucket
fill/drain/refuse). Glue in `src/support.rs`/`src/lib.rs` mirrors the oven:
declared block-entity type and Part, the two-slot container, the solvent
tank (`block_fluids`, 2,000 mB), heat from the lit brazier below, bucket and
item clicks, and `/theurgy info` (`Liquefaction Cauldron at … solvent …`)
plus `/theurgy recipe` answering `… liquefies to …`. The cauldron tick reads
the tank from the saved `fluids` and drains the recipe's solvent on the
craft.

Two recorded naming/precedence details: twenty sulfurs ship a null `.source`
lang value in the jar, so their names take the title-cased id stem
(`alchemical_sulfur_dragon_egg` → "Alchemical Sulfur Dragon Egg"; the other
264 expand the jar's own `.source`); and `/theurgy recipe` answers
calcination, then distillation, then liquefaction, so an input several
processes take (potato, in `#c:crops`) is answered by the first — phase J
therefore liquefies an apple, which only liquefaction takes. Upstream's
per-sulfur `builtin/entity` rendering has no jar texture, so all sulfurs
share the carried salt look here (a recorded deviation, like the salts).

### Coverage

| Family | State | Proof |
|---|---|---|
| item recipes (93) | tested (apple in game; rest generator + table tests) | unit: potato 10 mB, dragon egg 100 mB; in game phase J (apple→sulfur, solvent 1000→990) |
| tag recipes (265) | carried, vanilla members only | unit: `#c:dusts/redstone` match; `gen_tag_members.py` resolves the vanilla `c:` tags, the modded ones stay unknown/inert as upstream leaves them without those mods |
| solvent gate | tested | in game phase J: cold+dry and hot+dry both keep the input at progress 0; unit `no_fluid_never_progresses`, `wrong_or_thin_solvent_never_progresses` |
| bucket fill/drain | tested (fill in game; drain unit-decided) | in game phase J (sal ammoniac bucket → tank x1000 via the container click); unit `bucket_moves_are_whole_sal_ammoniac_buckets` |
| cauldron block + crafting recipe + loot, 284 sulfurs + bucket | tested | in game phase A (all give-able) and J (placed, crafted recipe dialect-checked); sulfur look shared (deviation above) |

Not ported (unchanged gaps): the sal ammoniac accumulator/tank that make the
fluid upstream, the flowing-fluid look (no sprite file; the engine's default
look), modded members of the 265 tags, the cauldron's GeckoLib rendering.

### Verification (0.2.6, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 37 passed, 5 liquefaction failures
(empty table/stub tick). Green after the generator and tick: **44 passed**
(33 previous + 10 liquefaction + 1 solvent round-trip).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **44 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/liquefaction/sdk-test2.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy2.log` |
| `cargo fmt --check` | clean, `FMT_CHECK_EXIT:0` | run in session |
| generators | `gen_recipes.py --check` (86+45+358), `gen_tag_members.py --check` (304 tags), `assemble_content.py --check` (687 files), `check_261_dialect.py` (8 recipe/loot files ok) | run in session |
| `cargo horizon-mod build` (twice) | byte-identical (`52c6d6a4…` both), `BUILD_EXIT:0` | `…/sdk-package2.log`, `…/sdk-package3.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.6 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **243,625 B**, SHA-256 `52c6d6a42790500537b032b72a4c2287009e4d6756bad3d2dee4989a9c07e9d1`, `CHECK_EXIT:0` | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` | `…/sdk-package2.log` |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | run in session |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–I unchanged; J: cold+dry and hot+dry controls keep the apple at progress 0, one sal ammoniac bucket fills the tank to 1000 mB, then `output theurgy:alchemical_sulfur_apple x1, solvent theurgy:sal_ammoniac x990` via parsed `/theurgy info`, sulfur taken by empty hand | `…/liquefaction/e2e-default.log` |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`; J's sulfur expectation flips too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |

Package 0.2.6: **243,625 B**, SHA-256
`52c6d6a42790500537b032b72a4c2287009e4d6756bad3d2dee4989a9c07e9d1`, 700
entries (delivered at `ports/theurgy/theurgy.hmod`). Mininaut PR #1 was read
for behaviour reference only (two-slot heat-consumer shape); no code was
copied — the table, tick, tank and content are generated from the 1.78.0 jar
in this port's style, and `runtime.rs` did not move.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Fermentation (0.2.7, 2026-12-10)

The fermentation vat — upstream's shape is **not** the oven's: no heat at
all. `FermentationVatBlockEntity.tickServer` calls
`craftingBehaviour.tickServer(!isOpen, hasInput)`: the vat processes only
while **closed**, three input slots + one output, a 10-bucket tank of one
fluid, 200-tick crafts. Closing is shift+empty-hand and upstream allows it
only for a valid craftable recipe; the vat reopens itself when processing
stops. So the brief's "cold control" is recorded as the **open control**
(and a dry sneak-close refusal), exactly the vat's own gate — there is no
heat surface to grep for, and none is needed.

### Jar inventory (all 286, generated — nothing hand-typed)

`tools/gen_recipes.py` generates the table from the jar
(`tools/fermentation_recipes.json`, `src/fermentation.rs` between its
markers; `--check` re-reads the jar
`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256 `2165c808…2bc7dd`): 286 files
in `data/theurgy/recipe/fermentation/*.json`, every one `time: 200` with
exactly two ingredients. Fluids: `minecraft:water` 125×72 / 250×63 /
500×81 / 1000×63 mB, and `theurgy:sal_ammoniac` 100×7 (the starter batches).
Outputs: 207×1 / 63×2 / 9×4 / 7×20 over 24 distinct ids (23 niters +
`fermentation_starter`). First ingredient, 38 distinct: 8 single-sulfur
items (dragon egg, elytra, ghast tear, heart of the sea, nether star,
shulker shell, skeleton skull, wither skeleton skull), 23 sulfur category
tags, and the 7 starter first-half tags (`c:crops`, `c:eggs`,
`minecraft:flowers`/`logs`/`planks`/`saplings`, `c:seeds`). Second
ingredient, 9 distinct tags: those seven plus `c:sugars` and
`theurgy:fermentation_starters`. The 7 starter recipes pair a starter
first-half tag with `c:sugars` in 100 mB of sal ammoniac for 20 starters.

**Surface verdict (grepped first, at `11cd443`): present, heat not needed.**
`surface.json` carries `Registrar::block_fluids` with `ModFluidTanks`
(contents in the saved `fluids`), the `horizon:fluids` capability, and
`PlayerRef::is_secondary_use_active` (the shift flag, "the same read as
`EntityRef::is_shift_key_down`"). The sal ammoniac fluid itself was already
declared in 0.2.6. Absent parts, recorded not faked: the vat's redstone
auto-close/auto-output and its GeckoLib rendering/tooltips are not ported.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`), so
fermentation is a fourth pure module, `src/fermentation.rs`, reusing
`runtime`'s `Ingredient`/`InTag`/`SLOT_LIMIT`: `FERMENTATION_RECIPES`
(generated from the jar into `tools/fermentation_recipes.json`),
`matching_recipe` (exactly two non-empty input stacks assigned to the two
ingredients without double-dipping), `Vat` (progress/total; `tick`
requires closed, a matching recipe, covering fluid and room for the whole
result), `result_fits`, and `vat_bucket_move` (whole-bucket fill/drain/
refuse for water or sal ammoniac). Glue in `src/support.rs`/`src/lib.rs`
mirrors the cauldron with the vat's own twists: a declared block-entity
type and `VatPart`, a 4-slot container (inputs 0–2 fill, output 3 drains),
a 10,000 mB `block_fluids` tank, bucket clicks, the shift toggle (close
only for a craftable recipe, reopen otherwise), auto-reopen when the
recipe stops being craftable, the `open` block state, and `/theurgy info`
(`Fermentation Vat at … open=…`) plus `/theurgy recipe` answering
`… ferments with … and … in … mB of … to …`. Reply precedence is now
calcination → distillation → liquefaction → fermentation, so phase K asks
for an iron sulfur (a member of `theurgy:alchemical_sulfurs/metals/common`
that no earlier process takes as an input).

Content: the vat block (declared `open`, carried jar cube models/textures;
upstream's `has_output` state folded away, as the readout shows the output
slot), its crafting recipe and loot table in the 26.3 dialect, the 23
niters (sharing the salt look, as the sulfurs do) and the starter (carried
model/texture), three category sulfurs (antimony/titanium/tungsten)
registered so the category tags hold only registered members, and `c:sugars`
from the jar's own `data/c/tags/item/sugars.json` (NeoForge ships none, so
the tag previously resolved empty). As upstream, the
`mobs/precious` and `mobs/rare` `automatic_recipes` tags are `[]` in the
jar and those recipes stay inert.

Two harness defects were measured and fixed on the way (kept as
`e2e-default-attempt*.txt`): the first K leg failed parsing the
`/theurgy recipe` reply, which answers the first generated match for an
iron sulfur (the crops variant — same fluid, output and time); and a
sneak-click through `ctl interact --sneak` does not hold shift when the
server reads it — the vat took an input instead of toggling — so
`click_sneak` now holds `ctl key shift down` across the interact, the
evilcraft `crouch_click` pattern.

### Coverage

| Family | State | Proof |
|---|---|---|
| sulfur-tag niter recipes (23 tags × 9 second ingredients) | tested (iron/metal-common + sugar in game; rest generator + unit) | in game phase K (parsed info: `output theurgy:alchemical_niter_metals_common x1`), unit pair-in-either-order |
| single-sulfur item recipes (8 items) | carried, generator + table tests | `gen_recipes.py --check` (286), unit starter/pair tests |
| starter recipes (7, sal ammoniac 100 mB → 20 starters) | unit-tested, not in game | `a_starter_batch_ferments_in_sal_ammoniac` |
| open control | tested | in game phase K: 250 ticks open and dry, both inputs kept, progress 0/200 |
| dry close refusal | tested | in game phase K: sneak-close on the dry vat stays open at progress 0, inputs kept |
| water bucket fill / 250 mB drain / reopen / take | tested | in game phase K: tank 1000 → 750 mB, vat reopens itself, niter taken by empty hand |
| vat block + crafting recipe + loot, niters + starter | tested | in game phase A/K (placed, filled, fed); crafting/loot dialect-checked (10 files) |
| inert `automatic_recipes` tags (mobs precious/rare) | inert as upstream | jar tags are `[]` |

Not ported (unchanged gaps): redstone auto-close/output, the flowing look
of sal ammoniac (unchanged from 0.2.6), modded members of the category
tags, the vat's GeckoLib rendering and tooltips.

### Verification (0.2.7, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 49 passed, 5 fermentation failures
(empty table/stub tick); glue type error kept in `cargo-test-glue1.log`.
Green: **54 passed** (44 previous + 10 fermentation). Ladder ran in
`build-slot.sh` leases with `BUILD_LOCAL=1` scoped to the
unit/clippy/fmt/package steps (the remote forwarder's streamed log stopped
mid-compile twice while its events recorded exit 0, so the scoped local
rerun is the evidence); in-game legs via `ports/tools/launcher-game.sh
run theurgy` (scoped launcher step, its own slot lease).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **54 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/fermentation/sdk-test-fresh.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy-fresh.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged | `…/sdk-fmt-fresh.log` |
| generators | `gen_recipes.py --check` (86+45+358+286), `gen_tag_members.py --check`, `assemble_content.py --check` (785 files), `check_261_dialect.py` (10 files ok) | `…/*-check*.log`, `…/dialect-check-fresh.log` |
| `cargo horizon-mod build` (twice) | byte-identical (`8b542ae3…` both, `cmp`), `BUILD1_EXIT:0`/`BUILD2_EXIT:0` | `…/sdk-package-fresh.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.7 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **285,667 B**, SHA-256 `8b542ae3559afa2e78c7dec959bafd94a4565b21faf5b2d086fb55f450e2f585`, `CHECK_EXIT:0` | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | `…/verify-sdk-package-fresh.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–J unchanged; K: recipe reply parsed, 250 ticks open/dry at progress 0, dry sneak-close refused with inputs kept, one water bucket fills the tank to 1000 mB, sneak-close, then parsed info reads `output theurgy:alchemical_niter_metals_common x1, solvent minecraft:water x750`, vat reopened, niter taken | `…/e2e-default.log` |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`; K's niter expectation flips too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |

Package 0.2.7: **285,667 B**, SHA-256
`8b542ae3559afa2e78c7dec959bafd94a4565b21faf5b2d086fb55f450e2f585` (delivered
at `ports/theurgy/theurgy.hmod`; byte-identical to the first 0.2.7 build —
this dispatch changed only `tools/e2e.sh`, which is not packed). Mininaut
PR #1 was reference only; no code was copied — the table, tick, tank and
content are generated from the 1.78.0 jar in this port's style, and
`runtime.rs` did not move.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Digestion (0.2.8, 2026-12-10)

The digestion vat — upstream's shape is the fermentation vat's, with sized
ingredients: no heat at all. `DigestionVatBlockEntity.tickServer` calls
`craftingBehaviour.tickServer(!isOpen, hasInput)`: the vat processes only
while **closed**, three input slots + one output, a 10-bucket tank of one
fluid. Closing is shift+empty-hand and upstream allows it only for a valid
craftable recipe; the vat reopens itself when processing stops.

### Jar inventory (all 31, generated — nothing hand-typed)

`tools/gen_recipes.py` generates the table from the jar
(`tools/digestion_recipes.json`, `src/digestion.rs` between its markers;
`--check` re-reads the jar
`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256 `2165c808…2bc7dd`): 31 files
in `data/theurgy/recipe/digestion/*.json`, times 15×200 / 16×400, one or
two **sized** ingredients (15 single, 16 pairs; counts 1/4/8/16, the second
ingredient always `theurgy:purified_gold` ×1 for an upgrade). Fluids:
`theurgy:sal_ammoniac` 30 recipes (10×12 / 15×10 / 50×8 mB) and
`minecraft:water` 1000 mB (the one `purified_gold` recipe: `#c:ingots/gold`
+ `#theurgy:alchemical_salts` → 20 purified gold). Outputs: 21 niters
(already registered in 0.2.7) + `purified_gold` (registered here, carried
flat model/texture). `DigestionRecipe.matches` requires each sized
ingredient in a distinct slot at its full count and no extra non-empty
stack; `DigestionCraftingBehaviour.craft` consumes the sized counts and
drains the fluid.

**Surface verdict (grepped first, at `11cd443`): present, heat not needed.**
`Registrar::block_fluids` with `ModFluidTanks`, the `horizon:fluids`
capability, `PlayerRef::is_secondary_use_active` (the shift flag) and
`declare_world_fluid` are all in `surface.json` (`evidence/theurgy/digestion/surface-grep.log`);
sal ammoniac was already declared in 0.2.6 and water is vanilla. Absent
parts, recorded not faked: the vat's redstone auto-close/output and its
GeckoLib rendering/tooltips are not ported (as fermentation's).

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`), so
digestion is a fifth pure module, `src/digestion.rs`, reusing `runtime`'s
`Ingredient`/`InTag`/`SLOT_LIMIT`: `DIGESTION_RECIPES` (generated from the
jar into `tools/digestion_recipes.json`), `matching_recipe`/`assignment`
(sized counts, no double-dipping, no extra stacks), `DigestionVat`
(progress/total; `tick` requires closed, a matching recipe, covering
fluid and room for the whole result), `result_fits`, and
`digestion_bucket_move` (whole-bucket fill/drain/refuse for water or sal
ammoniac). Glue in `src/support.rs`/`src/lib.rs` mirrors the fermentation
vat: a declared block-entity type and `DigestionVatPart`, the same 4-slot
container, a 10,000 mB `block_fluids` tank, bucket/item clicks consuming
the sized counts, the shift toggle (close only for a craftable recipe,
reopen otherwise), auto-reopen when the recipe stops being craftable,
the `open` block state, and `/theurgy info` (`Digestion Vat at …
open=…`) plus `/theurgy recipe` answering `… digests …`. Reply precedence
is now calcination → distillation → liquefaction → fermentation →
digestion, so phase L asks for a common metals niter.

Content (795 files): the digestion vat block (declared `open`; its jar
block model holds only a particle texture and its body is a GeckoLib
renderer, so like the distiller/cauldron it takes the vanilla furnace
placeholder folded to the open/closed pair), its crafting recipe and loot
table in the 26.3 dialect, `purified_gold` (carried model/texture), and
`theurgy:alchemical_salts` from the jar's own tag file (4 typed salts).
The 21 output niters were already registered in 0.2.7.

One harness defect was measured and fixed on the way (kept as
`e2e-default-attempt1.txt`): `launcher-game.sh run` reuses the export
built by the previous slice unless `--rebuild` is given, so the first
0.2.8 leg failed in phase A (`ctl give` of the new ids against the 0.2.7
game); the green leg ran with `--rebuild`.

### Coverage

| Family | State | Proof |
|---|---|---|
| upgrade pairs (16: sized niter + purified gold → next tier) | tested (metals common→rare in game; rest generator + unit) | in game phase L (parsed info: `output theurgy:alchemical_niter_metals_rare x1, solvent theurgy:sal_ammoniac x985`, inputs consumed), unit `four_common_and_gold_digest_to_one_rare` (taken [(0,4),(1,1)] after 400 ticks) |
| downgrade singles (15: 1 niter → 4/8/16 of the lower tier) | unit-tested, generator-carried | `one_rare_digests_down_to_four_common` |
| purified gold (water 1000 mB, two tag ingredients) | unit-tested, generator-carried | `gold_and_salt_digest_to_purified_gold_in_water` (gold ingot + mineral salt → 20) |
| open control | tested | in game phase L: 250 ticks open and dry, both inputs kept, progress 0/200 |
| dry close refusal | tested | in game phase L: sneak-close on the dry vat stays open at progress 0, inputs kept |
| sal ammoniac bucket fill / 15 mB drain / reopen / take | tested | in game phase L: tank 1000 → 985 mB, vat reopens itself, rare taken by empty hand |
| vat block + crafting recipe + loot, purified gold | tested | in game phase A/L (placed, filled, fed); crafting/loot dialect-checked (12 files) |
| too-few / extra stack / wrong or thin fluid / full output | unit-tested | `too_few_items_and_extra_stacks_never_match`, `open_dry_and_wrong_fluid_never_progress`, `a_full_output_blocks_the_craft` |

Not ported (unchanged gaps): redstone auto-close/output, the digestion
vat's GeckoLib rendering and tooltips (furnace placeholder, as the
oven's), modded members of `#c:ingots/gold` (none exist in 26.3 vanilla
beyond the gold ingot).

### Verification (0.2.8, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 57 passed, 5 digestion failures
(empty table/stub tick). One test expectation was corrected on evidence
(first green run: 61 passed, 1 failed — four common niters alone match
the abundant downgrade, not "no recipe"; the test now asserts that and
uses the purified-gold recipe for the missing-ingredient case). Green:
**62 passed** (54 previous + 8 digestion). Ladder ran in `build-slot.sh`
leases with `BUILD_LOCAL=1` scoped to the unit/clippy/fmt/package steps
(the steps prior slices scoped local); in-game legs via
`ports/tools/launcher-game.sh run theurgy --rebuild` (scoped launcher
step, its own slot lease; `BUILD_LOCAL` unset there).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **62 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/digestion/sdk-test2.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged | `…/sdk-fmt2.log` |
| generators | `gen_recipes.py --check` (86+45+358+286+31), `gen_tag_members.py --check`, `assemble_content.py --check` (795 files), `check_261_dialect.py` (12 files ok) | `…/gen-recipes-check.log`, `…/assemble-check.log`, `…/dialect-check.log` |
| `cargo horizon-mod build` (twice) | byte-identical (`bd0db9f5…` both, `cmp`), `BUILD1_EXIT:0`/`BUILD2_EXIT:0` | `…/sdk-package.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.8 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **296,449 B**, SHA-256 `bd0db9f5d338b363e37562e61f3071f14d132b0197ba09bfa3f06d3a4ad9c22c`, `CHECK_EXIT:0` | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | run in session |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–K unchanged; L: recipe reply parsed, 250 ticks open/dry at progress 0, dry sneak-close refused with inputs kept, one sal ammoniac bucket fills the tank to 1000 mB, sneak-close, then parsed info reads `output theurgy:alchemical_niter_metals_rare x1, solvent theurgy:sal_ammoniac x985`, inputs consumed, vat reopened, rare taken | `…/e2e-default.log` (stale-game attempt kept as `e2e-default-attempt1.txt`) |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`; L's rare expectation flips too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |

Package 0.2.8: **296,449 B**, SHA-256
`bd0db9f5d338b363e37562e61f3071f14d132b0197ba09bfa3f06d3a4ad9c22c`
(delivered at `ports/theurgy/theurgy.hmod`). Mininaut PR #1 was reference
only; no code was copied — the table, tick, tank and content are generated
from the 1.78.0 jar in this port's style, and `runtime.rs` did not move.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Incubation (0.2.9, 2026-12-11)

The incubator — upstream's shape is a heated multiblock, not a vat:
`IncubatorBlockEntity.tickServer` processes only heated (a lit brazier
directly below, sampled every 20 ticks by `HeatConsumerBehaviour`), with a
valid multiblock (one mercury, one salt and one sulfur vessel adjacent
horizontally, any sides) and all three vessel slots non-empty. A craft
inserts the result into the incubator's one output slot and extracts one
item from each vessel (`IncubatorCraftingBehaviour.craft`); the jar's own
controls are therefore **cold** and **missing vessel**, and phase M below
asserts both at progress 0.

### Jar inventory (all 287, generated — nothing hand-typed)

`tools/gen_recipes.py` generates the table from the jar
(`tools/incubation_recipes.json`, `src/incubation.rs` between its markers;
`--check` re-reads the jar
`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256 `2165c808…2bc7dd`;
`evidence/theurgy/incubation/jar-inventory.log`): 287 files in
`data/theurgy/recipe/incubation/*.json`, every one `time: 100`, `count: 1`,
with **no fluid, heat or light field** — heat is apparatus-level (the
brazier below). Mercury is always the item `theurgy:mercury_shard` (287);
salt is always one of the four typed salts (plant 153, mineral 53,
strata 42, creature 39); sulfur is always one of 287 distinct
`theurgy:alchemical_sulfur_*` items. Results: 99 `theurgy:item`, 188
`theurgy:tag`, each tag result shipped with a `neoforge:not` `tag_empty`
condition on its result tag — a tag that resolves empty in 26.3 stays inert,
exactly as upstream leaves it; a live tag resolves to its first resolved
member. Upstream sources read (tag `release/v1.21.1-1.78.0`, commit
`95c01bbb…`): the tick's `(heated, validMultiblock, all vessels filled)`,
the craft's extract-one-per-vessel, `IncubationRecipe.matches`
(`DEFAULT_TIME = 100`), each vessel's tag-gated input inventory
(`alchemical_mercuries` / `alchemical_salts` / `alchemical_sulfurs`), and
`TagRecipeResult.getStack` (preferred item else first tag member else
empty).

**Surface verdict (grepped first, at `11cd443`; `surface-grep.log`):
present, not blocked — no part is `blocked(<symbol>)`.**
`Registrar::block_entity_type`/`block_entity_part`/`block_container`,
`BlockEntityRef::item_slot`/`set_item_slot` (neighbour consume, as the
empowerer pattern), tag membership through `host.tags`, and the existing
20-tick heat sample from the lit brazier below. No fluid tank is needed:
the recipes name none.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`), so
incubation is a sixth pure module, `src/incubation.rs`, reusing
`runtime`'s `Ingredient`/`InTag`/`SLOT_LIMIT`: `INCUBATION_RECIPES`
(generated from the jar into `tools/incubation_recipes.json`),
`VesselKind::accepts` (each vessel takes only its own tag),
`matching_recipe`, `result_fits`, and `Incubator` (progress/total; `tick`
requires heat, all three vessels present and filled, a matching recipe
and room for the whole result). Glue in `src/support.rs`/`src/lib.rs`
mirrors the earlier machines with the multiblock's twists: a declared
block-entity type and Part each for the incubator and the three vessels,
1-slot fill/drain containers for the vessels and a take-only output
container for the incubator, the neighbour scan re-checked every tick
(any horizontal side, upstream's `validateMultiblock`), consuming one
from each vessel in a transaction on the craft, the vessel clicks
(insert its tag's item, empty hand takes it back — gated as deviation 3,
the tick decides), the incubator's empty-hand take, and `/theurgy info`
(`Incubator at … mercury …, salt …, sulfur …, output …` plus one line per
vessel) and `/theurgy recipe` answering `… incubates … with … and … to …`;
reply precedence is now calcination → distillation → liquefaction →
fermentation → digestion → incubation, so phase M asks for a mercury
shard (answered by the first generated incubation recipe).

Content (821 files): the incubator and its three vessels as blocks (no
block-state properties; the incubator's jar model is particle-only and its
body a GeckoLib renderer upstream, so the vanilla furnace placeholder as
the distiller's), their crafting recipes and loot tables in the 26.3
dialect, and `mercury_crystal` registered so
`theurgy:alchemical_mercuries` holds only registered members (shard +
crystal); `gen_tag_members.py` resolves `theurgy:alchemical_sulfurs` to
its 287 jar members.

Two harness defects were measured and fixed on the way (kept as
`e2e-default-attempt*.txt`): the first legs ran an exported game built
before this slice (the new ids unknown — the stale-export defect digestion
recorded; a leg needs `--rebuild` after a new slice), and the take click
could not aim at the incubator from due south because phase G's oven at
`[202,102,8]` stands in that sightline (the player's eye was inside its
cell); the take now clicks from the south-east diagonal, which clears
both that oven and the sulfur vessel. The incubation craft itself —
output and consumption read through parsed `/theurgy info` — passed in
every attempt from the second on.

### Coverage

| Family | State | Proof |
|---|---|---|
| item-result recipes (99) | tested (slime ball in game; rest generator + table tests) | unit `slime_ball_incubates_in_100_ticks`; in game phase M (parsed info: `output minecraft:slime_ball x1`, all three vessels empty afterwards) |
| tag-result recipes (188) | tested (iron ingot in unit; rest generator-carried) | unit `iron_ingot_tag_result_resolves`; live tags resolve to their first member, empty ones stay inert (`empty_tag_results_stay_inert`) |
| cold control | tested | in game phase M: 250 ticks cold, salt+sulfur kept, no output, progress 0/100, heatCache 0 |
| missing-vessel control | tested | in game phase M: heated (heatCache 1) with salt+sulfur but no mercury vessel, inputs kept, progress 0 |
| mercury/salt/sulfur trio + consumption + take | tested | in game phase M: shard+creature salt+slime sulfur beside the heated incubator → one slime ball in 100 ticks, one taken from each vessel, taken by empty hand into the inventory |
| vessel tag gates | unit-tested; fills tested in game | unit `vessels_accept_only_their_own_tag`; in game phase M (all three vessels filled by click) |
| wrong salt / full output | unit-tested | `wrong_salt_and_full_output_never_match`, `cold_and_missing_vessels_never_progress` |
| incubator + 3 vessels + crafting/loot, mercury crystal | tested | in game phase A/M (given, placed, filled); crafting/loot dialect-checked (20 files); crystal registered via content so the mercuries tag holds only registered members |

Not ported (unchanged gaps): the incubator's GeckoLib rendering and
tooltips (furnace placeholder, as the oven's), modded members of the
result tags (a tag with only modded members resolves empty and its recipe
stays inert, as upstream leaves it without that mod), AlmostUnified's
preferred-member choice for tag results (the port takes the first resolved
member).

### Verification (0.2.9, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 65 passed, 5 incubation failures
(empty table/stub tick). Green: **70 passed** (62 previous + 8
incubation). Ladder ran in `build-slot.sh` leases with `BUILD_LOCAL=1`
scoped to the unit/clippy/fmt/package steps (the steps prior slices
scoped local); in-game legs via `ports/tools/launcher-game.sh run
theurgy` (scoped launcher step, its own slot lease; `BUILD_LOCAL` unset
there; the default leg ran `--rebuild` because the manifest prose was
updated for this slice after the first green legs on the earlier bytes —
that leg is kept as `e2e-default-premanifest.txt`).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **70 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/incubation/sdk-test3.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy2.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged (`0d88a37d…`) | `…/sdk-fmt2.log` |
| generators | `gen_recipes.py --check` (86+45+358+286+31+287), `gen_tag_members.py --check` (alchemical_sulfurs 287, mercuries 2), `assemble_content.py --check` (821 files), `check_261_dialect.py` (20 files ok) | `…/gen-recipes-check3.log`, `…/gen-tag-members-check3.log`, `…/assemble-check3.log`, `…/dialect-check3.log` |
| `cargo horizon-mod build` (twice) | byte-identical (`d9a1863e…` both, `cmp`), `PKG_EXIT:0` | `…/sdk-package3.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.9 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **318,178 B**, SHA-256 `d9a1863ea288be223e28dbff9bdf230c4a78b6b4af50e2c623616c38f24038c4`, exit 0 | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, exit 0 (`HORIZON_SDK_BASE` set) | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | `…/verify-sdk-package3.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–L unchanged (calcination rations/tags/counts, distillation cold→heat, liquefaction cold/dry controls, fermentation and digestion open/dry controls all green in the same run); M: `/theurgy recipe` reply parsed, 250 ticks cold at progress 0/100 with salt+sulfur kept, heated with no mercury vessel at progress 0, then parsed info reads `mercury empty, salt empty, sulfur empty, output minecraft:slime_ball x1` — one taken from each vessel — and the slime ball taken by empty hand | `…/e2e-default.log` (harness attempts kept as `e2e-default-attempt*.txt`, `e2e-default-premanifest.txt`) |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`; M's slime-ball expectation flips too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 (`pin, ladder, both verdicts, notes`) | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | `logs=17 ok=17 missing-exit=0 bad-exit=0`, exit 0 | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy --strict` | `SKILLS GATE: PASS`, exit 0 | run in session |

Package 0.2.9: **318,178 B**, SHA-256
`d9a1863ea288be223e28dbff9bdf230c4a78b6b4af50e2c623616c38f24038c4`
(delivered at `ports/theurgy/theurgy.hmod`). Mininaut PR #1 was reference
only; no code was copied — the table, tick, neighbour scan and content
are generated from the 1.78.0 jar in this port's style, and `runtime.rs`
did not move. No publishing here, per the brief: the orchestrator appends
this green slice to retained PR #1922.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Reformation (0.2.10, 2026-12-11)

The reformation array — upstream's shape is not three pedestals alone:
`SulfuricFluxEmitterBlockEntity` (mercury-flux store, capacity 1000) drives
one target pedestal, one result pedestal and any number of source pedestals
selected within range 16 (`SulfuricFluxEmitterSelectionBehaviour`
`getBlockRange`; the book says 8, the code says 16), and an adjacent mercury
catalyst pushes it flux (40 every 20 ticks, from batches converted at
20/tick). A craft needs stored flux covering the recipe's `mercuryFlux`,
the target pedestal's item matching the recipe's target (kept, never
consumed — `assemble` even copies its components onto the result), and a
distinct source pedestal per sized source entry; it drains the flux, takes
each entry's count from its pedestal and inserts the result into the result
pedestal over 100 ticks. The jar's own off-state control is therefore
**dry** (no flux pushed), asserted in phase N below at progress 0.

### Jar inventory (all 631, generated — nothing hand-typed)

`tools/gen_recipes.py` generates the table from the jar
(`tools/reformation_recipes.json`, `src/reformation.rs` between its markers;
`--check` re-reads the jar
`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256 `2165c808…2bc7dd`;
`evidence/theurgy/reformation/jar-inventory.log`): 631 files in
`data/theurgy/recipe/reformation/*.json`, every one `time: 100`, every
target and result an item (307 distinct), `mercuryFlux` 50×445 / 100×107 /
150×54 / 200×25, and 769 source entries (1 per recipe ×591, 2×19, 4×11,
8×8, 16×2; sized counts 1×745 / 2×8 / 4×8 / 8×8) over 43 distinct
ingredients (28 niter items, 15 `theurgy:alchemical_sulfurs/<family>/<tier>`
tags). No fluid, heat or light field — the flux store is apparatus-level.
467 recipes carry `neoforge:not` `tag_empty` conditions on their source
tags; a source tag resolving empty here never matches anyway, which is the
same inertness. Upstream sources read (tag `release/v1.21.1-1.78.0`, commit
`95c01bbb…`): `ReformationRecipe.matches` (flux gate, target test, each
pedestal counted once), `ReformationArrayCraftingBehaviour.craft` (flux
drain, per-entry extract from one pedestal, result insert),
`SulfuricFluxEmitterBlockEntity` (capacity 1000, valid = target + result +
≥1 source, tick `craftingBehaviour.tickServer(true, hasInput)`),
`MercuryCatalystBlockEntity` (capacity 50,000, push 40/20 ticks) and its
`CatalysationRecipe` pair (shard 800, crystal 3200, both 20/tick), and each
pedestal's tag-gated one-slot inventory (`alchemical_sulfurs_and_niters`;
the result pedestal take-only). One upstream inconsistency recorded, not
reproduced: `matches`' comment says a count>1 source may be split across
pedestals, but the code zeroes each used pedestal copy and the craft
extracts the whole entry from one pedestal — the port follows the code
(the book's "more than one sulfur per pedestal" wording agrees).

**Surface verdict (grepped first, at `11cd443`; `surface-grep.log`):
present, not blocked — no part is `blocked(<symbol>)`.**
`Registrar::block_entity_type`/`block_entity_part`/`block_container`,
`BlockEntityRef::item_slot`/`set_item_slot` (neighbour pedestals, the
incubator pattern), `BlockEntityRef::data`/`merge_data` (the catalyst's
push into a neighbour emitter's saved flux int, the actuallyadditions
empowerer pattern), tag membership through `host.tags`, and
`LevelRef::game_time`/`in_place`. No fluid tank is needed: the recipes
name none.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`), so
reformation is a seventh pure module, `src/reformation.rs`, reusing
`runtime`'s `Ingredient`/`InTag`/`SLOT_LIMIT`: `REFORMATION_RECIPES`
(generated from the jar into `tools/reformation_recipes.json`),
`PedestalKind::accepts`, `matching_recipe` (flux gate, target test, greedy
distinct-pedestal assignment), `result_fits`, `Emitter` (progress/total;
`tick` requires a valid linked array, a matching recipe and room), and the
catalyst pair `CATALYSATION_RECIPES` / `Catalyst` / `push_amount`. Glue in
`src/support.rs`/`src/lib.rs` mirrors the incubator with the array's twists:
a declared block-entity type and Part each for the three pedestals, the
emitter and the catalyst; 1-slot fill/drain containers for source/target
pedestals and the catalyst, a take-only container for the result pedestal,
none for the emitter; the emitter tick re-validates its linked positions
every tick, resets progress on any pedestal item change, consumes each
entry from its assigned pedestal and inserts into the result pedestal; the
catalyst tick converts and pushes through `merge_data`; `/theurgy info`
(`Sulfuric Flux Emitter at … flux …, sources …, target …, result …`,
`Mercury Catalyst at … flux …, converting …`, one line per pedestal) and
`/theurgy recipe` answering `… reforms … to … for … mercury flux …`;
reply precedence is now calcination → distillation → liquefaction →
fermentation → digestion → incubation → reformation, so phase N asks for a
crops-abundant niter (one of only two items no earlier process answers).

Content (870 files): the three pedestals, the emitter and the catalyst as
blocks with their carried jar Blockbench models/templates/textures (unlike
the GeckoLib bodies, these are plain jar models; the emitter's `facing`
variants fold to one state), their crafting recipes and loot tables in the
26.3 dialect. `tools/gen_tag_members.py` now also resolves
`theurgy:alchemical_sulfurs_and_niters` (310 members) — its jar file nests
the sulfurs and niters tags with `required: false`, which the established
resolver dropped; the generator follows those two nested refs for this tag
only (diff-verified: no other tag's resolution changed).

Deviations and absent parts, recorded not faked:

- **Linking.** Upstream selects pedestals client-side while holding the
  emitter item, then attaches the selection when the emitter is placed.
  This port links against an already-placed emitter: clicking a pedestal
  with the emitter in hand attaches it to the nearest placed emitter within
  range 16 (source clicks toggle, target/result clicks replace — upstream's
  `makeSpaceForNewSelection` rules), and the click is swallowed so the
  emitter item never inserts. Selection outlines, the emitter's status
  popup (an empty-hand click prints its link counts as text here) and the
  projectile/particle visuals are not ported.
- **Catalyst push order and redstone.** Upstream shuffles push directions
  and stops pushing at an active redstone signal (it still converts). This
  port pushes in a fixed direction order, always; the `enabled` redstone
  gate is not ported (as fermentation's redstone auto-close is not).
- **Target components.** Upstream's `assemble` copies the target stack's
  components onto the result; this port's slots are plain item+count views,
  so results are plain. The target item itself is kept, as upstream.
- **Mercury flux is a saved int, not the generic energy capability.**
  Upstream deliberately separates mercury flux from FE; the port keeps the
  separation (no `ENERGY` capability is declared for either store), at the
  cost of hand-rolled neighbour pushes.

Two harness defects were measured and fixed on the way (kept as
`e2e-default-attempt*.txt`): attempt 1 failed placing the target pedestal
on phase L's flowing sal ammoniac front (`theurgy:sal_ammoniac[level=4]`
in the cell — phase N now clears its cells first); attempt 2 read the
catalyst after its 40-tick conversion had already drained (`flux 720,
converting 0`), so the assertion accepts either a queued batch or stored
flux as proof the shard was consumed.

### Coverage

| Family | State | Proof |
|---|---|---|
| item-source recipes (591×1-entry and multi-entry item forms) | tested (quartz in game; rest generator + table tests) | unit `quartz_reforms_from_one_gems_common_niter`; in game phase N (parsed info: `output theurgy:alchemical_sulfur_quartz x1`, source empty afterwards, flux settled at 700) |
| tag-source recipes (the 15 sulfur category tags) | generator-carried | `gen_recipes.py --check` (631), `extra_pedestals_are_ignored` |
| multi-pedestal recipes (19×2, 11×4, 8×8, 2×16 entries) | unit-tested | `two_sources_need_two_pedestals` (one pedestal holding 2 does not fill both entries), `a_sized_entry_needs_its_count_in_one_pedestal` |
| dry control (no flux) | tested | in game phase N: 180 ticks linked and filled with no catalyst, flux 0, source kept, progress 0; unit `dry_and_unlinked_never_progress` |
| links by emitter click | tested | in game phase N: `sources 1, target empty, result empty` read back after the three link clicks; fills by click after |
| target kept / source consumed / result take | tested | in game phase N: target still holds quartz x1, source empty, result taken by empty hand (inventory 0 → 1) |
| catalyst conversion + push (800 per shard) | tested | in game phase N: shard consumed, catalyst `flux 720` mid-drain then 360/240/120/0, emitter settles at exactly 700; unit `a_shard_converts_to_800_flux_over_40_ticks`, `a_full_catalyst_refuses_and_pushes_what_fits` |
| wrong target / full output | unit-tested | `wrong_target_and_full_output_never_match` |
| pedestals + emitter + catalyst blocks, crafting/loot | tested | in game phase A/N (given, placed, linked, filled); crafting/loot dialect-checked (30 files) |

Not ported (unchanged gaps): upstream's client selection UI, outlines,
projectiles and particles; the catalyst's redstone disable; target-component
copying onto results; modded members of the source tags (a tag with only
modded members resolves empty and its recipes stay inert, as upstream
leaves them without that mod).

### Verification (0.2.10, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 75 passed, 6 reformation failures
(empty table/stub ticks). Green: **81 passed** (70 previous + 11
reformation). One assignment bug was found by the green run itself (the
search re-picked an already-used pedestal) and fixed with its test.
Ladder ran in `build-slot.sh` leases with `BUILD_LOCAL=1` scoped to the
unit/clippy/fmt/package steps (the steps prior slices scoped local; the
package step also set `HORIZON_SDK_BASE`); in-game legs via
`ports/tools/launcher-game.sh run theurgy` (scoped launcher step, its own
slot lease; `BUILD_LOCAL` unset there; the first leg ran `--rebuild`).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **81 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/reformation/sdk-test2.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged (`0d88a37d…`) | same lease |
| generators | `gen_recipes.py --check` (86+45+358+286+31+287+631), `gen_tag_members.py --check` (sulfurs_and_niters 310), `assemble_content.py --check` (870 files), `check_261_dialect.py` (30 files ok) | `…/gen-checks.log`, `…/dialect-check.log` |
| `cargo horizon-mod build` (twice) | byte-identical (`d7a3d595…` both, `cmp`), `BUILD` exit 0 | `…/sdk-package.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.10 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **366,278 B**, SHA-256 `d7a3d595519b677d25ce091a74832faf5494d604bb08df0cbaed50b3bb41cce1`, exit 0 | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` (`HORIZON_SDK_BASE` set) | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | `…/verify-sdk-package.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–M unchanged (calcination, distillation, liquefaction, fermentation, digestion and incubation regressions all green in the same run); N: `/theurgy recipe` reply parsed, link clicks read back (`sources 1, target empty, result empty`), 180 ticks dry at progress 0 with flux 0, then parsed info reads `output theurgy:alchemical_sulfur_quartz x1` with the source consumed and the target kept, catalyst pushed dry and the emitter settled at flux 700, result taken by empty hand | `…/e2e-default.log` (harness attempts kept as `e2e-default-attempt*.txt`) |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`; N's quartz expectation flips too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | `logs=19 ok=19 missing-exit=0 bad-exit=0`, exit 0 | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy --strict` | `SKILLS GATE: PASS`, exit 0 | run in session |

Package 0.2.10: **366,278 B**, SHA-256
`d7a3d595519b677d25ce091a74832faf5494d604bb08df0cbaed50b3bb41cce1`
(delivered at `ports/theurgy/theurgy.hmod`). Mininaut PR #1 was reference
only; no code was copied — the table, ticks, links and content are
generated from the 1.78.0 jar in this port's style, and `runtime.rs` did
not move. No publishing here, per the brief: the orchestrator appends
this green slice to retained PR #1922.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Accumulation (0.2.11, 2026-12-11)

The sal ammoniac accumulator — upstream's shape is not a vat:
`SalAmmoniacAccumulatorBlockEntity.tickServer` needs no heat
(`craftingBehaviour.tickServer(true, hasInput)`) and does not tick at all
without an output tank below; its own `WaterTank(BUCKET_VOLUME * 10)`
holds the evaporant, one solute slot holds one item, and a craft fills
the tank below with the result, extracts one solute when the recipe
names one, and drains the evaporant amount — only when the output tank
accepts the whole result. `AccumulationRecipe.matches`: the evaporant
test passes when the recipe names none, and the solute test is
`(slot empty && !hasSolute) || (hasSolute && solute.test(item))`, so a
present solute blocks the solute-less recipe. The jar's own off-state
control is therefore **dry** (no evaporant), asserted in phase O below at
progress 0.

### Jar inventory (all 4, generated — nothing hand-typed)

`tools/gen_recipes.py` generates the table from the jar
(`tools/accumulation_recipes.json`, `src/accumulation.rs` between its
markers; `--check` re-reads the jar
`theurgy-1.21.1-neoforge-1.78.0.jar`, SHA-256 `2165c808…2bc7dd`;
`evidence/theurgy/accumulation/jar-inventory.log`): 4 files in
`data/theurgy/recipe/accumulation/*.json`, every one `time: 100` —
`sal_ammoniac_from_water.json` (evaporant `minecraft:water` tag 1000 mB,
no solute → `theurgy:sal_ammoniac` 100 mB),
`sal_ammoniac_from_water_and_sal_ammoniac_crystal.json` (water 1000 mB +
solute `#c:gems/sal_ammoniac` → sal ammoniac 1000 mB; the recipe carries
a `neoforge:not tag_empty` condition on that tag),
`water_from_crystallized_water.json` (solute item → `minecraft:water`
1000 mB) and `lava_from_crystallized_lava.json` (solute item →
`minecraft:lava` 1000 mB). All three solutes are registered items
upstream (`ItemRegistry.java:154,161,163` at tag
`release/v1.21.1-1.78.0`, commit `95c01bbb…`), so the port registers them
here (carried flat models/textures, jar lang names) together with their
three shapeless crafting recipes (`data/theurgy/recipe/crafting/
shapeless/{sal_ammoniac_crystal_from_sal_ammoniac_bucket,
crystallized_water,crystallized_lava}.json`, in the 26.3 dialect) and
the accumulator's shaped crafting recipe and loot table; the jar's own
`data/c/tags/item/gems/sal_ammoniac.json` (`[theurgy:sal_ammoniac_crystal]`)
now resolves through `tools/gen_tag_members.py` (the NeoForge generated
tag resolves empty; the jar fallback, like `c:sugars` — diff-scoped to
that tag, `c:rods/wooden` for the accumulator's crafting recipe, and
`theurgy:gems/mercury/medium` which nests the crystal tag). One
consequence lands in incubation: its `c:gems/sal_ammoniac` tag result
now resolves to the crystal, so live incubation recipes go 111 → 112
(the generator re-resolved it; the count test updated).

**Surface verdict (grepped first, at `11cd443`; `surface-grep.log`):
present, not blocked — no part is `blocked(<symbol>)`.**
`Registrar::block_fluids` with `ModFluidTanks`, the `horizon:fluids`
capability and `declare_world_fluid` (sal ammoniac declared in 0.2.6,
water/lava vanilla), `block_entity_type`/`block_entity_part`/
`block_container`, `BlockEntityRef::item_slot`/`set_item_slot`, tag
membership through `host.tags`. No heat surface is needed:
`tickServer(true, …)` upstream.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`), so
accumulation is an eighth pure module, `src/accumulation.rs`, reusing
`runtime`'s `Ingredient`/`InTag`: `ACCUMULATION_RECIPES` (generated from
the jar into `tools/accumulation_recipes.json`), `matching_recipe`
(the evaporant/solute rule above, plus the result fitting this tank),
`result_tank` (evaporant drained, result added), `Accumulator`
(progress/total; `tick` requires a matching recipe whose result fits),
and `accumulator_bucket_move` (whole-bucket fill/drain/refuse; water is
the validated evaporant, a same-fluid bucket tops the tank up, an empty
bucket draws any tank fluid back out). Glue in `src/support.rs`/
`src/lib.rs` mirrors the vats with the accumulator's twists: a declared
block-entity type and `AccumulatorPart`, a one-slot solute container
(fill and drain), a 10,000 mB `block_fluids` tank, bucket clicks (fluid
handler first, then the solute insert; an empty hand takes the solute
back), and `/theurgy info` (`Sal Ammoniac Accumulator at … solute …,
fluid …, progress …`) plus `/theurgy recipe` answering
`… accumulates …`; reply precedence is now calcination → distillation →
liquefaction → fermentation → digestion → incubation → reformation →
accumulation (the three solutes are all inputs of earlier processes too,
so that branch is reachable only for an item nothing earlier answers).

Content (892 files): the accumulator block (its jar block model holds
only a particle texture and its body is a GeckoLib renderer upstream,
so the vanilla furnace placeholder as the distiller's), its crafting
recipe and loot table in the 26.3 dialect, the three solute items with
their crafting recipes, `data/c/tags/item/gems/sal_ammoniac.json` and
`data/c/tags/item/rods/wooden.json` (`minecraft:stick`) for the crafting
recipe's `#c:rods/wooden`.

Deviations and absent parts, recorded not faked:

- **One tank, not two (the brief's shape).** Upstream pushes the result
  into a Sal Ammoniac Tank below (2 buckets, `SalAmmoniacTankBlockEntity`)
  and never ticks without one; this port converts in the accumulator's
  own 10-bucket tank (evaporant drained, result added, result must fit
  the tank). The tank block itself is not shipped — it is the next
  slice's proposal below. A user-visible consequence: an empty bucket
  can draw the result straight out of the accumulator here, where
  upstream it stands in the tank below.
- **The solute slot accepts any item into the click** (tick decides),
  as the oven's input does (deviation 3): upstream's slot validates
  `canProcess` on insert.
- The accumulator's GeckoLib body, its bubble particles and tooltips are
  not ported (furnace placeholder, as the oven's).

### Coverage

| Family | State | Proof |
|---|---|---|
| water + crystal → sal ammoniac 1000 mB | tested | unit `water_and_a_crystal_make_1000_mb_of_sal_ammoniac`, `the_result_replaces_the_drained_evaporant`; in game phase O (parsed info: `solute empty, fluid theurgy:sal_ammoniac x1000`, crystal spent) |
| water alone → sal ammoniac 100 mB | tested | unit `water_alone_makes_100_mb_of_sal_ammoniac`; in game phase O second accumulator (parsed info: `fluid theurgy:sal_ammoniac x100`) |
| crystallized water/lava → water/lava 1000 mB | unit-tested, generator-carried | `crystallized_solutes_make_their_fluid_with_no_evaporant`, `a_present_solute_blocks_the_solute_less_recipe` |
| dry control (crystal, no evaporant) | tested | in game phase O: 180 ticks dry, crystal kept, tank empty, progress 0/100; unit `dry_and_wrong_contents_never_match`, `dry_ticks_never_progress_and_a_wet_craft_takes_100_ticks` |
| bucket fill (water) / solute insert by click | tested | in game phase O (tank `minecraft:water x1000` read back after the bucket click; solute slot read back after the crystal click) |
| accumulator block + crafting recipe + loot, three solutes + their crafting recipes | tested | in game phase A/O (given, placed, filled, fed); crafting/loot dialect-checked (35 files); `#c:rods/wooden` and `#c:gems/sal_ammoniac` tag files shipped |
| wrong solute / thin evaporant / result that does not fit | unit-tested | `dry_and_wrong_contents_never_match`, `the_result_replaces_the_drained_evaporant` (lava into water refused) |
| incubation live-tag count (crystal resolves) | tested | unit `every_jar_incubation_recipe_is_carried` (112 live: 99 item + 13 tag); in game phase M unchanged |

Not ported (unchanged gaps): the Sal Ammoniac Tank block and the
tank-below topology (deviation above), the accumulator's GeckoLib
rendering, bubble particles and tooltips.

### Verification (0.2.11, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 1 passed, 9 accumulation failures
(empty table/stub tick). Green: **91 passed** (81 previous + 10
accumulation; one incubation count updated for the resolved crystal
tag). Ladder ran in `build-slot.sh` leases with `BUILD_LOCAL=1` scoped
to the unit/clippy/fmt/package steps (the steps prior slices scoped
local; the package step also set `HORIZON_SDK_BASE`); in-game legs via
`ports/tools/launcher-game.sh run theurgy` (scoped launcher step, its
own slot lease; `BUILD_LOCAL` unset there; the default leg ran
`--rebuild`).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **91 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/accumulation/sdk-test-final.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy-final.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged (`0d88a37d…`) | `…/sdk-fmt2.log` |
| generators | `gen_recipes.py --check` (86+45+358+286+31+287+631+4 match the jar), `gen_tag_members.py --check` (sal_ammoniac 1, rods/wooden 1), `assemble_content.py --check` (892 files), `check_261_dialect.py` (35 files ok) | run in session |
| `cargo horizon-mod build` (twice) | byte-identical (`cmp` against the delivered bytes), `CHECK_EXIT:0` | `…/sdk-package2.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.11 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **378,781 B**, SHA-256 `5efbe97e79579a25c0e64e7c7ad515d3284684b840fefdb09dd885fbd5b4a583`, exit 0 | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` (`HORIZON_SDK_BASE` set) | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | `…/verify-sdk-package.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–N unchanged (calcination rations/tags/counts, distillation, liquefaction, fermentation, digestion, incubation and reformation regressions all green in the same run); O: crystal clicked in, 180 ticks dry at progress 0 with the crystal kept, one water bucket fills the tank to `minecraft:water x1000`, then parsed info reads `solute empty, fluid theurgy:sal_ammoniac x1000` (crystal spent), and water alone at a second accumulator reads `theurgy:sal_ammoniac x100` | `…/e2e-default.log` |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (fails at E's flipped count, `expected 8`; O's amount expectations flip in the script too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy --strict` | `SKILLS GATE: PASS`, exit 0 | run in session |

Package 0.2.11: **378,781 B**, SHA-256
`5efbe97e79579a25c0e64e7c7ad515d3284684b840fefdb09dd885fbd5b4a583`
(delivered at `ports/theurgy/theurgy.hmod`; the in-game legs ran on
these exact bytes via the `--rebuild` export). Mininaut PR #1 was
reference only; no code was copied — the table, tick, tank and content
are generated from the 1.78.0 jar in this port's style, and `runtime.rs`
did not move. No publishing here, per the brief: the orchestrator
appends this green slice to retained PR #1922.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Sal Ammoniac Tank + tank-below topology (0.2.12, 2026-12-11)

The second tank, and the accumulator's real shape — upstream's, measured
from the jar, replacing 0.2.11's recorded one-tank deviation:
`SalAmmoniacTankBlockEntity` is `Tank(BUCKET_VOLUME * 2, e -> true)` —
2,000 mB, **any** fluid, no tick, no item inventory, only its fluid
handler registered (`CapabilityRegistry.registerSalAmmoniacTank`). The
accumulator above it (`SalAmmoniacAccumulatorBlockEntity.tickServer`)
returns before its crafting behaviour runs at all when the block below
has no fluid handler (`hasOutputTank` asks `Capabilities.FluidHandler
.BLOCK` below, validated on neighbour change): progress **freezes**, it
does not reset. Each tick its `canCraft` SIMULATE-fills that output with
the whole result and requires the entire amount accepted, else the base
tick's `stopProcessing` resets progress. At completion `craft` fills the
output whole, extracts one solute when the recipe names one, and drains
the evaporant amount from its own 10-bucket tank, in that order. There
are no per-tick pushes and no in-tank fallback: **measured jar behaviour
wins over the 0.2.11 shape**, and the in-tank conversion is removed
(deviation fix below). Bucket clicks on tank and accumulator share
upstream's `OneTankFluidHandlerBehaviour`: container-to-tank then
tank-to-container whole transfers, and sneak with an empty hand drains
the whole tank. Evidence:
`evidence/theurgy/saltank/jar-inventory.log` (jar
`theurgy-1.21.1-neoforge-1.78.0.jar` `2165c808…2bc7dd`; upstream tag
`release/v1.21.1-1.78.0`, commit `95c01bbb…`; tank shaped recipe
`ICI/ICI/RCR` over `#c:ingots/copper`, `#c:ingots/iron`, `#c:rods/wooden`,
loot, lang "Sal Ammoniac Tank", particle-only jar block model).

**Surface verdict (grepped first, at `11cd443`; `surface-grep.log`):
present, not blocked — no part is `blocked(<symbol>)`.**
`Registrar::block_fluids` with `ModFluidTanks` (the vat/accumulator
precedent), `level.capability(host, &FLUIDS, below, Some(Direction::Up))`
(the rangedpumps neighbour-push precedent; the pin's
`native_fluids.rs` honours the declaration's per-face inputs and accepts
empty-or-same-fluid up to capacity in a transaction), `ResourceHandler::
{amount,resource,capacity,insert,extract}`, a no-tick block-entity Part
(the vessels' shape), and the parsed `/theurgy info` readout on the tank.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`).
The pure rules grow in `src/accumulation.rs`: `SAL_AMMONIAC_TANK_
CAPACITY_MB` (2,000), `OutputTank::{Missing,Present}` with `accepts`
(the whole-result `canCraft` test), `pushed_tank`, `drained_evaporant`
(the accumulator's own tank after a craft: evaporant drained, nothing
added), `tank_click_move` (whole-bucket fill of any fluid, drain, and
the sneak-empty-hand `VoidAll`), `AccStep::Frozen` (no output below:
progress kept), and the tick's new output parameter. `matching_recipe`
drops 0.2.11's result-fits-this-tank condition — upstream's `matches`
is evaporant+solute only, fit being the output's question — and
`result_tank` is gone. Glue in `src/support.rs`/`src/lib.rs`: the tank
block-entity type and `SalAmmoniacTankPart` (fluid clicks only, no
container, no tick) with its 2,000 mB `block_fluids`; the accumulator
tick reads the handler below each tick (contents and the capacity for
the matched result fluid), freezes without one, stops when it refuses
the whole result, and on the craft pushes in one transaction before
spending solute or evaporant; sneak-empty-hand void on tank and
accumulator alike, through the same pure rule; `/theurgy info`
(`Sal Ammoniac Tank at … fluid …`). Content (897 files): the tank block
(furnace placeholder, as the accumulator's), its shaped crafting recipe
and loot table in the 26.3 dialect, its lang name. Manifest 0.2.12
(seventeen blocks, 329 items, seventeen block-entity types).

Deviations and absent parts, recorded not faked:

- **Deviation fix (the 0.2.11 one-tank shape).** Upstream never
  converts in the accumulator's own tank. This port now matches: no
  fluid handler below freezes the tick (progress kept, crystal and
  evaporant untouched), a full or foreign output resets progress
  (`stopProcessing`), and the result lands below whole. A user-visible
  consequence: an accumulator placed alone (0.2.11's working shape) now
  does nothing until a tank stands under it, and an empty bucket draws
  the result out of the **tank**, not the accumulator — upstream's
  behaviour in both cases.
- **First tank only.** The output below is read at its first tank
  (index 0): every tank this port declares, and the Sal Ammoniac Tank,
  has exactly one; upstream asks the whole handler. A multi-tank
  handler below would be read at its first tank here.
- **Atomic push.** The craft's fill runs in one transaction and a
  short push spends nothing; upstream fills EXECUTE after simulating
  the same handler in the same tick, so a short push cannot be
  observed there either.
- The tank's and accumulator's GeckoLib bodies/renderers, bubble
  particles and tooltips are not ported (furnace placeholder, as the
  other GeckoLib bodies').

### Coverage

| Family | State | Proof |
|---|---|---|
| water + crystal → sal ammoniac 1000 mB **in the tank below** | tested | unit `the_evaporant_drains_and_the_result_pushes_below`, `no_output_tank_freezes_progress`; in game phase O (parsed info on the tank: `Sal Ammoniac Tank at [202, 101, 10]: fluid theurgy:sal_ammoniac x1000`; accumulator solute empty, fluid empty — evaporant drained, crystal spent) |
| water alone → sal ammoniac 100 mB below | tested | unit `water_alone_makes_100_mb_of_sal_ammoniac`; in game phase O second rig (parsed tank info `x100`, accumulator drained) |
| crystallized water/lava → water/lava 1000 mB below | unit-tested, generator-carried | `crystallized_solutes_make_their_fluid_with_no_evaporant`, `the_evaporant_drains_and_the_result_pushes_below` (no evaporant: own tank untouched) |
| no tank below (upstream gate) | tested | unit `no_output_tank_freezes_progress` (progress frozen at 50 across 120 tankless ticks, resumes after); in game phase O third rig on stone: crystal + water kept, progress 0 after 180 ticks |
| full/foreign output backpressure | unit-tested | `a_full_or_foreign_output_tank_stops_progress` (500 mB room and lava below both reset progress to 0; exact-fit 1000+1000 accepts) |
| dry control (crystal, no evaporant, tank present) | tested | in game phase O: 180 ticks, crystal kept, both tanks empty, progress 0; unit `dry_and_wrong_contents_never_match` |
| tank bucket drain / fill | tested (drain in game; fill unit) | in game phase O: one empty bucket on the tank draws `theurgy:sal_ammoniac_bucket` (inventory 0 -> 1), tank empty; unit `the_tank_takes_whole_buckets_of_any_fluid` (any-fluid fill incl. lava, foreign/top-up refusals) |
| sneak-empty-hand void (tank and accumulator) | unit-tested pure rule | `the_tank_takes_whole_buckets_of_any_fluid` (`VoidAll`); glue not exercised in the e2e leg |
| tank block + crafting recipe + loot | tested | in game phase A/O (given, placed under/over the accumulator, read back); crafting/loot dialect-checked (37 files) |
| eight-process regressions | tested | in game phases A–N unchanged in the same run (calcination, distillation, liquefaction, fermentation, digestion, incubation, reformation, accumulation) |

Not ported (unchanged gaps): the tank's GeckoLib rendering, the
accumulator's bubble particles and tooltips, multi-tank handlers below
(first-tank read, above), the remaining apparatus in the gap list.

### Verification (0.2.12, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 9 passed, 4 failures
(`no_output_tank_freezes_progress`, `a_full_or_foreign_output_tank_
stops_progress`, `the_evaporant_drains_and_the_result_pushes_below`,
`the_tank_takes_whole_buckets_of_any_fluid` against the stubs; a first
red attempt died on a stub signature typo, kept as
`cargo-test-red-compile.log`). Green: **94 passed** (91 previous + 3 new
gate/tank tests; the 0.2.11 `result_tank` test replaced by the
drain/push test). Ladder ran in `build-slot.sh` leases with
`BUILD_LOCAL=1` scoped to the unit/clippy/fmt/package steps (the steps
prior slices scoped local; the package step also set
`HORIZON_SDK_BASE`); in-game legs via `ports/tools/launcher-game.sh run
theurgy` (scoped launcher step, its own slot lease; `BUILD_LOCAL` unset
there; the default leg ran `--rebuild`).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **94 passed; 0 failed**, `TEST_EXIT:0` (re-run on final code `TEST2_EXIT:0`) | `evidence/theurgy/saltank/sdk-test-final.log`, `sdk-test-final2.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` (first pass: 2 lints fixed — `question_mark`, `unnecessary_map_or`) | `…/sdk-clippy-final.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged (`0d88a37d…`) | same lease |
| generators | `gen_recipes.py --check` (86+45+358+286+31+287+631+4 match the jar), `gen_tag_members.py --check`, `assemble_content.py --check` (897 files) — all exit 0; `check_261_dialect.py` on the tree and the delivered package (37 files ok) | `…/gen-checks.log`, `…/dialect-check.log`, `…/dialect-package.log` |
| `cargo horizon-mod build` (twice) | byte-identical (`cmp` against the delivered bytes) | `…/sdk-package.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.12 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **384,184 B**, SHA-256 `53f33a8b0e13f9c47bcff8fe9956ddc118413d3d0a01fc75ab29521f2aaddd00`, exit 0 | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` (`HORIZON_SDK_BASE` set) | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 (915 entries, runtime byte-identical) | `…/verify-sdk-package.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–N unchanged (calcination, distillation, liquefaction, fermentation, digestion, incubation and reformation regressions all green in the same run); O: tank+accumulator rig — dry control 180 ticks at progress 0 with both tanks empty, water bucket fills the accumulator to `minecraft:water x1000`, then parsed info on the **tank below** reads `fluid theurgy:sal_ammoniac x1000` with the accumulator's evaporant drained and the crystal spent; one empty bucket on the tank draws the bucket back out (inventory 0 -> 1); water alone at a second rig reads `x100` in its tank below; a tankless accumulator on stone keeps crystal+water at progress 0 for 180 ticks (upstream gate) | `…/e2e-default.log` (one phase-O echo line reads `tank below  x` — the script echoed fields the accumulator info had just overwritten; the parsed tank lines above it are the assertion evidence, and the echo is fixed in the script) |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (fails at E's flipped count, `expected 8` got 9; O's tank expectations flip in the script too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy --strict` | `SKILLS GATE: PASS`, exit 0 | run in session |

Package 0.2.12: **384,184 B**, SHA-256
`53f33a8b0e13f9c47bcff8fe9956ddc118413d3d0a01fc75ab29521f2aaddd00`
(delivered at `ports/theurgy/theurgy.hmod`; the in-game legs ran on
these exact bytes via the `--rebuild` export). Mininaut PR #1 was
reference only; no code was copied — the gate, push and tank are
derived from the 1.78.0 jar in this port's style, and `runtime.rs`
did not move. No publishing here, per the brief: the orchestrator
appends this green slice to retained PR #1922.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Caloric Flux Emitter — remote heat (0.2.13, 2026-12-11)

Remote heat, at last: `theurgy:caloric_flux_emitter` is a mercury-flux
store (capacity 1,000, `CaloricFluxEmitterBlockEntity.CAPACITY`) fed by
an adjacent mercury catalyst's pushes (either neighbour direction, as
the sulfuric emitter), which every 20 ticks — while enabled (no active
neighbour redstone signal) and while its one linked target could craft
(`CraftingHeatReceiver.readyToReceive`) — spends 100 stored flux to set
that target's saved `hotUntil` to now + 120 ticks. The heat consumers
(oven, distiller, cauldron, incubator) already sample every 20 ticks:
heated is now a lit brazier below **or** `hotUntil > now`, so a linked
consumer on plain stone crafts with no brazier at all. Linking is the
port's emitter-click shape (as reformation's): click a heat consumer
with the emitter in hand to attach it to the nearest placed emitter
within range 8, replacing its previous target; the reformation-style
client selection/highlighting is not ported. Two shaped crafting
recipes (campfire and lava bucket over gold, a mercury and stones) and
the loot table are carried in the 26.3 dialect; the jar's plain
Blockbench body models/textures carry over. Evidence:
`evidence/theurgy/fluxemitter/jar-inventory.log`.

**Surface verdict (grepped first, at `11cd443`): present, not blocked —
no part is `blocked(<symbol>)`.** `LevelRef::has_neighbor_signal` (the
redstone gate), `BlockEntityRef::{data,merge_data}` (the target's
`hotUntil` write and the link's saved target, the catalyst-push
precedent), a declared block-entity type and Part, and walkable
neighbour scans within 8 blocks from the consumer/emitter ticks
(`evidence/theurgy/fluxemitter/surface-grep.log`).

Deviations and recorded choices:

- **Range is inclusive.** Upstream keeps a selected point only while
  `closerThan(emitter, 8)` — squared distance *under* 64 — which drops
  a target exactly 8 blocks away although the Hermetica book promises
  "maximum range is 8 blocks". The port follows the book (≤ 64),
  pinned by `caloric::tests::fed_at_eight_blocks_heats` /
  `nine_blocks_is_out_of_range`.
- **One linked target max** (upstream's `selectedPoints` holds one for
  this emitter); a consumer can be heated by a linked emitter, a lit
  brazier below, or both — brazier heat is checked first and spends no
  flux.
- **The emitter holds flux, not items:** no container, no item clicks
  (an empty hand prints its status as text, as the sulfuric emitter's
  does); `facing`/`enabled` block-state variants fold to one state,
  the readout carrying `enabled`.
- **Ready means could-craft-now**, recomputed from the live slots
  (`consumer_ready`): upstream samples `couldCraftLastTick`. A consumer
  that cannot craft is never pushed, so no flux is spent heating idle
  apparatus.

### Coverage

| Family | State | Proof |
|---|---|---|
| fed emitter, exactly 8 blocks, not under (oven) | tested | in game phase P (parsed info: progress 79/100 at `heatCache 1`, then `output theurgy:alchemical_salt_strata x1`); unit `fed_at_eight_blocks_heats`, `push_lands_every_twenty_ticks` |
| distance 9 / diagonal overflow | unit-tested | `nine_blocks_is_out_of_range` (9, (8,1), (5,5,4) all out) |
| unfed emitter (flux < 100) | tested + unit | in game phase P cold control (240 ticks: blackstone kept, progress 0, `heatCache 0`, emitter `flux 0`); unit `unfed_emitter_never_pushes` |
| redstone gate | tested + unit | in game phase P (redstone block beside the emitter: `enabled false`, oven `heatCache 0`/progress 0 with blackstone kept after the residual hot window expires, craft resumes once removed); unit `redstone_off_never_pushes` |
| second consumer kind (distiller) | tested | in game phase P (retargeted fed emitter: distiller `heatCache 1` at progress 87/100, bread → one mercury shard) |
| not-ready / still-hot consumer spends nothing | unit-tested | `not_ready_consumer_is_not_heated`, `still_hot_consumer_is_not_reheated`, `hot_until_gates_the_consumer_sample`, `the_jar_store_numbers` |
| emitter block + crafting recipes + loot | tested | in game phase A/P (given, placed, linked, read back); crafting/loot dialect-checked (40 files with the package) |
| brazier-below regressions + eight processes | tested | in game phases A–O unchanged in the same run |

Not ported (unchanged gaps): the Capability-based foreign heat
receiver (`HEAT_PROVIDER`), the emitter's client selection UI,
highlights, projectile/particle visuals and tooltips.

### Verification (0.2.13, pin `11cd443`)

TDD red first (predecessor, adopted): `cargo-test-red.log` /
`cargo-test-red2.log` / `cargo-test-red3.log` in
`evidence/theurgy/fluxemitter/` (stub failures before the caloric
rules). Green: **104 passed** (94 previous at 0.2.12 + 10 caloric;
`runtime.rs` byte-identical `0d88a37d…`). The in-game leg needed three
harness fixes after the predecessor's nine attempts, kept as
`e2e-default-attempt*.txt`: phase P builds its rig on a fresh column
(PX=240 — the A–O rigs at x=198..204 block its sightlines) with a
loaded-chunk floor fill; `parse_info.py` accepts the readout's
`enabled true` spelling; and the redstone leg powers the emitter off
*before* reloading the blackstone and waits out the residual 120-tick
hot window (it outlasts a 100-tick craft — attempt 12 crafted from the
residual window). Ladder ran in `build-slot.sh` leases with
`BUILD_LOCAL=1` scoped only to the unit/clippy/fmt/package/check steps
(the steps prior slices scoped local; the package/check steps also set
`HORIZON_SDK_BASE`); in-game legs via `ports/tools/launcher-game.sh
run theurgy` (its own slot lease; `BUILD_LOCAL` unset there).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **104 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/fluxemitter/sdk-test-final.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy-final.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged (`0d88a37d…`) | `…/sdk-fmt-final.log` |
| generators | `gen_recipes.py --check` (86+45+358+286+31+287+631+4 match the jar), `gen_tag_members.py --check`, `assemble_content.py --check` (907 files) — all exit 0; `check_261_dialect.py` on the tree and the delivered package (40 files ok) | `…/gen-checks-final.log` |
| `cargo horizon-mod build` (twice) | byte-identical to the delivered bytes (`694b7f01…` both, `cmp`-equal sha) | `…/sdk-package2.log`; re-run in session |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.13 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **393,166 B**, SHA-256 `694b7f01688aabd26a0f873e24eb80be595677fdedd3f4b61ae64b670de55474`, `CHECK_EXIT:0` | `…/sdk-check-final.log` |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` (`HORIZON_SDK_BASE` set) | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | `…/verify-sdk-package-final.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–O unchanged (all eight process regressions green in the same run); P: fed emitter 8 blocks from a stone-backed oven reads `heatCache 1` (progress 79/100) and crafts one strata salt, redstone gates it off and depowering resumes the craft, an unfed emitter never heats its oven (cold control), and the fed emitter retargeted heats a distiller into one mercury shard | `…/e2e-default.log` (attempts kept) |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (`one packed ice gave … x9, expected 8`) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy --strict` | `SKILLS GATE: PASS`, exit 0 | run in session |

Package 0.2.13: **393,166 B**, SHA-256
`694b7f01688aabd26a0f873e24eb80be595677fdedd3f4b61ae64b670de55474`
(926 entries; delivered at `ports/theurgy/theurgy.hmod`; the in-game
legs ran on these exact bytes). Mininaut PR #1 was reference only; no
code was copied — the store, push and sampling are derived from the
1.78.0 jar in this port's style, and `runtime.rs` did not move. No
publishing here, per the brief: the orchestrator appends this green
slice to retained PR #1922.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Mercurial logistics — nodes + copper wire (0.2.14, 2026-12-11)

The wire graph, at last: five logistics blocks and the copper wire item
that joins them. Upstream's shape, measured from the jar
(`evidence/theurgy/logistics/jar-inventory.log`): a copper wire
(`WireItem`, Manhattan range 32) joins any two `HasWireEndPoint` blocks
into an undirected graph saved per level (`logistics/Wires.java`); leaf
nodes attached to a target block's capability form sub-networks keyed by
(capability, frequency), and an extractor moves substance to its
inserters round-robin — fluids up to 5,000 mB and items one 64-stack
from its first matching slot, every 20 ticks
(`LogisticsFluidExtractorBehaviour`, `LogisticsItemExtractorBehaviour`).
The connector node is a pure graph hop (no block entity upstream).

**Count correction, recorded:** the gap line said "six logistics
nodes". The jar registers **five** logistics blocks
(`BlockRegistry.java:187-228`: `logistics_connector_node`,
`logistics_item_extractor`, `logistics_item_inserter`,
`logistics_fluid_extractor`, `logistics_fluid_inserter`) plus the
`copper_wire` item. There is no sixth block; `FINDINGS.md`'s "six" is
corrected by this derivation. No logistics or wire recipe names a sal
ammoniac ore (checked over every jar recipe naming a node or the wire),
so the ores stay the separate later family: **not pulled in**.

**Surface verdict (grepped first, at `11cd443`; `surface-grep.log`):
present, not blocked — no part is `blocked(<symbol>)`.**
`LevelRef::capability` with the `FLUIDS` and `ITEMS` capability
constants (`ResourceHandler::{amount,resource,capacity,insert,extract,
insert_any,size}`), `Registrar::block_fluids`/`block_container` (the
shipped tanks/vats precedent), declared block-entity types and Parts,
`BlockEntityRef::{data,merge_data}` (wire neighbours in the saved
compound), and `LevelRef::game_time` for the slow tick.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`), so
logistics is a ninth pure module, `src/logistics.rs` (9 tests):
`can_wire`/`toggle_wire`/`reachable_from` (the wire graph),
`round_robin_next`, `extraction_due`, `fluid_extraction`,
`item_space`/`item_extraction` (the whole derived amount per slow tick:
source contents, per-tick cap and destination room, nothing when
disconnected, disabled, mismatched in frequency, full or foreign).
Glue in `src/support.rs`/`src/lib.rs`: a declared block-entity type and
Part each for the five blocks; the extractor ticks (fluid: simulate on
the read contents, then fill-then-drain in one transaction; item:
insert-then-extract the accepted count in one transaction); wire
clicks on every logistics block (first click stores the endpoint, the
second joins or removes the wire and spends/refunds one copper wire);
an empty hand prints the node's wire and reachable-node counts as text;
and `/theurgy info` (`Mercurial Fluid Extractor at … target …, wires …,
inserters …`, and the four siblings). Content (958 files): the five
blocks with their carried Blockbench models/templates/textures (the
connector node's block model is upstream's connection-node model), their
shaped crafting recipes and loot tables, the extractor/inserter
shapeless conversions, the copper wire item with its shaped recipe
(cm c → 10) — all in the 26.3 dialect (`c:bricks/normal` and
`c:dyes/blue` resolved by `gen_tag_members.py`). Manifest 0.2.14
(twenty-three blocks, 336 items, twenty-three block-entity types).

Deviations and absent parts, recorded not faked:

- **The connector node has a block entity here** (upstream: none). Its
  wire neighbours must live somewhere the tick can read them back, so
  the port stores them in a declared type's saved compound; the
  deviation is observable only as the node now forming an entity.
- **Leaf targets are the first adjacent handler in a fixed face order**
  (up, down, north, south, east, west), not upstream's placement-facing
  target recorded by the node's `BlockItem` (the block behind its
  facing). A `setblock`-placed node has no such record, and the harness
  places that way; a rightly built rig puts exactly one handler beside
  a node. The wand's direction override is not ported.
- **The pending wire endpoint is session state**, where upstream keeps
  it on the wire item's stack; the spend/refund of the wire item also
  applies in creative (no instabuild read at this pin).
- **Frequency is always 0 and filters are not ported** (the mercurial
  wand and the list/attribute filter items stay in the gap list), so
  every reachable inserter of the matching capability is a target and
  the distributor is round-robin only, as upstream's default.
- **Slow ticks use the bare game tick** (`gameTime % 20 == 0`); upstream
  adds a per-node random offset under 20 once at construction.
- **No wire rendering** (slack curves, endpoint highlights, status
  outlines upstream): the wire exists as graph state and readout text.
- **Breaking a node does not refund its wires upstream-style**: the
  neighbours' saved lists keep the stale position, which the scan then
  finds empty and inert. Removing a wire by re-clicking both ends with
  the copper wire is ported.

### Coverage

| Family | State | Proof |
|---|---|---|
| copper wire rules (range 32 Manhattan, no self-wire, toggle) | tested | unit `wires_join_within_manhattan_32`, `toggling_a_wire_adds_then_removes_it`; in game phases Q/R (clicks join, readouts count wires) |
| connector node as graph hop | tested | in game phase Q (extractor → connector → inserter; parsed `wires 2`, far tank filled) |
| fluid extractor/inserter transfer (whole derived amount) | tested | unit `connected_tanks_move_the_whole_derived_amount`; in game phase Q (bucket 1000 mB crosses whole, source drained) |
| disconnected fluid control | tested | in game phase Q (160 ticks unwired: far tank empty, source kept); unit `disconnected_disabled_and_foreign_never_move` |
| full/foreign destination refusal | unit-tested | `disconnected_disabled_and_foreign_never_move` (lava-held and full tanks) |
| item extractor/inserter transfer (≤64 from first non-empty slot) | tested | unit `items_move_at_most_64_when_connected`, `item_space_tops_up_only_like_stacks`; in game phase R (5 stone chest-to-chest over one wire) |
| disconnected item control | tested | in game phase R (unwired inserter's chest stays empty) |
| round-robin over multiple inserters | unit-tested | `round_robin_advances_and_wraps` |
| five blocks + copper wire items, crafting recipes + loot | tested | in game phases A/Q/R (given, placed, wired, read back); crafting/loot dialect-checked |
| nine-process + caloric regressions | tested | in game phases A–P unchanged in the same run |

Not ported (unchanged gaps): the mercurial wand (frequency, enabled and
direction modes), list/attribute filters, wire rendering and status
highlights, the wire-refund drop on break (above), foreign-mod
capability targets beyond what the shipped handlers answer.

### Verification (0.2.14, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 7 logistics failures against the
stubs. Green: **113 passed** (104 previous + 9 logistics;
`runtime.rs` byte-identical `0d88a37d…`). Ladder ran in `build-slot.sh`
leases with `BUILD_LOCAL=1` scoped only to the unit/clippy/fmt/package/
check steps (noted per run in the slice report); in-game legs via
`ports/tools/launcher-game.sh run theurgy` (its own slot lease;
`BUILD_LOCAL` unset there).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **113 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/logistics/sdk-test-final.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy-final.log` |
| `cargo fmt --check` | `FMT_EXIT:0`, `runtime.rs` sha unchanged | same lease |
| generators | `gen_recipes.py --check`, `gen_tag_members.py --check` (incl. `c:bricks/normal`, `c:dyes/blue`), `assemble_content.py --check` (958 files), `check_261_dialect.py` on tree and package | `…/gen-checks.log`, `…/dialect-check.log` |
| `cargo horizon-mod build` (twice) | byte-identical (`cmp`) | `…/sdk-package.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.14 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, exit 0 | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, exit 0 (`HORIZON_SDK_BASE` set) | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 | `…/verify-sdk-package.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–P unchanged (all nine process and caloric regressions green in the same run); Q: bucket-filled tank, 160 ticks disconnected (far tank empty, source kept), wired through a connector node, then parsed info reads the far tank at `theurgy:sal_ammoniac x1000` with the source drained; R: 5 stone chest-to-chest over one item wire, disconnected control empty first | `…/e2e-default.log` |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (Q's 1000 mB and R's 5 stone expectations flip in-script too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy --strict` | `SKILLS GATE: PASS`, exit 0 | run in session |

Package 0.2.14: **425,451 B**, SHA-256
`0866544f3ffa20d90f6b31b84fda4d1cfc4ccc4dab8446be1a4023166597f8a1`
(978 entries; delivered at `ports/theurgy/theurgy.hmod`; the in-game
legs ran on these exact bytes). Mininaut PR #1 was reference only; no
code was copied — the graph, rates and content are derived from the
1.78.0 jar in this port's style, and `runtime.rs` did not move. No
publishing here, per the brief: the orchestrator appends this green
slice to retained PR #1922.

One defect this slice's first in-game leg found and fixed, kept here
because it is the class of bug the nine-process regressions cannot see:
the extractor tick seeded its wire BFS from `block_entity(self)`, which
answers nothing while a block entity is out of the world during its own
tick — the network read back correctly in every readout, and nothing
ever moved (`probe1.log`–`probe3.log`, counters in the readout). The
tick now seeds the BFS from the tick event's own saved compound
(`reachable_nodes_seeded`), the same read the oven's tick makes of
itself; `probe4.log` shows the 1000 mB crossing whole on the fixed
bytes before the full run above.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Sal Ammoniac Ores (0.2.15, 2026-12-12)

The last apparatus gap closes: `theurgy:sal_ammoniac_ore` and
`theurgy:deepslate_sal_ammoniac_ore` — content blocks on the vanilla
`minecraft:iron_ore` / `minecraft:deepslate_iron_ore` templates (the
deeperdarker ore precedent: template hardness 3.0/4.5 and the
correct-tool gate ride along), with the jar's loot tables (silk touch
takes the ore block, otherwise one sal ammoniac crystal with fortune's
`ore_drops` bonus and explosion decay), the jar's block tags
(`c:ores/sal_ammoniac` and its `c:ores` parent, `c:ores_in_ground/stone`
and `/deepslate`, and the two vanilla tags the jar appends to,
`mineable/pickaxe` and `needs_stone_tool` — the stone tier is the gate),
and the worldgen trio: configured feature (size 9, stone and deepslate
replaceables), placed feature (count 20, trapezoid −64..200), and the
`neoforge:add_features` biome modifier over `#minecraft:is_overworld`
at `underground_ores`. Evidence:
`evidence/theurgy/salammoniac/jar-inventory.log` (jar
`theurgy-1.21.1-neoforge-1.78.0.jar` `2165c808…2bc7dd`; upstream tag
`release/v1.21.1-1.78.0`, commit `95c01bbb…`; `DropExperienceBlock`
2–5 XP and strengths from `BlockRegistry` as recorded at 0.2.14).

**Surface verdict (grepped first, at `11cd443`;
`evidence/theurgy/salammoniac/surface-grep*.log`): present, not blocked
— no part is `blocked(<symbol>)`, worldgen included.** The pin docs
(`docs/modding/src/how-to/content-mods.md`, "A mod's own configured and
placed features") ship configured features at 26.3's
`data/<ns>/worldgen/feature/` plus NeoForge biome modifiers, silently
shipped packages carry the same trio (silentgems), and terrain reads it
back in game (phase S `find-block`: 1,113 ore blocks within 48, nearest
8.4 blocks). XP is not a content property at this pin (vanilla sampling
matches by vanilla id only), so it is the one code piece:
`BlockPart::exp_drop` (in `surface.json`, first answer replaces
sampling) answering `ores::experience_at` — the jar's uniform 2–5 draw
derived deterministically from the position, since a Part is handed no
level random; the range, not the draw sequence, is upstream's contract
(recorded deviation in the module doc). Silk touch needs no code: the
engine zeroes sampled experience under silk touch itself.

One dialect correction, engine-verified: vanilla 26.3's own ore tables
spell the silk branch `"condition": "minecraft:tool/can_silk_touch"`
(a predicate-registry id), but the campaign dialect checker flags every
string condition. The object the checker wants,
`{"type": "minecraft:tool/can_silk_touch"}`, fails closed in the
engine's condition match. The port ships the jar's inline predicate
instead — `"condition": {"type": "minecraft:match_tool", "predicate":
{...enchantments silk_touch ≥ 1...}}` — which the engine's `match_tool`
arm evaluates (enchantments predicate included) and the checker accepts
(53 files ok, tree and package). The silk leg in game proves it.

### Code shape

`src/runtime.rs` is **byte-identical** to 0.1.0 (SHA-256 `0d88a37d…`),
so the ores are a tenth pure module, `src/ores.rs` (4 tests): the two
ore ids and the crystal id, `ORE_XP` range 2–5, `experience_at`
(position-mixed uniform draw in range), and `drop_for` (silk touch →
ore block, else crystal — the jar alternatives' rule, pinned as the
census the loot tables are checked against). Glue: one
`SalAmmoniacOrePart` whose only method is `exp_drop`, attached once per
ore block in `support::declare` (plain `block_part`; the ores have no
block entity). Content (984 files, +26): the two blocks on their
templates with carried cube models/textures/blockstates, the jar loot
tables in the form above, `data/theurgy/worldgen/feature/
sal_ammoniac_ore.json` (the jar's configured feature flattened to
26.3's form: no `config` wrapper, plain-string states),
`worldgen/placed_feature/sal_ammoniac_ore.json` and
`neoforge/biome_modifier/add_sal_ammoniac_ore.json` as shipped, the six
block tag files, both ore names in lang, and the item tags
`c:ores/sal_ammoniac` + `c:ores_in_ground/*` resolved by
`gen_tag_members.py` from the jar's own `data/c/tags/item/...` files.

Two tag consequences ride along, both upstream's: the jar's
`data/c/tags/item/ores.json` nests `#c:ores/sal_ammoniac` into `#c:ores`,
so the calcination ore recipe (1 ore → 3 mineral salts) now takes the
sal ammoniac ores too (`gen_tag_members.py` appends the nest for
`c:ores` only; runtime matching is the engine's tag read, `runtime.rs`
unchanged); and `c:ores_in_ground/stone|deepslate` (NeoForge's generated
vanilla lists) gain their one theurgy member each from the jar append.

### Coverage

| Family | State | Proof |
|---|---|---|
| stone ore, stone pickaxe → 1 crystal + XP | tested | unit range/determinism; in game phase S (break reply `drops {crystal: 1}`, `xp total 0 -> 4`, parsed inventory +1) |
| deepslate ore, stone pickaxe → 1 crystal | tested | in game phase S (break reply drops crystal 1, inventory +1) |
| bare hand → nothing (needs-stone-tool gate) | tested | in game phase S (306-tick hand break, `drops {}`, inventory +0); unit tag census via generator |
| silk touch → ore block, no crystal, no XP | tested | in game phase S (iron pickaxe `minecraft:enchantments silk_touch 1` in the break reply's held components; `drops {theurgy:sal_ammoniac_ore: 1}`) |
| fortune crystal multiplier | carried, not asserted in game | the jar's `apply_bonus ore_drops` rides in the loot table (dialect-checked); its count is a draw (1–4 at Fortune III), so no in-game number is asserted — stated scope |
| generated worldgen (configured/placed/biome modifier) | tested | in game phase S: fresh overworld at 5000,5000, `find-block theurgy:sal_ammoniac_ore 48` → count 1113, nearest [4998,56,5001] at 8.4 blocks |
| XP range 2–5 | tested | unit (range over 65k positions, all four values occur) + in game (`xp.total` 0 → 4) |
| ore blocks/items register, loot dialect | tested | in game phase S (placed by id, broken, silk-dropped item picked up); dialect checker 53 files ok tree + package |
| nine-process + caloric + logistics regressions | tested | in game phases A–R unchanged in the same run |

Not ported (unchanged gaps): the fortune count asserted in game (above,
a stated scope choice, not a gap in the table), the 9 advancements, jars
and divination rods and filters, the GeckoLib renderers and tooltips,
modded members of the ore tags beyond this mod.

### Verification (0.2.15, pin `11cd443`)

TDD red first: `cargo-test-red.log` — 114 passed, 3 ore failures
(stub range/drop). Green: **117 passed** (113 previous + 4 ores;
`runtime.rs` byte-identical `0d88a37d…`). One glue compile error kept
(`sdk-test-glue1.log`: `block_part` takes the key by value, returns
`()`). Ladder ran in `build-slot.sh` leases with `BUILD_LOCAL=1`
scoped only to the unit/clippy/fmt/package/check steps (said per run
here as the brief requires); in-game legs via
`ports/tools/launcher-game.sh run theurgy` (its own slot lease;
`BUILD_LOCAL` unset there; the first leg `--rebuild`, the rest on the
same export because only the un-packed `tools/e2e.sh` moved). The
package build needed the established `rm -f Cargo.lock` first: with a
lock in the tree the packer carries it and verify-sdk-package fails the
R10 check (first attempt kept in `sdk-package.log`/`verify-sdk-package.log`,
the lock-free bytes are the delivered ones).

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` | **117 passed; 0 failed**, `TEST_EXIT:0` | `evidence/theurgy/salammoniac/sdk-test2.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | `CLIPPY_EXIT:0` | `…/sdk-clippy-fmt.log` |
| `cargo fmt --check` | `FMTCHECK_EXIT:0`, `runtime.rs` sha unchanged | `…/sdk-fmt.log` |
| generators | `gen_recipes.py --check` (86+45+358+286+31+287+631+4 match the jar), `gen_tag_members.py` (c:ores 21 incl. both ores; ores_in_ground 9 each), `assemble_content.py --check` (984 files) — all exit 0; `check_261_dialect.py` on tree and package (53 files ok) | `…/gen-checks.log`, `…/dialect-check2.log`, `…/gen-tag-members.log` |
| `cargo horizon-mod build` (twice, lock-free) | byte-identical (`cmp`), `CHECK_EXIT:0` | `…/sdk-package3.log`, `…/sdk-package4.log` |
| `cargo horizon-mod check theurgy.hmod` | `theurgy 0.2.15 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **436,294 B**, SHA-256 `37ee34dc2201ccd68268dca0b8dbdd4f475a69bb8918d5255039d84f89e26521`, exit 0 | same |
| `cargo horizon-mod fits theurgy.hmod --build 11cd443` | `11cd443  made for`, `FITS_EXIT:0` (`HORIZON_SDK_BASE` set) | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 (1,005 entries, runtime byte-identical) | `…/verify-sdk-package2.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–R unchanged (all nine process, caloric and logistics regressions green in the same run); S: stone ore +1 crystal with `xp total 0 -> 4`, deepslate ore +1 crystal, bare hand 306 ticks and no drop, silk-touch iron pickaxe drops the ore block itself, and `find-block` in fresh overworld reads 1,113 generated ore blocks (nearest 8.4 blocks) | `…/e2e-default.log` (harness attempts kept as `e2e-default-attempt*.txt`: K's flowing-fluid cell, the x=280 void falls, the missed orb poll, the lost silk selection) |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (fails at E's flipped count, `expected 8` got 9; S's crystal expectation flips in-script too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-skills.py --notes ports/theurgy --strict` | `SKILLS GATE: PASS`, exit 0 | run in session |

Package 0.2.15: **436,294 B**, SHA-256
`37ee34dc2201ccd68268dca0b8dbdd4f475a69bb8918d5255039d84f89e26521`
(1,005 entries; delivered at `ports/theurgy/theurgy.hmod`; the in-game
legs ran on these exact bytes). Mininaut PR #1 was reference only; no
code was copied — the range, loot conversion, tags and worldgen files
are derived from the 1.78.0 jar in this port's style, and `runtime.rs`
did not move. No publishing here, per the brief: the orchestrator
appends this green slice to retained PR #1993.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Divination rods (0.2.16, pin `11cd443`)

The nine rods close the item gap beside the ores. Jar-first derivation
(`evidence/theurgy/divinationrods/jar-inventory.log`, javap dumps in the
same folder) corrected the brief's premise: there are **no**
mercury/salt/niter rods in the jar — the nine are four generic tiers
(`divination_rod_t1..t4`, manually attunable by shift-click), the
amethyst rod (pre-attuned to `minecraft:budding_amethyst`) and four
sulfur-attuned rods (`common`/`abundant`/`rare`/`precious`, attuned at
craft from the sulfur's source). Every rod: range 96, use duration 40
ticks, uses (max damage) t1 8 / t2 16 / t3 32 / t4 128 / abundant 16 /
common 16 / rare 32 / precious 32 / amethyst 16; mining tiers STONE /
IRON / DIAMOND / NETHERITE for t1–t4 (the attune gate reads the tier's
`needs_*_tool` block tag), STONE for the pre-attuned five.

Behaviour (upstream `DivinationRodItem`): shift-click a block attunes
when the tier gate, the rod's allowed-blocks tag and its (empty)
disallowed tag pass, in that order — refusals are tier-too-low /
not-allowed / disallowed, and pre-attuned rods refuse manual
attunement outright. Right-click in air with a link starts the 40-tick
search (distance bucket 8, searching); finishing scans the ±96 cube for
the nearest linked block (a linked block also matches its
`c:ores/<stem>` tag members and its deepslate variant; a linked tag
matches its block-tag members), records position + horizontal distance
bucket (0–6 by jar thresholds, 7 not found), wears one use and starts
the 40-tick cooldown. Sulfur rods take their link at craft time from
the sulfur stack's source (item or tag), translated source-item/tag →
block/block-tag by upstream's stem rules — derived statically here into
197 sulfur links (3 ambiguous by file order, 87 untranslated; counted
in `tools/divination_links.json`).

### Surface verdict and code shape

Present at `11cd443`, **no part `blocked(<symbol>)`** except the model
predicate poses below: one stateless `ItemPart` (`DivinationRodPart`)
on all nine rods — `use_on` attune, `use_item` start/no-link,
`use_duration` 40, `use_animation` Bow, `release_using` early distance
— plus `Hooks::living_entity_use_item_finish` (the synchronous scan)
and `Hooks::item_crafted` (the craft-time stamp). State lives in
`minecraft:custom_data` under `theurgy_divination` (linked_block /
linked_tag / pos / found / distance); `/theurgy rod` is the readout in
upstream's tooltip words. Pure rules in `src/divination.rs` (10 tests:
rod census, bucket thresholds, refusal order, ore-tag/deepslate rules,
tag/item translation, the sal-ammoniac link, scan matching, nearest
pick); `runtime.rs` byte-identical (`0d88a37d…`) throughout. Content
via `tools/assemble_content.py`: nine items on the `minecraft:stick`
template with `max_damage` = uses and a 2.0 s `minecraft:consumable`
component (the engine's timed-use synthesis — a Part's duration answer
alone never started the use client-side in attempts 37–83; BHC hearts
and the coffee cup are the stick-template precedents), frame-0
models/textures, lang names, nine shaped recipes, the four
`divination_rod_t{1..4}_{allowed,disallowed}_blocks` tag files and the
four nested `alchemical_sulfurs/<tier>` item tags.

Deviations, recorded: the scan runs synchronously at finish on the
server (upstream scans progressively on the client over the 40 ticks;
its result projectile, sounds and particles are not ported); the
distance model predicates (tint/searching frames driven by
`theurgy:divination_distance`) are `blocked(model predicate on custom
component)` — frame 0 ships; the sulfur rods' custom
`theurgy:divination_rod` recipe type ships as
`minecraft:crafting_shaped` with the attunement stamped by
`item_crafted` instead of at assembly (the amethyst result component
is dropped for the same reason); upstream's tooltip "Found" line is
the port's `/theurgy rod` readout + finish feedback.

### Coverage

| Family | State | Proof |
|---|---|---|
| nine rod items register | tested | in game phase T: all nine ids giveable, counted in inventory |
| t1 shift-attune to iron ore | tested | in game phase T (`attuned to minecraft:iron_ore, distance 8` parsed) |
| tier-too-low refusal (diamond ore on t1) | tested | in game phase T (still attuned to iron, parsed); unit refusal-order census |
| held search reports the placed target | tested | in game phase T (`Found minecraft:iron_ore at [280, 101, 0], distance 0`, inventory components `{distance:0, found, linked_block, pos:[280,101,0]}` parsed) |
| removed target reports nothing | tested | in game phase T: coal-attuned t1, coal removed → `attuned to minecraft:coal_ore, distance 7`, no Found (parsed absence) |
| out-of-range target reports nothing | tested | in game phase T: coal ore 98 blocks away, read back loaded → no Found, distance 7 |
| unlinked rod answers no-link | tested | in game phase T (`not attuned to any material` parsed on t2) |
| pre-attuned rod refuses manual attunement | tested | in game phase T (common sulfur rod shift-click on iron ore → still unattuned) |
| abundant sulfur rod crafts at the table | tested | in game phase T craft leg (grid filled per the jar pattern, result slot = abundant rod, sulfur −1 and glass −2 consumed, grid emptied — parsed counts) |
| sulfur rod searches its stamped link | tested | in game phase T (`Found theurgy:sal_ammoniac_ore at [280, 101, 6], distance 0` — proves the `item_crafted` stamp to the `c:ores/sal_ammoniac` tag link) |
| t2–t4 tiers, amethyst + common/rare/precious sulfur rods | carried, unit-tested; not each searched in game | one generic (t1) and one sulfur (abundant) rod are searched in game; the other seven share the same Part and pure rules (census/translation/link unit tests, dialect-checked recipes) — stated scope |
| distance model poses (tint/searching frames) | blocked(model predicate on custom component) | frame 0 only |
| progressive client scan, projectile, sounds, particles | not ported | synchronous server scan at finish (deviation above) |
| A–S regressions (nine processes, caloric, logistics, ores) | tested | in game phases A–S unchanged in the same run |

### Harness defects found by this slice (no product defect)

Attempts 37–88 chased a search that had already landed. Four harness
defects, all fixed in `tools/e2e.sh` (evidence: `probe-marker1.txt`,
`probe-tags1.txt`, `probe-craft5.txt`, attempts 89–96):

1. **`rod_line` read the oldest message, not the newest.** `ctl
   messages` is newest-first (the engine's `recent_lines` takes from
   the front), so `grep '^theurgy:' | tail -1` returned the attune
   readout for every later check and every search "failed" with
   distance 8 while the Found line sat in the window. Now `head -1`.
   The predecessor's staged marker verdicts (41/42/43 in the respawn
   brief) appear in no log — distances read only 0/5/8 — so they were
   re-derived: `probe-marker1` shows finish dispatching, the scan
   finding the ore, and the Found readout landing.
2. **Gold ore is not t1-attunable.** 26.3's `needs_iron_tool` tag
   contains gold ore, so t1 correctly refuses it (attempt91). The
   removed/out-of-range legs now use coal ore (attunable by t1,
   `#c:ores` member, not in `needs_iron_tool`).
3. **Craft placements misread the pattern's row 1.** `" RG"` places
   R@104/G@105; the leg placed R@103/G@104, so the grid never matched
   (the jar pattern is ` GS / RG / R ` at slots 101/102/104/105/106).
   Verified first in isolation (`probe-craft5/9`: wrong placements
   fail, correct ones craft t1 and, as a control, a vanilla axe).
4. **A crafting menu does not open under `--headless`.** Interact
   leaves the screen on inventory and `ctl screen` never answers
   usefully (attempts 94–95; `probe-craft1`). The craft leg now
   relaunches the same world `--offscreen` (the dialect leg's
   precedent and the control leg's quit/relaunch pattern).

### Verification (0.2.16, pin `11cd443`)

TDD red first: `cargo-test-red.log` (117 passed, 9 divination
failures on stubs). Ladder in `build-slot.sh` leases,
`CARGO_INCREMENTAL=0`, lock-free: unit/clippy/fmt/package forwarded
to the remote runner with `BUILD_LOCAL` unset (the forwarded `fits`
step failed on the remote (no SDK release for the build, logged in
`sdk-package18.log`), so the package step alone re-ran scoped-local
with `BUILD_LOCAL=1` — local bytes identical to the remote build);
in-game legs on the launcher-built export with `BUILD_LOCAL` unset.

| Step | Result | Evidence |
|---|---|---|
| `cargo test --offline` (forwarded) | **127 passed; 0 failed**, `TEST_EXIT:0` (117 previous + 10 divination) | `…/divinationrods/sdk-test3.log`, `sdk-test-fmt4.log` |
| `cargo clippy --all-targets --offline -- -D warnings` (forwarded) | `CLIPPY_EXIT:0` (one pre-existing `nonminimal_bool` at the accumulator empty-hand check rewritten boolean-identically for the remote toolchain) | `…/sdk-clippy-fmt3.log` |
| `cargo fmt --check` (forwarded) | `FMT_EXIT:0` | same |
| generators | `assemble_content.py --check` (1048 content files match the jar), `gen_recipes.py --check` (86+45+358+286+31+287+631+4 match the jar), `gen_divination.py --check` (197 links, 3 ambiguous, 87 untranslated; the generator now emits rustfmt's per-entry form so the check survives `cargo fmt`) | `…/gen-checks3.log` |
| dialect | `check_261_dialect.py` tree + package: 124 files ok | `…/dialect-check3.log` |
| `cargo horizon-mod build` (twice, lock-free, remote then local) | byte-identical (`cmp`), `CHECK_EXIT:0`, `FITS_EXIT:0` (`11cd443 made for`, local after the logged forwarded fits failure) | `…/sdk-package18.log`, `…/sdk-package19.log` |
| `cargo horizon-mod check` | `theurgy 0.2.16 (native-mod, format native-1/11cd4438…/e59da909…, for 26.3)`, **618,056 B**, SHA-256 `fc0116b41b64368911b516bb85118c0b344d085a0dc828267c63664517fc6947` | same |
| `verify-sdk-package.py theurgy` | **1/1**, exit 0 (1,070 entries, runtime byte-identical) | `…/verify-sdk-package3.log` |
| `tools/e2e.sh` (default) | **PASS** + `EXIT:0` — phases A–S unchanged; T: attune iron, tier refusal on diamond, held search `Found minecraft:iron_ore at [280, 101, 0], distance 0` (components parsed), coal attune + removed/98-block legs read attuned-to-coal distance 7 with no Found, unlinked and pre-attuned refusals parse, abundant rod crafted (sulfur −1, glass −2) and searches `Found theurgy:sal_ammoniac_ore at [280, 101, 6], distance 0` | `…/e2e-default.log` (attempt96; attempts 21–95 kept, four build-stub attempts renamed `.txt`) |
| `tools/e2e.sh` `SELFTEST=1` | **FAIL** + `EXIT:1` (fails at E's flipped count, `expected 8` got 9; T's expectation flips to the coal report too) | `…/e2e-selftest.log` |
| `python3 ports/tools/check-slice.py theurgy --strict` | exit 0 | run in session |
| `python3 ports/tools/check-e2e-logs.py theurgy --strict` | exit 0 | run in session |

Package 0.2.16: **618,056 B**, SHA-256
`fc0116b41b64368911b516bb85118c0b344d085a0dc828267c63664517fc6947`
(1,070 entries; delivered at `ports/theurgy/theurgy.hmod`; the in-game
legs ran on the same product source). The slice was finished by an
adoption respawn after two provider-outage deaths: predecessor work
adopted where logs proved it (jar gate, pure rules, content, glue,
attunement in game, 0.2.16 bump, the consumable-duration candidate),
re-derived where it did not (the marker verdict, the search legs, the
craft leg). No publishing here, per the brief: the orchestrator
appends this version to retained PR #1993.

**Changelog 0.2.16:** adds the nine divination rods — four attunable
generic tiers, the amethyst rod and four sulfur-attuned rods — with
shift-click attunement (tier/allowed-tag gates in upstream's order),
the 40-tick held search over a ±96 cube reporting the nearest linked
block and its distance bucket, early-release and not-found readings,
durability wear and cooldown, and craft-time attunement for the
pre-attuned rods. Deviations from upstream: the scan runs at finish
on the server instead of progressively on the client, the distance
model poses are not carried (frame 0), and the sulfur recipe type
ships as shaped crafting with the link stamped at craft time.

Skills: superpowers/using-superpowers,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

## Next slice

**Jars, filters and ceramic jars** — the remaining items gap line
("The other items: jars, filters, ceramic jars"): jar-first inventory
of the remaining jar item registrations (ids, recipes, use semantics —
storage/containment, filtering behaviour), then gate per part against
the pin (item carry + recipes expected; container/filter behaviour
against the shipped tank/container surface). Tier fit: `logic` beside
the shipped process surface. In-game assertion: craft or give each
carried jar/filter, use it on its jar-defined target (fill/filter
through the shipped tank surface where the jar says so), and assert
the parsed contents/count before and after; an out-of-family use
reads nothing; all prior families (nine processes, caloric, logistics,
ores, rods) green in the same run, `SELFTEST=1` ending `FAIL` +
`EXIT:1`.
