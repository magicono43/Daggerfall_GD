**Current contact selection, 2026-12-17.** The selector may retain one
local round surface for the last exact radius and cylindrical half-length
until replacement or retirement. Transform it for each query and rebuild
the aim-dependent points. Test the least candidate under the full existing
ordering first. On obstruction, sort and resume at the second candidate.
Reacquire live geometry on recheck. Keep all samples, blockers, target
ordering and caps. See the [combat comparison](evidence/PH-PLAYER-HIT-2026-12-17.md).

**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

# Player reach and contact — IMP-019 Increment 2

**PH-15 C1 static-feedback extension, 2026-12-04:** A committed, revalidated
central static contact now publishes a current COMBAT environmental result for
AV, with its captured source and real point. Static impacts remain non-damaging,
non-practicing and non-cancelling. Original contact identity survives a lost
acknowledgement only until player COMBAT consumes it; release clears AV dedup.
Enemy-first purpose, obstruction, open/moving-door policy and nonblocking banner
classification remain unchanged. LOC's existing deliberate mechanism bash retains
its own sound and state authority. See [C1 evidence](evidence/PH-15-C1-2026-12-04.md).

**IMP-019 Increment 3:** Increment 3 consumes the admitted ordered actor contacts through actual CHAR/ITEM settlement. Contact order, purpose, captured aim and geometry ownership remain with this contract; environment/door effects remain conditional. See the [physical settlement contract](PHYSICAL_SETTLEMENT_CONTRACT.md).

COMBAT-005-A01 supplies gameplay authority. This extends the accepted
[admission/timing boundary](PLAYER_ATTACK_TIMING_CONTRACT.md), without delivering
Increment-3 settlement, Increment-4 weapon presentation, COMBAT-006 effects,
projectiles, native SAVE, full entry or the real IMP-019/020 encounter.

## Composition and ownership

The session COMBAT service opts into `contact_contract:"player-contact-v1"`,
supplies a `contact_world` adapter, and implements `player_attack_contact` as
well as the existing marker/restriction methods. Missing or unknown opted-in
bindings fail readiness. An explicitly timing-only service without this field
retains the accepted old interface; it does not acquire contact readiness.

`scripts/combat/player_contact_world.gd` is the stock adapter, constructed with
CORE, MOVE's resolved view/placement and LOC assembly. It uses weak references
to the RefCounted owners, avoiding a session retention cycle. Its narrow methods
are `contact_capture`, `contact_context`, `contact_roster`, `contact_actor` and
`contact_classify`. Providers must be effect-free; they are engine composition
interfaces, not an executable mod/trust bypass.

MOVE supplies physical position, placement serial/ticket and resolved view.
`view_cursor.combat_aim` uses the centre projection in stock cursor mode and
removes the declared positional cosmetic treatment in parent coordinates.
Ordinary `ray_context` continues to follow the interaction cursor. An authored
`cursor` profile explicitly opts into cursor-directed combat. Aim is captured
once at the crossed commitment marker, before any roster/contact callback, and
never recaptured for targets, packets or recovery. Admission captures no target.

NPC supplies the complete stable combat-actor roster; CHAR supplies current
living state. MOVE supplies authoritative combat primitives, independent of
art, triggers and interaction shapes. Its stock component is `body`, the live
upright capsule, bound to a stable NPC actor. An indexed physical-body-to-actor
lookup is maintained on commit/removal; raw Object IDs/RIDs never become saved
or retained target identities. Stock construction-owned actors are the combat
roster; future civilian/population providers must explicitly classify their
actors. The controlled course qualifies this civilian boundary without claiming
a delivered civilian population/LAW owner.

LOC owns solid surface classification. Imported bound static model collision
is explicitly solid; the returned stable surface ID includes layout version
and scoped record identity. A door candidate/action code is not inferred to
be an operating door. Future qualified dynamic door composition supplies
`door` with explicit `closed`, `open` or `moving` state, independently of
`targetable`. Stock attack-blocking policy is solid walls/closed doors only.
Decorative/trigger shapes and all other actors are ignored by obstruction;
targetable nonblockers can still receive deliberate central selection. Unknown
foreign collision is a technical failure, never transparent scenery. Door
motion, collision mutation, activation/bash and action effects remain IMP-042.

An ignored RID must be homogeneous: all its shapes belong to the same actor or
nonblocking classification. Stock actors have one capsule; imported compound
fixed bodies are wholly solid and are never excluded. Doors/action candidates
already have separate physical bodies. A future adapter combining a nonblocking
shape and a wall in one RID must separate those bindings before qualification;
mixed-classification compound exclusion is not a supported v1 provider contract.

## Native geometry and finite coverage

One reference unit is one Godot metre, consistent with the accepted enemy
contact contract and the 0.025-metre classic geometry conversion. Stock reach
remains 2.25 metres. Under [COMBAT-005-D21](../design/GAMEPLAY_DECISIONS.md#combat-005-interview-decisions)
the forward cylinder has an elliptical cross-section 1.0 m wide and
0.75 m high. Use each sampled forward vector crossed with world up to
derive normalized right (fallback +X at a pole). Right crossed with forward
gives local up. Pitching down therefore rotates the cross-section with aim.
For right and up offsets x and y from the captured origin, require
`(x/(horizontal_radius−ε))² + (y/(vertical_radius−ε))² ≤ 1`.
The forward projection must exceed ε and the full 3D point distance must
stay within reach minus ε. The reach sphere clips the far end. There is
no rear cap. Keep the conservative ε of 0.000001 m. A legacy circle
continues to test perpendicular distance against `radius−ε`.

Supported authoritative components are rigid, unit-scale capsule, sphere and
box primitives, at most 256 uniquely named components per actor. Unsupported
shapes/transforms fail explicitly. No rendered mesh/sprite centre establishes
a contact. The deterministic witness inventory is:

- Capsule/sphere nearest-to-origin surface and nearest central-segment/axis
  surface; genuine forward overlap receives an interior witness 2 epsilon
  in front, disambiguated by a nonrear component centre.
- Nine latitude bands by 32 azimuths on the rounded caps/sphere, including poles.
  Capsules additionally have nine cylindrical waist rings by 32 azimuths.
- Boxes use nearest clamped point and a 5-by-5 lattice on each of six faces.

Every witness must satisfy volume/reach and a thin origin-to-contact native
ray with `hit_from_inside`. Candidates sort by distance, component ID, sample
index and point coordinates; the first unobstructed witness wins. Identical world points on the same
actor in one observation need just one ray. Keep the earliest ordered
component and sample for that exact point. Never merge nearby points or
carry visibility between actors, revalidation or retries. A blocked
centre cannot reject an exposed waist/edge through a genuine gap. This finite
inventory does **not** promise exhaustive visibility through infinitesimal gaps,
arbitrary limb meshes or continuous sprite collision. Solid-origin rays cannot
tunnel out. Central selection requires a positive, in-reach ray contact;
an origin inside a solid blocks dispatch rather than choosing behind it.

## Collection, observation and recovery

Acquisition starts from the complete NPC registry, not an overlap query with a default
physics result buffer. The stock adapter's explicit composition opt-in permits
MOVE's optional `contact_candidates` to reject capsule enclosing spheres wholly
outside captured reach before copying collider projections. It validates every
requested actor's current scope/ticket/world and applies the existing bound; it
does not grant eligibility or contact. Custom adapters default to their original
`contact_roster` request and arbitrary supported primitives. Acquisition still
deduplicates IDs, coarse-rejects distant primitive
bounds and qualifies every eligible actor. The technical roster boundary is
65,536 entries (before deduplication), with explicit `contact_roster_overflow`;
it is not a balance cap. Thin-ray exclusion traversal similarly fails on
65,536 hits or lack of progress. Neither path silently truncates.

Initial valid contacts sort nearest-first, exact ties by stable actor ID.
`cap:0` means uncapped; an authored positive cap is applied only after complete
collection and sorting. Any qualifying stock enemy fixes `purpose:enemy`.
Otherwise a single nearest relevant central ray contact fixes `purpose:central`.
Nearer solid geometry wins. Civilian/environment handling is exclusive, never
an all-handlers dispatch. Later misses, skips, source cancellation or empty
remaining lists cannot fall back to environment.

Production order remains TIME → sensing → enemy COMBAT → player COMBAT → NPC
MOVE. At player commitment, query the currently synchronized physics space and
current owner projections. After every acknowledged target, reread source and
restriction validity, then the next retained actor's existence/living/eligibility,
current primitive transforms and obstruction. Same-frame actor/state changes
from preceding consumers are visible through owner projections; newcomers are
never appended, and changed distances never resort initial order.
Dead/ineligible actors require no remaining collider projection: retired physical
bindings do not turn an ordinary skip into geometry unavailability.

Solid topology/transform publishers must gate their geometry readiness until
the physics server observes the new state. During that barrier, later target
work returns unavailable and retains completed work. Physics frames may flush
while eligible simulation time is held; an exact packet retry then observes
the synchronized geometry, without advancing time again. The stock imported
assembly supplies static bound collision; dynamic geometry composition must
honour the same readiness fence. Layout-ticket or MOVE serial/origin changes
invalidate captured context. V1 fails safely rather than transforming an active
swing across a rebase. Turning/moving ordinary aim after capture never changes it.

The marker consumer receives `contract`, captured aim, immutable purpose/initial
list/central result and unsettled obligations. Its strict acknowledgement is
`kind:contact-commitment-v1`, `controlled:true`, matching attack operation and
nonempty provenance. Each revalidated handoff uses a stable child operation,
attack/session, target/index/component/contact, source and captured aim. Its
strict acknowledgement is `kind:contact-only-v1`, `controlled:true`, matching
operation/target and nonempty provenance. Neither receipt certifies damage,
fatigue, practice, wear, health or environment effects.

An issued handoff survives lost acknowledgement and cancellation. Retry sends
the identical request, without revalidation or replay of completed handoffs;
the consumer must retain its receipt under that identity only until the producer
accepts the result and required consumers release delivery data. Completed target
result trees are then discarded; this is not historical lookup after closure. Only **unissued**
remaining targets are skipped on cancellation. Detached public results retain
initial order, individual skips, issued requests and completed outcomes. Internally
one owner-held attack record is retained; whole candidate/completion histories
are not copied after each target. Public projections/results detach once at
their boundary. Session retirement revokes the adapter and retains unresolved
issued obligations diagnostically; native SAVE remains pending.
Retired diagnostic keys include session, attack and handoff phase, so locally
restarted attack IDs in later sessions cannot overwrite earlier pending requests.
Provider calls also retain and recheck their originating scope after callbacks.

A failure during initial aim/acquisition cannot reconstruct the original
physics observation later. It records a permanent selection failure for this
attack, with commitment retained. Retry does not reacquire newcomers. Recovery
can cancel its unissued work and settle the same packet. The stock recovery
panel exposes Retry and Cancel remaining attack work; cancellation does not
waive an already-issued consumer acknowledgement. Per-target temporary geometry
unavailability and consumer failures remain retryable against captured aim.

## DATA/mod extension and scheduling

`combat.player-attacks:profiles` now uses **player-attacks-v2**, deliberately
versioning the mandatory nested contact policy. V1 authored complete profiles
must migrate their schema/capability and add `contact`; incompatible records
fail publication rather than silently receiving hard-coded owner defaults.
The suite/fixture IDs remain `player-attacks/player-attacks-v1` independently
of this content schema. Normal MOD package ordering, DATA add/replace/patch,
field provenance, captured loose precedence, atomic failure and run-long locking
remain unchanged. The selected applicable policy/provenance is captured at admission.

Stock gesture queries use `recognition_profile`, a detached six-field projection
without the contact catalog. Internal preparation reads the already-validated
locked record; an admitted attack retains only its selected contact profile and
the selection ID/provenance alongside the captured timing. Public `profile()`
remains a detached complete definition inspection, not the per-frame input path.

`contact` declares schema `player-contact-v1`, a default profile, named profiles
and weapon-source/direction mappings (exact direction, then `*`, then default).
Mapped sources must exist in preparation and practice routing. Supported bounds:
reach 0.01..20m, each radius 0.001..5m, cap 0..65,536, at most 256 profiles/source maps,
eligibility from distinct enemy/civilian categories, explicit door blocking,
camera-forward/cursor aim, and attributable profile provenance. Solid wall bypass
is unsupported. Added semantics/fields are rejected, not ignored.

**Modding the dimensions (2026-12-29).** Use `data.player-attacks-v2`
and supply the complete `contact` field when patching the stock record.
Under `contact.profiles.<id>`, choose one of these field sets. All other
required fields remain unchanged. See the [bundled example](../../main_project/content/combat/player_attacks.json).

| Fields in metres | Effect |
| --- | --- |
| `"horizontal_radius": 0.5, "vertical_radius": 0.375` | Current stock. Change either radius independently. Both are half dimensions. |
| `"radius": 0.25` | Existing v1 contact format. Uses the authored value for both axes, with no scaling. |

Both formats can coexist in different named profiles. Missing one axis,
mixing both forms in one profile, and invalid or nonfinite values fail
publication. No implicit inheritance of nested profile fields. Existing
exact-content SAVE checks still apply to the resolved profile.

`forward-volume` is exactly one `{frame:0,yaw:0,pitch:0}` sample and wall-stop off.
`discrete-sweep` supports up to 64 ordered finite directional samples, yaw/pitch
−89..89 degrees, scheduled in captured authored **frame intervals relative to
the one commitment marker**. It requires a frame-zero sample; all samples precede
timeline completion. Sample rotation is world +Y yaw followed by pitch about
the captured `forward × up` right axis (native −Z: positive yaw turns left,
positive pitch turns up); the vertical-pole fallback right axis is +X.
This is an explicit sampled sweep, **not continuous arc or
visual-mesh collision**. Negative-frame samples are allowed only with wall-stop:
they probe provisional current aim before commitment and never acquire targets.
Probe aim is retained on retry. A precommit stop cancels with no marker/cost
obligation. At commitment, capture final aim once and acquire the union of all
nonnegative sample volumes; retain distance order and each witness's sample.

Eligible time crosses samples once in schedule order. A target waits until its
captured witness sample is due and all nearer retained targets have been handled;
this reconciles temporal samples with fixed nearest-first order. Revalidation
can use already-due volumes, never future ones. A skipped render frame visits
the crossed samples in order, preserving one commitment. Wall-stop is explicitly
an obstruction probe along each scheduled sample's centreline to reach, **not**
an exhaustive continuous blade/width sweep. An authored sample hitting a blocking
surface stops outstanding work before that sample's handoffs. Postcommit stop
retains the commitment and already acknowledged targets; no rollback or practice
for unreached targets is implied. Continuous sweeps, alternative ordering,
arbitrary origins/timing and additional stop semantics require a new validated
contract and are rejected by this schema.

## Verification and open gates

Maintained independent headless/rendered `player-attacks` commands qualify the
changed lifecycle and real Godot collision course. One target uses real NPC
construction, CHAR, MOVE collider binding and indexed removal; broader scenario
targets/door/civilian states use explicit controlled providers. Shared publication
and a representative local roster are measured without asserting a new budget.
Human review uses the polished stock inventory and contact-only diagnostics.
Synthetic input/rendered evidence is distinct from physical device testing.

See the Increment-2 execution ledger for exact results, source identities,
cleanup and failures. Increment 3 may consume the ordered detached interface only
within its recorded qualification. Actual settlement, real encounter, remaining
AV, dynamic door effects, civilian LAW, native SAVE and M2 remain open. Broad
regressions, comprehensive checkpoints, corpus/stress/platform sweeps and Windows
debug/release exports are **deferred, awaiting explicit user instruction and
authorization**. This contract grants none of that execution authority.
