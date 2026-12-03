# Nonmagical door owner — IMP-042 D1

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
solid to the player. Other static/character/rigid obstructions stop motion at its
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
