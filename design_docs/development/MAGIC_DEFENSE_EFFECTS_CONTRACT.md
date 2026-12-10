# Shield and elemental resistance

**2026-12-10 follow-on:** Current timed records use source-aware native v4, with
explicit surviving spell bundle/power provenance and dispellability. Castable
absorption/reflection, Cure and selected-bundle Dispel are described in
[MAGIC_COUNTERMAGIC_CONTRACT.md](MAGIC_COUNTERMAGIC_CONTRACT.md). Older native
format descriptions below are historical where superseded; no migration or parent
acceptance is implied.

User-authorized bounded IMP-033/058 and MAGIC-022 extension, December10,2026.
This extends the [timed owner](MAGIC_TIMED_EFFECTS_CONTRACT.md), shared casting
and [enemy spellcasting](ENEMY_SPELLCASTING_CONTRACT.md). Reflection, Spell
Resistance, granted absorption, constant/equipment effects and unsupported
effect families remain separate work. Parent acceptance and comprehensive/export
qualification remain open.

## Ownership and settlement

MAGIC owns Shield starting/remaining capacity and elemental cancellation sources.
CHAR owns final health and lethal prevention. Existing COMBAT, MAGIC and MOVE
vital consumers submit their original typed damage request to CHAR. Ordinary
health `damage` is classified as physical, magic or fall from the bound domain
and MOVE's existing `fall` cause. Pool spending/drain, fatigue/magicka changes,
capacity reconciliation and explicit death do not consume Shield.

After damage calculation and spell defenses, Shield absorbs
`min(remaining, incoming)` before CHAR decides whether health loss is lethal.
Active eligible pools consume in declared priority order, then creation order.
The optional result `shield` projection contains absorbed points, post-Shield
damage and category; `requested` remains the original damage and `applied`
remains actual health loss. Original request identity never changes on retry.
Fully absorbed hits still return normal committed health intake, preserving the
calling attack's contact, wear, poison and consequence ordering.

A prepared debit is MAGIC's sole current Shield settlement plan, authorized by
CHAR's exact in-progress intake and synchronous preparation/commit phase. These
phases are closed during foreign eligibility and prevention callbacks, which
cannot pre-spend, cancel or change the category of the assigned debit.
No capacity is spent during unavailable lethal
prevention. The plan survives only genuinely unfinished prevention, freezes
timed publication/capture, and commits locally alongside health after callbacks.
It is removed on commitment, rejected admission or scope retirement. Completed
CHAR results retain the existing consumer acknowledgement/release lifetime;
MAGIC adds no damage history. Periodic payload references remain valid while
Shield records are updated in place.

## Definitions, recasts and consumers

`magic.timed:profiles` supports `shield` with duration/magnitude and
`elemental-resistance` with duration/chance, using versioned shared providers.
Shield declares unique coverage categories, refill (`top-up`/`none`), depletion
(`expire`/`retain`), priority and the enemy refill percentage threshold. Compatible
source-local recasts roll the incoming Shield magnitude, extend/refresh lifetime
and add that accepted refill, capped at the incumbent's original starting
capacity. Different learned/component sources remain separate. Existing explicit
replacement, independent and strongest policies apply. Strongest compares
starting power within equal coverage sets; zero retained pools are inactive.

Resistance declares one of fire/cold/poison/shock/magic. Its Chance component is
cancellation strength, with no startup chance roll. Effective matching source
strengths add and clamp to0–100. At incoming non-self effect admission, MAGIC
captures this chance, performs one named RULE-017 cancellation draw when positive,
and proceeds to the ordinary saving throw only on failure. Assigned decisions
survive technical retry. Existing periodic `retained` defense is captured at
admission and is not rerolled at every pulse.

The baseline uses existing shared one-game-minute rounds. Defense values/costs
are project-authored, replaceable training values; DFU's MIT Shield and Elemental
Resistance implementations inform behavior. No classic alias or exact original
balance claim is adopted. All five resistance effects are available for authored
spells. The ordinary PH book adds Shield and Resist Fire; the Orc Shaman's
replaceable explicit loadout adds both through normal `buff-self` AI. Pure utility
avoids early refresh and permits configured low-pool refill without inspecting an
opponent's hidden defenses. Empty non-refilling compatible sources and new sources
at the live limit are not useful candidates. Existing AV supplies casting hands, impact and sounds.
The disclosed HUD reports Shield remaining/starting capacity or cancellation
percentage alongside remaining lifetime.

## Native boundary

Settled native `magic-timed-native-v3` records add a Shield-only current capacity
object. Validation binds it to captured starting power and the resolved model;
remaining capacity cannot exceed its start. Restore hydrates the spent pool and
remaining lifetime without refill, new cast, roll, sound or replay. Resistance
restores captured accepted strength. Changed definitions/timing reject preflight
under the existing content contract. Unfinished Shield/lethal work is not a newly
supported native boundary; capture waits for settlement.

## Mod publication

Data-only mods use the existing `data.magic-definitions-v1`,
`data.magic-timed-v1`, `data.magic-casting-v1` and, for assigned enemy choices,
`data.npc-spellcasting-v1` capabilities. Add matching effect, model and cost IDs;
use the versioned shared provider and a globally unique variant ID. Names/icons
are presentation. Spell components and learned-source identities drive behavior.
Packages may add aliases or replace baseline policies; loose contributions retain
their normal final precedence and provenance. Nested policy `value`/`shield`
objects follow the existing complete-object patch semantics. Supply all required
members rather than assuming an implicit recursive merge.

Coverage is a nonempty unique subset of physical/magic/fall. Resistance elements
are the five qualified spell elements. Unsupported policies, fields, elements or
components reject the entire candidate; they do not silently fall back to the
baseline. Model query results are detached, including nested coverage. Publication
and active content locking remain DATA/CORE-owned. These data interfaces do not
add new script privileges or qualify constant/item/poison-source defenses.

Focused implementation and mod-review evidence is recorded in the
[delivery ledger](evidence/MAGIC-DEFENSES-2026-12-10.md).
