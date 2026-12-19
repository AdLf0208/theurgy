# Licence allocation — Theurgy for Horizon

This package is a **derivative work** of Theurgy 1.120.1 (`release/v26.3-1.120.1`, commit
`33b959c9ed0da1de2aff649e9728c1a03470b1bd`) by klikli-dev. The code is **MIT** and the carried
Theurgy assets are **CC-BY-SA-4.0** (`MIT AND CC-BY-SA-4.0`), plus third-party data/sprites listed
below and in `THIRD_PARTY_NOTICES.md`.

| Part | Licence | File |
|---|---|---|
| Rust code (`src/`, manifests, scripts) | **MIT** | `LICENSE`, `LICENSE-MIT`, `LICENSES/MIT.txt` |
| Theurgy assets and data (`assets/theurgy/`, `data/theurgy/`, `src/data/` geo/animation JSON) | **CC-BY-SA-4.0** | `LICENSE-CC-BY-SA-4.0`, `LICENSES/CC-BY-SA-4.0.txt` |
| Create-derived filter GUI textures (`assets/theurgy/textures/{item/attribute_filter,item/list_filter,gui/filters,gui/player_inventory,gui/widgets,gui/icons}.png`) | **MIT** (`© 2019 simibubi`) | `.license` sidecar files |
| Modonomicon 2.19.0 default theme sprites (`assets/theurgy/textures/gui/modonomicon/**`) | **MIT AND CC-BY-4.0** (`© klikli-dev`) | `LICENSE-MIT`, `LICENSE-CC-BY-4.0` (`LICENSES/CC-BY-4.0.txt`), `THIRD_PARTY_NOTICES.md` |
| CodeDefinedGUI 1.14.0 GUI sprites (`assets/theurgy/textures/gui/codedefinedgui/**`) and its filter screen texts (`codedefinedgui.filter.*` in `assets/theurgy/lang/`) | **CC-BY-4.0** (`© 2026 klikli-dev`) | `LICENSE-CC-BY-4.0` (`LICENSES/CC-BY-4.0.txt`), `THIRD_PARTY_NOTICES.md` |
| NeoForge 26.3.0.76 `c:` tag definitions (`data/c/**`) | **LGPL-2.1** | `THIRD_PARTY_NOTICES.md` |

## Why the Theurgy assets are CC-BY-SA-4.0, not CC-BY-4.0

At the carried commit (`33b959c9…`, `release/v26.3-1.120.1`) upstream's documents disagree:

| Document | Says |
|---|---|
| `LICENSES/CC-BY-4.0.txt` — the licence **text** shipped for the assets (SHA-256 `5e436ff8ffbb77d8607220e9bce20c8915d860010feeb6c1ebef5a85688e9b39`) | **CC-BY-SA-4.0**: it opens `Attribution-ShareAlike 4.0 International` and carries Section 3(b) `ShareAlike.` |
| `README.md` §Licensing | **CC-BY-SA-4.0**: "Assets are licensed under the CC-BY-SA-4.0 license, view [LICENSES/CC-BY-SA-4.0](./LICENSES/CC-BY-4.0.txt)." |
| `REUSE.toml` — the SPDX identifier for `src/main/resources/**` and `src/generated/resources/**` | `CC-BY-4.0` |

A label names a licence; the text supplies its terms, and the text and the README both say
ShareAlike. This package therefore takes the Theurgy assets as CC-BY-SA-4.0 and ships upstream's
text, byte for byte, under the name of the licence it is: `LICENSE-CC-BY-SA-4.0` and
`LICENSES/CC-BY-SA-4.0.txt`. ShareAlike adds an obligation and removes none, so complying with it
cannot breach the CC-BY-4.0 label either. Up to 0.3.0 this package shipped that same ShareAlike
text as `LICENSES/CC-BY-4.0.txt` while this notice said CC-BY-4.0; 0.3.1 corrects both.

`LICENSE-CC-BY-4.0` (the same bytes as `LICENSES/CC-BY-4.0.txt` from 0.3.1 on) is the genuine
*Attribution 4.0 International* text (SHA-256
`9ba9550ad48438d0836ddab3da480b3b69ffa0aac7b7878b5a0039e7ab429411`, the same bytes as
<https://creativecommons.org/licenses/by/4.0/legalcode.txt>). It covers **only** the Modonomicon
and CodeDefinedGUI sprites and texts in the table above — the text those two projects ship as
`LICENSES/CC-BY-4.0.txt` is the Attribution 4.0 one — and no Theurgy asset. The archive carries
the root `LICENSE*` files; `LICENSES/` and `THIRD_PARTY_NOTICES.md` stay in the repository.

Upstream: <https://github.com/klikli-dev/theurgy>.
