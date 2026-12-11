// Theurgy's accumulation process, as pure data and arithmetic.
//
// The sal ammoniac accumulator (`SalAmmoniacAccumulatorBlockEntity
// .tickServer`) needs no heat (`tickServer(true, hasInput)`): it holds one
// evaporant fluid in a 10-bucket tank (`WaterTank(BUCKET_VOLUME * 10)`) and
// one solute item, and a craft (`AccumulationRecipe.matches` + the crafting
// behaviour's `craft`) drains the recipe's evaporant amount, consumes one
// solute when the recipe names one, and produces the recipe's result fluid
// over 100 ticks. A present solute blocks the solute-less recipe (so water
// plus a crystal takes the crystal recipe, never the plain one).
//
// This port keeps one tank (the brief's shape, as the vats do): the result
// replaces the drained evaporant in the accumulator's own tank. Upstream
// pushes the result into a separate Sal Ammoniac Tank below (2 buckets) and
// does not tick at all without one; that topology is a recorded deviation.
//
// `runtime.rs` stays byte-identical to the retired bundle (the port's
// `AGENTS.md` freeze), so accumulation gets its own pure module and reuses
// `runtime`'s `Ingredient`/`InTag` types, like liquefaction.

use crate::runtime::{InTag, Ingredient};

/// `AccumulationRecipe.DEFAULT_TIME`: the time a recipe that names none takes.
pub const ACCUMULATION_DEFAULT_TIME: u16 = 100;

/// The evaporant fluid both sal ammoniac recipes name (`minecraft:water`).
pub const WATER: &str = "minecraft:water";
/// The result fluid of the two sal ammoniac recipes (`theurgy:sal_ammoniac`).
pub const SAL_AMMONIAC: &str = "theurgy:sal_ammoniac";
/// The result fluid of the crystallized-lava recipe (`minecraft:lava`).
pub const LAVA: &str = "minecraft:lava";
/// The filled water bucket a player clicks into the accumulator.
pub const WATER_BUCKET: &str = "minecraft:water_bucket";
/// The filled lava bucket a player clicks into the accumulator.
pub const LAVA_BUCKET: &str = "minecraft:lava_bucket";
/// The filled sal ammoniac bucket a player clicks into the accumulator.
pub const SAL_BUCKET: &str = "theurgy:sal_ammoniac_bucket";
/// The empty bucket an accumulator click swaps a filled one for, and back.
pub const EMPTY_BUCKET: &str = "minecraft:bucket";

/// `SalAmmoniacAccumulatorBlockEntity`'s `WaterTank(BUCKET_VOLUME * 10)`.
pub const ACCUMULATOR_TANK_CAPACITY_MB: u32 = 10_000;
/// One bucket of fluid, in millibuckets (`FluidType.BUCKET_VOLUME`).
pub const BUCKET_MB: u32 = 1000;

/// One `theurgy:accumulation` recipe: an optional evaporant (fluid id and
/// millibuckets drained on the craft), an optional solute (one item
/// consumed), a result fluid and amount, over `time` ticks.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct AccumulationRecipe {
    pub evaporant: Option<(&'static str, u32)>,
    pub solute: Option<Ingredient>,
    pub result: &'static str,
    pub result_mb: u32,
    pub time: u16,
}

// BEGIN GENERATED ACCUMULATION RECIPES (tools/gen_recipes.py)

/// Every `theurgy:accumulation` recipe the jar ships, from
/// `data/theurgy/recipe/accumulation/*.json` (4 files, all `time: 100`).
#[rustfmt::skip]
pub static ACCUMULATION_RECIPES: &[AccumulationRecipe] = &[
    AccumulationRecipe { evaporant: None, solute: Some(Ingredient::Item("theurgy:crystallized_lava")), result: "minecraft:lava", result_mb: 1000, time: 100 }, // lava_from_crystallized_lava.json
    AccumulationRecipe { evaporant: Some(("minecraft:water", 1000)), solute: None, result: "theurgy:sal_ammoniac", result_mb: 100, time: 100 }, // sal_ammoniac_from_water.json
    AccumulationRecipe { evaporant: Some(("minecraft:water", 1000)), solute: Some(Ingredient::Tag("c:gems/sal_ammoniac")), result: "theurgy:sal_ammoniac", result_mb: 1000, time: 100 }, // sal_ammoniac_from_water_and_sal_ammoniac_crystal.json
    AccumulationRecipe { evaporant: None, solute: Some(Ingredient::Item("theurgy:crystallized_water")), result: "minecraft:water", result_mb: 1000, time: 100 }, // water_from_crystallized_water.json
];
// END GENERATED ACCUMULATION RECIPES

/// An ingredient's jar name: its item id, or its tag id without the `#`.
#[must_use]
pub fn ingredient_name(ingredient: &Ingredient) -> &'static str {
    match ingredient {
        Ingredient::Item(item) => item,
        Ingredient::Tag(tag) => tag,
    }
}

/// The first accumulation recipe whose solute the item is, for
/// `/theurgy recipe` (the accumulator itself also needs its evaporant).
#[must_use]
pub fn recipe_for_accumulation_item(
    item: &str,
    in_tag: InTag<'_>,
) -> Option<&'static AccumulationRecipe> {
    ACCUMULATION_RECIPES.iter().find(|recipe| {
        recipe
            .solute
            .is_some_and(|solute| solute.accepts(item, in_tag))
    })
}

/// The recipe the accumulator's current contents match, as
/// `AccumulationRecipe.matches` decides: the evaporant covers (or the
/// recipe names none), and the solute slot is empty exactly when the
/// recipe names no solute, or holds an accepted solute when it does. The
/// result must also fit this tank once the evaporant is drained (the
/// one-tank shape; upstream checks the output tank below instead).
#[must_use]
pub fn matching_recipe(
    fluid: Option<(&str, u32)>,
    solute: Option<&str>,
    in_tag: InTag<'_>,
) -> Option<&'static AccumulationRecipe> {
    ACCUMULATION_RECIPES.iter().find(|recipe| {
        let evaporant_ok = match recipe.evaporant {
            None => true,
            Some((fluid_id, mb)) => {
                fluid.is_some_and(|(held, held_mb)| held == fluid_id && held_mb >= mb)
            }
        };
        let solute_ok = match recipe.solute {
            None => solute.is_none(),
            Some(solute_ingredient) => {
                solute.is_some_and(|item| solute_ingredient.accepts(item, in_tag))
            }
        };
        evaporant_ok && solute_ok && result_tank(recipe, fluid).is_some()
    })
}

/// The tank after a craft of `recipe`: evaporant drained, result added.
/// `None` when the result does not fit (a different fluid already in the
/// tank beyond the evaporant, or over capacity).
#[must_use]
pub fn result_tank(
    recipe: &AccumulationRecipe,
    fluid: Option<(&str, u32)>,
) -> Option<(&'static str, u32)> {
    let mut left_fluid: Option<&str> = None;
    let mut left_mb: u32 = 0;
    if let Some((held, held_mb)) = fluid {
        if held_mb == 0 {
            return None;
        }
        left_fluid = Some(held);
        left_mb = held_mb;
    }
    if let Some((evaporant_fluid, evaporant_mb)) = recipe.evaporant {
        if left_fluid != Some(evaporant_fluid) || left_mb < evaporant_mb {
            return None;
        }
        left_mb -= evaporant_mb;
        if left_mb == 0 {
            left_fluid = None;
        }
    }
    if left_mb == 0 {
        return (recipe.result_mb <= ACCUMULATOR_TANK_CAPACITY_MB)
            .then_some((recipe.result, recipe.result_mb));
    }
    if left_fluid == Some(recipe.result)
        && left_mb.saturating_add(recipe.result_mb) <= ACCUMULATOR_TANK_CAPACITY_MB
    {
        return Some((recipe.result, left_mb + recipe.result_mb));
    }
    None
}

/// What a bucket click on the accumulator may do.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum AccBucketMove {
    /// A filled bucket goes in whole. Carries that fluid's id.
    Fill(&'static str),
    /// An empty bucket draws one whole bucket out. Carries the tank fluid.
    Drain(&'static str),
    /// Nothing moves whole.
    Refused,
}

/// Decide a bucket click from the held item id and the tank alone. Water
/// is the evaporant the tank validates (upstream's `canProcess`); a filled
/// bucket of the fluid already in the tank tops it up; an empty bucket
/// draws any whole bucket of the tank fluid back out.
#[must_use]
pub fn accumulator_bucket_move(held_item: &str, tank: Option<(&str, u32)>) -> AccBucketMove {
    if held_item == EMPTY_BUCKET {
        return match tank {
            Some((fluid, mb)) if mb >= BUCKET_MB => {
                if fluid == WATER {
                    AccBucketMove::Drain(WATER)
                } else if fluid == SAL_AMMONIAC {
                    AccBucketMove::Drain(SAL_AMMONIAC)
                } else if fluid == LAVA {
                    AccBucketMove::Drain(LAVA)
                } else {
                    AccBucketMove::Refused
                }
            }
            _ => AccBucketMove::Refused,
        };
    }
    let fluid = if held_item == WATER_BUCKET {
        WATER
    } else if held_item == LAVA_BUCKET {
        LAVA
    } else if held_item == SAL_BUCKET {
        SAL_AMMONIAC
    } else {
        return AccBucketMove::Refused;
    };
    match tank {
        None => {
            if fluid == WATER {
                AccBucketMove::Fill(fluid)
            } else {
                AccBucketMove::Refused
            }
        }
        Some((held, mb))
            if held == fluid && mb.saturating_add(BUCKET_MB) <= ACCUMULATOR_TANK_CAPACITY_MB =>
        {
            AccBucketMove::Fill(fluid)
        }
        _ => AccBucketMove::Refused,
    }
}

/// What one server tick of the accumulator did.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum AccStep {
    /// No progress this tick (no matching recipe, thin evaporant, or the
    /// result does not fit the tank).
    Stopped,
    /// Progress advanced but the recipe has not finished.
    Working,
    /// The recipe finished: drain its evaporant, consume one solute when
    /// it names one, and hold `result_tank`'s fluid.
    Craft { recipe: &'static AccumulationRecipe },
}

/// The accumulator's persisted counters, as the crafting behaviour saves them.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Accumulator {
    pub progress: u16,
    pub total: u16,
}

impl Accumulator {
    /// A fresh accumulator: no progress, the default accumulation time.
    #[must_use]
    pub fn new() -> Self {
        Accumulator {
            progress: 0,
            total: ACCUMULATION_DEFAULT_TIME,
        }
    }

    /// One server tick: progress only advances on a matching recipe whose
    /// result fits; anything else resets it to 0 (`stopProcessing`).
    pub fn tick(
        &mut self,
        fluid: Option<(&str, u32)>,
        solute: Option<&str>,
        in_tag: InTag<'_>,
    ) -> AccStep {
        let Some(recipe) = matching_recipe(fluid, solute, in_tag) else {
            self.progress = 0;
            return AccStep::Stopped;
        };
        self.total = recipe.time;
        self.progress = self.progress.saturating_add(1);
        if self.progress < self.total {
            return AccStep::Working;
        }
        self.progress = 0;
        AccStep::Craft { recipe }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn in_tag(item: &str, tag: &str) -> bool {
        item == "theurgy:sal_ammoniac_crystal" && tag == "c:gems/sal_ammoniac"
    }

    #[test]
    fn the_table_is_the_jars_four_recipes() {
        assert_eq!(
            ACCUMULATION_RECIPES.len(),
            4,
            "the jar ships 4 accumulation recipes"
        );
        assert!(ACCUMULATION_RECIPES.iter().all(|recipe| recipe.time == 100));
    }

    #[test]
    fn water_alone_makes_100_mb_of_sal_ammoniac() {
        let recipe = matching_recipe(Some((WATER, 1000)), None, &in_tag)
            .expect("water with no solute matches");
        assert_eq!(recipe.result, SAL_AMMONIAC);
        assert_eq!(recipe.result_mb, 100);
        assert_eq!(recipe.evaporant, Some((WATER, 1000)));
        assert_eq!(recipe.solute, None);
    }

    #[test]
    fn water_and_a_crystal_make_1000_mb_of_sal_ammoniac() {
        let recipe = matching_recipe(
            Some((WATER, 1000)),
            Some("theurgy:sal_ammoniac_crystal"),
            &in_tag,
        )
        .expect("water plus a sal ammoniac crystal matches");
        assert_eq!(recipe.result, SAL_AMMONIAC);
        assert_eq!(recipe.result_mb, 1000);
        assert_eq!(recipe.solute, Some(Ingredient::Tag("c:gems/sal_ammoniac")));
    }

    #[test]
    fn crystallized_solutes_make_their_fluid_with_no_evaporant() {
        let water = matching_recipe(None, Some("theurgy:crystallized_water"), &in_tag)
            .expect("crystallized water matches dry");
        assert_eq!((water.result, water.result_mb), (WATER, 1000));
        assert_eq!(water.evaporant, None);
        let lava = matching_recipe(None, Some("theurgy:crystallized_lava"), &in_tag)
            .expect("crystallized lava matches dry");
        assert_eq!((lava.result, lava.result_mb), (LAVA, 1000));
    }

    #[test]
    fn dry_and_wrong_contents_never_match() {
        // The dry control: a crystal with no evaporant water does nothing.
        assert_eq!(
            matching_recipe(None, Some("theurgy:sal_ammoniac_crystal"), &in_tag),
            None
        );
        assert_eq!(matching_recipe(None, None, &in_tag), None);
        assert_eq!(
            matching_recipe(Some((WATER, 999)), None, &in_tag),
            None,
            "thin water never covers the evaporant"
        );
        assert_eq!(
            matching_recipe(Some((WATER, 1000)), Some("minecraft:dirt"), &in_tag),
            None,
            "a wrong solute blocks every recipe"
        );
    }

    #[test]
    fn a_present_solute_blocks_the_solute_less_recipe() {
        // Water holding crystallized water takes that recipe (result adds
        // water to water), never the plain sal ammoniac one.
        let recipe = matching_recipe(
            Some((WATER, 1000)),
            Some("theurgy:crystallized_water"),
            &in_tag,
        )
        .expect("crystallized water in water matches");
        assert_eq!(recipe.result, WATER);
    }

    #[test]
    fn the_result_replaces_the_drained_evaporant() {
        let plain = matching_recipe(Some((WATER, 1000)), None, &in_tag).unwrap();
        assert_eq!(
            result_tank(plain, Some((WATER, 1000))),
            Some((SAL_AMMONIAC, 100)),
            "1000 mB of water evaporates to 100 mB of sal ammoniac"
        );
        let crystal = matching_recipe(
            Some((WATER, 1000)),
            Some("theurgy:sal_ammoniac_crystal"),
            &in_tag,
        )
        .unwrap();
        assert_eq!(
            result_tank(crystal, Some((WATER, 1000))),
            Some((SAL_AMMONIAC, 1000))
        );
        let lava = matching_recipe(None, Some("theurgy:crystallized_lava"), &in_tag).unwrap();
        assert_eq!(result_tank(lava, None), Some((LAVA, 1000)));
        assert_eq!(
            result_tank(lava, Some((WATER, 1000))),
            None,
            "lava cannot join water in the one tank"
        );
    }

    #[test]
    fn dry_ticks_never_progress_and_a_wet_craft_takes_100_ticks() {
        let mut acc = Accumulator::new();
        for _ in 0..150 {
            assert_eq!(
                acc.tick(None, Some("theurgy:sal_ammoniac_crystal"), &in_tag),
                AccStep::Stopped
            );
        }
        assert_eq!(acc.progress, 0, "the dry control stays at progress 0");
        for _ in 0..99 {
            assert_eq!(
                acc.tick(
                    Some((WATER, 1000)),
                    Some("theurgy:sal_ammoniac_crystal"),
                    &in_tag
                ),
                AccStep::Working
            );
        }
        assert!(matches!(
            acc.tick(
                Some((WATER, 1000)),
                Some("theurgy:sal_ammoniac_crystal"),
                &in_tag
            ),
            AccStep::Craft { .. }
        ));
        assert_eq!(acc.progress, 0, "progress resets after the craft");
    }

    #[test]
    fn bucket_moves_are_whole_buckets() {
        assert_eq!(
            accumulator_bucket_move(WATER_BUCKET, None),
            AccBucketMove::Fill(WATER)
        );
        assert_eq!(
            accumulator_bucket_move(WATER_BUCKET, Some((WATER, 9000))),
            AccBucketMove::Fill(WATER)
        );
        assert_eq!(
            accumulator_bucket_move(WATER_BUCKET, Some((WATER, 9500))),
            AccBucketMove::Refused,
            "no room for a whole bucket"
        );
        assert_eq!(
            accumulator_bucket_move(LAVA_BUCKET, None),
            AccBucketMove::Refused,
            "the tank validates the evaporant, water"
        );
        assert_eq!(
            accumulator_bucket_move(EMPTY_BUCKET, Some((SAL_AMMONIAC, 1000))),
            AccBucketMove::Drain(SAL_AMMONIAC)
        );
        assert_eq!(
            accumulator_bucket_move(EMPTY_BUCKET, Some((SAL_AMMONIAC, 100))),
            AccBucketMove::Refused,
            "a part bucket cannot be drawn"
        );
        assert_eq!(
            accumulator_bucket_move("minecraft:stone", None),
            AccBucketMove::Refused
        );
    }

    #[test]
    fn a_crystal_is_a_solute_the_recipe_command_names() {
        let recipe = recipe_for_accumulation_item("theurgy:sal_ammoniac_crystal", &in_tag)
            .expect("the crystal is a solute");
        assert_eq!(recipe.result_mb, 1000);
        assert_eq!(
            recipe_for_accumulation_item("minecraft:dirt", &in_tag),
            None
        );
    }
}
