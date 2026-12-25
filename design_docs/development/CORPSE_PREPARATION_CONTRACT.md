**2026-12-23 · [Dungeon follow-up](evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).**
An actor may supply a `corpse_form.winged_variant` key pointing to
an image in the selected corpse policy's variant map. NPC reads the
completed wing state before retiring movement. Capture the selected
variant once in the existing death source. A death before completion
retains the ordinary variant. Native links check the selected key against
the retained archetype. The placement, access and custody rules continue
unchanged.

**December 22, 2026, COMBAT-021-D09.** The [lift repair](evidence/PH-MOVING-REMAINS-2026-12-22.md)
extends the earlier static-only boundary for dry ground and flying enemies.
MOVE selects the actual first eligible supporting contact at death, before
deferred work. Test the profile's full volume and bounded drop or signed
separation from the intersecting deck. Preserve the captured horizontal
point and require an upward, slope-valid support. A failed selected landing
stays with its death for local recovery. Retry sweeps from the original
death position to the first landing, then through any intervening vertical
travel. An uncleared ledge still blocks settlement. Release that candidate
on qualified placement. Subsequent checks use the committed member pose
and original local point. Travel is independent of the initial drop.
A settled nonblocking body can be under the rider on native restore.

COMBAT owns one current attachment per supported death. Its live member
index and signal binding drive the existing AV node, MOVE target, access
and detector projections. Revalidate old hits after motion. ITEM retains
the original destination and identities through preparation, retry and
looting, including equipment and recovered ammunition. No transfer, grant,
cleanup or AV death event is issued by motion. Release the index and
subscription at visit or session retirement. A refused departure preserves
them. Other support and unresolved obligation limits still apply.

**December 22, 2026, [departure presentation repair](evidence/PH-MOVING-REMAINS-2026-12-22.md#exterior-corpse-visuals).**
When COMBAT removes a current death association it emits `remains_released`
with its actor and corpse IDs. AV immediately frees that pair's scene
root and drops the corpse's local notification flag. The camera and
session can survive the visit. A refused departure keeps the same marker.
The signal carries no loot, ownership or SAVE changes.

**PH-08 / PH-14, 2026-12-21.** See the [weapon poison evidence](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).
An ordinary weapon transfers with its current optional coating. Death
neither assigns nor spends poison. ITEM blocks conflicting mutations
during exposure delivery. An already spent weapon stays uncoated. MAGIC
can retain caster attribution independently of the corpse.

**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** The same
assigned units pass from equipped or carried NPC inventory to corpse,
then through checked remote Grab, Read or direct Equip. A death never
runs the matrix. Source-linked equipment effects end through the equipment
participant. Unknown item knowledge remains hidden. Quest and unrecognized
binding guards still apply.

**Current P4 extension, 2026-12-02:** See the [ordinary custody contract](M2_CUSTODY_PERSISTENCE_CONTRACT.md) and [execution/deferred ledger](evidence/M2-PLAYABLE-P4-2026-12-02.md). The issued assignment extends the actual encounter through ordinary possessions, corpse retrieval and settled native custody. Fulfilled assignment/transfer/interaction delivery is released; current source/death/items/custody remain. Current registrations are ITEM `item-state-v2`, NPC `npc-native-v2`, corpse `corpse-native-v2`, interaction `interaction-native-v2`; CHAR v4/MOVE v3/combat v2 and equipment component `item-native-v1` remain. No old-save migration, required-owner substitute, P4/M2 acceptance or comprehensive/export permission is implied. Older unsupported/history/version statements describe their recorded scopes.

**Current lifetime / P4 implementation rule, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [P4 assignment](handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). Existing loot/corpse/retrieval implementations contain legacy completed processing records; they are not templates to preserve. P4 must release fulfilled assignment/cleanup/transfer/follow-up work and corresponding indexes in the paths it activates, retaining only actual current death/custody/items, minimal once-assigned source facts (including empty loot), and genuinely unfinished work. Schema breaks are allowed; old-save/history-course compatibility is not required. This documentation change implements none of that runtime cleanup by itself.

**Death-fact representation refinement, 2026-12-02:** After required intake
delivery, CHAR's `lethal-state-v2` retains the confirmed death identity and small
attribution/revision fact. CORE/NPC/corpse consumers still validate that current
fact; source evaluation/roll/receipt histories are no longer required. This changes
bookkeeping, not corpse/loot commitment rules, and does not qualify P4 native
post-defeat custody continuation. See the
[current contract](COMBAT_IMPACT_STATE_CONTRACT.md) and
[targeted evidence](evidence/COMBAT-IMPACT-SIMPLIFICATION-2026-12-02.md).

**M2 P3 integration, 2026-12-02:** The issued encounter assignment extends the same owners with checked covered fresh construction, real bounded fact composition, populated native AI/body histories and runtime rebinding. Legacy P2 walking capability remains distinct. See [the encounter contract](M2_ENCOUNTER_PERSISTENCE_CONTRACT.md) and [execution evidence](evidence/M2-PLAYABLE-P3-2026-12-02.md) for supported phases, actual checks and limits. Prior component acceptances remain intact; P3 user acceptance, P4/P5, M3 and IMP-024/M2 joint gates remain open. Comprehensive checks and exports await explicit scope authorization. Earlier idle-only/native-pending descriptions retain their historical scope.

# Corpse preparation — IMP-021 Increment 2

## Physical target follow-up, 2026-12-20

The optional `combat.corpses:profiles` field `target_center_height` is
the query sphere centre in metres above the captured placement position
(0–1 m). It requires `target_radius` between the support radius and
0.6 m. For example, the Thief, Archer and Rogue use height 0.45 and radius
0.6 with the existing 0.9 m human billboard. A full replacement without the
field retains the floor box and its original maximum target radius of
0.5 m. Cosmetic art replacement alone cannot change targeting. MOVE uses
the same locked dimensions on rebind. See the [access checks](WORLD_RETRIEVAL_CONTRACT.md#dungeon-corpse-targeting-and-visible-loot-2026-12-20).

The original support sweep still uses the support radius, height and drop.
Confirmed death still moves the actor's current possessions exactly once.
No reward, retry record, permanent receipt or additional SAVE field is
created by acquiring a target.

**2026-12-08 audio refinement:** NPC's confirmed-defeat notification stops active
enemy cues before remains readiness. Pending/rebuilt death visuals cannot attach
a new creature scheduler. Body fall keeps its separate live ready-remains cue,
retry and silent native reconstruction rules. See
[focused evidence](evidence/PH-ENEMY-AUDIO-DOORS-2026-12-08.md).

**Stair remains/feedback follow-up, 2026-12-07:** Optional DATA `origin` is `sole`
or `actor-centre`; omission preserves prior ground-sole/flying-centre semantics.
The five supported slice policies explicitly select centre and a 16 m drop.
Live and native validation share this interpretation and use the captured actual
capsule height. Exact X/Z, first real static support and the full remains box
remain mandatory. CORPSE emits `remains_ready` once on the live false→ready
transition after required cleanup deliveries are released. AV consumes that
transition for optional body-fall feedback; successful retry, inspection and
native hydration do not emit another transition. No retained audio receipt,
history or SAVE field is added. See [focused evidence](evidence/PH-STAIRS-ENEMY-FEEDBACK-2026-12-07.md).

**PH-07/08 P2, 2026-12-07:** MOVE accepts confirmed dry flying source bodies in
ordinary preparation. Stock bat policy uses art 401/0, a small nonblocking remains
box and a replaceable 16 m maximum drop, matching DFU's downward search distance.
The project sweeps the full remains box at the actual death X/Z to first eligible
static support; the flying search starts at the captured actor centre, as in DFU,
so an inferred capsule sole inside floor skin is not a false remains origin.
Walls, steep/absent support, voids and unavailable geometry retain
recovery rather than creating a floor or moving laterally. Living collision retires
once after death pose capture. Existing assigned possessions, current death/corpse
identity, container, equipment cleanup and recovery work retain their original
owners and release rules. Empty bat possessions are an ordinary ready outcome.
The [focused source trace](evidence/PH-07-P2-DFU-TRACE-2026-12-07.md) records the
source and intentional full-volume difference.

**IMP-023 Increment 2:** The [native owner contract](SAVE_NATIVE_OWNER_CONTRACT.md)
retains confirmed death, original remains/container identity, performed cleanup,
contents state and static support. CHAR/NPC/ITEM links must agree. Hydration never
confirms death or resumes grants/cleanup; MOVE validates real support separately.
Unfinished QUEST/late-grant work and unsupported support modes remain explicit gates.

**Increment-3 extension, 2026-11-30:** The [retrieval contract](WORLD_RETRIEVAL_CONTRACT.md)
now supplies MOVE's separate nonblocking target Areas and checked access leases.
Ready `access()` returns narrow container metadata; it grants no ITEM mutation
authority. Pending remains still reject finalized access. `target_status()` and
ITEM's checked entry-count projection avoid copying histories for point checks.
Empty markers and the existing safe-save gate remain. Older future-Increment-3
wording below records the accepted Increment-2 delivery boundary.

**Implemented, targeted-verified and [user-accepted](evidence/IMP-021-INCREMENT-2-ACCEPTANCE-2026-11-30.md), 2026-11-30.** The accepted scope and later gates below remain binding.

This contribution separates confirmed death, retained preparation/recovery and
ready publication. It does not authorize targeting, inspection access or player
retrieval (Increment 3), real quest scripts (IMP-029), legal incidents (IMP-043),
native room reconstruction (IMP-023), parent acceptance or M2.

## Owners and death capture

CORE composes `corpses` alongside actual CHAR, COMBAT, NPC and ITEM services.
CHAR's retained terminal fact is the only death authority. NPC captures the
actual current MOVE pose, layout ticket, content identity, construction source,
inventory and explicit preparation policy synchronously at confirmed defeat,
before observers can retire representations. The actor/death/session key retains
one corpse identity. A duplicate reconciles that association; changed events or
obsolete sessions reject. No death/preparation/query API calls loot assignment.

NPC sensing/attack death consumers remain authoritative for removing only that
actor's threat and stopping attacks. MOVE disables the captured dead body's
blocking layers. Scene representation retirement does not dispose of possessions
or the retained death association. Session retirement still ends session-only
retention; it is not a native SAVE implementation.

## Policies and placement

`combat.corpses:profiles` / `corpse-preparation-v1` is an ordinary DATA adapter:
add, whole-resource replace, record patch, deterministic validation, attribution,
typed image references, captured loose precedence and locked publication apply.
An archetype's optional `corpse` reference selects a policy explicitly. Omission
retains required-policy recovery; it never silently declares an actor non-quest.
The shipped course archetypes explicitly select `rat` or `human`, each with an empty work
list declaring an ordinary non-quest source. `ordinary` is the explicit generic policy.

Policies declare art, female override, body-variant map, the supported native
generic fallback, metre collision dimensions, bounded downward search, slope,
ordered work and retained cleanup. Radius is 0.05–0.5 m, height 0.02–0.25 m,
drop 0.02–16 m and slope 0–55 degrees. The eight stock dungeon profiles
use 55 degrees from 2026-12-15. This includes first contact at the junction
of two classic bevels with an upward normal component of 1/√3 (54.736°).
The ordinary fallback retains 45 degrees. These project-authored support
limits are independent of walking slopes. No classic bytes change.

MOVE keeps the exact captured horizontal position and performs a full-volume
box clearance and bounded downward sweep in the original ready physics space.
It checks the declared dry environment and support normal. There is no lateral
safe-point search, barrier crossing or player's-later-scene fallback. Unsupported
water, flying, moving support, missing geometry/support and obstruction retain
inventory and the prepared association. Actual moving-platform attachment,
streaming/rebase and broader mode providers remain gated.

## ITEM boundary and recovery

The coordinator is not a possession registry. Requests/receipts live only through
their unfinished stages and required delivery; ITEM retains all units, collections, equipment and custody.
Confirmed death permits a narrow destination context with no generation, copy,
capacity or grant rights. NPC's existing post-spawn mutation restriction remains;
only the coordinator's exact currently issued death request is admitted.

Prepare placement and required original work, create the destination, perform
checked ordinary unequipping, then transfer each complete entry with `no_stack`.
Existing collection admission, condition, expiry, state, protected/removal and
power checks remain in force. No generic forced-removal override is added.
Ordinary source cleanup has explicit zero live equip timing because the actor is
already dead; CHAR still acknowledges removal of its source protection. Required
MAGIC/curse/protected/expiry integrations cannot be replaced by that participant.

Requests and committed receipts are retained before later stages. A lost equipment
acknowledgment retries the captured request even after bindings were committed.
Committed transfers keep exclusive destination custody. Retry resumes remaining
entries without allocating clones, rerolling assigned loot or replaying strike,
break, charge, poison or summoned-lifetime callbacks. Empty assignments still
create a retained ready empty marker. Readiness waits for all required stages;
pending contents are never presented as finalized loot. Access remains explicitly
gated even when ready until Increment 3 supplies its owner validation.

## Required work and additions

The explicit ordered policy work list has at most eight stable phases. First
injury must precede killed when both are declared. Each explicit resume attempts
only unfinished phases once and retains completed acknowledgments. There is no
background script polling, arbitrary timeout or repeated entire death script.
Missing, rejected or lost required acknowledgments retain pending recovery while
the actor stays dead. A phase acknowledges the exact death/phase packet and a
committed owner result. For controlled work the candidate must confirm the
exact packet and receipt through `corpse_committed`. This test participant
supplies no quest interpreter, kill credit or reward.

Original required additions precede first readiness. Later grants resolve
the same actor and corpse with a separate resource identity. Controlled
route inspection never grants or copies possessions. For production see
[bound handoff](#imp-029-bound-handoff) and [physical arrow recovery](PHYSICAL_ARCHERY_CONTRACT.md).
One eligible spent arrow enters enemy custody before damage. Summoned
arrows cannot be recovered.

## Presentation, cleanup and persistence

AV realizes the selected validated art or an honest generic native remains mound,
with readable pending/ready/empty/recovery labels. It creates no collider, target,
possession or gameplay draw. Marker targeting remains Increment 3. The baseline includes explicitly mapped DFU Rat (`TEXTURE.401`, record 1) and
Knight/City Watch (`TEXTURE.380`, record 1) corpse images, plus the neutral generic
policy. The header-only authoring tool pins source and DFU mapping hashes; external
classic pixels remain Bethesda content and are not bundled. Explicit gender/body
variant inputs come from optional `corpse_form`, never inferred from a label.
Cosmetic selected-image failure uses the generic fallback.

Immediate lethal feedback and the [current body-fall sound](FIRST_PERSON_FEEDBACK_CONTRACT.md)
remain independent of the optional HUD notice. The 2026-12-16 revision to
COMBAT-020-D11 defaults **Enemy death messages** off. Explicit saved values of
`combat/death_text` still win. A successful live finalization gets one chance
to notify, subject to the setting, camera frustum and unobstructed line of sight.
A skipped observation never becomes a delayed announcement when the setting,
view or scene changes. Manual recovery retains its separate readiness feedback.

For visible deaths, UI resolves the public `npc.archetypes` record's
`public_name` through the same NPC projection as inspection. The localized
`text.catalogs` collection `recovery` supplies `play.enemy_death` with the
literal `{name:string:plain}` token. Replace that row with e.g.
`Defeated {name:string:plain}!` to change the wording. Replace
`play.enemy_unknown` (no tokens) for an unnamed enemy. Names are never
evaluated as formatting. The HUD's existing `interaction.remains_ready`
route remains configurable and uses distinct actor contexts so two quick
kills cannot collapse into the first enemy's name. No internal identifier
appears in the displayed sentence. See the [focused evidence](evidence/PH-GALLERY-AND-DEATH-MESSAGES-2026-12-16.md).

Empty markers, pending work and remaining contents are retained. Scene unload or
quest completion alone authorizes no disposal. Reset/content-disposition providers
remain unavailable; no despawn timer or implicit cleanup policy is invented.

Current corpse identity, death/source/location, policy/placement, ready/empty
state and actual required later-grant associations are persistence obligations.
Exact cleanup/transfer work is temporary until fulfilled; completed processing
trees are not SAVE requirements. ITEM capture explicitly rejects retained corpse state
until NPC/equipment/multi-owner reconstruction is delivered. Existing equipment,
condition, preflight and restored-equipped-state gates are preserved; no partial
round trip is labelled native restoration. Comprehensive verification and Windows
exports remain deferred, awaiting explicit user instruction and authorization.

## PH-07 P1 current source association, 2026-12-06

NPC native v3/current residents replace historical completed construction records
as the source of corpse body, archetype, original inventory and equipment-layout
identity. Confirmed death still owns the sole transfer into corpse custody. A
ready corpse retains its current death/source/container/placement association and
contents; completed unequip/transfer requests and callbacks are released. Original
NPC inventory bindings remain empty where needed for exact native cross-links.
See [population ownership/SAVE boundaries](DUNGEON_POPULATION_CONTRACT.md) and
[per-type contact/retrieval evidence](evidence/PH-07-P1-2026-12-06.md). This adds no
quest/special-loot collaborator or full reset acceptance.
## Recoverable remains in play, 2026-12-15

A failed or pending required preparation prevents inspection and native capture
until settled. It does not itself acquire a simulation hold. In live play the
HUD briefly announces the problem. Diagnostics retain the reason and the real
Escape menu offers retry on the current association. Closing the menu releases
only its own input, cursor and simulation gates. Technical settlement holds
still block play. See [corner and retry evidence](evidence/PH-PLAYTEST-FOLLOWUP-2026-12-15.md).

## Playtest recovery diagnostics, 2026-12-06

**2026-12-07 screenshot/recovery follow-up:** Normal `death-confirmed` work is
deferred and must not by itself expose a failure/retry view. The new read-only
`recovery_preparations(scope)` projection lists actual `failed-with-recovery` and
`pending-required-work` associations only. The shell consumes this projection
and refreshes on corpse changes through a direct callable (no shell/core closure
cycle). `pending_preparations` retains every unfinished association for SAVE and
readiness consumers. Genuine failures remain visible/retriable; no loot, custody,
death or placement fact is discarded. Empty ready remains produce ordinary empty
retrieval feedback. The actual source-skeleton zero-loot/failure-retry course and
limits of the original screenshot diagnosis are in the
[focused evidence](evidence/PH-LEAN-PURSUIT-2026-12-07.md). No native schema changes.

A changed current corpse-preparation recovery reason emits a CORE diagnostic;
player/enemy attack recovery also logs its actual hold message before pausing.
No completed-message receipt/history or native field is introduced. The user's
unidentified skeletal-warrior message remains unreproduced; these diagnostics
make recurrence observable. See [evidence](evidence/PH-PLAYTEST-FEEDBACK-2026-12-06.md).

## IMP-029 bound handoff

The session composition binds its own QUEST runtime. Manifest claims and
the controlled `corpse-work-v1` participant cannot supply a live binding.
NPC commits the actor index before availability. CHAR's dead key joins
either the exact lethal result or its compact v2 fact, preserving attribution
and original revision. COMBAT captures the pose, support and association
before retirement notifications. NPC removes only this actor from active
combat. Neither listeners nor optional text acknowledge a kill.

A bound actor requires first injury, killed and original items, in that
order. The same ordered subset in explicit policy work is coalesced.
Unsupported phases fail capability admission. Empty work on an unbound
actor has no QUEST dispatch. ITEM creates a private destination on the
bound path. A phase advances only on an exact current request and a
matching committed owner fact. The identity includes session, character,
content ticket, binding key, role, actor, event, attribution, corpse,
phase and preparation revision. The sealed unit remains in custody
through a lost response. A later retry checks the original fact. Existing
checked equipment cleanup, no-stack transfer and final support checks
still precede one ready publication.

A synchronous refusal enters recovery immediately. A busy live owner may
defer once per preparation. COMBAT arms one **five-second unscaled**
SceneTree alarm that also runs during pause. One deferred wake rechecks
the provider, scope, corpse and revision. A matching owner wake can only
resume the outstanding phase. Missing progress by timeout or a second
pending response exposes recovery. The failure-only test seam can hold
the reply and reduce the duration. No per-tick scan or repeated automatic
retry. Retiring the session drops the alarm index and invalidates any
late wake. The existing pause control captures one failed actor, corpse
and revision. It runs synchronously even under pause and cannot retry
another failure. Ordinary pending work stays outside this menu. All
unfinished preparations block departure and SAVE.

See [QUEST lifetime and controlled reconstruction](../../main_project/scripts/quest/EXECUTION.md#death-and-ending)
and [the author grammar](../../main_project/scripts/quest/DEFINITIONS.md#bound-death-rules).
