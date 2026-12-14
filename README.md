# Theurgy — Horizon SDK port (`0.3.1`)

Full native Horizon SDK port (`api = "0.2"`, Minecraft 26.3, pinned Horizon `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`) of **Theurgy 1.120.1** (`klikli-dev/theurgy`, `release/v26.3-1.120.1`).

- **Rust code (`src/`, manifests)**: MIT (`LICENSE`, `LICENSE-MIT`, `LICENSES/MIT.txt`).
- **Upstream assets & data (`assets/`, `data/`)**: CC-BY-SA-4.0 (`LICENSE-CC-BY-SA-4.0`, `LICENSES/CC-BY-SA-4.0.txt`) — the text upstream ships at the tag is the ShareAlike one — with the allocation and third-party notices (Modonomicon and CodeDefinedGUI sprites, CC-BY-4.0) in [`LICENSE-NOTICE.md`](LICENSE-NOTICE.md) and [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
- **Status**: what was checked on the published bytes — unit tests, clippy, rustfmt, `cargo horizon-mod build`/`check`/`fits`, and the in-game scenario suites of [`scenarios/`](scenarios/) on a Horizon game of the pinned build — is recorded with its results in [`RECEIPT.md`](RECEIPT.md), next to what was not checked. See [`notes.md`](notes.md) for the transfer map, bug fixes, and the remaining API gap (`portal.rs`).

## What is ported

- **Five processing machines + heat**: Pyromantic Brazier, Calcination Oven, Distiller, Liquefaction Cauldron, Fermentation Vat, Digestion Vat — driven by the pure `src/engine/` core and reload-stable server recipe cache (`tags_updated`).
- **Sal Ammoniac native world fluid & apparatus**: `data/theurgy/horizon/fluid/sal_ammoniac.json` + `register_fluid_models` (still/flow/overlay sprites), Sal Ammoniac Accumulator & Tank, `fluid_util::interact_with_fluid_handler` bucket/tank clicks.
- **Incubation, Reformation, Mercury Flux**: Incubator + 3 vessels (with `theurgy:tag` output resolution), Sulfuric Flux Emitter + source/target/result pedestals, Mercury Catalyst, Mercury Capacitor (per-side modes), Mercury Flux Emitter (separate Mercury Flux & FE buffers), Caloric Flux Emitter (`hotUntil`), and emitter point selection.
- **Items & Tools**: Double-high apparatus placement/break, directional attachment survival, Divination Rods (attunement, 3D spherical scan, 2D distance bucket, durability, cooldown, sulfur-attuned crafting), Mercurial Wand (5 modes), Copper Wire, Nexus UUIDs, full `TooltipHandler` Shift/Ctrl tooltips, derivative jar item decorations, and `/theurgy` + `/theurgy_probe` + `/theurgy_filter` commands.
- **Logistics & Filters**: Logistics Nexus, Connector Node, Item/Fluid Inserters & Extractors, Mercury Flux Connector, Capability Probe & Proxy, Copper Wire graphs, List & Attribute Filters (all 14 standard rules + 4 special rules + tag rules) over transactional `mod_api::ITEMS` / `mod_api::FLUIDS` + `move_resources`.
- **Worldgen**: Data-driven 26.3 `worldgen/feature/sal_ammoniac_ore.json` + `worldgen/placed_feature/sal_ammoniac_ore.json` + `Registrar::declare_biome_modifier`.
- **Client**: GeckoLib 5 `.geo.json` + `.animation.json` block entity renderer, `DigestionVatRenderer` vanilla parts, wire slack curves, reformation trails (glowing motes), emitter selection outlines, held-stack fit outlines, tank fluid quads, the sulfur/niter jar special item model (`theurgy:alchemical_derivative`), Modonomicon Hermetica book screen + per-player persistence, read-only recipe viewer, CodeDefinedGUI-style list and attribute filter screens, in-world and item HUDs, key mappings, and typed payloads (`theurgy:book`, `theurgy:wand_mode`, `theurgy:wand_frequency`, `theurgy:filter_edit`, `theurgy:selection`, `theurgy:hud_request`, `theurgy:hud_snapshot`). Zero `[[native.mixin]]` or `[[native.module]]` entries required.

## Layout

```
horizon-mod.toml        manifest: id "theurgy", version 0.3.1, api "0.2", [native] pins
Cargo.toml              only dependency: horizon-mod-api (re-exports serde_json)
src/
  lib.rs                single #[mod_api::horizon_mod] impl Hooks
  engine/               pure logic core (crafting, recipes, machines, wire, performance)
  registry.rs           29 block entities, 30 components, containers, fluid/energy caps, biome modifier
  recipes.rs            reload-stable recipe cache (9 Theurgy types + 3 vanilla cooking types)
  host.rs, config.rs    NBT/crafting/tank/SDK helpers & optional JSON config
  heat.rs, machines.rs  brazier & 5 processing machines + vat redstone/analog signal cache
  fluids.rs, interactions.rs   sal ammoniac fluid models, accumulator/tank, apparatus clicks
  incubation.rs, reformation.rs, flux.rs, selection.rs
  items.rs, probe.rs, commands.rs
  logistics.rs, filter.rs
  render.rs, model_data.rs, book.rs, client.rs, recipe_client.rs, filter_client.rs
assets/ data/           Theurgy 1.120.1 (26.3) content + worldgen feature + world fluid declaration
```

## Build & validate

```sh
RUSTFLAGS="-D warnings" cargo test --all-targets --offline
cargo clippy --all-targets --offline -- -D warnings
cargo fmt --check
rm -f Cargo.lock && cargo horizon-mod build
cargo horizon-mod check target/horizon-mod/theurgy.hmod
cargo horizon-mod fits target/horizon-mod/theurgy.hmod --build 11cd4438f756aa5ed1fb90802dfde0cf7a9e38be
```

The signed SDK for `11cd4438…` is no longer among the GitHub releases of `horizon-rust/horizon` (its `sdk-11cd4438…` assets answer 404); Horizon's mirror still serves it. Run the `cargo horizon-mod` commands with `HORIZON_SDK_BASE=https://dl.playhorizon.dev` (the mirror lists no releases, so `fits` takes the build's full sha), using a `cargo-horizon-mod` built at `11cd443` or later: the mirror's SDK is signed with the release key added on 2026-12-06 (`crates/horizon-release-sign/release-keys.txt`), which an older tool refuses.

## In-game scenarios

`scenarios/*.mjs` drive a real game (integrated server; a window only for the suites that read pixels or send window input) through `horizon-ctl`: they place the apparatus, feed it, wait, reload the world and read blocks, containers, NBT and screenshots back. `tools/game.mjs` runs one suite in its own game home under `.local/`, `tools/scenarios.sh` runs them all. They come from the source repository, [`ReenkyPig-Studio/theurgy-horizon`](https://github.com/ReenkyPig-Studio/theurgy-horizon) (MIT), adapted to a game built by the launcher. Its `differential-*` suites, which need a Java NeoForge server beside the game, are not here.

```bash
horizon-launcher native-build . --trust-native-code     # the pinned game with this mod: versions/native-<build>-<hash>
export THEURGY_GAME_VERSION=<launcher data>/versions/native-<build>-<hash>
export THEURGY_LAUNCHER=<path to horizon-launcher>      # its Play starts the game (a signed-in account that owns Minecraft)
tools/scenarios.sh                                      # or: headless | gui | <suite>...
```

Node.js 20 or later, no packages. Neither `scenarios/` nor `tools/` is packed into `theurgy.hmod`.
