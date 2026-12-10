# Modding the delivered spell systems

Custom spell icon packs now use `data.spell-icon-pack-v1` /
`ui.spell-icons/packs`, with stable pack/local IDs, normal image exports and
validated atlas grids. See [complete authoring examples](SPELL_ICON_PACKS.md).
The picker supports pack selection and paging beyond the classic69 cells.
Personal custom choices survive reorder/restart and remain optional cosmetic
references when packs are removed. Earlier bounded-atlas-only statements below
describe the previous delivered iteration; the classic target still has69 cells.

These are DATA contributions. Keep original/classic files read-only. Declare the
corresponding capability and contribution files in the package manifest. Normal
resolution is shipped content → enabled packages in resolved order → captured
`Overrides/` files. `add` requires a new ID; `patch` requires an existing ID;
`replace` replaces the whole logical resource and must preserve all required
references. There is no record-deletion or implicit list-merge operation.

| Domain / path | Schema / capability | Supported customization |
| --- | --- | --- |
| `magic.definitions` / `catalog` | `magic-definitions-v1` / `data.magic-definitions-v1` | Effect/variant IDs, labels, supported settings/targets/elements, explicit classic mappings, recipes/eligibility metadata, native spells, book-access policy |
| `magic.casting` / `profiles` | `magic-casting-v1` / `data.magic-casting-v1` | School/component cost models; complete quote, timing, interruption, practice, automatic-selection, NPC payment, delivery and hand-art policy |
| `magic.health` / `profiles` | `magic-health-v1` / `data.magic-health-v1` | Immediate heal/damage aliases, recipients, save modifier, racial/NPC defense parameters and supported innate absorption |
| `magic.timed` / `profiles` | `magic-timed-v1` / `data.magic-timed-v1` | Attribute fortification, Paralysis, Silence, Free Action; explicit continuous lifetime and overlap profiles |
| `av.spells` / `profiles` | `spell-presentation-v1` / `data.spell-presentation-v1` | Element/exact-spell mappings, classic or exported sprite sequences, size/cadence/accessibility tags, cast/impact clips and existing audio routes, finite cosmetic budgets |
| `ui.spellbook` / `profiles` | `spellbook-profile-v1` / `data.spellbook-profile-v1` | Stock view selection, complete control/field geometry, captions/messages and ordered supported sorts |
| `item-spell.inputs` / `catalog` | `item-spell-inputs-v1` / `data.item-spell-inputs-v1` | Structurally validated classic spell source records; MAGIC performs separate complete conversion/provider checks |
| `session.scenarios` / `catalog` | `m2-scenario-v1` / `data.m2-scenario-v1` | Ordinary PH `magic.grants` and its actual ITEM-owned kit `supplies` |

An envelope has `domain`, `path`, `operation` and `entries:[{id,value}]`.
Patches merge **top-level record fields only**. Supplying `effects`, `labels`,
`value`, `magic` or another object/list replaces that whole field; include its
complete required contents. In particular the `value` inside casting/health
policy records is a complete policy object, not a dotted-path/deep patch.
Contributor/field provenance remains available through DATA queries.

## Timed buffs and debuffs

`timed.json`, `timed_spells.json` and `timed_costs.json` show complete matching
models, definitions/variants/spells and costs. A timed effect uses the reserved
first-party provider `magic.timed-fortify`, `magic.timed-paralysis`,
`magic.timed-silence` or `magic.timed-free-action`, version `1.0.0`. A definition
requires `duration`; fortification also requires `magnitude`. A definition can
add `chance`, which then requires matching settings in every spell using that
definition. Settings must exactly match the declared component list. Chance uses
ordinary admission. Provider names alone do not authorize another family.

An effect model declares action, school, living-recipient rule, save adjustment,
attribute (or `none`), explicit nonnegative cap contribution, timing ID, stacking
policy, maximum duration units and warning units. Duration uses
`base + plus * floor(captured_level / per_level)`. Zero duration is an ordinary
no-effect result. Unsafe duration/magnitude rejects preparation before payment.
Cap-hidden value contributions remain active; larger capacity does not refill
resources. Loss of capacity clamps only current excess through CHAR.

Timing models declare `clock` (`calendar` or `gameplay`), `alignment` (`shared`
or `relative`), `unit_ms` (1–86400000) and `simulated` (`advance` or `freeze`).
The baseline uses globally shared 60000-game-ms rounds. Gameplay clocks require
relative alignment and calendar rate >=1 in this bounded millisecond bridge;
freeze requires relative alignment. Ordinary suspension advances neither clock.
Explicit rest/loiter advances calendar timers and gameplay timers at the locked
normal conversion rate, or preserves a declared frozen relative lifetime.
Due dispatch rounds fractional game milliseconds upward, by less than 1 ms.
Changing the normal rate while restoring an active gameplay timer requires the
original configuration until explicit timing conversion is implemented.

`extend` and `refresh` merge only a compatible caster/learned source/spell/
effect/variant/captured-level/defense result. They preserve accepted power;
extension adds lifetime, refresh keeps the later expiry. `replace` replaces that
source with new resolved power. `independent` retains separate contributions;
`strongest` selects the greatest accepted power per action/attribute, keeping
the older winner on ties. Suppressed weaker sources continue aging and may
resume without another activation. Different sources never silently merge.
The current bound is128 live contributions per recipient, with explicit ordinary
limit outcomes rather than an unbounded receipt history.

Repeated effect/variant entries are supported. Each component in the captured,
fingerprinted authored spell has its own source identity, power and lifetime;
recasting cannot merge it into a different component or replace its sibling.
Sorting the spellbook or reordering definition records does not change that
identity. Actual enemy usefulness uses the captured learned component source,
honors independent stacking and skips known recipient/chance/duration/power
no-ops. An immediate harm component is not a reason to use a `buff-self` spell.

Free Action suppresses existing Paralysis and prevents new ordinary Paralysis.
It does not cure accepted paralysis. Suppressed paralysis ages and can resume
when protection ends. Silence blocks ordinary spell readiness/release; Paralysis
blocks voluntary movement/combat while forced motion and gravity remain live.
The shared enemy API and actual AI use the same owners; `npc.spellcasting`
purposes support `buff-self` for fortification/Free Action and `harm` for supported
controls. Pure usefulness reads consume no RNG or hidden defense knowledge.

Native saves preserve current sources/power/timing and CHAR's matching applied
projection. Missing required timed state/providers or changed models fail
explicitly before outgoing-session replacement. Restore grants no fresh bonus,
payment, practice, roll or cast. In-flight effect settlement blocks capture.
Explicit coordinator removal selects current contribution IDs and releases its
assigned result; generic Dispel/Cure eligibility, periodic effects and constant
sources are outside this delivery. See the
[owner contract](../../../design_docs/development/MAGIC_TIMED_EFFECTS_CONTRACT.md).

The timed-source repair uses native payload `magic-timed-native-v2`. Older v1
timed payloads cannot reliably reconstruct independently authored components and
are rejected explicitly. Use their original compatible build/configuration or
a separately supported migration; this repair performs no silent conversion.
The [focused review](../../../design_docs/development/evidence/MAGIC-TIMED-MOD-SUPPORT-2026-12-09.md)
records authoring, enemy, HUD and native evidence. DATA model schemas and the four
first-party effect-provider versions remain unchanged.

Compact timed-effect HUD captions are limited to256 characters and show an
ellipsis when shortened; full authored spell/effect labels remain unchanged.
Attribute/cap contributions must also fit CHAR's coupled derived fatigue domain.
An unsupported incoming combination has an explicit ordinary `modifier-domain`
outcome, preserving valid sources without a permanent recovery hold. Required
custom formula/provider failures retain their technical recovery behavior.

## Add a usable healing or damage spell

Use the bundled files as shape examples. A new family alias needs three matching
records: an `effect` in definitions, a casting cost model, and a health model.
The health action must match `magic.heal-health` or `magic.damage-health` provider
version `1.0.0`; school must match the cost model. Use your own stable effect and
variant IDs. Magnitude is required; optional chance is supported. Duration and
other effect families are unavailable in these immediate executors. Setting
service-eligibility metadata does not implement spellmaking/enchanting/potions.

Add a native spell referencing those exact effect/variant IDs and complete
settings, or add/use a supported converted classic source. Repeated ordered
effects and more than three native entries are supported. Native spell IDs and
converted source IDs share the `spell`/`summary` lookup space and **must be
distinct**. Patch a source in its own domain to change its conversion; adding a
native spell with the same source ID is an error. Display labels/order do not
select identities, providers or classic mappings.

PH grants use `magic:{grants:[{spell,source,protected}]}`. `spell` can be either
a native spell ID or an exact supported classic-source ID. `source` is the stable
grant identity and `protected` controls ordinary forgetting. Required grants are
validated through MAGIC's complete candidate index before menu publication.
Unsupported/malformed components reject the complete required grant; optional
source records can remain diagnostic failures. Numeric classic legacy lookup can
be ambiguous and requires an exact source context; never choose the first match.

The existing `access` policy controls `require_spellbook` and actual ITEM template
IDs. Disabling the requirement does not create items or knowledge. Changing the
carried access item also requires a matching kit supply/construction profile and
access-template policy. Losing the item blocks access without erasing learned
entries. The delivered supply is a mundane access item, without general readable,
enchanted, equipped or random-book behavior.

## Values, presentation and NPCs

Magnitude is an inclusive base draw plus an independent inclusive increase draw
times `floor(captured caster level / per_level)`. Chance is base plus increase
times that quotient, clamped to0–100, with a logical draw even at endpoints.
Positive divisors and ordered nonnegative magnitude endpoints are required.
Unsupported immediate-family settings and unsafe magnitude reject before payment.
Self mode bypasses
the numeric save; a caster in a ranged blast has no identity-only exemption.

Costs use staged RULE-018 arithmetic, live school skills, target multiplication
and the configured minimum. A model's `fixed` value supplies its basis only when
it has no scaling components. Timing fields are eligible milliseconds; delivery
dimensions are metres, speed is metres/second, and lifetime is milliseconds.
Presentation never authorizes payment, effects or RNG.

NPC payment precedence is template+spell → template → spell → default full.
The actual CHAR template must match. `full`, `positive` and `free` change payment,
while ordinary source/restriction checks still apply. The shared coordinator API
uses real grants, each actor's own captured power, actual contact and the same
health receiver. It supplies no autonomous spell selection/cadence or automatic
baseline spell grants. Current ordinary NPC innate defenses are explicitly neutral
unless overridden; no complete DFU monster immunity table is claimed.

Stock spellbook fields/controls use259×200 logical bounds. Supported sorts are
`manual`, `name`, `cost`, with manual required. Stock effect captions occupy three
panels; additional components scroll at the authored Details width. Clicking a
panel opens scrollable parchment with the full effect label and captured settings.
The optional `fields.magicka` rectangle places the header pool; older v1 layouts
remain valid and keep their original name area without the additional header.
The required `spellbook-view-v2` replacement target set is unchanged.
Stock activation is double-click, Enter/Space or controller Confirm. There is no
visible Ready button; old `controls.ready` / `labels.ready` metadata is accepted
for compatibility and its rectangle is ignored by stock presentation. The
semantic `ready` action remains available to whole-window providers.
The `spellbook` text collection can override its declared captions/messages.
`effects.<stable-effect-id>.caption` supplies compact one/two-line text; missing
keys use the literal resolved effect label. `effects.<id>.description` supplies
prose. It may reference `duration`, `chance`, `magnitude` (the disclosed scaling
strings), or `magnitude_prose` when supported, all as `:string:plain` signatures.
For example `{magnitude_prose:string:plain}` inserts the actual magnitude scaling.
Declare exactly the references used in the CSV `placeholders` column; normal
catalog validation, locale fallback and mod/loose precedence apply. Unknown or
incompatible references do not execute or invent values. Inserted labels remain
literal and never undergo recursive expansion. Generic scaling labels/templates
are the `details.*` keys; Yes/No use `labels.yes` / `labels.no`.
Existing `spellbook.*` media targets provide frame/icon/symbol art and open/edit/
close sounds through the normal media resolver. Atlas layout stays69 icon cells /
five target-element rows; higher resolution replacements preserve that geometry.
The stock icon is clickable: all69 replacement-aware choices, Default and Cancel
use MAGIC's checked per-learned-entry appearance API. This is current optional
`icon` state in native knowledge v3, separate from immutable spell settings and
their compatibility fingerprint. A mod's default icon remains the resolved
definition value; Default removes the personal override. No additional icon-pack
registry or arbitrary atlas-cell identities are promised by this contract.
Picker text keys are `labels.choose_icon`, `labels.default_icon`, `labels.cancel`
and `labels.icon_number`, the last with `{index:string:plain}`.
Optional complete profile `row_colors` contains six-digit RGB strings `normal`,
`hover`, `selected`, `selected_hover`, `unaffordable` plus finite
`unaffordable_mix`0–1. The shipped DFU baseline uses yellow/orange/two reds and
75% grey blending. Legacy profiles use those defaults. Package and captured loose
precedence applies. Classic frame palette index0 is transparent; replacement PNG
alpha and opaque black are preserved. See the
[appearance/icon review](../../../design_docs/development/evidence/SPELLBOOK-APPEARANCE-ICONS-2026-12-09.md).
Successful health gains use HUD route `magic.restored`, off by default for both
immediate healing and periodic regeneration. Set that route to `routine` or
`announcement` in `ui.hud:profiles/minimal.notices.routes` to opt in. Failure
notices keep their existing routing. Small casting-hand frame indices accept the
validated numeric identities from JSON and preserve each selected inset policy.
Parchment/confirmation buttons reuse `creation.parchment` and
`creation.dialog.yes` / `.no`. Stock frame captions are reused only for the actual
baseline image, matching native rectangles and English wording; replaced images
and custom/localized controls receive explicit caption text. New review commands
and current evidence are in the
[polish ledger](../../../design_docs/development/evidence/SPELLBOOK-UI-POLISH-2026-12-09.md).

Casting hands keep the validated seven-step sequence over six source records.
Each element can supply six image-export references in `hands.images`, including
captured `@loose` exports; logical frame extents still come from the selected
classic hand file. Small-frame membership/offset is data. Diagnostics identify
the selected texture and its separate baseline geometry source. Replacing/hiding
art does not change casting. Traveling/impact sprite and audio profiles now use
`presentation.json`; see the [spell presentation contract](../../../design_docs/development/MAGIC_SPELL_PRESENTATION_CONTRACT.md)
for units, supported references, optional omission and runtime lifetime. Stock
uses all five elemental classic sequences and cast/impact sounds. Profiles can
replace images and clips through ordinary package or captured loose exports.
Flashing Reduced/Off keeps the declared steady sprite; Blood Off hides tagged
sprites live. Meshes, particles, lights and trails remain later work. Cosmetic
settings neither grant spells nor change damage, collision or payment.

Spell audio `{target}` references accept both owner-declared baseline targets
and their aliases, plus normal authored media targets. Selected target overrides
retain precedence and must have the correct media type. An unavailable optional
impact sprite is diagnosed without evicting an already-playing valid sprite.
Loose binary payloads belong under `Overrides/media/` and are referenced as
`media/<file>` by `@loose` exports. See the
[presentation mod review](../../../design_docs/development/evidence/SPELL-PRESENTATION-MOD-SUPPORT-2026-12-09.md)
and `tools/verify_spell_presentation.ps1 -Stage mod-review` for the focused package,
loose-media, accessibility, null-cue and lifetime exercise.

Whole spellbook views use the existing package-attested pre-startup factory API
and `spellbook-view-v2` signatures/targets. Select a distinct provider ID in the
profile; `stock.spellbook-v1` is reserved. Runtime factory failure offers the stock
view or cancellation. A data file cannot load a script path, grant consent, replace
first-party health executors or register arbitrary executable effect families.
Restricted/trusted effect-provider integration remains separate qualification.

## Publication and native saves

Pre-menu package changes rebuild and validate candidates atomically. Loose inputs
are captured for the application; editing them requires restart. Actual menu entry
locks all definitions for the rest of that run, including returns to title.
Candidate reference tickets/index staging end when validation finishes. Current
owner facts and unfinished work have their documented useful lifetimes; no
completed cast/effect receipt history is retained.

Current saves require `magic-knowledge-native-v3` / `magic-casting-native-v2`.
Required spell/provider/settings and released effect-rule compatibility validate
before session replacement. Definitions include display/provenance fields in
their strict fingerprint, so some cosmetic definition edits also invalidate old
knowledge; stable IDs alone are not a migration. UI profiles and hand art use
their own presentation paths, as do `av.spells` profiles. Supported in-flight
sprites reconstruct silently; cast/impact sounds do not replay on load.
No compatibility migration or live effect replay
is supplied. Unfinished application blocks capture; supported current pools,
knowledge, book custody and released flight restore without casting again.

The maintained representative package/loose-override exercise is
`tests/magic_mod_support_cases.gd`, launched with
`tools/verify_magic_mod_support.ps1`. See the repository's
[review/evidence ledger](../../../design_docs/development/evidence/MAGIC-MOD-SUPPORT-2026-12-09.md)
for the exact verified scope and remaining gates. Comprehensive/corpus checks
and every Windows export await explicit user instruction and authorization.
# Autonomous enemy casting

`enemy_spells.json` supplies four small native immediate-health baseline spells.
NPC archetypes assign stable spell IDs; `npc.spellcasting` declares supported
purpose/usefulness and tactics. The NPC owner uses actual MAGIC affordability,
full/reduced/free payment policy, wind-up, release, recovery and delivery, then
the common elemental AV/audio observer. See the
[enemy contract](../../../design_docs/development/ENEMY_SPELLCASTING_CONTRACT.md)
and [execution/mod review evidence](../../../design_docs/development/evidence/ENEMY-SPELLCASTING-2026-12-09.md).
No additional effect or runtime scripting capability is implied.

## Periodic health

`regenerate-health` and `damage-health-over-time` use first-party providers
`magic.timed-regeneration` / `magic.timed-damage-over-time` 1.0.0. Both require
duration and magnitude, with all five ordinary delivery modes and supported
elements. `timed.json` supplies their replaceable family models; `timed_spells.json`
and `timed_costs.json` supply definitions, starter/enemy spells and ordinary costs.
PH grants Lesser Regeneration and Lingering Flame alongside its previous five
spells. The Shaman receives the corresponding self-heal and harmful projectile.

A periodic model adds `pulse: {"interval_units":1,"magnitude":"per-tick",
"defense":"retained"}`. Interval and duration independently use the selected
timing profile's units. `magnitude` also accepts `fixed`, retaining the initial
raw magnitude. Defense is admission-time retained percentage only in this slice;
recurring saves and other pools reject explicitly. Supported stacking policies
and clock alternatives use the existing timed interface, including independent
stacks, replacement, refresh, strongest suppression and explicit simulated freeze.
Add aliases by supplying matching effect definition, model and casting cost school;
consumers dispatch by provider/action, never by the shipped effect's ID or label.

Default positive N rounds apply initially and at N−1 following shared minute
boundaries, with no cleanup payload. Extension/refresh preserves phase and power,
without another initial payload. Suppressed sources age without missed-tick
backlog. Tick magnitude uses captured caster level, not later caster stats; no
new casting payment/practice or projectile/impact replay occurs for a pulse.
Native `magic-timed-native-v3` preserves current next phase and source context;
unsupported older timed payloads or changed required profiles reject before
replacement, without guessed migration or replay. See the
[periodic owner contract](../../../design_docs/development/MAGIC_PERIODIC_EFFECTS_CONTRACT.md).
