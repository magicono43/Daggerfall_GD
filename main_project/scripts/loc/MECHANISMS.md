# Nonmagical door owner — IMP-042 D1

## Generated classic dungeon actions, 2026-12-23

[DungeonProgram](../data/dungeon_program.gd) builds a bounded source graph
for the selected visit. A complete `loc.mechanisms` declaration remains a
replacement. [DungeonActions](dungeon_actions.gd) binds model bodies and flat
areas to the same placement/record identities as doors. It receives only
admitted MOVE interactions, COMBAT strikes, or MOVE contacts on a live
layout. A linked successor has a different cause from a direct click.
A riddle delays the successor until its own accepted reply. A pure source
motion group still uses the original MOVE contract. Special linked-only
leaves use door clearance without ordinary lock, bash, pick or spell access.
The contact index includes full translation paths and conservative hinge
sweeps in layout space. MOVE checks the current shape in world space.
For generated layouts, [block contact groups](../../content/scenarios/DUNGEON_CROSSINGS.md#trapdoor-and-frame-contacts)
expand into explicit `sweep_contacts` under the same source guards as
authored panels. Only qualified rotation and fixed scenery pairs can
use this rule. Restore repeats the binding checks.

A non-door occurrence may check a QUEST flag through `when`. Check
every condition up to the next riddle before committing the segment.
Successful answers release the next segment against current QUEST state.
No trigger stores a history. Visit-local remaining delays include the
DFU zero-vector wait for an unrecognized motion axis. Preserve raw
parameters, target and diagnostic readiness alongside any qualified
TRP or mod resolution. The layout exposes `reference_actions` for silent
dialogue, componentless locks and zero-vector motions. This inventory
is independent of unknown opcodes, which never execute or dispatch links.

WORLD commits the destination before LOC can learn a directed route.
QUEST owns the classic story flag beyond this visit. Ordinary action
readiness and charges end with the visit. See the
[mod examples](../../content/scenarios/DUNGEON_CROSSINGS.md#action-overrides),
[save boundaries](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#generated-dungeon-visits)
and [verification](../../../design_docs/development/evidence/M3-DUNGEON-MECHANICS-2026-12-23.md).
The earlier scopes below still apply to authored mechanisms.

**December 22, 2026.** LOC-016-D04 scopes the earlier NPC obstruction
paragraphs below. See the [repair evidence and examples](../../../design_docs/development/evidence/PH-MOVING-REMAINS-2026-12-22.md).
A source assembly resolves one `move.mechanism/policy` for all its members.
Stock motion passes through bound enemies. The ordinary door profile's
`panel_enemy_obstruction` applies only to non-door panels, inheriting
the assembly choice by default. Occupied ordinary closures still wait
indefinitely with the leaf on layer zero. An open or moving ordinary door
also requires zero. Other committed required members require layer one.
Match the exact shape, placement, server pose, body and space of the staged
or active layout. A motion tick flushes the final leaf transform before
same-tick registration. Missing solids remain a failure.

LOC exposes upward contacts on qualified vertical source meshes as
`source-lift-v1`. The visit and placed member identity, guarded definition
and current frame must agree. Rotation controls and ordinary doors do not
qualify. LOC publishes changed support frames after all simultaneous poses
are committed. COMBAT holds the affected markers until visit retirement.

## Current mechanism plan and clocks · December 12, 2026

See [continuation evidence](../../../design_docs/development/evidence/DUNGEON-MECHANISMS-CONTINUATION-2026-12-12.md).
The DATA plan derives bounded directed paths, dispatch phases, physical assemblies,
allowed paired contacts and stable support keys. Live LOC and native preflight
use the same pure builder, input guards and definition fingerprints. Preflight
resolves the locked layout, classic records, resources and transforms independently.
Each incarnation owns its derived plan until retirement. No plan enters SAVE.

An exclusive linked-only follower with matching synchronous vertical translation
has the same displacement as its drive. Only that rigid relationship permits
internal contact. A rotating control, shared target or independently triggered
peer keeps its own collision. Every dispatched source in one active chain
waits on the same eligible clock, preserving the existing obstruction semantics.
Other controls can reach the same drive, with their own toggle endpoints. A
second command sharing a busy path is rejected. Completion waits for the actual
endpoint. The LOC tick schedules only current doors, panels, pending blocking
and pending practice. Source completion dispatch runs at LOC's checked MOVE
commit or while recovering that dispatch. The chain is released when all
motion and required links settle. Pending acknowledgements gate capture.

Geometry revision is local to the current runtime. A new incarnation, hydration,
pose change, solid layer transition or shape invalidation retires unfinished
map work. Locks, activation and blockage use separate owner state. An identical
wait keeps its pose and target revision while MOVE still checks clearance and
advances its acknowledgement cursor. Native capture freshness includes that
cursor. LOC hydrates before placement and repopulates pending closure checks.
`mechanisms-native-v2` and `movement-native-v6` retain their prior fields.

LOC supplies inspect for all physical targets, activate for directly triggered
controls and doors, and pick, bash, Open and Lock only for ordinary doors.
MOVE rechecks the capability list, category, definition, ticket, incarnation,
revision, reach and sight, and WORLD rechecks access. Non-door mechanisms share
the existing DATA door reach. Prepared powers remain with MAGIC.

### Keyed layout patches

Use a normal `loc.mechanisms` patch to `layouts`. For example, one entry
can supply this value for `privateers-hold`.

```json
{
  "secret_edits": {
    "placement-00001/record-00301": {"motion": {"label": "Lift control"}},
    "placement-00001/record-00231": {"label": "Library control"}
  }
}
```

Keys must already exist. Motion fields merge one level deep. Other fields
replace their whole value. A non-motion label controls inspection. Whole
`secrets` arrays remain supported separately. Mixing both forms in one patch
fails. Original array order and record identity survive keyed edits. The
normal package order and captured loose precedence decide same-field winners.
The registry retains leaf provenance under `secrets/<key>/<field>` or
`secrets/<key>/motion/<field>`. A whole-array replacement clears prior leaf
winners. Effective whole records, graph references, policies, sounds and source
bindings still require validation. The layout lock and native compatibility
use resolved values. No change to raw actions, exceptional axes or audio IDs.

## Current idle source proof — 2026-12-11

The stock source bridge can prove an entire group idle during a current MOVE
prepare call: no motion, chain, proposal or acknowledgement work, unchanged scene/
native poses and pristine collider incarnation, and no current/nearby player
support. MOVE then prepares no motion operation; actual source triangles remain
solid. Motion, attachment, nearby contact or failed proof uses the full protocol
immediately. Pending commit/reconstruction cannot use the shortcut. Derived
bridges remain conservative unless they explicitly provide their own complete
proof. No proof survives the call or enters SAVE. See
[focused native/owner evidence](../../../design_docs/development/evidence/PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md).

## Current activation query preparation — 2026-12-11

Stock mechanism liveness uses LOC's `activation_scope(ticket)` point read rather
than copying the complete entry/readiness packet. Every call resolves the same
current layout view; prepared-only, stale or retired geometry supplies no active
scope. The result lasts only for the current invocation. Custom assembly
readiness remains authoritative unless the provider explicitly opts into the
pure query contract. Door state, graph dispatch, motion and native formats are
unchanged. See [focused evidence](../../../design_docs/development/evidence/PH-SYSTEM-PERFORMANCE-2026-12-11.md).

## PH throne/lift extension — targeted-verified, 2026-12-10

The [issued bounded assignment](../../../design_docs/development/handoffs/IMP-042-PH-THRONE-LIFT-PROMPT.md)
adds guarded rotation/vertical-translation declarations to `loc.mechanisms`.
Current execution evidence and unclosed checks live in the
[lift ledger](../../../design_docs/development/evidence/IMP-042-PH-THRONE-LIFT-2026-12-10.md).
The dated D1 boundaries below describe that earlier delivery.

Fresh ordinary Explore initializes the three source nodes at their authored
lower/start poses with no outstanding dispatch. Visit retirement releases their
runtime bindings. Native load inside restores the saved current visit.
[PH-21](../../../design_docs/development/evidence/PH-21-CROSSING.md)
requires settled, stationary mechanisms before departure. LOC keeps the
outgoing visit's native facts while dormant and releases the scene.
Outside native validation checks the original definition and visit without
starting an indoor scene or dispatch. Failed return preserves these facts.
Successful return binds fresh doors, locks, failed-pick state, linked
mechanisms and lift, then releases the dormant facts.

LOC validates the entire required graph before admitting an activation. Paths
are indexed once per layout incarnation, limited to 64 nodes, and reject missing
links and unscheduled cycles. Activation links dispatch successors before starting
the source, following the inspected DFU mapping. Explicit completion links wait
for an actual endpoint. Active chains retain only their members, outstanding
completion sources and current eligible progress clock; they disappear after
motion and required dispatch finish. Chain-wide busy input cannot queue toggles.
An already committed prefix survives required-path failure; acknowledgement
recovery finishes dispatch without repeating elapsed travel.

`move/source_mechanisms.gd` is the scoped RefCounted bridge to MOVE's one player
coordinator. LOC retains authoritative node poses, directions, progress and
obstruction. Its old independent physics loop skips these admitted source nodes.
The bridge prepares read-only candidates and commits only through the actual
coordinator, including standing, airborne and climbing intervals. Qualified rigid followers move together. Independent placed
components have independent obstruction and progress. Original mesh collision and target children follow the same
pose. The bridge cannot write the player transform or release CORE holds.

The qualified policy is actual source-mesh carry/push with last-valid-pose waiting
and no lethal mode. It does not replace the throne with an enclosing collision
box, remove shaft collision, infer an elevator/model-name exception, or enable
unsupported source crush hazards. Static and rigid solids obstruct motion. With `block`, enemy solids do too.
The coordinated player's collision-valid carry/push is handled separately.
Translation uses continuous solid sweeps of cached convex primitives; local-axis
controls use bounded corner/angle probes and require proved rectangular geometry.
Player consequences use full-capsule sweeps and bounded interior probes. Other
translating source surfaces use small cached triangle prisms. Translation admits
no authored static-interpenetration exclusions; legacy bookshelf contacts remain
in their separately qualified owner. Query primitives never replace scene collision.
Actual collider resource, hierarchy, local transform, solid layer and synchronized
pose are attested against the incarnation. Geometry envelopes are finite (32 m,
256 triangles), translation is at most 2 m/s, and control corner speed at most
6.4 m/s. These are provider qualification limits, not configurable vanilla values.
The existing qualified upright-box hazard provider remains separate.

The blocking policy also reads `actor_placement.source_occupants`: a bounded spatial
projection of current upright capsules for this exact session/layout ticket.
Those poses may have committed earlier in the same interval while native space
still exposes an older NPC proxy. Prospective transforms query these capsules
against the original current source mesh, including bounded interior probes.
The projection is consumed synchronously and discarded; it never moves an NPC,
includes the separately coordinated player, or becomes a retained collision proof.

Source301 is the Direct lever;304 is the3×3 m slab and303 the throne. The stock
lower deck is0.9 m above its hall. Existing stock Forward climbing boards that
lip; the5.6 m lift travel and upper landing use the lift independently of
climbing/levitation. Authored raw transforms, parameters, addresses, identities
and resources remain unchanged. Resolved motion, labels and audio are replaceable
definitions guarded against changed source inputs. RDB sounds use **numeric SND
identities**, not physical ordinals: ID72→ordinal328 ratchet, ID42→ordinal40 grind.
`{classic_id:...}`, existing media references and explicit ordinal overrides are
distinct; integer0 is silence. Ordinary door sound profiles remain ordinal based.

The production DATA adapter receives the active classic archive service. Required
numeric sound IDs/ordinals must resolve to nonempty DAGGER.SND records before
publication, in addition to catalog validation of media targets/exports. The
lookup cache lasts only for that reference-validation call. Missing audio cannot
become a ready lift with a silently omitted cue.

`mechanisms-native-v2` retains each current source motion and blocked fact plus
only unfinished chain dispatch. `movement-native-v6` joins the effective provider,
policy, current sequence and stable relative support to the actual saved capsule
and physical history. LOC validates graph/resource/policy compatibility and
feasible progress before teardown; MOVE validates support identity, relative pose
and source support surfaces. Geometry hydrates before exact rider placement.
Omitting the attachment of a grounded source rider fails preflight. If actual
capture finds ambiguous source-versus-other support within the admitted contact
precision, it gates capture until support settles rather than publishing a state
whose later load would guess a support.
Runtime handles and AV bindings rebuild behind load holds; load emits no motion,
activation, sound, cost or practice. Idle bindings and supported ongoing travel
are saveable; uncertain commitments and compression recovery remain gated.

Rest and explicit calendar activities reject while mechanism work is moving or
waiting. Pause/focus/load holds freeze eligible motion without catch-up. A fresh
visit starts from authored state and retires old cursors and bindings.

| Current record | Owner and consumers | Release |
| --- | --- | --- |
| Validated graph, source/collision/policy guards and lookup indexes | DATA/LOC; activation, MOVE, AV and native compatibility | Locked content/layout incarnation retires |
| Pose, endpoint/direction, progress and blocked state | LOC; real geometry, queries, MOVE and SAVE | Replaced by current state, endpoint or visit retirement |
| Active chain clock and waiting completion sources | LOC; outstanding dispatch and SAVE | All member motion/dispatch settles |
| Relative support and useful point velocity | MOVE; carriage, takeoff and native SAVE | Actual support ends; only required detached air facts survive |
| One uncertain physical acknowledgement | MOVE/LOC; settle the committed slice/dispatch | Acknowledgement succeeds or scope retires |
| Collider/target/audio bindings and query primitives | MOVE/AV; current physics, targeting and playback | Incarnation/voice retirement |
| Native preflight support geometry | LOC/SAVE; validate the exact retained candidate and joins | Candidate changes, content changes or reconstruction links finish |

No activation collection, completed dispatch tree or travel journal is created.
Targeted verification is ongoing; comprehensive/export and parent/PH acceptance
gates remain deferred or open as recorded in the ledger.

The D1 assignment authorizes this bounded LOC, MOVE, RULE, CHAR, COMBAT and native
SAVE integration; it does not accept IMP-042. Execution and readiness limits are
recorded in [the D1 ledger](../../../design_docs/development/evidence/IMP-042-D1-2026-12-03.md).

`mechanisms.gd` belongs to one prepared/active LOC layout incarnation. Preparation
resolves the `loc.mechanisms` DATA layout admission and profile, validates required
selected links, and binds each independent source record to its own geometry.
Preparation never changes the outgoing owner. Publication and retirement follow
the existing dungeon assembler. No PH name is tested inside the domain owner.

Current player requests arrive through MOVE's scoped target registration and
WORLD's actual access projection. The target includes layout ticket, stable key,
collider incarnation, immutable definition fingerprint and current owner revision.
The synchronous owner call must match MOVE's active request. COMBAT environmental
requests must match its actual in-flight contact after committed swing cost.
Neither interface accepts an unrestricted open command or a supplied success flag.

Ordinary moving/open doors have no blocking layer. Their separate query Area
retains a source-local collision-bounds target. Interaction and deliberate strike rays still
stop at a nearer wall; projectile witnesses use the solid layer. Motion follows
eligible simulation seconds and CORE pause/rate, independently of AV completion.
Ordinary closure reaches its closed visual pose, then waits without a timeout,
pushing or damage until the actual solid actor/rigid shapes clear its closed
volume. That honest visually-closed/nonblocking policy remains subject to feel
review. General selected panels retain solid collision and wait on obstruction,
checking substeps of at most one degree. Only explicit DATA `sweep_contacts`
admit authored interpenetration with exact record/model-payload hash guards.
PH's bookshelf 230 sweeps through fixed bookcases 232/233; those peers remain
solid to the player. Other static, character and rigid obstructions outside the scoped exception stop motion at its
last valid pose and must clear before it continues. A saturated query blocks.

The single classic conversion remains `layout_geometry_frame.gd`. Ordinary doors
rotate about their authored mesh origins. DFU's Unity local -90 degrees corresponds
to +90 degrees around local Godot Y. Selected Rotate8 axis4 uses the opposite sign
of its classic angle magnitude, with duration in source ticks /20 seconds.

The integer RULE hooks are `loc.lockpick-raw` and `loc.lockpick-chance`. Raw receives
live skill, actual level, difficulty and validated integer profile coefficients;
the complete-chance hook additionally receives raw and defaults to the profile's
clamp. Complete replacements must return an integer 0..100. Eligibility stays in
LOC. Info uses the same hooks without RNG or practice. `show_exact` and ordered
`difficulty_labels` are DATA options, including MOD/loose overrides. No fractional
coefficient conversion is implied. Genuine picking uses CHAR's actual practice
owner and one owned RULE percentile; blocked retries use neither. Failed skill
persists until greater live skill or fresh visit. Unlock survives later failures.

### Dungeon mode dispatch · December 16, 2026

Under [MOVE-019-D10](../../../design_docs/design/GAMEPLAY_DECISIONS.md#move-019-interview-decisions)
the stock `modes.info` value `toggle_unlocked` toggles a still, unlocked
ordinary door at action reach. A lock still uses inspection. Stock
`direct_modes` admits all four modes for supported Direct triggers only.
Legacy `info` stays descriptive and an omitted `direct_modes` retains
Grab/Talk. MOVE verifies ordinary access for an Info operation and bypasses
quest activation. Only a Grab/Talk toggle can use a prepared door power.
Linked-only panels never gain direct activation through these mappings.

### Interaction feedback and physical eligibility · December 15, 2026

LOC returns `locked` for a locked toggle and `lock_info` for inspection.
Both come from the same current lock, skill, eligibility and RULE hooks.
Unqualified diagnostic descriptions stay `described`. MOVE carries the outcome
to the [HUD](../ui/GAMEPLAY_HUD.md) without another door query. The ordered
`difficulty_labels` contain complete replaceable messages. The first minimum
is zero, further minima increase through at most 100, and `show_exact` appends
the resolved percentage only to an eligible chance. A profile may replace
`lock_text` as a complete group of eight nonblank strings of up to 256 characters.
Older profiles omitting this group use the adapter's compatibility defaults.

The existing source boundary of 20 also applies to the strength of a live
Lock on an ordinary door. At or above it a physical pick or bash never draws.
No new support for initially protected source doors follows. Failed-skill
restrictions and held locks have their own explanations. The profile remains
part of the native mechanism fingerprint, including text. Changing that profile
can invalidate older saves. No migration or new stored work was added.
See the [focused comparison and checks](../../../design_docs/development/evidence/PH-INTERACTION-MODES-AND-LOCKS-2026-12-15.md).

| State/work | Owner, purpose and required consumers | Release |
| --- | --- | --- |
| Admission/profile and source fingerprints | DATA/LOC; preparation, targets, RULE, native compatibility | Content/layout incarnation retires |
| Lock, failed skill, settled pose, pending blocking | LOC; MOVE, COMBAT, AV and SAVE current facts | Door/visit retires or an admitted change replaces the fact |
| Motion progress/direction | LOC; current geometry, obstruction and save admission | Endpoint or scope retirement |
| Pick result and CHAR award delivery | LOC/CHAR; apply one assigned result and practice | CHAR award consumed and resulting lock/failure fact published |
| Environmental contact receipt | COMBAT; recover one admitted strike's result | Player accepts contact and releases it |
| Collider/target/AV bindings | MOVE/AV; current scene access/playback | Layout/scope retirement; voices also finish normally |

`base/mechanisms` / `mechanisms-native-v1` is a required native participant. It
validates the full admitted binding set and policy before teardown. Geometry
builds first; LOC hydrates before MOVE placement. Open geometry and genuinely
pending closure remain nonblocking, while settled closed blocking is preserved.
Pending clearance resumes only when required restored occupants exist and
simulation resumes. Restore emits no activation, roll, practice, sound or link.
Settled current states are supported; active short transitions reject capture
with the owner's reason until they finish. Pending occupied closure is saveable.
There is no action history, replay tree or old-save migration.

Before a genuine pick changes CHAR practice/revision, MOVE settles its already
performed activity through `prepare_mechanism_attempt`. This prevents an older
MOVE interval from becoming undeliverable; it supplies no extra time or practice.
The native movement owner accepts only the global placement policy or an exact
published review-landing policy for that same layout. It still validates the
saved pose, not a fresh arrival. Stock Explore uses the original capsule policy;
the lower lock landing has explicit guarded full-capsule candidate offsets.

Future NPC/MAGIC adapters must supply their own validated admission and required
collaborators. This increment does not make missing magic, quest, property, LAW,
population, rideable support or general action semantics available by default.
