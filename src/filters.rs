//! Mercurial filters' pure rules (`content/behaviour/filter/Filter*.java`,
//! `ListFilter.java`, `AttributeFilter.java`): a list filter holds up to 18
//! ghost entries (items, or buckets standing for fluids) with an allow/deny
//! mode and a respect-data flag; an attribute filter with no configured
//! attributes passes every item and blocks every fluid. Both filters on a
//! logistics pair (extractor and inserter) must pass for a transfer.

/// The list filter item (`ItemRegistry.LIST_FILTER`).
pub const LIST_FILTER: &str = "theurgy:list_filter";
/// The attribute filter item (`ItemRegistry.ATTRIBUTE_FILTER`).
pub const ATTRIBUTE_FILTER: &str = "theurgy:attribute_filter";
/// Ghost slots upstream (`ListFilterMenu.createGhostInventory`: 18).
pub const MAX_ENTRIES: usize = 18;

/// The fluid a bucket entry stands for (`ListFilter.resolveFluids` reads the
/// item's fluid handler; the port's buckets are these three).
#[must_use]
pub fn bucket_fluid(item: &str) -> Option<&'static str> {
    match item {
        "minecraft:water_bucket" => Some("minecraft:water"),
        "minecraft:lava_bucket" => Some("minecraft:lava"),
        "theurgy:sal_ammoniac_bucket" => Some("theurgy:sal_ammoniac"),
        _ => None,
    }
}

/// One ghost entry: an item id plus its data fingerprint (the stack's
/// `custom_data` text; only compared when the list respects data).
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct FilterEntry {
    pub item: String,
    pub data: String,
}

/// How an attribute filter's tests combine (`FilterMode` upstream).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum AttributeMode {
    /// Pass when any test matches (`ACCEPT_LIST_OR`, the upstream default).
    #[default]
    AcceptOr,
    /// Pass only when every test matches (`ACCEPT_LIST_AND`).
    AcceptAnd,
    /// Refuse when any test matches (`DENY_LIST`).
    DenyList,
}

impl AttributeMode {
    /// The readout word (`FilterMode`'s serialized name upstream).
    #[must_use]
    pub fn as_str(self) -> &'static str {
        match self {
            Self::AcceptOr => "accept_or",
            Self::AcceptAnd => "accept_and",
            Self::DenyList => "deny_list",
        }
    }

    /// The mode for a stored int (0 accept-or, 1 accept-and, 2 deny-list);
    /// anything else is the upstream default.
    #[must_use]
    pub fn from_int(value: i32) -> Self {
        match value {
            1 => Self::AcceptAnd,
            2 => Self::DenyList,
            _ => Self::AcceptOr,
        }
    }

    /// The stored int for this mode.
    #[must_use]
    pub fn to_int(self) -> i32 {
        match self {
            Self::AcceptOr => 0,
            Self::AcceptAnd => 1,
            Self::DenyList => 2,
        }
    }
}

/// One configured attribute test. This slice ships the `InTag` trait
/// (`InTagAttribute.appliesTo`: the stack is in the tag); the other
/// upstream traits (standard/enchant/fluid/name) have no verified pin
/// helper yet and stay deferred, recorded in `notes.md`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AttributeTest {
    /// The item tag id (`minecraft:dirt` form, no leading `#`).
    pub tag: String,
    /// Whether this test is inverted upstream (`Pair.of(attribute, Inverted)`).
    pub inverted: bool,
}

/// A filter applied to a logistics leaf node.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub enum AppliedFilter {
    /// No filter item on the node (`EmptyFilter`: everything passes).
    #[default]
    None,
    /// A list filter (`ListFilter`): allow-list by default, deny when set.
    List {
        entries: Vec<FilterEntry>,
        deny: bool,
        respect: bool,
    },
    /// An attribute filter (`AttributeFilter`): configured `InTag` tests
    /// combined by `mode`; with no tests, items pass and fluids never do
    /// (`test(fluid)` hard-false upstream regardless of configuration).
    Attribute {
        /// The configured tests (empty = upstream unconfigured semantics).
        tests: Vec<AttributeTest>,
        /// How the tests combine.
        mode: AttributeMode,
    },
}

impl AppliedFilter {
    /// An attribute filter with no configured tests (upstream default):
    /// items pass, fluids never do.
    #[must_use]
    pub fn attribute_unconfigured() -> Self {
        Self::Attribute {
            tests: Vec::new(),
            mode: AttributeMode::AcceptOr,
        }
    }

    /// Whether the node carries no usable filter (`Filter.isEmpty`): no
    /// filter, or a list filter with no entries. An attribute filter item
    /// is never empty upstream, so it can be applied unconfigured.
    #[must_use]
    pub fn is_empty(&self) -> bool {
        match self {
            Self::None => true,
            Self::List { entries, .. } => entries.is_empty(),
            Self::Attribute { .. } => false,
        }
    }

    /// Whether `item` (with data fingerprint `data`) may pass when no
    /// tag predicate is available: an attribute filter's `InTag` tests
    /// read as not-applicable, which for the unconfigured filter is the
    /// upstream pass. Callers with a tag host use [`Self::test_item_tagged`].
    #[must_use]
    pub fn test_item(&self, item: &str, data: &str) -> bool {
        self.test_item_tagged(item, data, &|_, _| false)
    }

    /// Whether `item` may pass, with `in_tag(item, tag)` deciding each
    /// `InTag` test (`AttributeFilter.test` mode table, inverted tests
    /// flip their own match first).
    #[must_use]
    pub fn test_item_tagged(
        &self,
        item: &str,
        data: &str,
        in_tag: &dyn Fn(&str, &str) -> bool,
    ) -> bool {
        match self {
            Self::None => true,
            Self::List {
                entries,
                deny,
                respect,
            } => {
                let matched = entries
                    .iter()
                    .any(|entry| entry.item == item && (!respect || entry.data == data));
                matched != *deny
            }
            Self::Attribute { tests, mode } => {
                if tests.is_empty() {
                    // `AttributeFilter.test` with no tests passes.
                    return true;
                }
                for test in tests {
                    let matches = in_tag(item, &test.tag) != test.inverted;
                    match mode {
                        AttributeMode::DenyList if matches => return false,
                        AttributeMode::AcceptAnd if !matches => return false,
                        AttributeMode::AcceptOr if matches => return true,
                        _ => {}
                    }
                }
                match mode {
                    AttributeMode::AcceptOr => false,
                    AttributeMode::AcceptAnd | AttributeMode::DenyList => true,
                }
            }
        }
    }

    /// Whether `fluid` may pass. Bucket entries resolve to their fluid.
    #[must_use]
    pub fn test_fluid(&self, fluid: &str) -> bool {
        match self {
            Self::None => true,
            // `AttributeFilter.test(fluid)` is hard-false upstream.
            Self::Attribute { .. } => false,
            Self::List { entries, deny, .. } => {
                let matched = entries
                    .iter()
                    .any(|entry| bucket_fluid(&entry.item) == Some(fluid));
                matched != *deny
            }
        }
    }

    /// The readout words `/theurgy info` and the click feedback print.
    #[must_use]
    pub fn summary(&self) -> String {
        match self {
            Self::None => "none".to_owned(),
            Self::Attribute {
                tests,
                mode: AttributeMode::AcceptOr,
            } if tests.is_empty() => "attribute".to_owned(),
            Self::Attribute { tests, mode } => {
                let joined = tests
                    .iter()
                    .map(|test| {
                        if test.inverted {
                            format!("!#{}", test.tag)
                        } else {
                            format!("#{}", test.tag)
                        }
                    })
                    .collect::<Vec<_>>()
                    .join(", ");
                format!("attribute {} [{joined}]", mode.as_str())
            }
            Self::List {
                entries,
                deny,
                respect,
            } => {
                let mode = if *deny { "deny" } else { "allow" };
                let joined = entries
                    .iter()
                    .map(|entry| entry.item.as_str())
                    .collect::<Vec<_>>()
                    .join(", ");
                let respect = if *respect { " respect" } else { "" };
                format!("list {mode} [{joined}]{respect}")
            }
        }
    }
}

/// Add a ghost entry; false past the 18-slot ghost inventory.
pub fn add_entry(entries: &mut Vec<FilterEntry>, entry: FilterEntry) -> bool {
    if entries.len() >= MAX_ENTRIES {
        return false;
    }
    entries.push(entry);
    true
}

/// Remove the first entry for `item`; whether one was there.
pub fn remove_entry(entries: &mut Vec<FilterEntry>, item: &str) -> bool {
    let Some(index) = entries.iter().position(|entry| entry.item == item) else {
        return false;
    };
    entries.remove(index);
    true
}

#[cfg(test)]
mod tests {
    use super::*;

    fn entry(item: &str) -> FilterEntry {
        FilterEntry {
            item: item.to_owned(),
            data: String::new(),
        }
    }

    fn list(entries: Vec<FilterEntry>, deny: bool, respect: bool) -> AppliedFilter {
        AppliedFilter::List {
            entries,
            deny,
            respect,
        }
    }

    /// No filter passes everything (`EmptyFilter`); an empty list filter is
    /// empty (so it cannot be applied) and, as an object, its allow test
    /// passes nothing while the deny test passes everything
    /// (`ListFilter.test` falls through to `isDenyList`).
    #[test]
    fn empty_filters_have_the_jars_emptiness() {
        assert!(AppliedFilter::None.is_empty());
        assert!(AppliedFilter::None.test_item("minecraft:stone", ""));
        assert!(AppliedFilter::None.test_fluid("minecraft:water"));
        let empty_allow = list(vec![], false, false);
        assert!(empty_allow.is_empty());
        assert!(!empty_allow.test_item("minecraft:stone", ""));
        assert!(list(vec![], true, false).test_item("minecraft:stone", ""));
        assert!(!list(vec![entry("minecraft:stone")], false, false).is_empty());
        assert!(!AppliedFilter::attribute_unconfigured().is_empty());
    }

    /// An allow list passes only its entries, data ignored by default.
    #[test]
    fn allow_list_passes_only_listed_items() {
        let filter = list(vec![entry("minecraft:stone")], false, false);
        assert!(filter.test_item("minecraft:stone", "any-data"));
        assert!(!filter.test_item("minecraft:dirt", ""));
    }

    /// A deny list blocks only its entries.
    #[test]
    fn deny_list_blocks_only_listed_items() {
        let filter = list(vec![entry("minecraft:stone")], true, false);
        assert!(!filter.test_item("minecraft:stone", ""));
        assert!(filter.test_item("minecraft:dirt", ""));
    }

    /// Respect-data compares the entry's fingerprint, not just the id.
    #[test]
    fn respect_data_compares_the_fingerprint() {
        let mut marked = entry("minecraft:stone");
        marked.data = "marked".to_owned();
        let filter = list(vec![marked], false, true);
        assert!(filter.test_item("minecraft:stone", "marked"));
        assert!(!filter.test_item("minecraft:stone", "other"));
        assert!(!filter.test_item("minecraft:stone", ""));
    }

    /// Bucket entries become fluid entries (`resolveFluids`); other items
    /// never match a fluid.
    #[test]
    fn fluids_resolve_through_bucket_entries() {
        let allow = list(vec![entry("minecraft:water_bucket")], false, false);
        assert!(allow.test_fluid("minecraft:water"));
        assert!(!allow.test_fluid("minecraft:lava"));
        assert!(!allow.test_fluid("theurgy:sal_ammoniac"));
        let deny = list(vec![entry("theurgy:sal_ammoniac_bucket")], true, false);
        assert!(!deny.test_fluid("theurgy:sal_ammoniac"));
        assert!(deny.test_fluid("minecraft:water"));
        let items_only = list(vec![entry("minecraft:stone")], false, false);
        assert!(!items_only.test_fluid("minecraft:water"));
    }

    /// The unconfigured attribute filter passes items and blocks fluids.
    #[test]
    fn attribute_filter_passes_items_and_blocks_fluids() {
        assert!(AppliedFilter::attribute_unconfigured().test_item("minecraft:stone", ""));
        assert!(!AppliedFilter::attribute_unconfigured().test_fluid("minecraft:water"));
    }

    fn in_dirt_tag(item: &str, tag: &str) -> bool {
        tag == "minecraft:dirt" && (item == "minecraft:dirt" || item == "minecraft:coarse_dirt")
    }

    fn intag(tag: &str, inverted: bool) -> AttributeTest {
        AttributeTest {
            tag: tag.to_owned(),
            inverted,
        }
    }

    /// ACCEPT_LIST_OR with one InTag test: tagged items pass, untagged
    /// stay; an inverted test inverts that (`AttributeFilter.test`).
    #[test]
    fn attribute_intag_accept_or() {
        let filter = AppliedFilter::Attribute {
            tests: vec![intag("minecraft:dirt", false)],
            mode: AttributeMode::AcceptOr,
        };
        assert!(filter.test_item_tagged("minecraft:dirt", "", &in_dirt_tag));
        assert!(!filter.test_item_tagged("minecraft:stone", "", &in_dirt_tag));
        assert!(!filter.test_fluid("minecraft:water"));
        let inverted = AppliedFilter::Attribute {
            tests: vec![intag("minecraft:dirt", true)],
            mode: AttributeMode::AcceptOr,
        };
        assert!(!inverted.test_item_tagged("minecraft:dirt", "", &in_dirt_tag));
        assert!(inverted.test_item_tagged("minecraft:stone", "", &in_dirt_tag));
    }

    /// DENY_LIST inverts: a tagged item is refused, an untagged passes.
    /// ACCEPT_LIST_AND needs every test to pass.
    #[test]
    fn attribute_modes_deny_and_and() {
        let deny = AppliedFilter::Attribute {
            tests: vec![intag("minecraft:dirt", false)],
            mode: AttributeMode::DenyList,
        };
        assert!(!deny.test_item_tagged("minecraft:dirt", "", &in_dirt_tag));
        assert!(deny.test_item_tagged("minecraft:stone", "", &in_dirt_tag));
        let and = AppliedFilter::Attribute {
            tests: vec![
                intag("minecraft:dirt", false),
                intag("minecraft:dirt", true),
            ],
            mode: AttributeMode::AcceptAnd,
        };
        // dirt matches test1 but inverted test2 fails it; stone fails test1.
        assert!(!and.test_item_tagged("minecraft:dirt", "", &in_dirt_tag));
        assert!(!and.test_item_tagged("minecraft:stone", "", &in_dirt_tag));
    }

    /// Configured summaries are pinned (the harness parses them); the
    /// unconfigured form stays exactly `attribute` for the phase-U leg.
    #[test]
    fn attribute_summary_words() {
        assert_eq!(
            AppliedFilter::attribute_unconfigured().summary(),
            "attribute"
        );
        let filter = AppliedFilter::Attribute {
            tests: vec![
                intag("minecraft:dirt", false),
                intag("minecraft:logs", true),
            ],
            mode: AttributeMode::AcceptOr,
        };
        assert_eq!(
            filter.summary(),
            "attribute accept_or [#minecraft:dirt, !#minecraft:logs]"
        );
        assert!(!filter.is_empty());
    }

    /// The ghost inventory holds 18 entries; the 19th is refused.
    #[test]
    fn entries_cap_at_the_ghost_inventory_size() {
        let mut entries = Vec::new();
        for index in 0..MAX_ENTRIES {
            assert!(
                add_entry(
                    &mut entries,
                    FilterEntry {
                        item: format!("minecraft:item{index}"),
                        data: String::new(),
                    },
                ),
                "entry {index} fits"
            );
        }
        assert!(!add_entry(&mut entries, entry("minecraft:stone")));
        assert_eq!(entries.len(), MAX_ENTRIES);
        assert!(remove_entry(&mut entries, "minecraft:item7"));
        assert!(!remove_entry(&mut entries, "minecraft:absent"));
        assert_eq!(entries.len(), MAX_ENTRIES - 1);
    }

    /// Only the shipped buckets resolve to fluids.
    #[test]
    fn bucket_fluid_mapping() {
        assert_eq!(
            bucket_fluid("minecraft:water_bucket"),
            Some("minecraft:water")
        );
        assert_eq!(
            bucket_fluid("minecraft:lava_bucket"),
            Some("minecraft:lava")
        );
        assert_eq!(
            bucket_fluid("theurgy:sal_ammoniac_bucket"),
            Some("theurgy:sal_ammoniac")
        );
        assert_eq!(bucket_fluid("minecraft:stone"), None);
        assert_eq!(bucket_fluid("minecraft:bucket"), None);
    }

    /// The readout words are pinned: the harness parses them.
    #[test]
    fn summary_words() {
        assert_eq!(AppliedFilter::None.summary(), "none");
        assert_eq!(
            AppliedFilter::attribute_unconfigured().summary(),
            "attribute"
        );
        assert_eq!(
            list(
                vec![entry("minecraft:stone"), entry("minecraft:dirt")],
                false,
                false
            )
            .summary(),
            "list allow [minecraft:stone, minecraft:dirt]"
        );
        assert_eq!(
            list(vec![entry("minecraft:stone")], true, true).summary(),
            "list deny [minecraft:stone] respect"
        );
        assert_eq!(list(vec![], false, false).summary(), "list allow []");
    }
}
