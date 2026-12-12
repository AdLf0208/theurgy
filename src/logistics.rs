//! Mercurial logistics' pure rules: copper wires join logistics blocks into
//! a graph (`logistics/Wires.java`, `logistics/Logistics.java`), and a leaf
//! extractor moves substance to a leaf inserter in the same graph component
//! (and sub-network: capability + frequency) every 20 ticks — fluids up to
//! 5,000 mB (`LogisticsFluidExtractorBehaviour`), items up to a 64-stack
//! from the first matching slot (`LogisticsItemExtractorBehaviour`). The
//! copper wire item connects two blocks within Manhattan range 32
//! (`ItemRegistry.COPPER_WIRE`, a `WireItem` of max range 32).

/// A block position in the logistics graph.
pub type Pos = [i32; 3];

/// The copper wire's maximum Manhattan range (`new WireItem(..., 32)`).
pub const WIRE_MAX_RANGE: i32 = 32;
/// The extractors' slow tick (`EXTRACTION_EVERY_N_TICKS`): one second.
pub const EXTRACTION_EVERY_N_TICKS: u64 = 20;
/// Fluid moved per extraction tick at most (`MAX_EXTRACTION_AMOUNT`).
pub const FLUID_MAX_EXTRACTION_MB: u32 = 1000 * 5;
/// Items moved per extraction tick at most (`MAX_EXTRACTION_AMOUNT`).
pub const ITEM_MAX_EXTRACTION: u32 = 64;
/// The leaf nodes' default frequency (`LeafNodeBehaviour.frequency = 0`);
/// only equal frequencies interact.
pub const DEFAULT_FREQUENCY: i32 = 0;

/// The Manhattan distance `WireItem.connectWire` allows (`distManhattan`).
#[must_use]
pub fn manhattan(a: Pos, b: Pos) -> i32 {
    (0..3).map(|axis| (a[axis] - b[axis]).abs()).sum()
}

/// Whether a wire may join `a` and `b`: never a block to itself, and never
/// past the wire item's range.
#[must_use]
pub fn can_wire(a: Pos, b: Pos) -> bool {
    a != b && manhattan(a, b) <= WIRE_MAX_RANGE
}

/// Whether an extraction slow tick is due at game tick `now` (upstream adds
/// a per-node random offset under 20; this port checks the bare game tick).
#[must_use]
pub fn extraction_due(now: u64) -> bool {
    now.is_multiple_of(EXTRACTION_EVERY_N_TICKS)
}

/// Toggle the wire `a`–`b` in `edges`: an existing wire is removed (upstream
/// disconnects and refunds one wire), a missing one is added. Returns the
/// new edge count.
pub fn toggle_wire(edges: &mut Vec<(Pos, Pos)>, a: Pos, b: Pos) -> usize {
    match edges
        .iter()
        .position(|&(from, to)| (from == a && to == b) || (from == b && to == a))
    {
        Some(index) => {
            edges.remove(index);
        }
        None => edges.push((a, b)),
    }
    edges.len()
}

/// Every position reachable from `start` through `edges` (undirected),
/// `start` first, in breadth-first order.
#[must_use]
pub fn reachable_from(start: Pos, edges: &[(Pos, Pos)]) -> Vec<Pos> {
    let mut seen = vec![start];
    let mut frontier = 0;
    while frontier < seen.len() {
        let at = seen[frontier];
        frontier += 1;
        for &(from, to) in edges {
            let next = if from == at {
                Some(to)
            } else if to == at {
                Some(from)
            } else {
                None
            };
            if let Some(next) = next
                && !seen.contains(&next)
            {
                seen.push(next);
            }
        }
    }
    seen
}

/// The round-robin distributor's next target (`RoundRobinDistributor.tick`):
/// advance past the last-used index, wrapping; no targets, no pick.
#[must_use]
pub fn round_robin_next(current: Option<usize>, targets: usize) -> Option<usize> {
    if targets == 0 {
        return None;
    }
    Some(match current {
        None => 0,
        Some(index) => (index + 1) % targets,
    })
}

/// How much fluid one extraction tick moves: the whole derived amount —
/// the least of what the source holds, the per-tick cap and the room the
/// destination has for *this* fluid — and nothing at all when the pair is
/// disconnected, disabled, mismatched in frequency, the source is dry, or
/// the destination already holds a foreign fluid.
#[must_use]
pub fn fluid_extraction(
    source: Option<(&str, u32)>,
    dest_fluid: Option<&str>,
    dest_contents_mb: u32,
    dest_capacity_mb: u32,
    connected: bool,
    enabled: bool,
    same_frequency: bool,
) -> u32 {
    if !connected || !enabled || !same_frequency {
        return 0;
    }
    let Some((fluid, contents_mb)) = source else {
        return 0;
    };
    if dest_fluid.is_some_and(|held| held != fluid) {
        return 0;
    }
    contents_mb
        .min(FLUID_MAX_EXTRACTION_MB)
        .min(dest_capacity_mb.saturating_sub(dest_contents_mb))
}

/// Free room for `item` in a destination slot holding `dest` (an empty slot
/// takes the slot's whole capacity; a like stack tops up; a foreign stack
/// takes nothing).
#[must_use]
pub fn item_space(dest: Option<(&str, u32)>, item: &str, slot_capacity: u32) -> u32 {
    match dest {
        None => slot_capacity,
        Some((held, count)) if held == item => slot_capacity.saturating_sub(count),
        Some(_) => 0,
    }
}

/// How many items one extraction tick moves: the least of the first
/// matching source stack, the 64 cap and the destination's room for that
/// item — nothing when disconnected, disabled or frequency-mismatched.
#[must_use]
pub fn item_extraction(
    source: Option<(&str, u32)>,
    dest_space: u32,
    connected: bool,
    enabled: bool,
    same_frequency: bool,
) -> u32 {
    if !connected || !enabled || !same_frequency {
        return 0;
    }
    let Some((_, count)) = source else {
        return 0;
    };
    count.min(ITEM_MAX_EXTRACTION).min(dest_space)
}

#[cfg(test)]
mod tests {
    use super::*;

    const A: Pos = [0, 0, 0];
    const B: Pos = [3, 0, 0];
    const C: Pos = [3, 0, 4];
    const D: Pos = [40, 0, 0];

    /// A wire joins distinct blocks within Manhattan 32, never a block to
    /// itself and never past the range.
    #[test]
    fn wires_join_within_manhattan_32() {
        assert!(can_wire(A, B));
        assert!(can_wire(A, [32, 0, 0]));
        assert!(can_wire(A, [16, 16, 0]));
        assert!(!can_wire(A, A), "self-connection is refused upstream");
        assert!(!can_wire(A, D));
        assert!(!can_wire(A, [33, 0, 0]));
        assert_eq!(WIRE_MAX_RANGE, 32);
    }

    /// Toggling adds a wire once and removes it on the second click, in
    /// either direction.
    #[test]
    fn toggling_a_wire_adds_then_removes_it() {
        let mut edges = Vec::new();
        assert_eq!(toggle_wire(&mut edges, A, B), 1);
        assert_eq!(reachable_from(A, &edges), vec![A, B]);
        assert_eq!(
            toggle_wire(&mut edges, B, A),
            1 - 1,
            "second click disconnects"
        );
        assert_eq!(reachable_from(A, &edges), vec![A]);
    }

    /// Reachability walks through connector nodes: A–B–C connects A to C,
    /// while a node with no wire reaches only itself.
    #[test]
    fn reachability_walks_through_connectors() {
        let edges = vec![(A, B), (B, C)];
        assert_eq!(reachable_from(A, &edges), vec![A, B, C]);
        assert_eq!(reachable_from(C, &edges), vec![C, B, A]);
        assert_eq!(reachable_from(D, &edges), vec![D]);
    }

    /// The distributor advances past the last target and wraps.
    #[test]
    fn round_robin_advances_and_wraps() {
        assert_eq!(round_robin_next(None, 0), None);
        assert_eq!(round_robin_next(None, 2), Some(0));
        assert_eq!(round_robin_next(Some(0), 2), Some(1));
        assert_eq!(round_robin_next(Some(1), 2), Some(0));
        assert_eq!(
            round_robin_next(Some(7), 3),
            Some(2),
            "stale index wraps modulo"
        );
    }

    /// A connected pair moves the whole derived amount: source contents,
    /// per-tick cap and destination room, whichever binds.
    #[test]
    fn connected_tanks_move_the_whole_derived_amount() {
        let sal = "theurgy:sal_ammoniac";
        // A bucket in the source, room to spare: the bucket moves whole.
        assert_eq!(
            fluid_extraction(Some((sal, 1000)), Some(sal), 0, 2000, true, true, true),
            1000
        );
        // The 5,000 mB cap binds a deep source.
        assert_eq!(
            fluid_extraction(Some((sal, 9000)), None, 0, 10_000, true, true, true),
            FLUID_MAX_EXTRACTION_MB
        );
        // The destination's remaining room binds.
        assert_eq!(
            fluid_extraction(Some((sal, 9000)), Some(sal), 1500, 2000, true, true, true),
            500
        );
    }

    /// Disconnected, disabled or frequency-mismatched nodes are inert, as
    /// are a dry source, a full destination and a foreign fluid.
    #[test]
    fn disconnected_disabled_and_foreign_never_move() {
        let sal = "theurgy:sal_ammoniac";
        assert_eq!(
            fluid_extraction(Some((sal, 1000)), None, 0, 2000, false, true, true),
            0
        );
        assert_eq!(
            fluid_extraction(Some((sal, 1000)), None, 0, 2000, true, false, true),
            0
        );
        assert_eq!(
            fluid_extraction(Some((sal, 1000)), None, 0, 2000, true, true, false),
            0
        );
        assert_eq!(fluid_extraction(None, None, 0, 2000, true, true, true), 0);
        assert_eq!(
            fluid_extraction(
                Some((sal, 1000)),
                Some("minecraft:lava"),
                10,
                2000,
                true,
                true,
                true
            ),
            0
        );
        assert_eq!(
            fluid_extraction(Some((sal, 1000)), Some(sal), 2000, 2000, true, true, true),
            0
        );
    }

    /// Item room: an empty slot takes its capacity, a like stack tops up,
    /// a foreign stack refuses.
    #[test]
    fn item_space_tops_up_only_like_stacks() {
        assert_eq!(item_space(None, "minecraft:stone", 64), 64);
        assert_eq!(
            item_space(Some(("minecraft:stone", 10)), "minecraft:stone", 64),
            54
        );
        assert_eq!(
            item_space(Some(("minecraft:dirt", 10)), "minecraft:stone", 64),
            0
        );
        assert_eq!(
            item_space(Some(("minecraft:stone", 64)), "minecraft:stone", 64),
            0
        );
    }

    /// Items move by the same derived amount, capped at one 64 stack, and
    /// only while connected, enabled and on one frequency.
    #[test]
    fn items_move_at_most_64_when_connected() {
        assert_eq!(
            item_extraction(Some(("minecraft:stone", 100)), 64, true, true, true),
            64
        );
        assert_eq!(
            item_extraction(Some(("minecraft:stone", 7)), 64, true, true, true),
            7
        );
        assert_eq!(
            item_extraction(Some(("minecraft:stone", 100)), 3, true, true, true),
            3
        );
        assert_eq!(
            item_extraction(Some(("minecraft:stone", 100)), 64, false, true, true),
            0
        );
        assert_eq!(
            item_extraction(Some(("minecraft:stone", 100)), 64, true, false, true),
            0
        );
        assert_eq!(
            item_extraction(Some(("minecraft:stone", 100)), 64, true, true, false),
            0
        );
        assert_eq!(item_extraction(None, 64, true, true, true), 0);
    }

    /// Extraction slow ticks land every 20 game ticks.
    #[test]
    fn extraction_lands_every_twenty_ticks() {
        assert!(extraction_due(0));
        assert!(extraction_due(20));
        assert!(extraction_due(1000));
        assert!(!extraction_due(19));
        assert_eq!(EXTRACTION_EVERY_N_TICKS, 20);
        assert_eq!(FLUID_MAX_EXTRACTION_MB, 5000);
        assert_eq!(ITEM_MAX_EXTRACTION, 64);
        assert_eq!(DEFAULT_FREQUENCY, 0);
    }
}
