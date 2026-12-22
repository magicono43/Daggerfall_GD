**PH-08 / PH-16, 2026-12-20.** [Knight and Barbarian](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md)
use the finite short bow with eight guaranteed arrows plus any ordinary
loot ammunition. Their bows use archive 488 records 20–24. Spellsword's
476 spell frames do not grant a physical bow.

# Physical bows and enemy archers — IMP-041

**IMP-025 Increment 1.** An active arrow stores a local point in the
[current WORLD frame](../../main_project/scripts/world/ARRIVALS.md#current-frame).
Translate that point once with the actor capsules and collision. Keep
direction, payload, source and remaining interval. Unfinished release
or frozen impact must settle first. Presentation follows the translated
flight without a second release, cost, award or impact.

**2026-12-17.** A rendered view draws the shared shaft surface once in a
private 32 × 32 viewport at setup. Release it after drawing. The view uses
the published dimensions and tint only for real flights. Headless runs
skip the draw. See the [first-shot measurements](evidence/PH-COMBAT-MEDIA-2026-12-17.md).

**Live recovery, 2026-12-16.** A failed flight or impact holds simulation,
input and SAVE. [Retry](evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md)
continues the owner's retained flight index and impact phase. Success passes
the original interval to casting and later owners once. The shell cannot
resubmit ammunition, advance the same flight again or add elapsed time.

Authorized by the issued [handoff](handoffs/IMP-041-BOWS-ENEMY-ARCHERS-PROMPT.md).
Gameplay authority remains COMBAT-007/008/009/017, NPC-016, shared physical RULE
and the approved owner/lifetime decisions. The bounded implementation is delivered
for review; the [execution ledger](evidence/IMP-041-ARCHERY-2026-12-10.md) distinguishes
focused evidence, source inspection and remaining gates. No parent, PH row,
milestone or user acceptance follows.

## Owners and shared mechanics

COMBAT `player_attacks` owns admitted player input mode, draw/firing intent,
authored timing and captured cooldown. COMBAT `archery` owns prepared releases,
independent physical arrows and terminal impact coordination. ITEM `ammunition`
owns finite carried selection, unit splitting/consumption and recovery insertion.
NPC's existing `enemy_spells` coordinator selects one bow/spell/melee route;
its historical name does not create a second tactical owner. RULE/physical
settlement, CHAR intake/prevention/death, ITEM wear, qualified MAGIC phases,
NPC reactions and corpse custody remain their existing authorities.

`magic_contact_world` shares only current geometry/aim, initial-overlap and
sphere/capsule sweeps. Arrows use no spell receiver tickets, spell payment,
resistance, effect cast or MAGIC flight state. Arrow AV derives shafts/fletching
from current COMBAT projections and observes release/impact cues; it cannot fire.
Existing first-person classic bow frames and enemy ranged records are sampled
from owner time. Shared geometry has one context per arrow step/release rather
than one whole encounter graph per projectile.

## Definitions and compatibility

`combat.archery:profiles` / `archery-v1` uses ordinary add/replace/patch, enabled
package order, captured loose precedence, atomic publication and session content
locking. The stock profile declares compatible bow/ITEM ammo identities,
ordinary ammo priorities, complete captured timing, volley/partial policy,
flight geometry and visible shaft dimensions/color. Unsupported movement/contact
providers reject; this delivery does not advertise executable piercing, homing,
gravity, ricochet, generated supply, arbitrary coatings/charges or world pickups.
Required unsupported payload state fails explicitly instead of becoming stock.

Profile bounds are explicit: step 1 ms–1 s; draw 1–128 frames, ordered release
and finish within 256 frames; held timeout 1 ms–1 hour; 1–16 conserved units;
speed 0.01–1000 m/s; lifetime 1 ms–60 s; radius 0.001–0.5 m; offset 0–1 m.
Compatible bow IDs are unique/bounded, ammo priorities are integral 0–1,000,000,
and shaft dimensions/color validate. A patch replaces each supplied map as a
whole; it does not implicitly merge individual ammo, visual or source-map keys.

Custom ammo uses actual ITEM template/material/body/style/dye/property contracts.
An ammo template with an explicit nonempty compatible material inventory uses
the existing material value/weight/condition formulas. An empty inventory retains
ordinary neutral arrows. These material properties are preserved by flight and
recovery; they do not invent an additional ammo damage formula. Physical bow
weapon definitions remain in `combat.physical`, using the shared numeric stages.

NPC archetypes name their archery profile and existing tactical profile. Stock
tactics choose bow, ranged spell, close, self, then melee. Exact bow odds are
1/32 per 62.5 ms of otherwise eligible time; spells remain 1/40. Failed selected
start odds settle that opportunity. Own finite inventory, fresh accepted visual
observation, strict 6 < distance < 51.2 metres and yaw < 22.5 degrees qualify
selection/release. Bounded Enhanced AI lead and visible-ally clearance reuse the
existing coordinator. For a moving bow target the current lane must reach
that target. Test the predicted lane only to the calculated intercept.
An intervening visible actor vetoes the shot. For a solid obstruction
try half the predicted displacement once, then the clear current lane.
Never extend a prediction beyond the intercept to qualify the shot.
A released arrow uses actual blockers, including allies. See the
[lateral movement course](evidence/PH-HUMAN-ATTACKS-AND-AUDIO-2026-12-15.md).
NPC animation wind-up/recovery uses COMBAT-015's captured enemy profile and
permanent/live Speed scaling; no player cooldown, fatigue or practice is imported.

### Arrow view preparation, 2026-12-15

The AV view binds one unshaded unit box independent of gameplay data. Its
resource lasts for the view lifetime. Each live flight supplies validated
dimensions and tint to its own shaft and fins. AV frees these nodes on removal
or retirement. No shot is spawned to prepare rendering. The existing released
trajectory and SAVE representation are unchanged. See [moving and stationary
comparisons](evidence/PH-PLAYTEST-FOLLOWUP-2026-12-15.md).

## Player ordering and release commitment

**PH-22, 2026-12-21.** A fresh player attack refused with `no_ammunition`
emits `combat.ammunition` once. Stock HUD resolves the matching `hud` text
key to “You have no arrows.” for a 1.5-second announcement. Keep drawn
intent under COMBAT-007-D10/D15. No attack, cost, practice or cooldown
starts. Holding through replenishment cannot retry. Last-arrow release,
loss after draw admission and NPC ammunition use their own outcomes.
See [input and localization checks](evidence/PH-22-ENCOUNTER-FEEDBACK-2026-12-21.md).

Stock settings expose independent press-to-fire and hold-and-release modes.
Logical input order is authoritative. A deliberate Attack release closes held
cancellation immediately. While Attack is still held, a fresh Activate normally
cancels the draw and consumes the input. Under COMBAT-007-D04 as amended on
December 19, MAGIC gets priority for a readied spell or active casting hands.
The existing MOVE-018 touch rules still apply. Then eligible simulation advances
draw, timeout and crossed release markers. A timeout at the full-draw cutoff
cancels. Game pause advances none of these clocks. Context, focus and device
loss cancel held draws without a deliberate release. Progressing press and
early-release sequences suspend and resume. Mode changes clear pending input
and cancel only held draws.

The [December 19 spellbook amendment](evidence/PH-SPELLBOOK-DRAW-2026-12-19.md)
to COMBAT-001-D13 treats direct entry into the pausing book as suspension.
MOVE detaches only the delivered Attack hold and tracks its real releases
until gameplay resumes. A held button preserves the existing draw. An
observed final release advances firing intent after the menu, still subject
to the spell pause below. A new UI press cannot rearm it. Other menus,
focus loss, affected device disconnect and retirement still cancel the hold.

[Casting during archery](evidence/PH-BOW-CASTING-2026-12-19.md) suspends the
bow's elapsed time, full-draw timer and release marker through the final hand
interval. Attack release may still end the hold. The retained intent progresses
on the next eligible interval after spell abort or recovery, without catch-up.
An existing cooldown, equipment preparation and released flights keep ticking.
Cooldown restricts weapon controls only. Forced cancellation and outstanding
release settlement retain their priority.

Baseline full draw is tick 3, release tick 5 and animation end tick 7 at 62.5 ms
per tick, independent of player Speed. Full-draw timeout is ten eligible seconds
after reaching tick 3. Default draw adds no bonus. Every admitted attack captures
RULE-015 cooldown, which starts at animation finish or immediately on cancel;
repeated callbacks cannot reset it. Recovery hides the bow while preserving drawn
intent. Admission checks ammo without reservation; release reselects current units.
No-ammo admission has no cooldown; no-ammo release cancels with captured cooldown
and no ammo, fatigue or practice. Fresh logical presses are required per attack.

Before consumption, COMBAT prepares complete offense, aim, source/policy, selected
units and offset contact. ITEM consumes each actual unit and assigns a distinct
spent-unit identity. COMBAT publishes that arrow once, then releases ITEM's
delivery. Successful player release pays one captured attack fatigue charge and
per-arrow Archery/Critical Strike practice through the existing CHAR accounting,
finishing depletion ordering before release acknowledgement. Technical failure
retains only the exact unfinished stages. It cannot restart the volley or refund
already published arrows. Native capture fences genuinely unfinished technical
release/impact work; airborne settled flight is saveable.

## Flight, contact and recovery

Stock native scale is one reference unit per Godot metre. Flight is straight,
gravity-free and nonhoming at 35 metres per eligible second for eight eligible
seconds. The 0.015 m swept radius and 0.15 m checked forward offset are explicit
project geometry choices. Origin-to-offset contact still consumes the successful
shot. Release-interval flights begin subsequent eligible travel; there is no
load-time or pause catch-up. A step clips to remaining lifetime and tests that
whole segment before expiry, so terminal endpoint contact wins an expiry tie.

The current native physics snapshot supplies world/door solids; analytic capsules
use current MOVE poses. Arrow stepping follows player/enemy commitment and
precedes NPC movement. This is a declared discrete observation order, not a claim
of continuous relative-motion collision. World wins effective 1e-6 segment-fraction
ties, then sorted stable actor identity. Shooter and other projectiles are ignored.
Unready geometry enters recovery, never empty-space travel. The first blocker
stops a stock arrow even on miss, immunity or zero loss.

At release, captured offense includes CHAR attributes/skills, health/adrenaline,
Strength primitive, level/race/expertise/group modifiers, original model and bow
definition/material/source identity. Target classifications, protection, attributes,
skills, health/prevention and facing are current at impact. Numeric hit/part/damage
rolls occur at impact through shared physical RULE; release is not a pre-rolled
target hit. Source loss cannot recall flight or mutate a replacement weapon.
An original still-carried bow uses its current ITEM condition revision for wear;
an absent original has an explicit no-source-mutation outcome. Required qualified
MAGIC phases retain their real owner and release contract.

The source header supplied to hooks/feedback carries the same release-time
condition and item/equipment revisions as captured physical offense. It does not
reuse potentially older admission condition. The original producer request stays
unchanged for exact release acknowledgement.

A contacted living combat actor receives at most one matching nonsummoned unit
before physical damage. Actual ensuing death therefore transfers that same unit
through existing corpse custody, without a second insertion. Miss/zero contact
still qualifies. Summoned, scenery, existing-dead and expiry outcomes lose the
arrow; no valid receiving custody is distinct from technical transfer failure.
The complete spent ITEM type/material/condition/appearance/persistent state is
preserved; unsupported payload execution cannot silently replenish poison/charges.
Summoned flight uses its captured projectile lifetime independently of former
inventory expiry, and remains nonrecoverable.

The current terminal cue exposes recovery, no receiving custody, summoned loss
or nonliving contact for diagnostics. That projection expires with delivery;
it is not a retained outcome log. The old controlled bow setup seam likewise
keeps only its one current setup until cooldown expiry, rather than accumulating
completed restore receipts; ordinary gameplay cannot invoke that seam.

## Current state, release conditions and native SAVE

| Owner / record | Purpose and required consumers | Release condition |
| --- | --- | --- |
| Player active bow | Captured input/profile/source, held/firing intent and animation | Cancel/animation end after required release work completes |
| Player cooldown | Current captured remaining recovery; input, AV, SAVE | Eligible remaining time reaches zero |
| Player displaced-item recovery | Preserve useful preparation displaced by load hand reconciliation; ITEM/COMBAT/SAVE | Expiry, item removal or transfer into a later equipment preparation |
| COMBAT release | Prepared units/offense and successful per-arrow progress; ITEM and CHAR | Producer accepts settled release/accounting |
| COMBAT release sequence cursor | Allocate unique current projectile/release identities across native restoration, including restarted NPC intervals | Scope retirement; SAVE preserves this scalar, without completed receipts |
| ITEM ammunition deliveries | Exact consumed/recovered result awaiting COMBAT | COMBAT accepts that result; no completed receipt remains |
| Physical arrow | Current pose/direction, lifetime, original offense/source and spent payload; collision/AV/SAVE | First terminal contact, expiry or different-location retirement |
| Frozen impact | Actual recipient and outstanding recovery/physical phases | ITEM/physical owners release and COMBAT consumes the result |
| NPC bow intent | Retained target/source/timing and exclusive wind-up/animation | Cancellation, completion or actor/scope retirement; load cancels it |
| Recovered unit | Actual possession/custody for gameplay and SAVE | Ordinary ITEM possession lifetime |

Required `base/arrows` / `physical-arrows-native-v1` stores current airborne facts.
Its release cursor cannot be lower than any saved arrow ordinal. NPC opportunity
intervals are not durable projectile identities. No previous release tree is kept.
`player-attacks-native-v3` retains hand/preparation, current cooldown and displaced
recovery. NPC's existing cadence participant remains current fractional phase,
without old decisions/rolls/draw flags. Reconstruction hydrates behind world/
actor/collision coverage, resumes only with fresh eligible time, and emits no new
release/cost/practice/recovery. There is no old-save migration or action history.

ITEM validates saved authored/left-hand bow arrangements independently of the
current application preference. Pure preflight computes any supported adjustment;
covered derived completion moves the bow to its current-policy hand, unequips a
conflicting possession into the same inventory, moves existing bow recovery and
preserves displaced item recovery. No identity, condition, item, cost or application
preference is overwritten. The selected hand follows the moved bow. Ambiguous
required mod layouts fail before replacement. A successful load reports adjustment.

Different-location/session retirement releases remaining flight without refunds
or recovery; already committed consequences remain with their owners. Broader
location/rebase providers need their actual qualified boundary. Comprehensive
feature/project checkpoints, broader matrices and Windows exports remain deferred,
awaiting explicit user instruction and authorization.
