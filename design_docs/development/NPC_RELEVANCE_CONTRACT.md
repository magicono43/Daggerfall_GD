# NPC relevance scheduling — PH follow-up

**PH-07/08 P2, 2026-12-07:** The existing `dungeon-ground` policy identity now
includes the ordinary bat archetype. Its bands, wake rules and scheduling remain
unchanged. Flying has no exemption from relevance; a current air pose and current
awareness are consumed through the same owner interfaces. No new dormant actor
registry, route history or permanent authorization cache is retained.

The user authorized the [DFU-inspired research recommendation](evidence/PH-NPC-ACTIVATION-DFU-COMPARISON-2026-12-06.md)
on 2026-12-06. This schedules existing NPC sensing, movement and enemy COMBAT;
it does not own residents, awareness, physical pose, health, inventory or defeat.
Execution and outstanding gates belong to the [focused evidence](evidence/PH-NPC-RELEVANCE-2026-12-06.md).

## Policy and mod publication

**Sleeping checks, 2026-12-12.** The [PH comparison](evidence/PH-NPC-STAGGERING-2026-12-12.md)
spreads routine checks across eligible time at 60 Hz. No new DATA field,
phase setting, source correction or native schema is required.

**2026-12-07 activation-clock follow-up:** Optional profile field `band_ns`
accepts 0..1,000,000,000 eligible nanoseconds. DATA's effective default is
62,500,000 ns, inspired by DFU's classic-clock activation checks. Explicit `0`
retains every-interval distance classification. This changes proximity response
to the next due band tick; active LOS, movement, retained pursuit and unfinished
owner work remain continuous. Far visibility probes retain `probe_ns`.
Sleeping bodies need current poses only for due band/visibility checks; current
CHAR restrictions and forced obligations still apply between them. Native phase
uses existing elapsed time, membership and probe deadlines. No extra saved cursor,
receipt/history or schema is added, and legacy raw policy identities stay valid.
See [focused implementation and evidence](evidence/PH-LEAN-PURSUIT-2026-12-07.md).

DATA owns `npc.relevance:profiles`, schema `npc-relevance-v1`, package capability
`data.npc-relevance-v1`, ordinary add/replace/patch and captured loose overrides.
The full production composition registers the adapter. Only a committed content
ticket can read its maintained archetype lookup index; a failed candidate clears
the index. Point queries return detached values and originating identity, without
copying the whole archetype catalog. For reference validation the adapter
reads the detached profile with field provenance and only the referenced
archetype kinds. Missing or overlapping bindings identify the offending
profile, list field, target and winning contributor. See the
[playtest A evidence](evidence/M3-PLAYTEST-01-A-2026-12-28.md).
No new external dependency is introduced.

Each profile explicitly declares `units:"metres"`, `mode` (`distance-or-sight`
or `always`), unique `archetypes` (up to 64), `source_index`, `fallback_band`,
`distance_limit`, `probe_ns`, `bands` and `provenance`. Every bound ID must resolve
to an archetype; conflicting profile bindings reject publication. An unbound
archetype keeps full updates. Mods can patch `mode:"always"` to opt out, remove
bindings or supply a different profile, band table and probe cadence. This does
not extend the sensing expression or executable-script surface.

Profiles contain 1–256 bands. Each has entry/retention horizontal radius and lower/
upper relative Y in metres. Finite coordinates are bounded to ±2048, positive
radii/cap to 0.01–2048, probe intervals to 1–1000 eligible milliseconds. Retention
must contain entry. Indices outside the resolved table and authored actors without
a source index use the explicit fallback. LOC reads the original source parameter;
no import/source bytes or population identities change.

The shipped `dungeon-ground` binds Rat, Skeletal Warrior, Orc, Thief, Bat,
Imp, Orc Shaman, Archer, Grizzly Bear, Warrior, Rogue and Nightblade through
`archetypes`. Every [level 1 PH candidate](evidence/PH-RANDOM-SPAWNS-2026-12-19.md)
uses normal distance and sight scheduling. The optional
`full_updates` list defaults to empty and accepts up to 64 unique resolved archetype IDs.
Each ID may occur in just one list across all profiles. Set the list to
`[]` when moving its members into ordinary scheduling or another policy.

For `distance-or-sight`, actors in `full_updates` participate on every eligible
interval while their entry/retention band is sampled on the ordinary band
clock. They need no far visibility probes. Mods can retain continuous
updates and still use classic eligibility for
[rest](REST_ACTIVITY_CONTRACT.md#current-threat-policy). Unbound and
`always` actors qualify for the proximity check without a band filter.
NPC rechecks the current displacement against the retained band or entry
bounds on demand, resolving the indexed source even before the first
post-load interval. A query leaves the latch, clocks and wake requests
unchanged. Membership still lives only in the NPC relevance owner and its
existing native record until exit or removal.

The profile's seven indexed
bands use the pinned DFU radii/Y ranges converted at 0.025 metres per source unit;
the absolute 3D cap is strictly below 27.35 metres. Horizontal/Y bounds are
inclusive at engine vector precision. Entry and retention differ where DFU has
hysteresis. See `content/npc/relevance.json` for all replaceable values and
provenance. This is a scheduling baseline derived from MIT-licensed DFU evidence,
not copied Unity code or a claim of exact original-executable parity.

## Runtime selection and preserved obligations

The rat-kiting follow-up shares current enemy MOVE pose snapshots within one
synchronous scheduler call through the existing optional `sensory_poses` batch.
This avoids resolving the same LOC space for every resident. Point-provider
fallback, current pose validation and all scheduling/pursuit rules remain intact;
no pose observation is retained across calls. See the
[focused performance evidence](evidence/PH-RAT-KITING-2026-12-06.md).

`NPC.sensing.relevance` prepares immutable actor/profile bindings once per current
content/residency. Each eligible interval respects current CHAR capability and
obligations. Due checks read current player and enemy poses. Bodies stay
instantiated and collidable, including
remote border-block residents. There is no camera/frustum culling, graph-based
permanent exclusion, relocation, respawn, freeze of CHAR or new ambient foe cap.

Near actors run ordinary logic. Far actors receive an opportunity probe on absolute
eligible-time windows (stock 62.5 ms), using their effective sensing ranges, cone
and actual LOC sight/Stealth/hearing paths. A successful probe only selects the
ordinary sensing path: it does not create an observation, choose a target or draw
RNG. Distant sight remains possible, including behind the player's camera. Prior-
contact hearing remains eligible. Newly relevant far acquisition can wait up to
one probe interval plus tick quantization; this bounded scheduling change is
intentional. No missed thinking, RNG or attack opportunities are replayed.

Full updates remain mandatory for useful positional pursuit memory, a fresh
retaliation wake request, unfinished attack/admission/draw work, physical impulse,
unfinished movement/contact/media or an unsettled tactical choice. Obligations
arising later in the same interval are included dynamically. Broader/undeclared
target domains, infighting, alternate sensors and noise acquisition conservatively
keep full updates. Unknown or restricted CHAR capability takes the normal owner
path, including a restriction before an actor's first tactical record.

The optional perception-service declaration `npc_relevance:true` requires checked
`perception_relevance({session}) -> {ok,always,provenance}`. `always` is a unique
list of current resident actor IDs. Unavailable/malformed/stale responses reject
the interval. Providers without this declaration keep the existing all-resident
schedule. The actual ordinary encounter provider attests current WORLD/ITEM facts;
it does not pretend to supply future QUEST/MAGIC wake integrations. Those owners
must declare obligations when supported or keep their actors on full updates.

Sensing continues global eligible clocks, memory/alert expiry and Stealth delivery.
Relationship/settings notifications still invalidate all affected targets
immediately. Sleeping does not retire COMBAT records. Existing sleeping cooldown/
opportunity phase advances once per eligible interval through COMBAT restrictions;
paralysis/disable still freeze it. Before first tactical use, a compact cadence
origin preserves that actor's first eligible residency interval, including
mid-session construction.
No full tactical record is fabricated for an untouched sleeper. For qualified
stock physical settlement, actual physical intake now controls performed player
CHAR activity settlement; custom/legacy coordinators retain their conservative
pre-step guard. This changes no scheduling or awareness rule. See
[current boundary evidence](evidence/PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md).

## State lifetime and native boundary

**Current CHAR reads, 2026-12-11:** A resolved relevance binding may hold a stock
CHAR runtime port. Every status call reads current health, fatigue, unfinished
depletion/lethal work and qualified effect-source revisions; it is not a cached
eligibility decision. Stock CORE retires ports before scope-change observers or
CHAR replacement, and CHAR retires them before actor replacement/removal and
disposal. Unknown/unsupported/custom reads retain ordinary capability dispatch.
Ports last only with their current owner/actor binding, never enter SAVE, and are
reacquired after reconstruction. Cadence, forced obligations and near/far rules
are unchanged. See [focused evidence](evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md).

| Record / owner | Purpose and required consumers | Release |
| --- | --- | --- |
| DATA policy/index; NPC resolved binding cache | Current content policy for scheduling and native validation | Candidate/content replacement or residency retirement; cache rebuilt after load |
| NPC actor-to-profile and policy origin/value bindings | Validate current native compatibility and actor associations | Actor removal; last policy user removes its policy/origin |
| NPC near membership | Current hysteresis, consumed by next classifier and SAVE | Band exit, actor/session retirement |
| NPC next probe deadline | Current eligible scheduling, consumed by next classifier and SAVE | Overwrite on next probe; actor/session retirement |
| NPC pending wake | One unfinished observation request, consumed by sensing and SAVE | Successful sensing delivery or actor/session retirement |
| NPC unassigned phase origin | Current cadence basis until first COMBAT phase, consumed by COMBAT and SAVE | First COMBAT phase assignment or actor/session retirement |
| NPC packet/resident/scheduled lists and diagnostics | Current interval coordination and latest-only diagnostics | Next interval/rebinding; never saved |
| Existing CHAR/MOVE/ITEM/sensing/COMBAT facts | Health, bodies, possessions, pursuit, cooldown and unfinished owner work | Existing owner contracts; sleep does not remove them |

Sensing uses explicit `sensing-native-idle/live-v3` only with a relevance child
`npc-relevance-state-v1`. Child fields are `actors`, `policies`, `origins`, `near`,
`probes`, `wake`, `phase_origins`. Validate strict membership, resolved value and
origin, bounded deadlines and phase origins, actual living resident/archetype
association and complete applicable coverage. A bound living actor has exactly
one actual COMBAT phase or unassigned phase origin. Hydration exposes these facts
before provider binding; CORE still requires binding to leave native state exact.
Runtime tickets, caches and diagnostics are rebuilt, without replaying spawn,
observation, attacks or defeat.

Supported current sensing v2 payloads remain readable and acquire scheduling on
their next ordinary interval. No obsolete history-format migration is added.
Native capture still rejects unsupported unfinished work and temporary reduced
NPC doorway shapes until full height settles. This contribution does not qualify
new effects, quest claims, forms, streaming, arbitrary mod runtime or save phases.
Comprehensive verification and Windows exports remain deferred awaiting explicit
user instruction and authorization; no PH row, parent or milestone is accepted.

## Current roster query preparation — 2026-12-12

Stock NPC/CORE/CHAR/DATA/native owners share requester-context slot projections,
content identity and native publication scope within one synchronous full-roster
read. NPC still validates every current resident, authoritative operation phase,
actor association, availability, defeat and banishment. The CORE projection is a
detached read-only slot table; it and the temporary context lookup are released
when the query returns. No provider callback occurs inside this stock path.
Derived/custom owners retain point-query dispatch unless their complete contract
explicitly opts in; small membership reads still use individual checks. Relevance
uses an invocation-local membership set while pruning retired bindings. Cadence,
near/far rules, wake obligations, current state and SAVE are unchanged. See
[focused evidence](evidence/PH-SYSTEM-PERFORMANCE-2026-12-11.md).

The [GPU/query follow-up](evidence/PH-GPU-QUERY-PERFORMANCE-2026-12-11.md) resolves
the same-call native scope fact first. A currently associated native resident
does not need an unused fresh-entry requester projection. Native and requester
admission remain alternatives after all existing resident/operation checks;
custom compositions keep ordinary dispatch. No native admission proof survives
the call or becomes a new persistence field.

### Ordered selection and eligible deadlines

**PH observer preparation, 2026-12-12.** Each runtime binding now holds
the resolved band, distance limit, probe period and whether the published
senses require full scheduling. Both resident scans use the same typed
binding. It has the same membership, owner and content lifetime as the
prepared order below. CHAR status, forced work, infighting, target domain,
due poses and probes stay live. Only the next band boundary changes inside
the binding. Native state still carries the existing probe deadlines,
membership and phase facts. Restore rebuilds bindings. See the
[point 11 comparison](evidence/PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md).

The [PH scheduling follow-up](evidence/PH-NPC-SCHEDULING-2026-12-12.md) retains
live admission, provider and CHAR checks. The following projections are runtime
only. They carry no grant or independent gameplay authority.

| Owner and projection | Consumers and validity | Release |
| --- | --- | --- |
| NPC construction sorted candidate IDs | Stock roster reads filter the current actor keys in order. Availability, defeat, banishment, session, operation, content, requester slots and native association are checked on each read. Spell binding pruning still asks for current members. | Key insertion/removal, runtime port invalidation or scope disposal. Verify size and keys before reuse, including native reconstruction. |
| NPC relevance prepared order and owner IDs | Reuse immutable scheduling bindings only after comparing the freshly admitted roster and checking NPC, CHAR, DATA, placement identity and content ticket. CHAR ports still read current state and fall back on unsupported or retired reads. | Reconcile on changed membership. Invalidate on removal, owner/content change, geometry notification, bind, hydration or retirement. |
| NPC relevance point selection (2026-12-28) | During one preparation the exact session, CHAR, DATA registry and published stock adapter can share one detached point result per archetype, including mod winners. Custom readers retain individual dispatch. Per-actor slot admission, band selection and offsets remain independent. | Release the lookup on every return, including failure. Existing bindings keep only their usual fields. No native field. |
| NPC actor offsets and next band boundary | Current relevance binding only. The scheduler batches coincident band and probe pose requests. | Replace the boundary after classification. Discard with binding on removal, owner/content replacement, geometry change, bind, hydration or retirement. |
| NPC earliest possible pose check | Minimum of next band times and sleeping probe deadlines. Skips only the pose request scan. Zero cadence or unpaid overdue probes force reconsideration. | Clear before a fallible scan and on preparation change. Publish only on success. Neither poses nor a second actor registry survive the call. |
| NPC interval base and read-only membership | Sensing, spells, physical activity guard when applicable, melee and movement. Reconcile current wake, useful tracks and owner obligations on each request. A stock owner may skip inspecting details only if the base covers every possible source key. Custom dispatch and late work remain live. Insert unique additions in order in the detached result. | Remove unavailable actors immediately. Replace on the next interval, invalidate on geometry or binding change, release on retirement. Additions last for one call. |

The base includes initial forced work for the whole packet. A later addition
falls out when its last reason clears. No consumer freezes the next consumer's
list. Existing sleeping COMBAT phase/restriction handling, first-use origins,
v3/v2 boundaries, mod precedence and 60 Hz physics remain unchanged.

### Phase and continuation

Use the first 15 hexadecimal digits of SHA-256 of the persistent actor ID
(UTF-8) as a nonnegative integer. Reduce it modulo each positive resolved
period independently. Equal periods therefore share the same offset. At
eligible time `t`, the next boundary for period `p` and offset `o` is
`t + p - ((t + o) % p)`. A packet ending on a boundary includes it.
Several crossings still give one check and no debt. A new actor gets immediate
classification and, if eligible and far, a first probe. Without a near fact
or a first paid probe, classification remains immediately eligible. Zero
`band_ns` checks every eligible packet. Unbound and always policies run fully.

Rebuild the band boundary from the pre-packet clock on bind. Keep the saved
probe deadline, including a previously aligned or overdue one, until the
actor actually probes. Suppression and failed probes leave it unpaid.
The visual probe needs the existing ray for either an in-range Stealth
opportunity or an in-range, in-cone sight opportunity. Test the angle
only if it can affect that union. Prior contact and hearing range still
gate the separate acoustic query. This shortcut cannot assign a sense.
Only a successful probe schedules its next absolute boundary. Active sensing
and owner obligations still run on each required packet. COMBAT's unassigned
phase origin remains independent of both offsets. No RNG is used for timing.
