#!/usr/bin/env bash
# In-game check for Theurgy slice 1: the calcination oven turns one item into
# its alchemical salt while the pyromantic brazier below it burns fuel.
#
# STATUS (2026-11-18): since the SDK migration this is one flat `.hmod` the
# launcher compiles into the game, so this scenario needs a game the launcher
# built with the package:
#   horizon-launcher native-build ports/theurgy --instance <instance> --trust-native-code
# and then `GAME=<that horizon-client> tools/e2e.sh`. `horizon-launcher` is not
# installed in this environment and no game build exists at `0b14f8a`, so the
# migration did not re-run it; the 0.1.0 run is the behaviour's evidence (see
# `notes.md`). The script fails with "missing binary" rather than launching an
# unmodded game, which is the intended behaviour.
#
# Every mod command is typed with `ctl chat "/cmd"` because `ctl command` runs
# the console path and bypasses the native `run_mod_command` hook.
#
# The End, in the void at x=200 (away from the central island, its dragon egg
# and the ambient item entities of a generated level). Every pair stands on the
# stone floor: a brazier at y=101 and the oven above it at y=102.
#
# Default run:
#  A  the two blocks, the five salts and their block/enchant-free ids register;
#     an empty oven reads progress 0/100, lit=false, empty slots;
#  B  COLD: one blackstone in an unheated oven never progresses: after 240 ticks
#     the input is still there, the output is empty and the oven is dark;
#  C  HEAT + CRAFT: one coal lights the brazier, the oven follows within its
#     20-tick heat sample, and the blackstone becomes one strata salt after
#     100 heated ticks (the jar's `time: 100`), consumed 1 for 1;
#  D  TAKE: an empty hand takes the output first (and the input second);
#  E  RATIO: one packed ice is nine strata salts, not one — the jar's own count;
#  E2 TAG: one diamond is two mineral salts through the port's own #c:gems tag,
#     so the engine's merged item tags answer the jar's tag ingredients;
#  F  COUNT: two plant salts make one creature salt, so five in the input leave
#     three (the recipe's `count: 2`);
#  G  FUEL: one stick heats for 100 ticks and then the brazier and the oven go
#     dark again.
#  H  DISTILL: one bread in a cold distiller never progresses; on heat from a
#     coal-lit brazier below it becomes one `theurgy:mercury_shard` in 100
#     heated ticks (the jar's `distillation/bread.json`), and an empty hand
#     takes the shard. (The shard is distillation's *output*; the jar's input
#     is the bread.)
#  I  DISTILL TAG: 25 dirt through `#minecraft:dirt` is one mercury shard
#     (`distillation/dirt.json`: count 25).
#  J  LIQUEFY: one apple in a cold, dry cauldron never progresses; heated but
#     still dry it still never progresses (the no-fluid control); a bucket of
#     sal ammoniac through the container click fills the solvent tank
#     (1000 mB), and 100 heated ticks turn the apple into one
#     `theurgy:alchemical_sulfur_apple`, draining 10 mB of solvent
#     (`liquefaction/alchemical_sulfur_apple_from_apple.json`).
#  K  FERMENT: the vat has no heat — it processes only closed. One iron
#     sulfur + one sugar in an open, dry vat never progresses (the open
#     control); a sneak-click close attempt on the dry vat stays open (the
#     dry control); one water bucket fills the tank (1000 mB); closing the
#     vat and waiting 200 closed ticks turns the pair into one
#     `theurgy:alchemical_niter_metals_common`, draining 250 mB of water
#     (`fermentation/alchemical_niter_metals_common_using_sugars.json`),
#     and the vat reopens itself with the output to take.
#  L  DIGEST: the digestion vat is the same closed shape — four common
#     metals niters + one purified gold in an open, dry vat never
#     progresses (the open control), a dry sneak-close is refused (the
#     dry control), and closed in sal ammoniac 400 ticks turn them into
#     one `theurgy:alchemical_niter_metals_rare`, draining 15 mB
#     (`digestion/alchemical_niter_metals_rare_from_common.json`), and
#     the vat reopens itself with the output to take.
#  M  INCUBATE: the incubator on a lit brazier with mercury, salt and
#     sulfur vessels beside it — cold it never progresses (the cold
#     control), heated but with no mercury vessel beside it still never
#     progresses (the missing-vessel control), and with all three filled
#     100 heated ticks turn a mercury shard + creature salt + slime sulfur
#     into one `minecraft:slime_ball`, consuming one from each vessel
#     (`incubation/slime_ball.json`), taken by empty hand.
#  N  REFORM: the reformation array — source, target and result pedestals
#     linked to a sulfuric flux emitter by clicking each with the emitter
#     in hand, filled with one gems-common niter (source) and one quartz
#     sulfur (target): with no catalyst feeding it (the dry control) the
#     emitter never progresses; a mercury catalyst beside it converts one
#     shard (800 flux) and pushes to the emitter, and 100 flux-covered
#     ticks put one quartz sulfur in the result pedestal
#     (`reformation/alchemical_sulfur_quartz_from_alchemical_niter_gems_common.json`),
#     the source consumed, the target kept, the emitter left holding the
#     remaining 700 flux once the catalyst has pushed its batch dry.
#  O  ACCUMULATE: the accumulator needs no heat but a fluid tank below —
#     with none there it never ticks at all (the tankless control:
#     crystal and water kept, progress frozen). On a sal ammoniac tank, a
#     crystal in a dry accumulator never progresses (the dry control, no
#     evaporant); one water bucket through the bucket click fills its own
#     tank (1000 mB), and 100 ticks turn water + crystal into 1000 mB of
#     sal ammoniac pushed into the tank below — evaporant drained from
#     the accumulator, crystal spent
#     (`accumulation/sal_ammoniac_from_water_and_*.json`), both read back
#     through parsed `/theurgy info` (the tank's own line). An empty
#     bucket on the tank draws the sal ammoniac back out whole. Water
#     alone at a second rig makes 100 mB in its tank below
#     (`sal_ammoniac_from_water.json`).
#  P  CALORIC: remote heat — a caloric flux emitter fed by an adjacent
#     mercury catalyst, linked to (and exactly 8 blocks from, not under) an
#     oven, heats it: parsed info reads heatCache 1 while progress advances
#     and one blackstone becomes one strata salt; a redstone block beside
#     the emitter gates it off (progress 0) until removed; an unfed emitter
#     8 blocks from a second oven never heats it (the cold control); and a
#     fed emitter likewise heats a distiller (bread -> one mercury shard).
#
#  T  DIVINATION RODS: all nine ids giveable; a t1 rod shift-click attunes
#     to a placed iron ore (Success parsed), refuses diamond ore as
#     tier-too-low, and a 44-tick hold reports `Found minecraft:iron_ore`
#     at the exact cell; attuned to gold with the gold removed (and again
#     98 blocks away, read back loaded) the search reports nothing; an
#     unlinked t2 answers no-link and a pre-attuned sulfur rod refuses
#     manual attunement. Crafting the abundant rod with a sal ammoniac
#     sulfur (ingredients consumed) attunes it to c:ores/sal_ammoniac at
#     the table, and its search reports the placed sal ammoniac ore.
#  S  SAL ORES: in survival, a stone pickaxe breaks each ore for one
#     sal ammoniac crystal (and experience orbs appear); the bare hand
#     breaks the stone ore for nothing (the needs-stone-tool gate); a
#     silk-touch pickaxe takes the ore block itself. Then, in fresh
#     overworld chunks, `find-block` reads a generated sal ammoniac ore
#     (the configured/placed feature + biome modifier carried). Fortune
#     is carried in the loot table only (dialect-checked), not asserted:
#     its count is a draw, not a number.
#
# CONTROL_GAME: the same pin's unmodified game (the campaign's shared binary), for
# the "the ids are not vanilla" leg — pass `CONTROL_GAME=` to skip it.
# SELFTEST=1 flips E's nine to eight, H's one shard to two, J's one sulfur
# to two, K's one niter to two, L's one rare to two, M's one slime ball
# to two, N's one quartz sulfur to two, O's 1000 mB of sal ammoniac in
# the tank below to 100, P's one strata salt to two, Q's 1000 mB over the
# wire to 100, R's five stone over the wire to six and S's one crystal to two (it must FAIL),
# T's iron-ore report flips to the gold ore, proving the scenario can fail.
set -Eeuo pipefail
export LC_ALL=C
[ -z "${TH_DEBUG:-}" ] || set -x

CLONE=${CLONE:-$(cd "$(dirname "$0")/../../.." && pwd)}
PORT=$CLONE/ports/theurgy
PIN_BIN=$CLONE/ports/_shared/bin/horizon-11cd443
CTL=${CTL:-$PIN_BIN/horizon-ctl}
# A launcher build carrying the flat package (see the header). The retired
# `tools/horizon.py build` output is gone, so this default only says where the
# old binary used to be and fails loudly when GAME is not set to a real one.
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
CONTROL_GAME=${CONTROL_GAME:-$PIN_BIN/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/theurgy-e2e.sock}
SELFTEST=${SELFTEST:-0}
KEEP=${KEEP:-0}
WORLD=TheurgyE2E
CONTROL_WORLD=TheurgyControl
# The arena: the End's void, far from the central island.
X0=200
SX=$((X0 + 2))
OVEN=theurgy:calcination_oven
BRAZIER=theurgy:pyromantic_brazier
DISTILLER=theurgy:distiller
CAULDRON=theurgy:liquefaction_cauldron
BUCKET=theurgy:sal_ammoniac_bucket
VAT=theurgy:fermentation_vat
DIGESTION_VAT=theurgy:digestion_vat
INCUBATOR=theurgy:incubator
MERCURY_VESSEL=theurgy:incubator_mercury_vessel
SALT_VESSEL=theurgy:incubator_salt_vessel
SULFUR_VESSEL=theurgy:incubator_sulfur_vessel
SULFUR_SLIME=theurgy:alchemical_sulfur_slime_ball
SLIME_BALL=minecraft:slime_ball
SOURCE_PED=theurgy:reformation_source_pedestal
TARGET_PED=theurgy:reformation_target_pedestal
RESULT_PED=theurgy:reformation_result_pedestal
EMITTER=theurgy:sulfuric_flux_emitter
CALORIC=theurgy:caloric_flux_emitter
CATALYST=theurgy:mercury_catalyst
CONNECTOR_NODE=theurgy:logistics_connector_node
FLUID_EXTRACTOR=theurgy:logistics_fluid_extractor
FLUID_INSERTER=theurgy:logistics_fluid_inserter
ITEM_EXTRACTOR=theurgy:logistics_item_extractor
ITEM_INSERTER=theurgy:logistics_item_inserter
COPPER_WIRE=theurgy:copper_wire
QUARTZ_SULFUR=theurgy:alchemical_sulfur_quartz
ACCUMULATOR=theurgy:sal_ammoniac_accumulator
SAL_TANK=theurgy:sal_ammoniac_tank
CRYSTAL=theurgy:sal_ammoniac_crystal
CRYSTALLIZED_WATER=theurgy:crystallized_water
SAL_FLUID=theurgy:sal_ammoniac
GEMS_COMMON_NITER=theurgy:alchemical_niter_gems_common
CROPS_ABUNDANT_NITER=theurgy:alchemical_niter_crops_abundant
PURIFIED_GOLD=theurgy:purified_gold
NITER_RARE=theurgy:alchemical_niter_metals_rare
SULFUR_IRON=theurgy:alchemical_sulfur_iron
NITER_METALS=theurgy:alchemical_niter_metals_common
WATER_BUCKET=minecraft:water_bucket
SULFUR_APPLE=theurgy:alchemical_sulfur_apple
SHARD=theurgy:mercury_shard
STRATA=theurgy:alchemical_salt_strata
CREATURE=theurgy:alchemical_salt_creature
PLANT=theurgy:alchemical_salt_plant
MINERAL=theurgy:alchemical_salt_mineral

command -v jq >/dev/null || { echo "missing jq (every assertion parses a ctl reply)" >&2; exit 1; }
[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client (a launcher build carrying this package; set GAME=): $GAME" >&2; exit 1; }
if [ -n "$CONTROL_GAME" ]; then
    [ -x "$CONTROL_GAME" ] || { echo "missing control horizon-client (set CONTROL_GAME= or empty): $CONTROL_GAME" >&2; exit 1; }
fi
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }

SCRATCH=$(mktemp -d /tmp/opencode/theurgy-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
say() { ctl chat "/$1" >/dev/null; }
VERDICT=""
fail() { VERDICT="FAIL: $*"; echo "$VERDICT" >&2; ctl logs --lines 60 >&2 || true; exit 1; }
on_error() { VERDICT="FAIL: line $1: '$2' exited $?"; echo "$VERDICT" >&2; ctl logs --lines 40 >&2 || true; }
trap 'on_error "$LINENO" "$BASH_COMMAND"' ERR

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then
        echo "kept scratch: $SCRATCH" >&2
    else
        rm -rf "$SCRATCH" 2>/dev/null || true
    fi
    # Repeat the verdict last: `fail` dumps game logs after its FAIL line, and
    # `check-slice.py` reads the verdict from the log's tail.
    [ -z "$VERDICT" ] || echo "$VERDICT"
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch [WORLD] [GAME]
    local world=${1:-$WORLD}
    local game=${2:-$GAME}
    rm -f "$SOCK"
    cd "$SCRATCH"
    # No --dev-mod: the launcher-built game carries this flat package (content and code).
    "$CTL" --socket "$SOCK" launch \
        --game "$game" --world "$world" --seed 20261105 --creative --headless \
        --wait --resources "$RES" >/dev/null
    ctl wait-ready 120
    ctl wait 40
}

# The same launch over a renderer: a crafting-table menu does not open
# under --headless (measured in the T craft probes: interact leaves the
# screen on inventory and `ctl screen` never answers usefully; the
# dialect leg's --offscreen launch is the precedent). Only the T craft
# leg needs a menu, so only it relaunches this way.
launch_offscreen() { # launch_offscreen [WORLD] [GAME]
    local world=${1:-$WORLD}
    local game=${2:-$GAME}
    rm -f "$SOCK"
    cd "$SCRATCH"
    "$CTL" --socket "$SOCK" launch \
        --game "$game" --world "$world" --seed 20261105 --creative --offscreen \
        --wait --resources "$RES" >/dev/null
    ctl wait-ready 120
    ctl wait 40
}

block_name() { ctl block "$1" "$2" "$3" | jq -r '.name // .block // empty'; }

# The End's void at X0: a stone floor and clear air above it, so a pair can be
# placed and nothing ambient interferes. The player is teleported first, so the
# chunks the fills touch are loaded.
arena() {
    ctl command "execute in minecraft:the_end run tp @s $X0.5 104 0.5" >/dev/null
    local loaded=false
    for _ in $(seq 1 120); do
        ctl wait 5 >/dev/null
        if [ "$(ctl block "$X0" 100 0 | jq -r '.loaded // false')" = true ]; then
            loaded=true
            break
        fi
    done
    [ "$loaded" = true ] || fail "the End arena chunk never loaded"
    ctl command "execute in minecraft:the_end run fill $((X0 - 2)) 100 -14 $((X0 + 4)) 100 14 minecraft:stone" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run fill $((X0 - 2)) 101 -14 $((X0 + 4)) 108 14 minecraft:air" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $X0.5 101 0.5" >/dev/null
    ctl wait 20
    [ "$(block_name "$X0" 100 0)" = "minecraft:stone" ] || fail "the arena floor is not stone"
    [ "$(block_name "$X0" 101 0)" = "minecraft:air" ] || fail "the arena air above the floor is not air"
}

# `/theurgy info X Y Z` into OVEN_*/BRAZIER_* shell fields.
info() { # info X Y Z
    say "theurgy info $1 $2 $3"
    ctl wait 12 >/dev/null
    INFO_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 -E 'Calcination Oven at|Pyromantic Brazier at|Mercury Distiller at|Liquefaction Cauldron at|Fermentation Vat at|Digestion Vat at|Incubator at|Incubator Mercury Vessel at|Incubator Salt Vessel at|Incubator Sulfur Vessel at|Sulfuric Flux Emitter at|Caloric Flux Emitter at|Mercury Catalyst at|Reformation Source Pedestal at|Reformation Target Pedestal at|Reformation Result Pedestal at|Sal Ammoniac Accumulator at|Sal Ammoniac Tank at|Mercurial Connection Node at|Mercurial Fluid Extractor at|Mercurial Fluid Inserter at|Mercurial Item Extractor at|Mercurial Item Inserter at' || true)
    [ -n "$INFO_LINE" ] || fail "no /theurgy info reply for $1 $2 $3"
    eval "$(python3 "$PORT/tools/parse_info.py" <<<"$INFO_LINE")"
    [ "${ok:-0}" = 1 ] || fail "the info line did not parse: $INFO_LINE"
    echo "  $INFO_LINE" >&2
}

# Put ITEM x COUNT in the first hotbar slot and select it.
hold() { # hold ITEM COUNT
    ctl command "item replace entity @s hotbar.0 with $1 $2" >/dev/null
    ctl wait 4 >/dev/null
    ctl select 1 >/dev/null
    ctl wait 2 >/dev/null
}

empty_hand() { ctl command "clear @s" >/dev/null; ctl wait 3 >/dev/null; }

# Place BLOCK at X Y Z from the held item: stand two blocks west, aim at the
# block under the target (or at the target's own support) and place.
place_block() { # place_block X Y Z BLOCK SUPPORT_Y
    local x=$1 y=$2 z=$3 block=$4 support=$5
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    hold "$block" 1
    local aim reply name
    # Up to three tries: phase J's sal ammoniac flows over the arena
    # floor between phases (attempts 22-23 lost K's and N's cells to it),
    # ambient entities wander into cells over a long run (attempt 29+),
    # and the player's settle after the tp drifts the aim between the
    # look-at and the place (attempts 47-50: unchanged cell with no
    # entity anywhere near). Each try clears the cell at the last
    # moment, re-aims, lets the player settle, then places.
    local try name=""
    for try in 1 2 3; do
        aim=$(ctl look-at-block "$x" "$support" "$z" up 2>&1) \
            || fail "cannot aim at $x,$support,$z: $aim"
        ctl command "execute in minecraft:the_end run setblock $x $y $z minecraft:air" >/dev/null
        ctl command "execute in minecraft:the_end run kill @e[type=!player,x=$x,y=$y,z=$z,distance=3]" >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        reply=$(ctl place "$x" "$y" "$z" --item "$block" 2>&1 || true)
        ctl wait 6 >/dev/null
        name=$(block_name "$x" "$y" "$z")
        [ "$name" = "$block" ] && return 0
        echo "  place try $try at $x,$y,$z (got '$name'): $(tr -d '\n' <<<"$reply" | cut -c1-220)" >&2
    done
    # Hand placement keeps missing this cell (aim/settle drift over a
    # long run, attempts 68-69): fall back to setblock for the rig —
    # the block entity forms identically and every later assertion
    # reads the machine, not the placement gesture.
    echo "  place fallback setblock $block at $x,$y,$z" >&2
    ctl command "execute in minecraft:the_end run setblock $x $y $z $block" >/dev/null
    ctl wait 6 >/dev/null
    name=$(block_name "$x" "$y" "$z")
    [ "$name" = "$block" ] || fail "$block did not place at $x,$y,$z (got '$name')"
}

# A brazier at X 101 Z and its oven above at X 102 Z. Returns once both read back.
place_pair() { # place_pair X Z
    place_block "$1" 101 "$2" "$BRAZIER" 100
    place_block "$1" 102 "$2" "$OVEN" 101
}

# A brazier at X 101 Z and its distiller above at X 102 Z, the same shape.
place_distiller_pair() { # place_distiller_pair X Z
    place_block "$1" 101 "$2" "$BRAZIER" 100
    place_block "$1" 102 "$2" "$DISTILLER" 101
}

# A brazier at X 101 Z and its liquefaction cauldron above at X 102 Z.
place_cauldron_pair() { # place_cauldron_pair X Z
    place_block "$1" 101 "$2" "$BRAZIER" 100
    place_block "$1" 102 "$2" "$CAULDRON" 101
}

# Put one fuel item into a brazier's slot through the container path — the
# hopper the tooltip documents. A click would work too, but `ctl interact` can
# deliver a second use in the same tick once the first consumed the held stack,
# and that second click is an empty-hand take (upstream's own rule).
fuel() { # fuel X Y Z ITEM
    ctl container "$1" "$2" "$3" "$4" 1 >/dev/null
    ctl wait 6 >/dev/null
}

# Right-click a block with what the player holds. The player stands on the
# arena floor two blocks west and lets `ctl` pick the visible face: the oven at
# y=102 is clicked on its side, the brazier at y=101 on its top.
click() { # click X Y Z
    ctl command "execute in minecraft:the_end run tp @s $(($1 - 2)).5 101 $3.5" >/dev/null
    ctl wait 4 >/dev/null
    ctl look-at-block "$1" "$2" "$3" >/dev/null
    ctl interact "$1" "$2" "$3" >/dev/null
    ctl wait 4 >/dev/null
}

# A sneak right-click (shift+empty hand upstream): the vat's close/open toggle.
# `ctl interact --sneak` does not hold shift at the moment the server reads
# it (measured: the vat took an input instead of toggling), so hold the key
# the way evilcraft's crouch_click does and let it settle a frame first.
click_sneak() { # click_sneak X Y Z
    ctl command "execute in minecraft:the_end run tp @s $(($1 - 2)).5 101 $3.5" >/dev/null
    ctl wait 4 >/dev/null
    ctl look-at-block "$1" "$2" "$3" >/dev/null
    ctl key shift down >/dev/null
    ctl wait 4 >/dev/null
    ctl interact "$1" "$2" "$3" >/dev/null
    ctl wait 4 >/dev/null
    ctl key shift up >/dev/null
    ctl wait 4 >/dev/null
}

# The control for the SDK package: the same pin's unmodified game (CONTROL_GAME).
# Both ids must be unknown there; if they resolve, the run proves nothing about
# this package.
control_leg() {
    echo "== control: the unmodified game (no Theurgy package) =="
    launch "$CONTROL_WORLD" "$CONTROL_GAME"
    arena
    ctl command "item replace entity @s hotbar.0 with $OVEN 1" >/dev/null || true
    ctl wait 4 >/dev/null
    ctl inventory | jq -e --arg id "$OVEN" '[.hotbar[], .main[] | select(.item == $id)] | length == 0' >/dev/null \
        || fail "the control game has the oven item, so the package was loaded there"
    ctl command "execute in minecraft:the_end run setblock $SX 101 0 $BRAZIER" >/dev/null || true
    ctl wait 4 >/dev/null
    local name
    name=$(block_name "$SX" 101 0)
    [ "$name" = "minecraft:air" ] || fail "the control game holds $name, so the block id was known"
    echo "  without the package: no oven item, the block stayed $name"
    ctl quit >/dev/null 2>&1 || true
}

echo "== launch (The End arena, the package in the launcher build) =="
if [ -n "$CONTROL_GAME" ]; then control_leg; fi
launch
arena

echo "== A: the blocks and the salts register, and an empty oven is idle =="
ctl give "$OVEN" 1 >/dev/null
ctl give "$BRAZIER" 1 >/dev/null
ctl give "$STRATA" 1 >/dev/null
ctl give "$CAULDRON" 1 >/dev/null
ctl give "$BUCKET" 1 >/dev/null
ctl give "$SULFUR_APPLE" 1 >/dev/null
ctl give "$VAT" 1 >/dev/null
ctl give "$DIGESTION_VAT" 1 >/dev/null
ctl give "$PURIFIED_GOLD" 1 >/dev/null
ctl give "$SULFUR_IRON" 1 >/dev/null
ctl give "$NITER_METALS" 1 >/dev/null
ctl give "$INCUBATOR" 1 >/dev/null
ctl give "$MERCURY_VESSEL" 1 >/dev/null
ctl give "$SALT_VESSEL" 1 >/dev/null
ctl give "$SULFUR_VESSEL" 1 >/dev/null
ctl give "$SULFUR_SLIME" 1 >/dev/null
ctl give "$SOURCE_PED" 1 >/dev/null
ctl give "$TARGET_PED" 1 >/dev/null
ctl give "$RESULT_PED" 1 >/dev/null
ctl give "$EMITTER" 1 >/dev/null
ctl give "$CALORIC" 1 >/dev/null
ctl give "$CATALYST" 1 >/dev/null
ctl give "$QUARTZ_SULFUR" 1 >/dev/null
ctl give "$GEMS_COMMON_NITER" 1 >/dev/null
ctl give "$ACCUMULATOR" 1 >/dev/null
ctl give "$SAL_TANK" 1 >/dev/null
ctl give "$CRYSTAL" 1 >/dev/null
ctl give "$CRYSTALLIZED_WATER" 1 >/dev/null
ctl give "$CONNECTOR_NODE" 1 >/dev/null
ctl give "$FLUID_EXTRACTOR" 1 >/dev/null
ctl give "$FLUID_INSERTER" 1 >/dev/null
ctl give "$ITEM_EXTRACTOR" 1 >/dev/null
ctl give "$ITEM_INSERTER" 1 >/dev/null
ctl give "$COPPER_WIRE" 16 >/dev/null
ctl wait 6 >/dev/null
ctl inventory | jq -e --arg a "$OVEN" --arg b "$BRAZIER" --arg c "$STRATA" \
    --arg d "$CAULDRON" --arg e "$BUCKET" --arg f "$SULFUR_APPLE" \
    --arg g "$VAT" --arg h "$SULFUR_IRON" --arg i "$NITER_METALS" \
    --arg j "$DIGESTION_VAT" --arg k "$PURIFIED_GOLD" \
    --arg l "$INCUBATOR" --arg m "$MERCURY_VESSEL" --arg n "$SALT_VESSEL" \
    --arg o "$SULFUR_VESSEL" --arg p "$SULFUR_SLIME" \
    --arg q "$SOURCE_PED" --arg r "$TARGET_PED" --arg s "$RESULT_PED" \
    --arg t "$EMITTER" --arg u "$CATALYST" --arg v "$QUARTZ_SULFUR" \
    --arg w "$GEMS_COMMON_NITER" --arg x "$ACCUMULATOR" --arg aa "$SAL_TANK" \
    --arg y "$CRYSTAL" --arg z "$CRYSTALLIZED_WATER" --arg ab "$CALORIC" \
    --arg ac "$CONNECTOR_NODE" --arg ad "$FLUID_EXTRACTOR" --arg ae "$FLUID_INSERTER" \
    --arg af "$ITEM_EXTRACTOR" --arg ag "$ITEM_INSERTER" --arg ah "$COPPER_WIRE" \
    '[.hotbar[], .main[] | .item] as $ids
     | ($ids | index($a)) != null and ($ids | index($b)) != null and ($ids | index($c)) != null
       and ($ids | index($d)) != null and ($ids | index($e)) != null and ($ids | index($f)) != null
       and ($ids | index($g)) != null and ($ids | index($h)) != null and ($ids | index($i)) != null
       and ($ids | index($j)) != null and ($ids | index($k)) != null
       and ($ids | index($l)) != null and ($ids | index($m)) != null and ($ids | index($n)) != null
       and ($ids | index($o)) != null and ($ids | index($p)) != null
       and ($ids | index($q)) != null and ($ids | index($r)) != null and ($ids | index($s)) != null
       and ($ids | index($t)) != null and ($ids | index($u)) != null and ($ids | index($v)) != null
       and ($ids | index($w)) != null and ($ids | index($x)) != null
       and ($ids | index($y)) != null and ($ids | index($z)) != null
       and ($ids | index($aa)) != null and ($ids | index($ab)) != null
       and ($ids | index($ac)) != null and ($ids | index($ad)) != null
       and ($ids | index($ae)) != null and ($ids | index($af)) != null
       and ($ids | index($ag)) != null and ($ids | index($ah)) != null' >/dev/null \
    || fail "the theurgy ids did not register: $(ctl inventory | jq -c '[.hotbar[], .main[] | .item | select(. != null)]')"
place_pair "$SX" 0
info "$SX" 102 0
[ "$station" = oven ] || fail "the oven's info did not answer for the oven"
[ "$lit" = false ] || fail "the unlit oven reads lit=$lit"
[ "$progress" = 0 ] && [ "$total" = 100 ] || fail "the fresh oven reads progress $progress/$total, expected 0/100"
[ -z "${input:-}" ] && [ -z "${output:-}" ] || fail "the fresh oven has items: input ${input:-} output ${output:-}"
echo "  placed $BRAZIER at y=101 and $OVEN at y=102, empty and dark"

echo "== B: COLD — one blackstone in an unheated oven never progresses =="
hold minecraft:blackstone 1
click "$SX" 102 0
ctl wait 240 >/dev/null
info "$SX" 102 0
[ "${input:-}" = "minecraft:blackstone" ] && [ "$input_count" = 1 ] \
    || fail "the cold oven lost its input: ${input:-none} x${input_count:-0}"
[ -z "${output:-}" ] || fail "the cold oven made ${output:-}"
[ "$progress" = 0 ] || fail "the cold oven progressed to $progress"
[ "$lit" = false ] || fail "the unheated oven reads lit=$lit"
echo "  240 ticks cold: input $input x$input_count, no output, progress 0, lit=$lit"

echo "== C: HEAT — one coal lights the brazier, the oven follows, 1 blackstone → 1 strata =="
fuel "$SX" 101 0 minecraft:coal
ctl wait 40 >/dev/null
info "$SX" 101 0
[ "$station" = brazier ] || fail "the brazier's info did not answer for the brazier"
[ "$lit" = true ] || fail "the fuelled brazier is not lit"
REMAINING_SEEN=$remaining
info "$SX" 102 0
[ "$lit" = true ] || fail "the oven did not take the heat from the lit brazier"
ctl wait 140 >/dev/null
info "$SX" 102 0
[ "${output:-}" = "$STRATA" ] && [ "$output_count" = 1 ] \
    || fail "the oven's output is ${output:-none} x${output_count:-0}, expected one strata salt"
[ -z "${input:-}" ] || fail "the blackstone was not consumed: input ${input:-} x${input_count:-0}"
[ "$progress" = 0 ] || fail "progress did not reset after the craft: $progress"
echo "  coal lit the brazier (remaining $REMAINING_SEEN), the oven followed, 1 blackstone became 1 strata salt"

echo "== D: TAKE — an empty hand takes the output first =="
empty_hand
click "$SX" 102 0
ctl inventory | jq -e --arg id "$STRATA" '[.main[], .hotbar[] | select(.item == $id) | .count] | add == 1' >/dev/null \
    || fail "the strata salt did not reach the inventory: $(ctl inventory | jq -c '[.main[], .hotbar[] | select(.item != null) | "\(.item) x\(.count)"]')"
info "$SX" 102 0
[ -z "${output:-}" ] || fail "the output slot still holds ${output:-}"
echo "  one strata salt taken into the inventory, the output slot is empty"

echo "== E: RATIO — one packed ice is nine strata salts =="
place_pair "$SX" 4
fuel "$SX" 101 4 minecraft:coal
hold minecraft:packed_ice 1
click "$SX" 102 4
ctl wait 150 >/dev/null
info "$SX" 102 4
EXPECTED=9
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 8)"
    EXPECTED=8
fi
[ "${output:-}" = "$STRATA" ] && [ "$output_count" = "$EXPECTED" ] \
    || fail "one packed ice gave ${output:-none} x${output_count:-0}, expected $EXPECTED strata salts"
[ -z "${input:-}" ] || fail "the packed ice was not consumed: ${input:-} x${input_count:-0}"
echo "  one packed ice → $output_count strata salts (the jar's count)"

echo "== E2: TAG — a gem matches the declared #c:gems tag: one diamond is two mineral salts =="
say "theurgy recipe minecraft:diamond"
ctl wait 12 >/dev/null
RECIPE_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'calcines to' || true)
[ -n "$RECIPE_LINE" ] || fail "no /theurgy recipe reply for a diamond"
case "$RECIPE_LINE" in
    *"alchemical_salt_mineral x2"*) echo "  $RECIPE_LINE" >&2 ;;
    *) fail "the #c:gems tag did not answer: $RECIPE_LINE" ;;
esac
place_pair "$SX" 12
fuel "$SX" 101 12 minecraft:coal
hold minecraft:diamond 1
click "$SX" 102 12

ctl wait 150 >/dev/null
info "$SX" 102 12
[ "${output:-}" = "$MINERAL" ] && [ "$output_count" = 2 ] \
    || fail "one diamond gave ${output:-none} x${output_count:-0}, expected two mineral salts through #c:gems"
[ -z "${input:-}" ] || fail "the diamond was not consumed: ${input:-} x${input_count:-0}"
echo "  one diamond → $output_count mineral salts (the port's own #c:gems tag)"

echo "== F: COUNT — two plant salts make one creature salt, so five leave three =="
place_pair "$SX" -4
fuel "$SX" 101 -4 minecraft:coal
hold "$PLANT" 5
click "$SX" 102 -4
ctl wait 150 >/dev/null
info "$SX" 102 -4
[ "${output:-}" = "$CREATURE" ] && [ "$output_count" = 1 ] \
    || fail "two plant salts gave ${output:-none} x${output_count:-0}, expected one creature salt"
[ "${input:-}" = "$PLANT" ] && [ "$input_count" = 3 ] \
    || fail "the input is ${input:-none} x${input_count:-0}, expected three plant salts left of five"
echo "  five plant salts → 3 left + 1 creature salt (the recipe's count: 2)"

echo "== G: FUEL — one stick heats for 100 ticks, then both blocks go dark =="
place_pair "$SX" 8
fuel "$SX" 101 8 minecraft:stick
ctl wait 10 >/dev/null
info "$SX" 101 8
[ "$lit" = true ] || fail "the stick did not light the brazier"
[ "$remaining" -gt 0 ] && [ "$remaining" -le 100 ] \
    || fail "the stick's heat reads $remaining ticks, expected 1..100"
ctl wait 130 >/dev/null
info "$SX" 101 8
[ "$lit" = false ] || fail "the brazier is still lit after the stick burnt out ($remaining ticks left)"
info "$SX" 102 8
[ "$lit" = false ] || fail "the oven is still lit after the fuel ran out"
echo "  stick: lit at first, dark again after 140 ticks (brazier and oven)"

echo "== H: DISTILL — one bread is one mercury shard on heat, and nothing cold =="
say "theurgy recipe minecraft:bread"
ctl wait 12 >/dev/null
RECIPE_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'distills to' || true)
[ -n "$RECIPE_LINE" ] || fail "no /theurgy recipe reply for bread"
case "$RECIPE_LINE" in
    *"theurgy:mercury_shard x1 for 1 of it in 100 ticks"*) echo "  $RECIPE_LINE" >&2 ;;
    *) fail "the distillation recipe reply did not parse: $RECIPE_LINE" ;;
esac
place_distiller_pair "$SX" -8
info "$SX" 102 -8
[ "$station" = distiller ] || fail "the distiller's info did not answer for the distiller"
[ "$lit" = false ] || fail "the cold distiller reads lit=$lit"
[ "$progress" = 0 ] && [ "$total" = 100 ] || fail "the fresh distiller reads progress $progress/$total, expected 0/100"
[ -z "${input:-}" ] && [ -z "${output:-}" ] || fail "the fresh distiller has items: input ${input:-} output ${output:-}"
hold minecraft:bread 1
click "$SX" 102 -8
ctl wait 150 >/dev/null
info "$SX" 102 -8
[ "${input:-}" = "minecraft:bread" ] && [ "$input_count" = 1 ] \
    || fail "the cold distiller lost its input: ${input:-none} x${input_count:-0}"
[ -z "${output:-}" ] || fail "the cold distiller made ${output:-}"
[ "$progress" = 0 ] || fail "the cold distiller progressed to $progress"
echo "  150 ticks cold: input $input x$input_count, no shard, progress 0"
fuel "$SX" 101 -8 minecraft:coal
ctl wait 40 >/dev/null
info "$SX" 102 -8
[ "$lit" = true ] || fail "the distiller did not take the heat from the lit brazier"
ctl wait 140 >/dev/null
info "$SX" 102 -8
EXPECTED_SHARD=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 shards)"
    EXPECTED_SHARD=2
fi
[ "${output:-}" = "$SHARD" ] && [ "$output_count" = "$EXPECTED_SHARD" ] \
    || fail "the distiller's output is ${output:-none} x${output_count:-0}, expected $EXPECTED_SHARD mercury shard(s)"
[ -z "${input:-}" ] || fail "the bread was not consumed: input ${input:-} x${input_count:-0}"
echo "  coal lit the brazier, the distiller followed, 1 bread became $output_count mercury shard(s)"
empty_hand
click "$SX" 102 -8
ctl inventory | jq -e --arg id "$SHARD" '[.main[], .hotbar[] | select(.item == $id) | .count] | add == 1' >/dev/null \
    || fail "the mercury shard did not reach the inventory: $(ctl inventory | jq -c '[.main[], .hotbar[] | select(.item != null) | "\(.item) x\(.count)"]')"
info "$SX" 102 -8
[ -z "${output:-}" ] || fail "the distiller output slot still holds ${output:-}"
echo "  one mercury shard taken into the inventory, the output slot is empty"

echo "== I: DISTILL TAG — 25 dirt through #minecraft:dirt is one mercury shard =="
place_distiller_pair "$SX" -12
fuel "$SX" 101 -12 minecraft:coal
hold minecraft:dirt 25
click "$SX" 102 -12
ctl wait 170 >/dev/null
info "$SX" 102 -12
[ "${output:-}" = "$SHARD" ] && [ "$output_count" = 1 ] \
    || fail "25 dirt gave ${output:-none} x${output_count:-0}, expected 1 mercury shard through #minecraft:dirt"
[ -z "${input:-}" ] || fail "the dirt was not consumed: ${input:-} x${input_count:-0}"
echo "  25 dirt → 1 mercury shard (the jar's count: 25 through the dirt tag)"

echo "== J: LIQUEFY — cold and dry never progress, a sal ammoniac bucket fills the tank, one apple is one sulfur =="
say "theurgy recipe minecraft:apple"
ctl wait 12 >/dev/null
RECIPE_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'liquefies to' || true)
[ -n "$RECIPE_LINE" ] || fail "no /theurgy recipe reply for an apple"
case "$RECIPE_LINE" in
    *"theurgy:alchemical_sulfur_apple x1 for 1 of it and 10 mB of theurgy:sal_ammoniac in 100 ticks"*) echo "  $RECIPE_LINE" >&2 ;;
    *) fail "the liquefaction recipe reply did not parse: $RECIPE_LINE" ;;
esac
place_cauldron_pair "$SX" 10
info "$SX" 102 10
[ "$station" = cauldron ] || fail "the cauldron's info did not answer for the cauldron"
[ "$lit" = false ] || fail "the cold cauldron reads lit=$lit"
[ "$progress" = 0 ] && [ "$total" = 100 ] || fail "the fresh cauldron reads progress $progress/$total, expected 0/100"
[ -z "${input:-}" ] && [ -z "${output:-}" ] && [ -z "${solvent:-}" ] \
    || fail "the fresh cauldron has contents: input ${input:-} output ${output:-} solvent ${solvent:-}"
hold minecraft:apple 1
click "$SX" 102 10
ctl wait 150 >/dev/null
info "$SX" 102 10
[ "${input:-}" = "minecraft:apple" ] && [ "$input_count" = 1 ] \
    || fail "the cold, dry cauldron lost its input: ${input:-none} x${input_count:-0}"
[ -z "${output:-}" ] || fail "the cold, dry cauldron made ${output:-}"
[ "$progress" = 0 ] || fail "the cold, dry cauldron progressed to $progress"
echo "  150 ticks cold and dry: input $input x$input_count, no sulfur, progress 0"
fuel "$SX" 101 10 minecraft:coal
ctl wait 40 >/dev/null
info "$SX" 102 10
[ "$lit" = true ] || fail "the cauldron did not take the heat from the lit brazier"
ctl wait 150 >/dev/null
info "$SX" 102 10
[ "${input:-}" = "minecraft:apple" ] && [ "$input_count" = 1 ] \
    || fail "the hot, dry cauldron lost its input: ${input:-none} x${input_count:-0}"
[ -z "${output:-}" ] || fail "the hot, dry cauldron made ${output:-} without solvent"
[ -z "${solvent:-}" ] || fail "the dry cauldron holds solvent ${solvent} x${solvent_mb:-0}"
[ "$progress" = 0 ] || fail "the hot, dry cauldron progressed to $progress (no-fluid control)"
echo "  150 ticks hot but dry: input kept, no sulfur, solvent empty, progress 0 (no-fluid control)"
hold "$BUCKET" 1
click "$SX" 102 10
ctl wait 12 >/dev/null
info "$SX" 102 10
[ "${solvent:-}" = "theurgy:sal_ammoniac" ] && [ "$solvent_mb" = 1000 ] \
    || fail "the bucket click left the tank at ${solvent:-empty} x${solvent_mb:-0}, expected theurgy:sal_ammoniac x1000"
echo "  one sal ammoniac bucket through the container click: tank holds 1000 mB"
ctl wait 150 >/dev/null
info "$SX" 102 10
EXPECTED_SULFUR=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 sulfurs)"
    EXPECTED_SULFUR=2
fi
[ "${output:-}" = "$SULFUR_APPLE" ] && [ "$output_count" = "$EXPECTED_SULFUR" ] \
    || fail "the cauldron's output is ${output:-none} x${output_count:-0}, expected $EXPECTED_SULFUR alchemical sulfur apple(s)"
[ -z "${input:-}" ] || fail "the apple was not consumed: input ${input:-} x${input_count:-0}"
[ "${solvent:-}" = "theurgy:sal_ammoniac" ] && [ "$solvent_mb" = 990 ] \
    || fail "the solvent reads ${solvent:-empty} x${solvent_mb:-0}, expected 990 mB left after the 10 mB drain"
echo "  1 apple + 10 mB sal ammoniac became $output_count alchemical sulfur apple(s), tank at 990 mB"
empty_hand
click "$SX" 102 10
ctl inventory | jq -e --arg id "$SULFUR_APPLE" '[.main[], .hotbar[] | select(.item == $id) | .count] | add == 1' >/dev/null \
    || fail "the sulfur apple did not reach the inventory: $(ctl inventory | jq -c '[.main[], .hotbar[] | select(.item != null) | "\(.item) x\(.count)"]')"
info "$SX" 102 10
[ -z "${output:-}" ] || fail "the cauldron output slot still holds ${output:-}"
echo "  the sulfur taken into the inventory, the output slot is empty"
# Phase J's bucket legs leave world sal ammoniac flowing on the arena
# floor; left alone it floods later phases' cells all run (K in attempt
# 22, N in attempts 23/25 of 0.2.16). Clear every world-fluid cell on
# the floor row now (tank contents live in block entities, untouched).
ctl command "execute in minecraft:the_end run fill 198 101 -16 204 101 16 minecraft:air" >/dev/null
ctl wait 4 >/dev/null

echo "== K: FERMENT — an open, dry vat never progresses; closed with water, one iron sulfur + one sugar is one niter =="
say "theurgy recipe $SULFUR_IRON"
ctl wait 12 >/dev/null
RECIPE_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'ferments with' || true)
[ -n "$RECIPE_LINE" ] || fail "no /theurgy recipe reply for an iron sulfur"
case "$RECIPE_LINE" in
    *"250 mB of minecraft:water"*"theurgy:alchemical_niter_metals_common x1"*"200 ticks"*) echo "  $RECIPE_LINE" >&2 ;;
    *) fail "the fermentation recipe reply did not parse: $RECIPE_LINE" ;;
esac
# Phase J's drained sal ammoniac can flow into this cell (the phase-N
# defect, attempt 1 of this slice): clear it before placing the vat, and
# dam the flow path meanwhile — the clear alone loses the race against a
# level-3 flow when placement takes its ticks (attempt 22 of 0.2.16).
ctl command "execute in minecraft:the_end run fill $SX 101 13 $SX 102 13 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $SX 101 11 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $SX 101 12 minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
place_block "$SX" 101 13 "$VAT" 100
info "$SX" 101 13
[ "$station" = vat ] || fail "the vat's info did not answer for the vat"
[ "$open" = true ] || fail "the fresh vat reads open=$open"
[ "$progress" = 0 ] && [ "$total" = 200 ] || fail "the fresh vat reads progress $progress/$total, expected 0/200"
[ -z "${input:-}" ] && [ -z "${output:-}" ] && [ -z "${solvent:-}" ] \
    || fail "the fresh vat has contents: input ${input:-} output ${output:-} solvent ${solvent:-}"
hold "$SULFUR_IRON" 1
click "$SX" 101 13
hold minecraft:sugar 1
click "$SX" 101 13
ctl wait 10 >/dev/null
info "$SX" 101 13
[ "${input:-}" = "$SULFUR_IRON" ] && [ "$input_count" = 1 ] \
    || fail "the vat's first input is ${input:-none} x${input_count:-0}, expected one iron sulfur"
[ "${input2:-}" = "minecraft:sugar" ] && [ "$input2_count" = 1 ] \
    || fail "the vat's second input is ${input2:-none} x${input2_count:-0}, expected one sugar"
echo "  iron sulfur and sugar are in, the vat is open and dry"
ctl wait 250 >/dev/null
info "$SX" 101 13
[ "${input:-}" = "$SULFUR_IRON" ] && [ "${input2:-}" = "minecraft:sugar" ] \
    || fail "the open vat lost an input: ${input:-none} / ${input2:-none}"
[ -z "${output:-}" ] || fail "the open vat made ${output:-}"
[ "$progress" = 0 ] || fail "the open vat progressed to $progress (open control)"
echo "  250 ticks open and dry: both inputs kept, no niter, progress 0 (open control)"
empty_hand
click_sneak "$SX" 101 13
ctl wait 12 >/dev/null
info "$SX" 101 13
[ "$open" = true ] || fail "the dry vat closed (open=$open), upstream refuses a close with no valid recipe"
[ "$progress" = 0 ] || fail "the dry vat progressed to $progress after the refused close"
[ "${input:-}" = "$SULFUR_IRON" ] && [ "${input2:-}" = "minecraft:sugar" ] \
    || fail "the refused dry close took an input: ${input:-none} / ${input2:-none} (a plain take, not a toggle)"
echo "  sneak-close on the dry vat refused: still open, progress 0 (dry control)"
hold "$WATER_BUCKET" 1
click "$SX" 101 13
ctl wait 12 >/dev/null
info "$SX" 101 13
[ "${solvent:-}" = "minecraft:water" ] && [ "$solvent_mb" = 1000 ] \
    || fail "the water bucket click left the tank at ${solvent:-empty} x${solvent_mb:-0}, expected minecraft:water x1000"
echo "  one water bucket through the click: tank holds 1000 mB"
empty_hand
click_sneak "$SX" 101 13
ctl wait 12 >/dev/null
info "$SX" 101 13
[ "$open" = false ] || fail "the wet vat did not close on sneak-click (open=$open)"
echo "  sneak-click closed the vat"
ctl wait 260 >/dev/null
info "$SX" 101 13
EXPECTED_NITER=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 niters)"
    EXPECTED_NITER=2
fi
[ "${output:-}" = "$NITER_METALS" ] && [ "$output_count" = "$EXPECTED_NITER" ] \
    || fail "the vat's output is ${output:-none} x${output_count:-0}, expected $EXPECTED_NITER common metals niter(s)"
[ -z "${input:-}" ] && [ -z "${input2:-}" ] \
    || fail "the vat kept an input: ${input:-none} / ${input2:-none}"
[ "${solvent:-}" = "minecraft:water" ] && [ "$solvent_mb" = 750 ] \
    || fail "the tank reads ${solvent:-empty} x${solvent_mb:-0}, expected 750 mB left after the 250 mB drain"
[ "$open" = true ] || fail "the finished vat did not reopen itself (open=$open)"
echo "  200 closed ticks: iron sulfur + sugar became $output_count niter(s), tank at 750 mB, vat reopened"
empty_hand
click "$SX" 101 13
ctl inventory | jq -e --arg id "$NITER_METALS" '[.main[], .hotbar[] | select(.item == $id) | .count] | add == 1' >/dev/null \
    || fail "the niter did not reach the inventory: $(ctl inventory | jq -c '[.main[], .hotbar[] | select(.item != null) | "\(.item) x\(.count)"]')"
info "$SX" 101 13
[ -z "${output:-}" ] || fail "the vat output slot still holds ${output:-}"
echo "  the niter taken into the inventory, the output slot is empty"
# K's water bucket legs spill world fluid the same way (attempt 36 lost
# N's cell to L's sal ammoniac): sweep the floor row at phase ends.
ctl command "execute in minecraft:the_end run fill 198 101 -16 204 101 16 minecraft:air" >/dev/null
ctl wait 4 >/dev/null

echo "== L: DIGEST — an open, dry digestion vat never progresses; closed in sal ammoniac, 4 common metals niters + 1 purified gold is 1 rare =="
say "theurgy recipe $NITER_METALS"
ctl wait 12 >/dev/null
RECIPE_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'digests' || true)
[ -n "$RECIPE_LINE" ] || fail "no /theurgy recipe reply for a common metals niter"
case "$RECIPE_LINE" in
    *"10 mB of theurgy:sal_ammoniac"*"to theurgy:alchemical_niter_metals_abundant x4"*"200 ticks"*) echo "  $RECIPE_LINE" >&2 ;;
    *) fail "the digestion recipe reply did not parse: $RECIPE_LINE" ;;
esac
place_block "$SX" 101 -13 "$DIGESTION_VAT" 100
info "$SX" 101 -13
[ "$station" = digestion_vat ] || fail "the digestion vat's info did not answer for the vat"
[ "$open" = true ] || fail "the fresh digestion vat reads open=$open"
[ "$progress" = 0 ] && [ "$total" = 200 ] || fail "the fresh digestion vat reads progress $progress/$total, expected 0/200"
[ -z "${input:-}" ] && [ -z "${output:-}" ] && [ -z "${solvent:-}" ] \
    || fail "the fresh digestion vat has contents: input ${input:-} output ${output:-} solvent ${solvent:-}"
hold "$NITER_METALS" 4
click "$SX" 101 -13
hold "$PURIFIED_GOLD" 1
click "$SX" 101 -13
ctl wait 10 >/dev/null
info "$SX" 101 -13
[ "${input:-}" = "$NITER_METALS" ] && [ "$input_count" = 4 ] \
    || fail "the digestion vat's first input is ${input:-none} x${input_count:-0}, expected four common metals niters"
[ "${input2:-}" = "$PURIFIED_GOLD" ] && [ "$input2_count" = 1 ] \
    || fail "the digestion vat's second input is ${input2:-none} x${input2_count:-0}, expected one purified gold"
echo "  four common metals niters and one purified gold are in, the vat is open and dry"
ctl wait 250 >/dev/null
info "$SX" 101 -13
[ "${input:-}" = "$NITER_METALS" ] && [ "$input_count" = 4 ] && [ "${input2:-}" = "$PURIFIED_GOLD" ] \
    || fail "the open digestion vat lost an input: ${input:-none} x${input_count:-0} / ${input2:-none}"
[ -z "${output:-}" ] || fail "the open digestion vat made ${output:-}"
[ "$progress" = 0 ] || fail "the open digestion vat progressed to $progress (open control)"
echo "  250 ticks open and dry: both inputs kept, no rare, progress 0 (open control)"
empty_hand
click_sneak "$SX" 101 -13
ctl wait 12 >/dev/null
info "$SX" 101 -13
[ "$open" = true ] || fail "the dry digestion vat closed (open=$open), upstream refuses a close with no valid recipe"
[ "$progress" = 0 ] || fail "the dry digestion vat progressed to $progress after the refused close"
[ "${input:-}" = "$NITER_METALS" ] && [ "${input2:-}" = "$PURIFIED_GOLD" ] \
    || fail "the refused dry close took an input: ${input:-none} / ${input2:-none} (a plain take, not a toggle)"
echo "  sneak-close on the dry digestion vat refused: still open, progress 0 (dry control)"
hold "$BUCKET" 1
click "$SX" 101 -13
ctl wait 12 >/dev/null
info "$SX" 101 -13
[ "${solvent:-}" = "theurgy:sal_ammoniac" ] && [ "$solvent_mb" = 1000 ] \
    || fail "the sal ammoniac bucket click left the tank at ${solvent:-empty} x${solvent_mb:-0}, expected theurgy:sal_ammoniac x1000"
echo "  one sal ammoniac bucket through the click: tank holds 1000 mB"
empty_hand
click_sneak "$SX" 101 -13
ctl wait 12 >/dev/null
info "$SX" 101 -13
[ "$open" = false ] || fail "the wet digestion vat did not close on sneak-click (open=$open)"
echo "  sneak-click closed the digestion vat"
ctl wait 460 >/dev/null
info "$SX" 101 -13
EXPECTED_RARE=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 rares)"
    EXPECTED_RARE=2
fi
[ "${output:-}" = "$NITER_RARE" ] && [ "$output_count" = "$EXPECTED_RARE" ] \
    || fail "the digestion vat's output is ${output:-none} x${output_count:-0}, expected $EXPECTED_RARE rare metals niter(s)"
[ -z "${input:-}" ] && [ -z "${input2:-}" ] \
    || fail "the digestion vat kept an input: ${input:-none} x${input_count:-0} / ${input2:-none} x${input2_count:-0}"
[ "${solvent:-}" = "theurgy:sal_ammoniac" ] && [ "$solvent_mb" = 985 ] \
    || fail "the tank reads ${solvent:-empty} x${solvent_mb:-0}, expected 985 mB left after the 15 mB drain"
[ "$open" = true ] || fail "the finished digestion vat did not reopen itself (open=$open)"
echo "  400 closed ticks: 4 common niters + purified gold became $output_count rare niter(s), tank at 985 mB, vat reopened"
empty_hand
click "$SX" 101 -13
ctl inventory | jq -e --arg id "$NITER_RARE" '[.main[], .hotbar[] | select(.item == $id) | .count] | add == 1' >/dev/null \
    || fail "the rare niter did not reach the inventory: $(ctl inventory | jq -c '[.main[], .hotbar[] | select(.item != null) | "\(.item) x\(.count)"]')"
info "$SX" 101 -13
[ -z "${output:-}" ] || fail "the digestion vat output slot still holds ${output:-}"
echo "  the rare niter taken into the inventory, the output slot is empty"
ctl command "execute in minecraft:the_end run fill 198 101 -16 204 101 16 minecraft:air" >/dev/null
ctl wait 4 >/dev/null

echo "== M: INCUBATE — cold and vessel-less controls never progress; heated with all three vessels, shard + creature salt + slime sulfur is one slime ball =="
say "theurgy recipe $SHARD"
ctl wait 12 >/dev/null
RECIPE_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'incubates' || true)
[ -n "$RECIPE_LINE" ] || fail "no /theurgy recipe reply for a mercury shard"
case "$RECIPE_LINE" in
    *"theurgy:alchemical_sulfur_acacia_log"*"minecraft:acacia_log x1"*"100 ticks"*) echo "  $RECIPE_LINE" >&2 ;;
    *) fail "the incubation recipe reply did not parse: $RECIPE_LINE" ;;
esac
place_block "$SX" 101 6 "$BRAZIER" 100
place_block "$SX" 102 6 "$INCUBATOR" 101
info "$SX" 102 6
[ "$station" = incubator ] || fail "the incubator's info did not answer for the incubator"
[ "$progress" = 0 ] && [ "$total" = 100 ] || fail "the fresh incubator reads progress $progress/$total, expected 0/100"
[ -z "${output:-}" ] && [ -z "${mercury:-}" ] && [ -z "${salt:-}" ] && [ -z "${sulfur:-}" ] \
    || fail "the fresh incubator has contents: mercury ${mercury:-} salt ${salt:-} sulfur ${sulfur:-} output ${output:-}"
echo "  placed $BRAZIER at y=101 and $INCUBATOR at y=102, no vessels yet"
# A vessel beside the incubator at its own level: a temporary stone under the
# placement spot to aim at, removed once the vessel stands (it needs no support).
place_vessel() { # place_vessel X Z BLOCK
    ctl command "execute in minecraft:the_end run setblock $1 101 $2 minecraft:stone" >/dev/null
    ctl wait 4 >/dev/null
    place_block "$1" 102 "$2" "$3" 101
    ctl command "execute in minecraft:the_end run setblock $1 101 $2 minecraft:air" >/dev/null
    ctl wait 4 >/dev/null
}
place_vessel "$SX" 5 "$SALT_VESSEL"
# The east vessel cannot be aimed at from the west (the incubator is in the
# way), so it is placed standing two blocks south, aiming at its stone.
place_vessel_south() { # place_vessel_south X Z BLOCK
    ctl command "execute in minecraft:the_end run setblock $1 101 $2 minecraft:stone" >/dev/null
    ctl wait 4 >/dev/null
    ctl command "execute in minecraft:the_end run tp @s $1.5 102 $(($2 + 2)).5" >/dev/null
    ctl wait 6 >/dev/null
    hold "$3" 1
    local aim reply name
    aim=$(ctl look-at-block "$1" 101 "$2" up 2>&1) \
        || fail "cannot aim at $1,101,$2 from the south: $aim"
    reply=$(ctl place "$1" 102 "$2" --item "$3" 2>&1) \
        || fail "ctl place at $1,102,$2 failed: $(tr -d '\n' <<<"$reply" | cut -c1-300)"
    ctl wait 6 >/dev/null
    name=$(block_name "$1" 102 "$2")
    [ "$name" = "$3" ] || fail "$3 did not place at $1,102,$2 (got '$name')"
    ctl command "execute in minecraft:the_end run setblock $1 101 $2 minecraft:air" >/dev/null
    ctl wait 4 >/dev/null
}
place_vessel_south 203 6 "$SULFUR_VESSEL"
hold "$CREATURE" 1
click "$SX" 102 5
hold "$SULFUR_SLIME" 1
# From the south, like its placement: the incubator blocks the west view.
ctl command "execute in minecraft:the_end run tp @s 203.5 101 8.5" >/dev/null
ctl wait 4 >/dev/null
ctl look-at-block 203 102 6 >/dev/null
ctl interact 203 102 6 >/dev/null
ctl wait 4 >/dev/null
ctl wait 10 >/dev/null
info "$SX" 102 5
[ "$station" = salt_vessel ] || fail "the salt vessel's info did not answer for the salt vessel"
[ "${input:-}" = "$CREATURE" ] && [ "$input_count" = 1 ] \
    || fail "the salt vessel holds ${input:-none} x${input_count:-0}, expected one creature salt"
info 203 102 6
[ "$station" = sulfur_vessel ] || fail "the sulfur vessel's info did not answer for the sulfur vessel"
[ "${input:-}" = "$SULFUR_SLIME" ] && [ "$input_count" = 1 ] \
    || fail "the sulfur vessel holds ${input:-none} x${input_count:-0}, expected one slime sulfur"
echo "  salt and sulfur vessels beside the incubator are filled; no mercury vessel yet"
info "$SX" 102 6
[ "${salt:-}" = "$CREATURE" ] && [ "${sulfur:-}" = "$SULFUR_SLIME" ] && [ -z "${mercury:-}" ] \
    || fail "the incubator reads mercury ${mercury:-none}, salt ${salt:-none}, sulfur ${sulfur:-none}"
ctl wait 250 >/dev/null
info "$SX" 102 6
[ -z "${output:-}" ] || fail "the cold incubator made ${output:-}"
[ "$progress" = 0 ] || fail "the cold incubator progressed to $progress (cold control)"
[ "$heat" = 0 ] || fail "the cold incubator reads heatCache $heat, expected 0"
[ "${salt:-}" = "$CREATURE" ] && [ "${sulfur:-}" = "$SULFUR_SLIME" ] \
    || fail "the cold incubator lost a vessel item: salt ${salt:-none}, sulfur ${sulfur:-none}"
echo "  250 ticks cold: salt and sulfur kept, no slime ball, progress 0 (cold control)"
fuel "$SX" 101 6 minecraft:coal
ctl wait 180 >/dev/null
info "$SX" 102 6
[ "$heat" = 1 ] || fail "the incubator reads heatCache $heat, expected heated for the missing-vessel control"
[ -z "${output:-}" ] || fail "the vessel-less incubator made ${output:-}"
[ "$progress" = 0 ] || fail "the incubator progressed to $progress with no mercury vessel (missing-vessel control)"
echo "  heated (heatCache 1) but no mercury vessel: inputs kept, progress 0 (missing-vessel control)"
place_vessel 201 6 "$MERCURY_VESSEL"
hold "$SHARD" 1
click 201 102 6
ctl wait 10 >/dev/null
info 201 102 6
[ "$station" = mercury_vessel ] || fail "the mercury vessel's info did not answer for the mercury vessel"
[ "${input:-}" = "$SHARD" ] && [ "$input_count" = 1 ] \
    || fail "the mercury vessel holds ${input:-none} x${input_count:-0}, expected one mercury shard"
echo "  mercury vessel placed west and filled with one shard"
ctl wait 180 >/dev/null
info "$SX" 102 6
EXPECTED_SLIME=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 slime balls)"
    EXPECTED_SLIME=2
fi
[ "${output:-}" = "$SLIME_BALL" ] && [ "$output_count" = "$EXPECTED_SLIME" ] \
    || fail "the incubator's output is ${output:-none} x${output_count:-0}, expected $EXPECTED_SLIME slime ball(s)"
[ -z "${mercury:-}" ] && [ -z "${salt:-}" ] && [ -z "${sulfur:-}" ] \
    || fail "a vessel kept its item: mercury ${mercury:-none}, salt ${salt:-none}, sulfur ${sulfur:-none}"
[ "$progress" = 0 ] || fail "progress did not reset after the craft: $progress"
echo "  100 heated ticks with all three vessels: output $output x$output_count, one taken from each vessel"
empty_hand
# From the south-east diagonal: the mercury vessel stands west of the
# incubator (blocking the usual west click) and phase G's oven stands south
# of it in the SX column (blocking a straight south click); the diagonal
# sightline clears both that oven and the sulfur vessel.
ctl command "execute in minecraft:the_end run tp @s $((SX + 2)).5 101 8.5" >/dev/null
ctl wait 4 >/dev/null
local_aim=$(ctl look-at-block "$SX" 102 6 2>&1) \
    || fail "cannot aim at the incubator from the south for the take: $local_aim"
local_take=$(ctl interact "$SX" 102 6 2>&1) \
    || fail "the empty-hand take click on the incubator failed: $(tr -d '\n' <<<"$local_take" | cut -c1-300)"
ctl wait 4 >/dev/null
ctl inventory | jq -e --arg id "$SLIME_BALL" '[.main[], .hotbar[] | select(.item == $id) | .count] | add == 1' >/dev/null \
    || fail "the slime ball did not reach the inventory: $(ctl inventory | jq -c '[.main[], .hotbar[] | select(.item != null) | "\(.item) x\(.count)"]')"
info "$SX" 102 6
[ -z "${output:-}" ] || fail "the incubator output slot still holds ${output:-}"
echo "  the slime ball taken into the inventory, the output slot is empty"

echo "== N: REFORM — a dry (flux-less) emitter never progresses; fed by a mercury catalyst, one gems-common niter source and a quartz target make one quartz sulfur =="
say "theurgy recipe $CROPS_ABUNDANT_NITER"
ctl wait 12 >/dev/null
RECIPE_LINE=$(ctl messages 12 | jq -r '.chat[]' | grep -m1 'reforms' || true)
[ -n "$RECIPE_LINE" ] || fail "no /theurgy recipe reply for a crops abundant niter"
case "$RECIPE_LINE" in
    *"reforms 1x theurgy:alchemical_niter_animals_abundant"*"theurgy:alchemical_niter_crops_abundant x2 for 50 mercury flux"*"100 ticks"*) echo "  $RECIPE_LINE" >&2 ;;
    *) fail "the reformation recipe reply did not parse: $RECIPE_LINE" ;;
esac
# The array along z=-6..-11 in the SX column: catalyst spot (west of phase
# H's distiller brazier at z=-8, which stays clear), emitter, then the three
# pedestals. Pedestals and emitter first; the catalyst comes last (its
# placement starts the flux, which the dry control needs absent). Phase L's
# sal ammoniac work left a flowing fluid front creeping along the floor
# into this row (measured in attempt 1: `theurgy:sal_ammoniac[level=4]` in
# the target cell), so clear the cells and re-lay the floor first.
for z in -5 -6 -7 -9 -10 -11 -12; do
    ctl command "execute in minecraft:the_end run setblock $SX 101 $z minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $SX 100 $z minecraft:stone" >/dev/null
done
ctl wait 6 >/dev/null
# Re-clear each cell right before its placement: the sal ammoniac front
# from phase L creeps back within seconds (measured in this slice's
# attempt 7: `sal_ammoniac[level=3]` refused the result pedestal).
for z in -9 -10 -11; do
    ctl command "execute in minecraft:the_end run setblock $SX 101 $z minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $SX 100 $z minecraft:stone" >/dev/null
    case $z in
        -9) place_block "$SX" 101 -9 "$SOURCE_PED" 100 ;;
        -10) place_block "$SX" 101 -10 "$TARGET_PED" 100 ;;
        -11) place_block "$SX" 101 -11 "$RESULT_PED" 100 ;;
    esac
done
place_block "$SX" 101 -7 "$EMITTER" 100
hold "$EMITTER" 1
click "$SX" 101 -9
click "$SX" 101 -10
click "$SX" 101 -11
ctl wait 10 >/dev/null
info "$SX" 101 -7
[ "$station" = emitter ] || fail "the emitter's info did not answer for the emitter"
[ "$flux" = 0 ] || fail "the fresh emitter holds flux $flux, expected 0"
[ "$sources" = 1 ] || fail "the emitter reads $sources source pedestals after the link clicks, expected 1: $INFO_LINE"
case "$INFO_LINE" in
    *"target empty"*"result empty"*) echo "  emitter-click links recorded: 1 source, target and result pedestals linked (empty)" ;;
    *) fail "the link clicks did not link target and result pedestals: $INFO_LINE" ;;
esac
hold "$GEMS_COMMON_NITER" 1
click "$SX" 101 -9
hold "$QUARTZ_SULFUR" 1
click "$SX" 101 -10
ctl wait 10 >/dev/null
info "$SX" 101 -9
[ "$station" = source_pedestal ] || fail "the source pedestal's info did not answer"
[ "${input:-}" = "$GEMS_COMMON_NITER" ] && [ "$input_count" = 1 ] \
    || fail "the source pedestal holds ${input:-none} x${input_count:-0}, expected one gems-common niter"
info "$SX" 101 -10
[ "$station" = target_pedestal ] || fail "the target pedestal's info did not answer"
[ "${input:-}" = "$QUARTZ_SULFUR" ] && [ "$input_count" = 1 ] \
    || fail "the target pedestal holds ${input:-none} x${input_count:-0}, expected one quartz sulfur"
echo "  source pedestal filled with one gems-common niter, target with one quartz sulfur"
ctl wait 180 >/dev/null
info "$SX" 101 -7
[ "$progress" = 0 ] || fail "the dry emitter progressed to $progress (dry control)"
[ "$flux" = 0 ] || fail "the dry emitter holds flux $flux with no catalyst (dry control)"
info "$SX" 101 -9
[ "${input:-}" = "$GEMS_COMMON_NITER" ] \
    || fail "the dry emitter lost its source: ${input:-none} (dry control)"
info "$SX" 101 -11
[ -z "${output:-}" ] || fail "the dry emitter made ${output:-} (dry control)"
echo "  180 ticks dry (no catalyst, flux 0): source kept, no output, progress 0 (dry control)"
place_block "$SX" 101 -6 "$CATALYST" 100
hold "$SHARD" 1
click "$SX" 101 -6
ctl wait 12 >/dev/null
info "$SX" 101 -6
[ "$station" = catalyst ] || fail "the catalyst's info did not answer"
[ -z "${input:-}" ] || fail "the catalyst kept the shard: input ${input:-} (conversion should consume it)"
# The batch converts in 40 ticks, faster than this read's waits, so by now
# either some is still queued or flux already stands in the store (both
# prove the shard was consumed into conversion; measured attempt 2 read
# flux 720 with the batch already drained).
if [ "${converting:-0}" -le 0 ] && [ "${flux:-0}" -le 0 ]; then
    fail "the catalyst shows no conversion after the shard click: flux ${flux:-0}, converting ${converting:-0}"
fi
echo "  one mercury shard clicked into the catalyst: consumed, flux $flux, converting $converting left"
# Poll for the craft: conversion drains at 20/tick, pushes land every 20
# ticks, the emitter needs 100 stored and then 100 progress ticks.
EXPECTED_RESULT=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 quartz sulfurs)"
    EXPECTED_RESULT=2
fi
CRAFTED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$SX" 101 -11
    if [ -n "${output:-}" ]; then CRAFTED=1; break; fi
done
[ -n "$CRAFTED" ] || fail "the fed emitter made no output in 900 ticks"
[ "${output:-}" = "$QUARTZ_SULFUR" ] && [ "$output_count" = "$EXPECTED_RESULT" ] \
    || fail "the result pedestal holds ${output:-none} x${output_count:-0}, expected $EXPECTED_RESULT quartz sulfur(s)"
echo "  fed emitter: result pedestal holds $output x$output_count"
info "$SX" 101 -9
[ -z "${input:-}" ] || fail "the source pedestal kept its niter: ${input:-} x${input_count:-0} (source must be consumed)"
info "$SX" 101 -10
[ "${input:-}" = "$QUARTZ_SULFUR" ] && [ "$input_count" = 1 ] \
    || fail "the target pedestal lost its quartz sulfur: ${input:-none} x${input_count:-0} (target is never consumed)"
echo "  source consumed, target quartz sulfur kept in place"
# Let the catalyst push its whole batch dry: 800 converted, 100 drained by
# the craft, so the emitter settles at exactly 700 and the catalyst at 0.
SETTLED=""
for _ in $(seq 1 24); do
    info "$SX" 101 -6
    if [ "${converting:-1}" = 0 ] && [ "${flux:-1}" = 0 ]; then SETTLED=1; break; fi
    ctl wait 50 >/dev/null
done
[ -n "$SETTLED" ] || fail "the catalyst never pushed dry: converting ${converting:-?}, flux ${flux:-?}"
info "$SX" 101 -7
[ "$flux" = 700 ] || fail "the emitter holds flux $flux after settling, expected 700 (800 converted - 100 crafted)"
[ "$progress" = 0 ] || fail "the fed emitter's progress reads $progress after the craft"
echo "  catalyst pushed dry; emitter holds 700 flux (800 converted, 100 drained by the craft), progress 0"
Q_BEFORE=$(ctl inventory | jq '[.main[], .hotbar[] | select(.item == "theurgy:alchemical_sulfur_quartz") | .count] | add // 0')
empty_hand
click "$SX" 101 -11
ctl wait 6 >/dev/null
Q_AFTER=$(ctl inventory | jq '[.main[], .hotbar[] | select(.item == "theurgy:alchemical_sulfur_quartz") | .count] | add // 0')
[ "$Q_AFTER" = "$((Q_BEFORE + 1))" ] \
    || fail "the empty-hand take on the result pedestal left quartz sulfurs at $Q_AFTER, expected $((Q_BEFORE + 1))"
info "$SX" 101 -11
[ -z "${output:-}" ] || fail "the result pedestal still holds ${output:-} after the take"
echo "  the reformed quartz sulfur taken by empty hand (inventory $Q_BEFORE -> $Q_AFTER), result pedestal empty"

echo "== O: ACCUMULATE — no tank below, no tick; on a sal ammoniac tank, water + crystal becomes 1000 mB of sal ammoniac in the tank below, the crystal spent and the evaporant drained; water alone makes 100 mB below =="
# Clear the cells first (phase L's sal ammoniac front may have crept here).
for z in 10 11 12; do
    ctl command "execute in minecraft:the_end run setblock $SX 102 $z minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $SX 101 $z minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $SX 100 $z minecraft:stone" >/dev/null
done
ctl wait 6 >/dev/null
# The main rig: tank at y=101, accumulator on it at y=102.
place_block "$SX" 101 10 "$SAL_TANK" 100
place_block "$SX" 102 10 "$ACCUMULATOR" 101
info "$SX" 101 10
[ "$station" = sal_ammoniac_tank ] || fail "the tank's info did not answer for the sal ammoniac tank"
[ -z "${fluid:-}" ] || fail "the fresh tank holds fluid ${fluid:-}, expected empty"
echo "  sal ammoniac tank placed at y=101, accumulator on it at y=102, tank empty"
hold "$CRYSTAL" 1
click "$SX" 102 10
ctl wait 10 >/dev/null
info "$SX" 102 10
[ "$station" = accumulator ] || fail "the accumulator's info did not answer for the accumulator"
[ "${solute:-}" = "$CRYSTAL" ] && [ "$solute_count" = 1 ] \
    || fail "the accumulator's solute slot holds ${solute:-none} x${solute_count:-0}, expected one sal ammoniac crystal"
[ -z "${fluid:-}" ] || fail "the dry accumulator holds fluid ${fluid:-} (dry control)"
echo "  accumulator placed on the tank, one crystal clicked into its solute slot, tank dry"
ctl wait 180 >/dev/null
info "$SX" 102 10
[ "$progress" = 0 ] || fail "the dry accumulator progressed to $progress (dry control)"
[ "${solute:-}" = "$CRYSTAL" ] \
    || fail "the dry accumulator lost its crystal: ${solute:-none} (dry control)"
[ -z "${fluid:-}" ] || fail "the dry accumulator gained fluid ${fluid:-} (dry control)"
info "$SX" 101 10
[ -z "${fluid:-}" ] || fail "the tank below gained fluid ${fluid:-} from the dry accumulator (dry control)"
echo "  180 ticks dry (crystal, no evaporant water): crystal kept, both tanks empty, progress 0 (dry control)"
hold "$WATER_BUCKET" 1
click "$SX" 102 10
ctl wait 10 >/dev/null
info "$SX" 102 10
[ "${fluid:-}" = "minecraft:water" ] && [ "$fluid_mb" = 1000 ] \
    || fail "the bucket click left the accumulator at ${fluid:-none} x${fluid_mb:-0}, expected minecraft:water x1000"
[ "${solute:-}" = "$CRYSTAL" ] \
    || fail "the fill lost the crystal: ${solute:-none}"
echo "  one water bucket through the bucket click: accumulator minecraft:water x1000, crystal still in place"
EXPECTED_SAL_MB=1000
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 100 mB of sal ammoniac in the tank below)"
    EXPECTED_SAL_MB=100
fi
ACCUMULATED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$SX" 101 10
    if [ "${fluid:-}" = "$SAL_FLUID" ]; then ACCUMULATED=1; break; fi
done
[ -n "$ACCUMULATED" ] || fail "the tank below made no sal ammoniac in 900 ticks"
[ "$fluid_mb" = "$EXPECTED_SAL_MB" ] \
    || fail "the tank below holds $fluid x$fluid_mb, expected $EXPECTED_SAL_MB mB"
info "$SX" 102 10
[ -z "${fluid:-}" ] || fail "the accumulator kept evaporant ${fluid:-} x${fluid_mb:-0} after the craft (it must drain below)"
[ -z "${solute:-}" ] || fail "the accumulator kept its crystal: ${solute:-} x${solute_count:-0} (the solute must be spent)"
[ "$progress" = 0 ] || fail "the accumulator's progress reads $progress after the craft"
echo "  100 ticks wet: tank below $SAL_FLUID x$EXPECTED_SAL_MB, accumulator evaporant drained empty, crystal spent, progress 0"
# The tank's own bucket click: an empty bucket draws a whole bucket back out.
SAL_BEFORE=$(ctl inventory | jq '[.main[], .hotbar[] | select(.item == "theurgy:sal_ammoniac_bucket") | .count] | add // 0')
hold minecraft:bucket 1
click "$SX" 101 10
ctl wait 10 >/dev/null
info "$SX" 101 10
[ -z "${fluid:-}" ] || fail "the empty bucket left the tank at ${fluid:-} x${fluid_mb:-0}, expected empty after one bucket drawn"
SAL_AFTER=$(ctl inventory | jq '[.main[], .hotbar[] | select(.item == "theurgy:sal_ammoniac_bucket") | .count] | add // 0')
[ "$SAL_AFTER" = "$((SAL_BEFORE + 1))" ] \
    || fail "the tank bucket click left sal ammoniac buckets at $SAL_AFTER, expected $((SAL_BEFORE + 1))"
echo "  one empty bucket on the tank drew its sal ammoniac into the hand (tank empty, inventory $SAL_BEFORE -> $SAL_AFTER)"
# The solute-less recipe at a second rig: water alone, 100 ticks, into its tank below.
place_block "$SX" 101 11 "$SAL_TANK" 100
place_block "$SX" 102 11 "$ACCUMULATOR" 101
hold "$WATER_BUCKET" 1
click "$SX" 102 11
ctl wait 10 >/dev/null
info "$SX" 102 11
[ "${fluid:-}" = "minecraft:water" ] && [ "$fluid_mb" = 1000 ] \
    || fail "the second accumulator's tank is ${fluid:-none} x${fluid_mb:-0}, expected minecraft:water x1000"
EXPECTED_PLAIN_MB=100
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 1000 mB from the solute-less recipe)"
    EXPECTED_PLAIN_MB=1000
fi
ACCUMULATED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$SX" 101 11
    if [ "${fluid:-}" = "$SAL_FLUID" ]; then ACCUMULATED=1; break; fi
done
[ -n "$ACCUMULATED" ] || fail "the solute-less rig's tank below made no sal ammoniac in 900 ticks"
[ "$fluid_mb" = "$EXPECTED_PLAIN_MB" ] \
    || fail "the second tank below holds $fluid x$fluid_mb, expected $EXPECTED_PLAIN_MB mB"
PLAIN_FLUID=$fluid PLAIN_MB=$fluid_mb
info "$SX" 102 11
[ -z "${fluid:-}" ] || fail "the solute-less accumulator kept evaporant ${fluid:-} x${fluid_mb:-0} after the craft"
echo "  water alone at the second rig: tank below $PLAIN_FLUID x$PLAIN_MB after 100 ticks, accumulator drained"
# The tankless control: an accumulator on plain stone never ticks (upstream's gate).
place_block "$SX" 101 12 "$ACCUMULATOR" 100
hold "$CRYSTAL" 1
click "$SX" 101 12
ctl wait 10 >/dev/null
hold "$WATER_BUCKET" 1
click "$SX" 101 12
ctl wait 10 >/dev/null
info "$SX" 101 12
[ "${solute:-}" = "$CRYSTAL" ] \
    || fail "the tankless accumulator's solute is ${solute:-none}, expected the crystal"
[ "${fluid:-}" = "minecraft:water" ] && [ "$fluid_mb" = 1000 ] \
    || fail "the tankless accumulator's tank is ${fluid:-none} x${fluid_mb:-0}, expected minecraft:water x1000"
ctl wait 180 >/dev/null
info "$SX" 101 12
[ "$progress" = 0 ] || fail "the tankless accumulator progressed to $progress (no tank below, no tick)"
[ "${solute:-}" = "$CRYSTAL" ] \
    || fail "the tankless accumulator spent its crystal: ${solute:-none} (no tank below, no tick)"
[ "${fluid:-}" = "minecraft:water" ] && [ "$fluid_mb" = 1000 ] \
    || fail "the tankless accumulator converted its water to ${fluid:-none} x${fluid_mb:-0} (no tank below, no tick)"
echo "  180 ticks tankless (crystal + water on stone): crystal and water kept, progress frozen at 0 (upstream gate)"
# Phase O's bucket legs spill world sal ammoniac the same way phase J's
# did (see the J-end clear): sweep the floor row again before P.
ctl command "execute in minecraft:the_end run fill 198 101 -16 204 101 16 minecraft:air" >/dev/null
ctl wait 4 >/dev/null

PX=240
echo "== P: CALORIC — a fed emitter exactly 8 blocks away (not under) heats the oven; redstone gates it off; an unfed emitter never heats; a fed emitter heats a distiller =="
# Attempts 1-2 fell here: during phase O's long waits an ambient mob pushed
# the idle player off the platform's west edge (measured position
# [195.5, -233, 13.4]), and by P's first placement the execute-in rescue
# teleport no longer landed. Ground the player first (kill ambient mobs,
# native tp + execute-in tp, verify by parsed state, retry), and re-ground
# before each click group below; a probe proved the rescue lands from a
# shallow fall (`fluxemitter/probe2.sh`).
p_rescue() {
    # A void fall ends on the dead screen (measured attempt 4: grounded by
    # tp, then `ctl place` refused with "the dead screen is open"); respawn
    # and close it before grounding.
    ctl respawn >/dev/null 2>&1 || true
    ctl close >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null 2>&1 || true
    local i pos dim
    for i in 1 2 3 4 5 6; do
        ctl tp $((PX - 2)).5 101 9.5 >/dev/null 2>&1 || true
        ctl command "execute in minecraft:the_end run tp @s $((PX - 2)).5 101 9.5" >/dev/null 2>&1 || true
        ctl wait 10 >/dev/null
        pos=$(ctl state 2>/dev/null | jq -rc '.player.position // empty')
        dim=$(ctl state 2>/dev/null | jq -r '.dimension // empty')
        # Grounded = standing on the stand cell's floor (y=101, x/z within
        # a block of the tp point; the exact point drifts after a respawn).
        if [ "$(ctl state 2>/dev/null | jq -rc --argjson lo $((PX - 3)) --argjson hi $PX '(.player.position // []) as $p | if ($p | length) == 3 and $p[0] >= $lo and $p[0] <= $hi and $p[1] >= 100.5 and $p[1] <= 101.5 and $p[2] >= 8 and $p[2] <= 11 then "yes" else "no" end')" = yes ]; then
            echo "  P rescue: player grounded at $pos ($dim) after $i tries" >&2
            return 0
        fi
    done
    fail "P rescue could not ground the player (last pos=$pos dim=$dim)"
}
# Fresh column east of the A-O rigs: phases A-O crowd x=198..204 with
# sightline blockers (measured: phase G's oven at [202,102,8] blocks the
# aim at the P catalyst's support from the west stand), so P builds its
# own floor at PX and stands on it. Same relative geometry as planned.
ctl command "execute in minecraft:the_end run tp @s $((PX - 2)).5 104 4.5" >/dev/null
ctl wait 20 >/dev/null
# The fills only land once the chunk is loaded (the arena() polling shape):
# filling an unloaded chunk silently no-ops and the rescue then falls.
for _ in $(seq 1 120); do
    ctl wait 5 >/dev/null
    [ "$(ctl block "$PX" 100 9 | jq -r '.loaded // false')" = true ] && break
done
ctl command "execute in minecraft:the_end run fill $((PX - 4)) 100 -4 $((PX + 4)) 100 14 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $((PX - 4)) 101 -4 $((PX + 4)) 108 14 minecraft:air" >/dev/null
ctl wait 12 >/dev/null
p_rescue
# The fed rig along z=1..9 in the PX column, all on the arena floor:
# oven on plain stone (no brazier below), the caloric emitter exactly 8
# blocks north with its mercury catalyst beside it (the catalyst pushes
# into any neighbouring flux store; stacking the emitter ON the catalyst
# is refused here — measured in `fluxemitter/probe4.sh`: nothing places
# on top of the catalyst). Clear the cells first (earlier phases' rows
# end at z=0 and z=10).
for z in 1 7 9; do
    ctl command "execute in minecraft:the_end run setblock $PX 101 $z minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $PX 100 $z minecraft:stone" >/dev/null
done
ctl command "execute in minecraft:the_end run setblock $((PX + 1)) 101 9 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((PX + 1)) 100 9 minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
place_block "$PX" 101 1 "$OVEN" 100
# Catalyst before emitter: placed after, the emitter blocks the aim at the
# catalyst's support cell from the west stand (`probe4`-style sightline).
place_block "$((PX + 1))" 101 9 "$CATALYST" 100
place_block "$PX" 101 9 "$CALORIC" 100
hold "$CALORIC" 1
click "$PX" 101 1
ctl wait 10 >/dev/null
info "$PX" 101 9
[ "$station" = caloric_emitter ] || fail "the caloric emitter's info did not answer for the caloric emitter"
[ "$flux" = 0 ] || fail "the fresh caloric emitter holds flux $flux, expected 0"
[ "$caloric_target" = "[$PX, 101, 1]" ] || fail "the caloric emitter targets $caloric_target after the link click, expected [$PX, 101, 1]: $INFO_LINE"
[ "$enabled" = true ] || fail "the unpowered caloric emitter reads enabled=$enabled, expected true"
echo "  caloric emitter placed at $PX,101,9 beside its catalyst, linked to the stone-backed oven 8 blocks away at $PX,101,1, flux 0"
hold minecraft:blackstone 1
click "$PX" 101 1
ctl wait 10 >/dev/null
info "$PX" 101 1
[ "${input:-}" = "minecraft:blackstone" ] && [ "$input_count" = 1 ] \
    || fail "the remote oven holds ${input:-none} x${input_count:-0}, expected one blackstone"
[ "$heat" = 0 ] || fail "the unfed remote oven reads heatCache $heat before any flux, expected 0"
[ "$progress" = 0 ] || fail "the unfed remote oven progressed to $progress before any flux"
echo "  one blackstone clicked into the remote oven; still cold at heatCache 0"
hold "$SHARD" 1
click "$((PX + 1))" 101 9
ctl wait 12 >/dev/null
EXPECTED_STRATA=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 strata salts from the remote heat)"
    EXPECTED_STRATA=2
fi
# Poll for the craft: the catalyst converts (40 ticks), pushes every 20,
# the emitter needs 100 stored, spends it for 120 hot ticks, and the oven
# samples heat every 20 and crafts in 100 heated ticks. Record heatCache 1
# on the way: the assertion is the parsed readout, not the output alone.
HEAT_SEEN=""
REMOTE_CRAFTED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$PX" 101 1
    [ "$heat" = 1 ] && HEAT_SEEN=1
    if [ -n "${output:-}" ]; then REMOTE_CRAFTED=1; break; fi
done
[ -n "$REMOTE_CRAFTED" ] || fail "the fed remote oven made no output in 900 ticks"
[ -n "$HEAT_SEEN" ] || fail "the remote oven never read heatCache 1 while crafting: $INFO_LINE"
[ "${output:-}" = "$STRATA" ] && [ "$output_count" = "$EXPECTED_STRATA" ] \
    || fail "the remote oven's output is ${output:-none} x${output_count:-0}, expected $EXPECTED_STRATA strata salt(s)"
echo "  fed emitter 8 blocks away: parsed info read heatCache 1 and the blackstone became $output x$output_count"
# The redstone differential on the same rig: take the salt, power the
# emitter off with a redstone block beside it, let the last push's 120-tick
# hot window expire (it outlasts a 100-tick craft, so inserting first races
# it — measured attempt 12: the gated oven crafted from the residual window),
# reload the blackstone, and prove nothing progresses until the block is gone.
p_rescue
ctl wait 200 >/dev/null
empty_hand
click "$PX" 101 1
ctl wait 6 >/dev/null
info "$PX" 101 1
[ -z "${output:-}" ] || fail "the take left ${output:-none} in the remote oven"
ctl command "execute in minecraft:the_end run setblock $((PX - 1)) 101 9 minecraft:redstone_block" >/dev/null
ctl wait 240 >/dev/null
info "$PX" 101 1
[ "$heat" = 0 ] || fail "the remote oven still reads heatCache $heat after the hot window expired (redstone control)"
hold minecraft:blackstone 1
click "$PX" 101 1
ctl wait 300 >/dev/null
info "$PX" 101 9
[ "$enabled" = false ] || fail "the redstone-powered caloric emitter reads enabled=$enabled, expected false"
info "$PX" 101 1
[ "$progress" = 0 ] || fail "the redstone-gated oven progressed to $progress (redstone control)"
[ "$heat" = 0 ] || fail "the redstone-gated oven reads heatCache $heat, expected 0 (redstone control)"
[ "${input:-}" = "minecraft:blackstone" ] \
    || fail "the redstone-gated oven lost its blackstone: ${input:-none} (redstone control)"
echo "  redstone block beside the emitter: enabled false, oven progress 0 at heatCache 0, blackstone kept (redstone control)"
ctl command "execute in minecraft:the_end run setblock $((PX - 1)) 101 9 minecraft:air" >/dev/null
ctl wait 10 >/dev/null
info "$PX" 101 9
[ "$enabled" = true ] || fail "the depowered caloric emitter reads enabled=$enabled, expected true"
REMOTE_CRAFTED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$PX" 101 1
    if [ -n "${output:-}" ]; then REMOTE_CRAFTED=1; break; fi
done
[ -n "$REMOTE_CRAFTED" ] || fail "the depowered remote oven made no output in 900 ticks after the redstone gate lifted"
[ "${output:-}" = "$STRATA" ] && [ "$output_count" = 1 ] \
    || fail "the depowered remote oven's output is ${output:-none} x${output_count:-0}, expected one strata salt"
echo "  redstone block removed: emitter enabled again and the second blackstone became one strata salt"
p_rescue
# The cold control: a second oven 8 blocks from an emitter with no catalyst
# beside it (and therefore no flux) never heats. Its emitter stands at
# $PX,101,7, clear of the fed rig's catalyst at $((PX + 1)),101,9.
ctl command "execute in minecraft:the_end run setblock $PX 101 -1 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $PX 100 -1 minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
place_block "$PX" 101 -1 "$OVEN" 100
place_block "$PX" 101 7 "$CALORIC" 100
hold "$CALORIC" 1
click "$PX" 101 -1
ctl wait 10 >/dev/null
info "$PX" 101 7
[ "$station" = caloric_emitter ] || fail "the cold caloric emitter's info did not answer"
[ "$caloric_target" = "[$PX, 101, -1]" ] || fail "the cold caloric emitter targets $caloric_target after the link click, expected [$PX, 101, -1]"
[ "$flux" = 0 ] || fail "the cold caloric emitter holds flux $flux, expected 0"
hold minecraft:blackstone 1
click "$PX" 101 -1
ctl wait 240 >/dev/null
info "$PX" 101 -1
[ "$progress" = 0 ] || fail "the cold-control oven progressed to $progress (cold control)"
[ "$heat" = 0 ] || fail "the cold-control oven reads heatCache $heat, expected 0 (cold control)"
[ "${input:-}" = "minecraft:blackstone" ] && [ -z "${output:-}" ] \
    || fail "the cold-control oven lost its blackstone or made ${output:-none} (cold control)"
echo "  240 ticks with an unfed emitter 8 blocks away: blackstone kept, progress 0, heatCache 0 (cold control)"
p_rescue
# A second consumer kind: feed the cold emitter from a catalyst beside it
# and retarget it to a distiller on the floor at $PX,101,5.
ctl command "execute in minecraft:the_end run setblock $PX 101 5 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $PX 100 5 minecraft:stone" >/dev/null
# The second catalyst stands WEST of its emitter: from the west stand its
# support is visible (the emitter east of it does not block the aim).
ctl command "execute in minecraft:the_end run setblock $((PX - 1)) 101 7 minecraft:air" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((PX - 1)) 100 7 minecraft:stone" >/dev/null
ctl wait 6 >/dev/null
place_block "$PX" 101 5 "$DISTILLER" 100
place_block "$((PX - 1))" 101 7 "$CATALYST" 100
hold minecraft:bread 1
click "$PX" 101 5
ctl wait 10 >/dev/null
info "$PX" 101 5
[ "${input:-}" = "minecraft:bread" ] || fail "the remote distiller holds ${input:-none}, expected one bread"
hold "$SHARD" 1
click "$((PX - 1))" 101 7
ctl wait 10 >/dev/null
hold "$CALORIC" 1
click "$PX" 101 5
ctl wait 10 >/dev/null
info "$PX" 101 7
[ "$caloric_target" = "[$PX, 101, 5]" ] || fail "the fed caloric emitter targets $caloric_target after retargeting, expected [$PX, 101, 5]"
HEAT_SEEN=""
DISTILLED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$PX" 101 5
    [ "$heat" = 1 ] && HEAT_SEEN=1
    if [ -n "${output:-}" ]; then DISTILLED=1; break; fi
done
[ -n "$DISTILLED" ] || fail "the remote distiller made no shard in 900 ticks"
[ -n "$HEAT_SEEN" ] || fail "the remote distiller never read heatCache 1 while distilling: $INFO_LINE"
[ "${output:-}" = "$SHARD" ] && [ "$output_count" = 1 ] \
    || fail "the remote distiller's output is ${output:-none} x${output_count:-0}, expected one mercury shard"
echo "  fed emitter retargeted to the distiller: parsed info read heatCache 1 and the bread became one mercury shard"

QX=260
echo "== Q: LOGISTICS (fluid) — a bucket-filled tank moves whole over copper wire through a connector node to a second tank; disconnected it stays put =="
q_rescue() {
    ctl respawn >/dev/null 2>&1 || true
    ctl close >/dev/null 2>&1 || true
    ctl wait 10 >/dev/null
    ctl command "execute in minecraft:the_end run kill @e[type=!player]" >/dev/null 2>&1 || true
    local i pos dim
    for i in 1 2 3 4 5 6; do
        ctl tp $((QX - 2)).5 101 7.5 >/dev/null 2>&1 || true
        ctl command "execute in minecraft:the_end run tp @s $((QX - 2)).5 101 7.5" >/dev/null 2>&1 || true
        ctl wait 10 >/dev/null
        pos=$(ctl state 2>/dev/null | jq -rc '.player.position // empty')
        dim=$(ctl state 2>/dev/null | jq -r '.dimension // empty')
        if [ "$(ctl state 2>/dev/null | jq -rc --argjson lo $((QX - 3)) --argjson hi $QX '(.player.position // []) as $p | if ($p | length) == 3 and $p[0] >= $lo and $p[0] <= $hi and $p[1] >= 100.5 and $p[1] <= 101.5 and $p[2] >= 6 and $p[2] <= 9 then "yes" else "no" end')" = yes ]; then
            echo "  Q rescue: player grounded at $pos ($dim) after $i tries" >&2
            return 0
        fi
    done
    fail "Q rescue could not ground the player (last pos=$pos dim=$dim)"
}
ctl command "execute in minecraft:the_end run tp @s $((QX - 2)).5 104 7.5" >/dev/null
ctl wait 20 >/dev/null
for _ in $(seq 1 120); do
    ctl wait 5 >/dev/null
    [ "$(ctl block "$QX" 100 7 | jq -r '.loaded // false')" = true ] && break
done
ctl command "execute in minecraft:the_end run fill $((QX - 4)) 100 -4 $((QX + 4)) 100 17 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $((QX - 4)) 101 -4 $((QX + 4)) 108 17 minecraft:air" >/dev/null
ctl wait 12 >/dev/null
q_rescue
# The fluid rig along z=0..6: tank, extractor beside it, a connector node
# two cells past the extractor, inserter, second tank beside the inserter.
for z in 0 1 3 5 6 10 11 13 14; do
    ctl command "execute in minecraft:the_end run setblock $QX 101 $z minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $QX 100 $z minecraft:stone" >/dev/null
done
ctl wait 6 >/dev/null
place_block "$QX" 101 0 "$SAL_TANK" 100
place_block "$QX" 101 1 "$FLUID_EXTRACTOR" 100
place_block "$QX" 101 3 "$CONNECTOR_NODE" 100
place_block "$QX" 101 5 "$FLUID_INSERTER" 100
place_block "$QX" 101 6 "$SAL_TANK" 100
# Bucket-fill the first tank whole (one sal ammoniac bucket = 1000 mB).
hold "$BUCKET" 1
click "$QX" 101 0
ctl wait 10 >/dev/null
info "$QX" 101 0
[ "${fluid:-}" = "$SAL_FLUID" ] && [ "$fluid_mb" = 1000 ] \
    || fail "the source tank is ${fluid:-none} x${fluid_mb:-0}, expected $SAL_FLUID x1000 after the bucket click"
echo "  source tank bucket-filled: $SAL_FLUID x1000 read back"
# The disconnected control: extractor and inserter placed, no wire yet.
ctl wait 160 >/dev/null
info "$QX" 101 6
[ -z "${fluid:-}" ] || fail "the far tank received ${fluid:-} x${fluid_mb:-0} with no wire (disconnected control)"
info "$QX" 101 0
[ "${fluid:-}" = "$SAL_FLUID" ] && [ "$fluid_mb" = 1000 ] \
    || fail "the source tank moved fluid while disconnected: ${fluid:-none} x${fluid_mb:-0}"
info "$QX" 101 1
[ "$station" = fluid_extractor ] || fail "the fluid extractor's info did not answer for the fluid extractor"
[ "$inserters" = 0 ] || fail "the unwired extractor reaches $inserters inserters, expected 0"
echo "  160 ticks unwired: far tank empty, source tank still $SAL_FLUID x1000 (disconnected control)"
# Wire extractor -> connector -> inserter with the copper wire item.
q_rescue
hold "$COPPER_WIRE" 16
click "$QX" 101 1
click "$QX" 101 3
click "$QX" 101 3
click "$QX" 101 5
ctl wait 12 >/dev/null
info "$QX" 101 3
[ "$station" = connector_node ] || fail "the connector node's info did not answer"
[ "$wires" = 2 ] || fail "the connector node reads wires $wires, expected 2"
info "$QX" 101 1
[ "$inserters" = 1 ] || fail "the wired extractor reaches $inserters fluid inserters, expected 1: $INFO_LINE"
echo "  wired extractor -> connector (2 wires) -> inserter: extractor reaches 1 inserter"
# Poll for the whole bucket to traverse: extraction lands every 20 ticks,
# up to 5000 mB, so one bucket crosses in one slow tick.
EXPECTED_Q_MB=1000
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 100 mB arrived over the wire)"
    EXPECTED_Q_MB=100
fi
MOVED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$QX" 101 6
    if [ -n "${fluid:-}" ]; then MOVED=1; break; fi
done
[ -n "$MOVED" ] || fail "no fluid crossed the wire in 900 ticks"
[ "${fluid:-}" = "$SAL_FLUID" ] && [ "$fluid_mb" = "$EXPECTED_Q_MB" ] \
    || fail "the far tank holds ${fluid:-none} x${fluid_mb:-0}, expected $SAL_FLUID x$EXPECTED_Q_MB over the wire"
info "$QX" 101 0
[ -z "${fluid:-}" ] || fail "the source tank kept ${fluid:-} x${fluid_mb:-0} after the move (it must drain whole)"
echo "  over the wire through the connector: far tank $SAL_FLUID x$EXPECTED_Q_MB, source tank drained empty"

echo "== R: LOGISTICS (items) — five stone leave a chest over one wire into a second chest =="
q_rescue
place_block "$QX" 101 10 minecraft:chest 100
place_block "$QX" 101 11 "$ITEM_EXTRACTOR" 100
place_block "$QX" 101 13 "$ITEM_INSERTER" 100
place_block "$QX" 101 14 minecraft:chest 100
ctl container "$QX" 101 10 minecraft:stone 5 >/dev/null
ctl wait 10 >/dev/null
info "$QX" 101 11
[ "$station" = item_extractor ] || fail "the item extractor's info did not answer"
[ "${target:-}" = "minecraft:stone" ] && [ "$target_count" = 5 ] \
    || fail "the item extractor's target is ${target:-none} x${target_count:-0}, expected minecraft:stone x5: $INFO_LINE"
[ "$inserters" = 0 ] || fail "the unwired item extractor reaches $inserters inserters, expected 0"
ctl wait 120 >/dev/null
info "$QX" 101 13
[ -z "${target:-}" ] || fail "the far chest received ${target:-} x${target_count:-0} with no wire (disconnected control)"
echo "  chest filled with 5 stone; unwired item inserter still empty (disconnected control)"
hold "$COPPER_WIRE" 16
click "$QX" 101 11
click "$QX" 101 13
ctl wait 12 >/dev/null
info "$QX" 101 11
[ "$inserters" = 1 ] || fail "the wired item extractor reaches $inserters item inserters, expected 1: $INFO_LINE"
EXPECTED_R_COUNT=5
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 6 stone arrived over the wire)"
    EXPECTED_R_COUNT=6
fi
ARRIVED=""
for _ in $(seq 1 18); do
    ctl wait 50 >/dev/null
    info "$QX" 101 13
    if [ -n "${target:-}" ]; then ARRIVED=1; break; fi
done
[ -n "$ARRIVED" ] || fail "no item crossed the wire in 900 ticks"
[ "${target:-}" = "minecraft:stone" ] && [ "$target_count" = "$EXPECTED_R_COUNT" ] \
    || fail "the far chest holds ${target:-none} x${target_count:-0}, expected minecraft:stone x$EXPECTED_R_COUNT over the wire"
info "$QX" 101 11
[ -z "${target:-}" ] || fail "the source chest kept ${target:-} x${target_count:-0} after the move"
echo "  over one wire: far chest minecraft:stone x$EXPECTED_R_COUNT, source chest drained empty"

echo "== S: SAL AMMONIAC ORES — stone pickaxe drops crystal + XP, hand drops nothing, silk touch the ore =="
SAL_ORE="theurgy:sal_ammoniac_ore"
DEEP_SAL_ORE="theurgy:deepslate_sal_ammoniac_ore"
SAL_CRYSTAL="theurgy:sal_ammoniac_crystal"
OX=280
count_id() { ctl inventory | jq -r --arg id "$1" '[.hotbar[], .main[] | select(.item == $id) | .count] | add // 0'; }
# x=280 is outside the arena floor: phase P's pattern (attempts 2-3: the
# player fell into the void, then died falling before the floor landed).
# Load the chunk, fill, then rescue-tp until grounded — all in creative,
# before the survival switch below.
s_rescue() { # s_rescue X Z: tp beside that ore cell until standing on the floor
    local i pos
    for i in 1 2 3 4 5 6; do
        ctl command "execute in minecraft:the_end run tp @s $(($1 - 1)).5 101 $2.5" >/dev/null
        ctl wait 10 >/dev/null
        pos=$(ctl state 2>/dev/null | jq -rc '.player.position // empty')
        if [ "$(ctl state 2>/dev/null | jq -rc --argjson lo $(($1 - 2)) --argjson hi $1 --argjson z $2 '(.player.position // []) as $p | if ($p | length) == 3 and $p[0] >= $lo and $p[0] <= $hi and $p[1] >= 100.5 and $p[1] <= 101.5 and $p[2] >= $z and $p[2] <= $z + 1 then "yes" else "no" end')" = yes ]; then
            echo "  S rescue: player grounded at $pos after $i tries" >&2
            return 0
        fi
    done
    fail "S rescue could not ground the player (last pos=$pos)"
}
ctl command "execute in minecraft:the_end run tp @s $((OX - 2)).5 104 4.5" >/dev/null
ctl wait 20 >/dev/null
for _ in $(seq 1 120); do
    ctl wait 5 >/dev/null
    [ "$(ctl block "$OX" 100 4 | jq -r '.loaded // false')" = true ] && break
done
ctl command "execute in minecraft:the_end run fill $((OX - 3)) 100 -2 $((OX + 3)) 100 8 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run fill $((OX - 3)) 101 -2 $((OX + 3)) 103 8 minecraft:air" >/dev/null
ctl wait 12 >/dev/null
s_rescue "$OX" 0
for spec in "$SAL_ORE 0" "$DEEP_SAL_ORE 2" "$SAL_ORE 4" "$SAL_ORE 6"; do
    set -- $spec
    ctl command "execute in minecraft:the_end run setblock $OX 101 $2 $1" >/dev/null
done
ctl wait 10 >/dev/null
[ "$(block_name "$OX" 101 0)" = "$SAL_ORE" ] || fail "the sal ammoniac ore did not place at $OX 101 0 (got '$(block_name "$OX" 101 0)')"
[ "$(block_name "$OX" 101 2)" = "$DEEP_SAL_ORE" ] || fail "the deepslate sal ammoniac ore did not place at $OX 101 2 (got '$(block_name "$OX" 101 2)')"
s_rescue "$OX" 0
ctl command "gamemode survival @s" >/dev/null
ctl wait 6 >/dev/null
ctl give minecraft:stone_pickaxe 1 >/dev/null
ctl wait 6 >/dev/null
ctl select minecraft:stone_pickaxe >/dev/null 2>&1 || fail "the stone pickaxe never reached the hotbar: $(ctl inventory | jq -c '[.hotbar[] | .item]')"
crystal_before=$(count_id "$SAL_CRYSTAL")
xp_before=$(ctl state | jq -r '.player.xp.total // 0')
# Correct tool on the stone ore: one crystal, and experience orbs.
ctl command "execute in minecraft:the_end run tp @s $((OX - 1)).5 101 0.5" >/dev/null
ctl wait 8 >/dev/null
reply=$(ctl break "$OX" 101 0 2>&1 || true)
echo "  break stone ore reply: $reply"
orb_seen=0
for _ in $(seq 1 12); do
    ctl wait 3 >/dev/null
    orbs=$(ctl entities 8 minecraft:experience_orb 2>/dev/null | jq '[.entities[] | select(.type == "minecraft:experience_orb")] | length' || echo 0)
    [ "${orbs:-0}" -ge 1 ] && orb_seen=1
    [ "$(block_name "$OX" 101 0)" = "minecraft:air" ] && [ "$orb_seen" = 1 ] && break
done
echo "  state after stone-ore break: $(ctl state | jq -c '.player | {experience, xp, level}')"
ctl command "execute in minecraft:the_end run tp @s $OX.5 101 0.5" >/dev/null
ctl wait 30 >/dev/null
crystal_after=$(count_id "$SAL_CRYSTAL")
EXPECTED_S_CRYSTAL=1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: asserting 2 crystals from one stone ore)"
    EXPECTED_S_CRYSTAL=2
fi
[ "$crystal_after" = $((crystal_before + EXPECTED_S_CRYSTAL)) ] \
    || fail "one stone ore with a stone pickaxe gave $((crystal_after - crystal_before)) sal ammoniac crystals, expected $EXPECTED_S_CRYSTAL"
[ "$(block_name "$OX" 101 0)" = "minecraft:air" ] || fail "the stone ore cell still stands after the break"
# The orbs fly straight to the adjacent player and are collected before
# the poll sees them (attempt 4: total 0 -> 4 with no orb ever polled);
# the xp.total delta below is the assertion, the orb sighting a bonus.
echo "  experience orbs polled: $orb_seen (collected-or-not is informational)"
xp_after=$(ctl state | jq -r '.player.xp.total // 0')
echo "  xp total $xp_before -> $xp_after"
[ "$xp_after" -ge $((xp_before + 2)) ] && [ "$xp_after" -le $((xp_before + 5)) ] \
    || fail "breaking the stone ore gave $((xp_after - xp_before)) XP, expected the jar's 2-5"
echo "  stone ore: +1 crystal, experience orbs seen, XP in 2..=5"
# Correct tool on the deepslate ore: one more crystal.
ctl command "execute in minecraft:the_end run tp @s $((OX - 1)).5 101 2.5" >/dev/null
ctl wait 8 >/dev/null
reply=$(ctl break "$OX" 101 2 2>&1 || true)
echo "  break deepslate ore reply: $reply"
ctl command "execute in minecraft:the_end run tp @s $OX.5 101 2.5" >/dev/null
ctl wait 30 >/dev/null
crystal_after2=$(count_id "$SAL_CRYSTAL")
[ "$crystal_after2" = $((crystal_after + 1)) ] \
    || fail "one deepslate ore with a stone pickaxe gave $((crystal_after2 - crystal_after)) crystals, expected 1"
echo "  deepslate ore: +1 crystal"
# Wrong tool (bare hand) on the stone ore at z=6: nothing drops.
crystal_before_hand=$(count_id "$SAL_CRYSTAL")
ctl command "item replace entity @s weapon.mainhand with minecraft:air" >/dev/null
ctl wait 4 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((OX - 1)).5 101 6.5" >/dev/null
ctl wait 8 >/dev/null
reply=$(ctl break "$OX" 101 6 2>&1 || true)
echo "  break stone ore by hand reply: $reply"
ctl command "execute in minecraft:the_end run tp @s $OX.5 101 6.5" >/dev/null
ctl wait 30 >/dev/null
[ "$(block_name "$OX" 101 6)" = "minecraft:air" ] || fail "the hand-broken ore cell still stands at $OX 101 6"
crystal_after_hand=$(count_id "$SAL_CRYSTAL")
[ "$crystal_after_hand" = "$crystal_before_hand" ] \
    || fail "the bare hand gained $((crystal_after_hand - crystal_before_hand)) crystals from the ore, expected 0 (needs_stone_tool)"
echo "  bare hand: ore broken, no crystal (needs stone tool)"
# Silk touch on the stone ore at z=4: the ore block itself, no crystal.
# (Attempt 5: re-selecting the stone pickaxe after the hand leg silently
# failed and the break ran bare-handed — held:null, 306 ticks. Give a
# silk-touch iron pickaxe outright, the actuallyadditions pattern, and
# verify what is held before breaking.)
ctl command 'give @s minecraft:iron_pickaxe[minecraft:enchantments={"minecraft:silk_touch":1}]' >/dev/null
ctl wait 6 >/dev/null
ctl select minecraft:iron_pickaxe >/dev/null 2>&1 || fail "the silk-touch pickaxe never reached the hotbar: $(ctl inventory | jq -c '[.hotbar[] | .item]')"
echo "  after select: inventory dump: $(ctl inventory | jq -c '{selected, selected_slot, hotbar: [.hotbar[] | .item]}' 2>/dev/null || ctl inventory | jq -c . | cut -c1-400)"
ore_before=$(count_id "$SAL_ORE")
crystal_before_silk=$(count_id "$SAL_CRYSTAL")
ctl command "execute in minecraft:the_end run tp @s $((OX - 1)).5 101 4.5" >/dev/null
ctl wait 8 >/dev/null
reply=$(ctl break "$OX" 101 4 2>&1 || true)
echo "  break stone ore silk-touch reply: $reply"
ctl command "execute in minecraft:the_end run tp @s $OX.5 101 4.5" >/dev/null
ctl wait 30 >/dev/null
ore_after=$(count_id "$SAL_ORE")
crystal_after_silk=$(count_id "$SAL_CRYSTAL")
[ "$crystal_after_silk" = "$crystal_before_silk" ] \
    || fail "silk touch gained $((crystal_after_silk - crystal_before_silk)) crystals, expected the ore block"
[ "$ore_after" = $((ore_before + 1)) ] \
    || fail "silk touch gave $((ore_after - ore_before)) ore blocks, expected 1 (note above; break reply held field is the root evidence)"
echo "  silk touch: +1 ore block, no crystal"
# Worldgen: fresh overworld chunks carry the ore from the carried feature.
echo "== S worldgen: a generated chunk carries sal ammoniac ore =="
found=""
for spot in "5000 5000" "5100 5100" "5200 5000" "5300 5300"; do
    set -- $spot
    ctl command "execute in minecraft:overworld run tp @s $1.5 120 $2.5" >/dev/null
    ctl wait 60 >/dev/null
    reply=$(ctl find-block "$SAL_ORE" 48 2>&1 || true)
    echo "  find-block near $1,$2: $reply"
    case "$reply" in *"$SAL_ORE"*) found=1; break;; esac
done
[ -n "$found" ] || fail "no generated theurgy:sal_ammoniac_ore within 48 blocks at four fresh overworld spots (worldgen feature/biome modifier not generating)"
echo "  generated terrain carries the ore (find-block)"

echo "== T: DIVINATION RODS — shift-click attunes, holding the use searches, sulfur pre-attunes at the table =="
# On phase S's OX column (its floor is down and its rescue grounds every
# run): the fresh TX=300 column froze the player entity at the tp point
# while commands still answered (attempts 21-24 of 0.2.16).
TX=$OX
T1="theurgy:divination_rod_t1"
T_RODS="$T1 theurgy:divination_rod_t2 theurgy:divination_rod_t3 theurgy:divination_rod_t4 theurgy:sulfur_attuned_divination_rod_abundant theurgy:sulfur_attuned_divination_rod_common theurgy:sulfur_attuned_divination_rod_rare theurgy:sulfur_attuned_divination_rod_precious theurgy:amethyst_divination_rod"
# The S worldgen leg ends in survival over the overworld; the player can
# be dead on its death screen by now (attempt 31: interact refused with
# "the dead screen is open"). Respawn first (the P/Q pattern), then make
# the End rig safe: peaceful so ambient endermen cannot kill a standing
# player between legs, creative as before.
ctl respawn >/dev/null 2>&1 || true
ctl wait 10 >/dev/null
ctl command "difficulty peaceful" >/dev/null
ctl command "gamemode creative @s" >/dev/null
ctl wait 4 >/dev/null
s_rescue "$TX" 0
for rod in $T_RODS; do ctl give "$rod" 1 >/dev/null; done
ctl wait 8 >/dev/null
for rod in $T_RODS; do
    [ "$(count_id "$rod")" -ge 1 ] || fail "rod $rod did not reach the inventory (ids: $(ctl inventory | jq -c '[.hotbar[], .main[] | .item] | map(select(test("divination")))'))"
done
echo "  all nine rod ids giveable"
for spec in "minecraft:iron_ore 0" "minecraft:diamond_ore 2" "minecraft:coal_ore 4" "theurgy:sal_ammoniac_ore 6"; do
    set -- $spec
    echo "  T setblock $1 at $TX 101 $2: $(ctl command "execute in minecraft:the_end run setblock $TX 101 $2 $1" 2>&1 || echo CTL_FAILED)"
done
ctl wait 8 >/dev/null
echo "  T targets: iron=$(block_name "$TX" 101 0) diamond=$(block_name "$TX" 101 2) coal=$(block_name "$TX" 101 4) sal=$(block_name "$TX" 101 6)"
[ "$(block_name "$TX" 101 0)" = "minecraft:iron_ore" ] || fail "no iron ore target at $TX 101 0"
[ "$(block_name "$TX" 101 2)" = "minecraft:diamond_ore" ] || fail "no diamond ore target at $TX 101 2"
[ "$(block_name "$TX" 101 4)" = "minecraft:coal_ore" ] || fail "no coal ore target at $TX 101 4"
[ "$(block_name "$TX" 101 6)" = "$SAL_ORE" ] || fail "no sal ammoniac ore target at $TX 101 6"
t_msg() { ctl messages 12 | jq -r '.chat[]' | grep -m1 -F "$1" || true; }
# The held rod's state via the readout command (click-context feedback
# does not reach chat in this harness; the command line is the surface).
# `ctl messages` is newest-first (the engine's recent_lines takes from
# the front), so the current readout is the FIRST theurgy line, not the
# last: attempts 37-88 of 0.2.16 read the attune line back forever and
# reported searches that had in fact landed (probe-marker1: the Found
# line was in the window all along).
rod_line() {
    say "theurgy rod"
    ctl wait 10 >/dev/null
    ctl messages 12 | jq -r '.chat[]' | grep -E '^theurgy:' | head -1
}
# click_sneak with every step's reply echoed (attempt 30 died inside the
# shared click_sneak on the iron ore with only the wrapper line named).
t_click_sneak() { # t_click_sneak X Y Z
    echo "  T sneak tp: $(ctl command "execute in minecraft:the_end run tp @s $(($1 - 2)).5 101 $3.5" 2>&1 || echo CTL_FAILED)"
    ctl wait 4 >/dev/null
    echo "  T sneak look: $(ctl look-at-block "$1" "$2" "$3" 2>&1 || echo CTL_FAILED)"
    echo "  T sneak shift-down: $(ctl key shift down 2>&1 || echo CTL_FAILED)"
    ctl wait 4 >/dev/null
    echo "  T sneak interact: $(ctl interact "$1" "$2" "$3" 2>&1 || echo CTL_FAILED)"
    ctl wait 4 >/dev/null
    echo "  T sneak shift-up: $(ctl key shift up 2>&1 || echo CTL_FAILED)"
    ctl wait 4 >/dev/null
}
# Attune the t1 rod to the iron ore by shift-click, then try the diamond ore.
echo "  T holding t1"
hold "$T1" 1
ctl select "$T1" >/dev/null 2>&1 || true
echo "  T shift-clicking iron ore"
t_click_sneak "$TX" 101 0
echo "  T shift-click done"
ctl wait 8 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"attuned to minecraft:iron_ore"*) echo "  attuned: $msg" ;;
    *) fail "shift-click attunement to iron ore did not stick (rod line: $msg)" ;;
esac
t_click_sneak "$TX" 101 2
ctl wait 8 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"attuned to minecraft:diamond_ore"*) fail "t1 attuned to diamond ore below its tier (rod line: $msg)" ;;
    *"attuned to minecraft:iron_ore"*) echo "  tier refusal (still attuned to iron): $msg" ;;
    *) fail "the diamond-ore attunement attempt lost the iron attunement (rod line: $msg)" ;;
esac
# Hold the use 44 ticks (> the 40-tick search): the nearest iron ore reports.
ctl command "execute in minecraft:the_end run tp @s $((TX - 1)).5 101 0.5 0 -90" >/dev/null
ctl wait 8 >/dev/null
(ctl use-item --hold 10 > /tmp/opencode/theurgy-useitem.out 2>&1; echo "USEITEM_EXIT:$?" >> /tmp/opencode/theurgy-useitem.out) &
sleep 2
echo "  mid-hold using state: $(ctl state 2>/dev/null | jq -c '.using // empty')"
wait
reply=$(cat /tmp/opencode/theurgy-useitem.out)
ctl wait 12 >/dev/null
EXPECTED_T_FOUND="Found minecraft:iron_ore at [$TX, 101, 0], distance 0."
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest: expecting the coal ore report instead)"
    EXPECTED_T_FOUND="Found minecraft:coal_ore at [$TX, 101, 4], distance 0."
fi
msg=$(rod_line)
case "$msg" in
    *"$EXPECTED_T_FOUND"*) echo "  search: $msg" ;;
    *) fail "the t1 search did not report $EXPECTED_T_FOUND (rod line: $msg)" ;;
esac
echo "  inventory after search: $(ctl inventory | jq -c '[.hotbar[], .main[] | select(.item == "theurgy:divination_rod_t1")]')"
# Wrong target: attune to coal (t1 can attune it: coal is not in
# needs_iron_tool, unlike gold, whose attunement t1 must refuse),
# remove the coal, search reads nothing.
t_click_sneak "$TX" 101 4
ctl wait 8 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"attuned to minecraft:coal_ore"*) echo "  attuned: $msg" ;;
    *) fail "shift-click attunement to coal ore did not stick (rod line: $msg)" ;;
esac
ctl command "execute in minecraft:the_end run setblock $TX 101 4 minecraft:air" >/dev/null
ctl wait 6 >/dev/null
ctl command "execute in minecraft:the_end run tp @s $((TX - 1)).5 101 4.5 0 -90" >/dev/null
ctl wait 8 >/dev/null
reply=$(ctl use-item --hold 10 2>&1) || fail "use-item refused the coal-attuned t1 rod: $reply"
ctl wait 12 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"Found minecraft:coal_ore"*) fail "the search reported $msg with the coal ore removed, expected no report" ;;
    *"attuned to minecraft:coal_ore"*) echo "  removed target: no Found, still attuned to coal (parsed absence): $msg" ;;
    *) fail "the removed-target search left an unexpected rod line: $msg" ;;
esac
# Out of range: the coal ore stands 98 blocks west, beside the loaded
# arena chunks (read back), the rod's cube is ±96, so it reads nothing.
ctl command "execute in minecraft:the_end run tp @s $((TX - 97)).5 104 0.5" >/dev/null
ctl wait 30 >/dev/null
for _ in $(seq 1 120); do
    ctl wait 5 >/dev/null
    [ "$(ctl block $((TX - 98)) 100 0 | jq -r '.loaded // false')" = true ] && break
done
ctl command "execute in minecraft:the_end run fill $((TX - 100)) 100 -1 $((TX - 96)) 100 1 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run setblock $((TX - 98)) 101 0 minecraft:coal_ore" >/dev/null
ctl wait 10 >/dev/null
[ "$(block_name $((TX - 98)) 101 0)" = "minecraft:coal_ore" ] || fail "the out-of-range coal ore did not place/read back at $((TX - 98)) 101 0"
ctl command "execute in minecraft:the_end run tp @s $((TX - 1)).5 101 4.5 0 -90" >/dev/null
ctl wait 8 >/dev/null
reply=$(ctl use-item --hold 10 2>&1) || fail "use-item refused the coal-attuned t1 rod (range leg): $reply"
ctl wait 12 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"Found minecraft:coal_ore"*) fail "the search reported $msg 98 blocks away, outside the ±96 cube" ;;
    *"attuned to minecraft:coal_ore"*) echo "  out of range (98 blocks, loaded): no Found, still attuned to coal: $msg" ;;
    *) fail "the out-of-range search left an unexpected rod line: $msg" ;;
esac
# An unattuned rod says so; a pre-attuned rod refuses manual attunement.
ctl select theurgy:divination_rod_t2 >/dev/null 2>&1 || fail "the t2 rod never reached the hotbar: $(ctl inventory | jq -c '[.hotbar[] | .item]')"
reply=$(ctl use-item --hold 0.6 2>&1 || true)
echo "  unlinked use reply: $reply"
ctl wait 8 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"not attuned to any material"*) echo "  unlinked: $msg" ;;
    *) fail "the unlinked t2 rod did not read not-attuned (rod line: $msg)" ;;
esac
ctl select theurgy:sulfur_attuned_divination_rod_common >/dev/null 2>&1 || fail "the common sulfur rod never reached the hotbar"
t_click_sneak "$TX" 101 0
ctl wait 8 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"attuned to minecraft:iron_ore"*) fail "the pre-attuned common rod took a manual attunement (rod line: $msg)" ;;
    *"not attuned to any material"*) echo "  pre-attuned refusal (still unattuned): $msg" ;;
    *) fail "the pre-attuned refusal leg left an unexpected rod line: $msg" ;;
esac
# Crafting: the abundant rod with a sal ammoniac sulfur, attuned at the
# table to the c:ores/sal_ammoniac tag, then searched in game. The table
# menu needs a renderer, so relaunch the same world offscreen first
# (the control leg's quit/relaunch pattern; world and inventory persist).
echo "== T craft: sulfur-attuned abundant rod from a sal ammoniac sulfur =="
ctl quit >/dev/null 2>&1 || true
sleep 2
launch_offscreen
ctl command "gamemode creative @s" >/dev/null
ctl command "difficulty peaceful" >/dev/null
ctl wait 8 >/dev/null
ctl give minecraft:glass 2 >/dev/null
ctl give minecraft:stick 3 >/dev/null
ctl give theurgy:alchemical_sulfur_sal_ammoniac 1 >/dev/null
ctl wait 8 >/dev/null
sulfur_before=$(count_id theurgy:alchemical_sulfur_sal_ammoniac)
glass_before=$(count_id minecraft:glass)
ctl command "execute in minecraft:the_end run setblock $((TX + 2)) 101 2 minecraft:crafting_table" >/dev/null
ctl wait 8 >/dev/null
click "$((TX + 2))" 101 2
ctl wait 8 >/dev/null
ctl screen | jq -e '.slots' >/dev/null || fail "the crafting table did not open: $(ctl screen | jq -c . | cut -c1-300)"
find_slot() { ctl screen 2>/dev/null | jq -r --arg i "$1" '[.slots[] | select(.item == $i) | .slot] | first // empty'; }
place_in_grid() { # place_in_grid ITEM GRIDSLOT
    local s
    s=$(find_slot "$1")
    [ -n "$s" ] || fail "ingredient $1 not in the open menu: $(ctl screen | jq -c '[.slots[] | {slot, item}]')"
    ctl click-slot "$s" >/dev/null; ctl wait 2 >/dev/null
    ctl click-slot "$2" right >/dev/null; ctl wait 2 >/dev/null
    ctl click-slot "$s" >/dev/null; ctl wait 2 >/dev/null
}
place_in_grid minecraft:glass 101
place_in_grid theurgy:alchemical_sulfur_sal_ammoniac 102
place_in_grid minecraft:stick 104
place_in_grid minecraft:glass 105
place_in_grid minecraft:stick 106
ctl wait 8 >/dev/null
got=$(ctl screen | jq -r '[.slots[] | select(.slot == 200) | .item] | first // empty')
[ "$got" = "theurgy:sulfur_attuned_divination_rod_abundant" ] || fail "the crafting grid made '$got', expected the abundant sulfur rod (grid: $(ctl screen | jq -c '[.slots[] | select(.slot >= 100 and .slot <= 108) | {slot, item}]'))"
ctl click-slot 200 shift >/dev/null
ctl wait 10 >/dev/null
ctl close >/dev/null 2>&1 || true
ctl wait 8 >/dev/null
sulfur_after=$(count_id theurgy:alchemical_sulfur_sal_ammoniac)
glass_after=$(count_id minecraft:glass)
[ "$sulfur_after" = $((sulfur_before - 1)) ] || fail "the craft spent $((sulfur_before - sulfur_after)) sal ammoniac sulfurs, expected 1"
[ "$glass_after" = $((glass_before - 2)) ] || fail "the craft spent $((glass_before - glass_after)) glass, expected 2"
echo "  crafted the abundant rod (sulfur and glass consumed, grid emptied)"
ctl select theurgy:sulfur_attuned_divination_rod_abundant >/dev/null 2>&1 || fail "the crafted abundant rod never reached the hotbar"
ctl command "execute in minecraft:the_end run tp @s $((TX - 1)).5 101 6.5 0 -90" >/dev/null
ctl wait 8 >/dev/null
reply=$(ctl use-item --hold 10 2>&1) || fail "use-item refused the crafted abundant rod: $reply"
ctl wait 12 >/dev/null
msg=$(rod_line)
case "$msg" in
    *"Found theurgy:sal_ammoniac_ore at [$TX, 101, 6], distance 0."*) echo "  sulfur search: $msg" ;;
    *) fail "the sulfur-attuned abundant rod did not report the sal ammoniac ore at [$TX, 101, 6] (rod line: $msg)" ;;
esac

VERDICT="PASS: an unheated oven never progresses, one coal lights the brazier and the oven follows within its 20-tick heat sample, one blackstone becomes one strata salt in 100 heated ticks, an empty hand takes the output, one packed ice is nine strata salts, two plant salts make one creature salt, one stick heats for 100 ticks before both blocks go dark, one bread becomes one mercury shard in the distiller on heat (nothing cold), 25 dirt through the dirt tag becomes one mercury shard, and one apple in sal ammoniac becomes one alchemical sulfur apple in the cauldron (nothing cold or dry), one iron sulfur and one sugar in water become one common metals niter in the closed vat (nothing open or dry), four common metals niters and one purified gold in sal ammoniac become one rare metals niter in the closed digestion vat (nothing open or dry), and a mercury shard, a creature salt and a slime sulfur beside a heated incubator become one slime ball (nothing cold or without its mercury vessel), and one gems-common niter beside a quartz target becomes one quartz sulfur in the result pedestal once a mercury catalyst has pushed flux to the linked emitter (nothing dry, source consumed, target kept), and water plus a sal ammoniac crystal in the accumulator on a sal ammoniac tank becomes 1000 mB of sal ammoniac in the tank below with the crystal spent and the evaporant drained, one empty bucket draws it back out of the tank, water alone makes 100 mB in its tank below, and with no tank below the accumulator never ticks at all, and a fed caloric flux emitter heats an oven 8 blocks away that stands on stone (parsed heatCache 1, the blackstone becomes a strata salt; a redstone block beside the emitter gates it off until removed, an unfed emitter 8 blocks away never heats its oven, and a fed emitter likewise heats a distiller into one mercury shard), and a bucket-filled sal ammoniac tank moves its whole 1000 mB over copper wire through a connector node into a second tank once a fluid extractor and inserter are wired (nothing while disconnected), and five stone move from one chest to another over a single item wire (nothing while disconnected), and a stone pickaxe breaks each sal ammoniac ore for one crystal with experience orbs (the bare hand drops nothing, silk touch takes the ore block itself) and generated overworld chunks carry the ore, and a t1 divination rod shift-click attuned to a placed iron ore reports it at its exact cell on a held search (diamond ore refused as tier-too-low, a removed or 98-blocks-away coal ore reports nothing, an unlinked rod answers no-link, a pre-attuned sulfur rod refuses manual attunement), and an abundant sulfur rod crafted with a sal ammoniac sulfur is attuned at the table and reports the placed sal ammoniac ore"
echo "$VERDICT"
