# PH-16 R1 — bounded dungeon rest contract

**PH-21 / PH-14, 2026-12-21.** See [outdoor expiry](evidence/PH-21-14-OUTDOOR-DROPS-2026-12-21.md).
While loitering inside the dungeon, TIME settles an outdoor drop at
the inclusive endpoint after earlier tied timed effects and intrinsic
expiry. The same scheduler handles interrupted advancement. Only elapsed
committed time counts. No outdoor rest or independent rest timer.

**Current MAGIC guard composition / regression repair, 2026-12-09:** Casting,
immediate health and continuous/periodic timed effects have actual required rest
guards. A valid empty timed-effect state supplies a positive projection revision;
an instant healing cast need not create a timed effect to make rest verifiable.
After its actual delivery/recovery settles, rest may proceed subject to the other
guards. Real unfinished work and paralysis still veto it. See the
[focused regression evidence](evidence/MAGIC-REST-HEALING-REGRESSION-2026-12-09.md).
Earlier missing-MAGIC/timed-provider statements below record prior compositions;
other unavailable-owner and parent acceptance obligations remain open.

**Immediate-health composition, 2026-12-09:** Real healing/damage now has its own
required `magic-health` Rest guard alongside casting. Outstanding prepared
delivery/application blocks accelerated rest until its actual purpose finishes.
This immediate owner supplies no timed effect, condition or general healthy
status proof. Existing required condition/timed-provider obligations remain open.
See the [health contract](MAGIC_IMMEDIATE_HEALTH_CONTRACT.md) and
[focused evidence](evidence/MAGIC-HEALTH-2026-12-09.md). Earlier unavailable-effect
statements record the prior composition.

**IMP-033 casting composition, 2026-12-09:** Readiness, payment, recovery and
released delivery now have a real MAGIC owner, with controlled recording
receivers for qualification. This supplies no timed effect, condition, magical
rest recovery or healthy-condition proof. Required effect-provider checks remain
open. A required MAGIC casting guard vetoes accelerated rest while casts,
recovery, released flights or technical work remain; uncast readiness alone does
not veto rest. It uses the existing participant interface. See the
[casting contract](MAGIC_CASTING_PIPELINE_CONTRACT.md) and
[focused evidence](evidence/IMP-033-CASTING-2026-12-09.md). The earlier knowledge-only
note records its original increment.

**IMP-033 Increment1 composition note, 2026-12-08:** MAGIC now owns definitions
and learned knowledge/selection, with a settled native knowledge participant.
It supplies no timed effect, condition, recovery or rest participant. The existing
required-provider checks and unknown condition status remain unchanged; this
delivery is not evidence that an absent MAGIC effect owner is healthy or settled.
See the [selection contract](MAGIC_DEFINITIONS_SELECTION_CONTRACT.md).

This is the issued [PH-16 R1 assignment](handoffs/PH-16-R1-REST-SYSTEM-PROMPT.md),
a scoped IMP-039 contribution. It does not dispatch/complete parent IMP-039,
PH-16 as a whole, full SAVE, or a milestone. [PH-29](SKILL_ADVANCEMENT_CONTRACT.md)
adds the required CHAR end check. Wider timed effects, quest deadlines, lodging,
legal camping and wider encounter contexts retain their
real-owner integration obligations. See the [execution ledger](evidence/PH-16-R1-2026-12-08.md).

## Normal entry and authority

Privateer's Hold uses the stock remappable `rest` action (R). UI opens a
selection window; no time, healing, Medical, placement or encounter roll is caused
by opening, querying or cancelling it. The three modes are `timed`, `healed` and
`loiter`. Numeric modes accept whole hours, with zero cancelling. Stock limits
are 99 sleep / 3 loiter. Heal-until has no generic duration limit.

`SessionLifecycle.rest` is TIME's coordinator. `calendar_clock.gd` remains the
sole timestamp/fraction writer. CORE owns suspension, lifecycle and save admission;
WORLD/LOC/MOVE supply the actual qualified dungeon, physical poses and geometry.
NPC supplies hostility, target sight and proximity, COMBAT unfinished attacks, CHAR
current living state/recovery/practice, and RULE the existing recovery formulas.
UI/AV present projections and sound feedback. CHAR alone consumes practice
and establishes eligibility. Rest never grants a claimed level. On dismissal
of a positive sleep result the stock view releases its menu and layer before
checking eligibility. The [Character Sheet](CHARACTER_SHEET_CONTRACT.md)
opens for the default qualifying checkpoint even on enemy interruption.
Manual claim disables automatic entry. Live gains and the optional guarded
profile retain ordinary safety checks. Refusal leaves CHAR's queue intact.
Trusted replacement views can pass a synchronous dismissal callback to
`close_menu` and close their layer there before requesting the selected
sheet. TIME retains the settled endpoint through that callback only, then
clears it. A copied projection cannot authorize a later claim.

The current PH composition explicitly inventories every enabled service in
`rest.participants.inventory`. It has real CHAR recovery, NPC sensing/movement,
COMBAT, ITEM, WORLD/LOC, current MAGIC guards and ordinary TIME. The dry
dungeon encounter rule runs on committed rest batches. The
[QUEST guard](../../main_project/scripts/quest/EXECUTION.md#committed-time-and-outcomes)
binds with CORE before an instance starts. Exact expiries settle in the
same timed dispatcher as MAGIC. The final endpoint selects passive
recurrence once across paced segments, including an interrupted rest.
Normal task passes and player prompts wait for eligible play. Wider
QUEST and ECON/LAW rest restrictions remain open. CHAR-013 receives the living sleep endpoint.
`rest.capabilities` identifies inactive end purposes rather than pretending they
succeeded. A required MAGIC/QUEST/ECON/LAW service without a rest declaration
fails activation. Declared calendar due work must bind the actual TIME scheduler;
unsupported physical-interval/native scheduler compositions still fail their
existing gate. An enabled participant cannot be omitted to make rest appear safe.

## Gates, clock and ordering

The rest menu owns exact-session `time-activity:rest` simulation/input suspension.
Its UI layer owns input only. TIME marks its own suspension as `menu_pause`
so [eligible sounds](M2_LOCAL_PRESENTATION_CONTRACT.md) can finish in the
selection, duration and result windows or the blocked-rest message.
TIME excludes only its own activity hold when advancing the calendar.
Active sleep and loiter hold `rest:settlement` for save, admission and
`suspend_menu_audio` through required settlement and any retry. Releasing
this token restores ordinary menu playback without resuming gameplay.
See the [R-key playback checks](evidence/MAGIC-SPELL-PRESENTATION-2026-12-09.md#rest-menu-playback--2026-12-19).
A covering view adds the coordinator's `rest:covered` simulation hold,
including with no ordinary UI pause.
Focus loss, pause, loading, device/recovery and other independent holds remain.

The shell contributes no ordinary calendar, AI/movement or CHAR activity interval
in a rest-owned frame. Prior actual MOVE debt is settled at opening through the
existing performed-work preparation; there is no fabricated movement or drain.
NPC pursuit memory uses eligible simulation time and cannot expire merely because
rest accelerates the calendar. Ordinary AI is not replayed per skipped minute.

One fresh paced request is at most the resolved segment (stock 600,000 game ms).
It ends earlier at an hour, requested endpoint or a guard cutoff; the TIME
scheduler splits further for declared exact due work. Delayed frames never loop
to catch up. Pacing is a presentation gate, capped to 0.05 seconds contribution
per update; it is not a source of game-time duration. Stop is accepted while
already-committed settlement is executing, seals no future segment, and lets that
eligible committed work finish. Required gameplay settles while independently
paused; new instants do not pass independent holds.

At each endpoint: settle TIME due consequences and required delivery release;
requery current eligibility; apply the coherent eligible CHAR hour; requery the
heal-until goal/changed restrictions; then finish or request another segment.
A veto/death at an hour boundary prevents its recovery and Medical. A valid final
hour recovers once. Partial elapsed carries across splits of this activity and
never into a new request. Calendar fractional progress is preserved exactly.

Technical failure retains only unfinished work and offers explicit Retry
settlement. Pure query recovery does not silently restart sleep. Uncertain
mutations reconcile their assigned result or obtain explicit `not-applied` /
`retry_authorized:true` before retrying. A removed required participant fails
closed. Stop/completion cannot bypass required release. Death supersedes ordinary
feedback and excludes living-sleep end actions; assigned effects still reconcile.
Shutdown requests Stop and waits for required settlement, with recovery reachable.

## Current threat policy

`NPC.sensing.rest_threat` is purpose-specific and pure. It scans the current
resident directory, checked CHAR living/activation state, relationship owner,
actual MOVE poses and sensing tracks. It does not reinterpret `sensing.alert()`
as rest permission or depend on an alert's calendar decay.

CORE-019-D10 (2026-12-15) adopts the DFU resident test for timed sleep,
heal-until and loiter. For each active living hostile who is neither protected
nor a player ally, either condition blocks the start or the next segment.

- The player is the current target and the enemy sees them. There is no
  additional rest radius on this path. NPC requires an accepted current sight
  observation and checks current concealment, facing, range and obstructions.
- The player is at most 12 metres away in 3D **and** the enemy qualifies for its
  [classic spawn band](NPC_RELEVANCE_CONTRACT.md). Current positions and the
  last entry/retention state determine the answer even before the next tick.

Hearing, an alert and live pursuit alone cannot veto rest beyond the radius.
The query never acquires a target, ages memory, samples randomness, changes
membership or forces AI work. Exhaustion has independent rules. Unfinished
combat and required owner vetoes still apply. Untriggered markers do not
represent active DFU spawners. A committed rest encounter interrupts even
when its enemy is beyond the proximity radius.
Missing required facts fail verification. UI receives generic `threat` or
`unverified` reasons and no hidden identities, counts or positions.

### Changing the rest rule

A `data.rest-policy-v1` package or loose DATA override can tune one safety
field while preserving other resolved fields. For example, this sets an
inclusive 8.5 metre radius.

```json
{"domain":"time.rest","path":"policies","operation":"patch","entries":[
  {"id":"dungeon","value":{"safety":{"near_metres":8.5}}}
]}
```

For `rule: "target-sight"`, `near_metres` must be finite in 0.1–256 metres.
Both switches default to true in stock DATA. Setting `sight_blocks` to false
removes the independent sight veto. Setting `require_spawn_band` to false
applies proximity regardless of the indexed band. One complete
`{"near_metres":6,"aware_metres":24,"pursuit":"simulation-memory"}` safety
object selects the legacy policy. Changing rule families requires a complete
replacement. Mixed shapes fail DATA validation. No completed rest queries or
extra SAVE fields are retained. See [verification](evidence/PH-REST-SIGHT-2026-12-15.md).

## Random dungeon encounters

The [2026-12-15 implementation](evidence/PH-REST-ENCOUNTERS-2026-12-15.md)
covers timed sleep, heal-until and loiter in the dry Privateer's Hold visit.
NPC tracks alert separately from rest permission. The
[shared alert amendment](evidence/PH-SHARED-ALERT-2026-12-15.md)
uses one timer for the player across visits. A confirmed sighting by an
enemy targeting the player refreshes the timer. With `alert_on_denial`,
a real attempt to rest near blocking enemies also refreshes it. Eligibility
polls leave it alone. The alert can outlast sight and permit an ambush
even when the player is far enough away to start resting.

If a dying enemy was targeting the player, clear the shared alert even if
another enemy can still see the player. A surviving observer can raise it
on the next accepted sighting. Unrelated deaths and unloading do not clear
it. Both modes use the triggering enemy's `npc.sensing` policy. The alert
is active at exactly `alert_minutes` (stock 480) and expires after that.
The longest duration wins when several profiles refresh the shared alert
in the same game minute. A later minute replaces that duration.

TIME submits only newly crossed game minutes in a committed segment. On each
eligible minute NPC uses the resolved encounter table and the player's actual
level. RULE draws from `npc-population` for the exact gate. A pass selects
one enemy. NPC stops checking that batch once it accepts a request. MOVE
looks for a clear, dry location in a random direction from the resting player.
Each attempt checks walls, floor, the actual body and occupants. Distance
means horizontal displacement in metres. Ground actors need support and
flying actors need unobstructed volume. The player can face any direction
during rest. Failure to find space closes the request and lets rest continue.
A new activation interrupts before another segment or the coincident recovery
hour. It can interrupt even beyond the ordinary 12 metre proximity radius.

### Modding encounters

Use `data.rest-policy-v1` in the package manifest or put the following
JSON in a loose override. This example raises the odds to 1 in 12 and
selects the earlier per-enemy mode with a cap of two living ambient foes. Unmentioned fields keep their
resolved values. Individual dungeon table keys can also be patched.

```json
{"domain":"time.rest","path":"policies","operation":"patch","entries":[
  {"id":"dungeon","value":{"encounters":{
    "numerator":1,"denominator":12,"alert_mode":"contributors","living_limit":2,
    "tables":{"2":["dungeon-rat","dungeon-thief","dungeon-archer"]}
  }}}
]}
```

| Field | Stock rule and accepted values |
| --- | --- |
| `alert_mode` | `shared` by default. `contributors` tracks each enemy in its own visit. Defeating one contributor leaves the others active. |
| `enabled`, `require_alert`, `alert_on_denial` | Boolean switches, all true. Disabling the alert prerequisite permits encounters in a quiet dungeon. |
| `modes` | Unique selection of `timed`, `healed`, `loiter`. All three by default. |
| `period_minutes`, `window_minutes` | First 12 minutes in each 144-minute cycle, offsets 0 through 11. Whole positive minutes, window ≤ period ≤ 525600. |
| `numerator`, `denominator` | 1/36 per eligible minute. Integer fraction from zero to one, denominator 1–2147483647. Even a certain or impossible roll consumes one bounded draw. Ineligible minutes consume none. |
| `min_metres`, `max_metres` | 8–20 m. Finite, ordered, 0.1–256. |
| `attempts` | 48 candidate directions per request. Always bounded from 1 to 256. |
| `living_limit` | Zero by default, with no living population cap. Integers 1–256 set a cap for the visit, counting offscreen ambient foes. Authored residents do not count. |
| `tables` | Decimal dungeon type keys 0–255. Each list contains 1–256 ordered hostile archetype IDs or empty strings. An absent type has no encounter table. |

Type 2 is Human Stronghold. The [expanded stock table](../../main_project/content/time/rest.json)
preserves all 20 DFU positions. The numbers below are zero-based.

| Positions | Available actor |
| --- | --- |
| 0, 10, 18 | Warrior |
| 1, 11 | Rogue |
| 2 | Rat |
| 3 | Grizzly Bear |
| 4, 14 | Archer |
| 5 | Nightblade |
| 6 | Giant Bat |
| 7, 16 | Spellsword |
| 8 | Centaur |
| 9 | Knight |
| 12 | Barbarian |
| 13 | Orc Warlord |
| 15 | Wraith |
| 17 | Orc Shaman |
| 19 | Vampire |

All 20 positions now resolve to 15 types. Both Spellsword entries use the
same tiered actor. Level 4 can reach slot 7 on rolls 1–80. Level 6 can reach
every slot on rolls 96–100. See the [level windows, earned-level runs and
SAVE evidence](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md).
Select the inclusive window using current CHAR level first, then skip
unavailable slots in replacement lists, preserving
order and duplicates. An empty window spends no pick draw and produces no foe.
The [opening marker preference](DUNGEON_POPULATION_CONTRACT.md#opening-assignments-2026-12-19)
does not restrict this table. The Nightblade retains its single opening spell
tier even at higher levels. Use compatible dry dungeon archetypes with complete gameplay
and presentation bindings. Existing full policy replacements without
`encounters` retain their previous behavior. Complete encounter replacements
omitting `alert_mode` keep the earlier contributor behavior. A partial
patch inherits the resolved mode. To restore the earlier defaults together,
patch `"alert_mode":"contributors","living_limit":3`. Either setting can
also be changed on its own.

An encounter patch replaces the entire list at each supplied table key.
It preserves other keys, list order, holes and repeated weights. For example,
an installed patch can set `"tables":{"2":["dungeon-nightblade","","dungeon-rogue","dungeon-nightblade"]}`
and a loose patch can change only `numerator` and `denominator`. The existing
`encounters` field tracks the most recent contribution to the group.
`encounters/tables/2` and `encounters/numerator` identify their individual
patch winners. A reference error reports the table provider, file, field and
target even after a valid odds patch. Correct the source and rebuild before
menu entry. A published session remains locked.

The TIME segment supplies the minute cursor. NPC holds at most one selected
request, and only during placement or a technical retry. Ordinary placement
tries are bounded and synchronous. A retry reuses the selected foe and
settled work. After activation, NPC retains that actor ID through relevance
and assigned spell setup. The [tactics owner](ENEMY_SPELLCASTING_CONTRACT.md#native-boundary)
binds assigned spells and their initial cadence before releasing TIME, without
an AI opportunity. A technical retry at this point skips construction and
activation. Native capture waits for settlement and saves actual resident
and alert facts. Reload rebuilds living capacity from residents and sends
restoration availability without a fresh activation or encounter roll.

## Recovery and future consumers

CHAR's `rest_recovery.gd` calls shared `activity_owner.recovery_rates/recover`;
exhaustion is not invoked. Current Medical, Endurance, effective maxima, preset
or custom-career Rapid Healing and NoRegenSpellPoints are read for each hour.
[Career recovery](evidence/PH-22-CAREER-TRAITS-2026-12-21.md) resolves Light outside by
day and Darkness indoors or at night. Multiple applicable Rapid Healing
selections give one improved term. The exterior rest admission gate is
unchanged. Stock PH classification is Darkness irrespective of lamps. Validated
`interior-light` is an explicit alternate classification; measured brightness
or arbitrary executable classification is unsupported. Existing `actor.baseline`
recovery coefficients, Medical amount/cap and RULE hooks remain authoritative.
All three pools plus Medical commit coherently; breath and ordinary activity
remainders/clocks are untouched. Full-pool timed hours qualify. Loiter grants
none of these sleep benefits. NoRegen magicka is excluded from heal-until;
another missing pool with zero eligible rate explains unrecoverability. The native
calendar endpoint is a real representational limit, not a sleep timeout.

Session services can declare:

```gdscript
"rest_participant": {
  "id": "stable-owner-handle", "version": 1,
  "roles": ["guard"], "required": true, "fallback": "block"
}
```

The actual ready session provider must implement `rest_current(session, version)`.
Calls use the existing checked callback-error monitor, detached request data,
current scope/content and declaration version. Supported roles:

| Role | Checked methods and meaning |
| --- | --- |
| `guard` | Pure `rest_query(packet)` returns `kind: allowed/blocked/failed`, stable `reason`, positive `revision`, absolute game-ms `cutoff` or -1; optional `recovery` booleans for health/fatigue/magicka permission. The packet identifies session, actor, activity, mode, timestamp, phase and content. Permissions combine with AND; the class's NoRegen flag cannot be overridden away. |
| `checkpoint` | Required CHAR only; `rest_apply_end`, `rest_end_outcome`, `rest_release_end`. One actual CHAR owner per purpose. Positive-elapsed living sleep completion, Stop and interruption qualify for a request. CHAR-013 must apply its own strict **more than 360 game minutes** and real progression rules; TIME supplies no fake cooldown check or award. |
| `reroll` | Required MAGIC/ITEM only; same checked end methods. Stock qualification is seven completed elapsed sleep hours, independent of healing-hour credit. Living completion, Stop and interruption can qualify. The actual owner must restrict rerolls to eligible pending equipped effects, never all enchantments. |
| `observer` | Optional `rest_observe(packet)` receives started/progress/recovery/settled projections. It supplies no required mutation/acknowledgement; failure does not repeat gameplay. |

Guard reasons use configured numeric priority descending, then stable reason ID
ascending. Message text and registration/dictionary order are not control flow.
Optional guard failure uses its declared allow/block fallback; required failure
stops verification. `remove(actual_owner, session, id)` releases registration;
losing a required service invalidates verification until a coherent rebind.
Session retirement removes all registrations and subscriptions.

End requests include exact activity/session/actor/mode, original start, actual
endpoint/elapsed game ms, completed elapsed sleep hours, credited recovery hours,
terminal reason/phase and purpose. The real consumer checks
`rest.end_current(actual_owner, original_request)`. Completion echoes the original
request with `kind:completed`; reconciliation may instead establish exact
`not-applied` with explicit retry permission. Release returns `ok:true` and is
idempotent while the original request is current. Popup dismissal is never an
award boundary. No historical checkpoints wait for a system installed later.

[PH-29](SKILL_ADVANCEMENT_CONTRACT.md) binds the real required CHAR checkpoint.
MOVE keeps the relative `time-session-elapsed-v1` origin. CHAR captures absolute
opening milliseconds separately and advances that instant only on a qualifying
default check, even without a gain. Live mode uses committed practice changes
including hourly Medical and does no additional end check.

## Record purpose and release

| Owner / record | Purpose and consumers | Release condition / SAVE |
| --- | --- | --- |
| TIME rest `_work` | One current mode/endpoints, hour count, phase, stop flag, at most one segment/hour/end request and assigned result, finite remaining end purposes; calendar, CHAR and required end owners consume it | Required work and releases finish; then clear. Active/pending capture and lifecycle replacement reject. Never serialized. |
| TIME rest `_outcome` | One current UI/optional observer delivery with actual elapsed and reason | Dismissal/window close, next opening or session retirement. No gameplay authority and no native record. |
| NPC player alert | One current start minute and duration. Encounter opportunities consume its deadline. Contributor mode keeps the same pair per visit and hostile. | Expiry, applicable defeat or session retirement. Native restore preserves the original timing without a new sighting. |
| NPC ambient request | One visit and TIME batch, selected foe, assigned gate and unfinished construction or actor setup. TIME requires a settled result before further advancement. | Release after activation, relevance and spell binding, exhaustion, cancellation or scope retirement. No saved draw history. |
| CHAR rest `pending` | One coherent hourly pool/Medical result awaiting TIME acknowledgement | Exact current TIME release. Other CHAR writes wait; no saved hour/tick receipts. |
| TIME calendar activity receipt | Exact segment result until the initiating owner accepts it | `release_activity(owner, original_request)` after settlement. Lost release return is idempotent under the same current owner request. |
| TIME ordinary receipt/cursor | Proof for current interval's real consumers | CORE releases previous delivered interval before minting the next. Native MOVE retains its own necessary performed proof. One scalar delivered cursor rejects obsolete intervals; no per-frame historical set. |
| TIME scheduler operation | Current owner cursors, one candidate per provider, current same-instant precedence, uncertain/release delivery and last pass | Consume `calendar_release_due(original_packet)` before later work; requester release clears terminal pass delivery. No cumulative occurrence/pass ledger. Explicit `recover` re-reads a pure failed plan from current cursors. |
| End owner pending result | Assigned checkpoint/effect result while TIME still needs it | Checked `rest_release_end`; thereafter only real gameplay facts survive. Absent owners retain nothing. |
| Enabled service inventory/capabilities | Current composition and diagnostic capability honesty | Rebind or session retirement. Not SAVE and not an event history. |

Actual pools, raw practice, current NPC memory, corpse/death identity and other
useful owner facts retain their existing gameplay lifetimes. Do not clear them
when temporary processing work is released.

## DATA, presentation and SAVE

`time.rest:policies/dungeon` / `rest-policy-v1` validates modes, limits, per-segment
pacing, segment size, supported environment/partial policy, safety, encounters, reasons,
labels, dialog shortcuts, view provider and future end routing. Installed packages
and captured loose overrides use normal DATA precedence/atomic publication.
Malformed/unknown executable policies fail; no per-frame catalog rebuilding occurs.
`rest.csv` publishes text collection `rest`, with `label.*` and `reason.*` keys.
An explicit localized/catalog override wins; the shipped English authoring
fallback does not erase a policy's literal label/message override.
`label.hours` supplies the visible question suffix (stock `how many hours :`)
after Rest/Loiter; an explicit `prompt.timed`/`prompt.loiter` catalog entry can
replace the whole question. Completed/stopped results prefer explicit mode-specific
`result.*` catalog text, then explicit reason text/policy reasons, then stock
mode-specific wording. Editing an unrelated reason cannot mask an explicit
result catalog override. Actual failure/interruption reasons retain their identity.

Classic REST00I0/REST01I0/REST02I0 images resolve through existing external classic
access and media targets `rest.selection`, `rest.past`, `rest.remaining` (image).
No proprietary pixels are copied into the repository. The black backdrop,
native y=50 panels, classic bitmap font, 1.2 aspect correction and nearest sampling
are retained. The compact canvas and actual hit regions scale together, bounded
by the viewport. Modified/localized labels overlay the relevant stone button.
The selection panel is logically154×41 regardless of replacement raster size;
hit regions and sampled label backing use that same logical geometry.
Counters use actual committed hours. The user's December8 DFU screenshot polish
supersedes the earlier always-visible exact elapsed readout: stock presentation
shows only the counter/Stop panel and vitals. Exact subhour elapsed remains in
the owner projection and Stop/result tooltips; a trusted replacement factory may
set stock `show_elapsed = true` or present it through its own view.

Stock selection has no Back/Exit button; Esc or the current Rest binding closes
it. Before showing choices, the stock view queries every mode through TIME.
If none is eligible, it opens a `rest-blocked` information layer over current
gameplay and the normal HUD, without rest artwork, counter or black backdrop.
Reason selection uses configured priority and stable identity. A veto affecting
only one mode leaves independently eligible alternatives available in selection.
The existing menu simulation/input hold lasts only until this popup closes;
admission does not start a time activity, spend time, heal or credit practice.

Numeric prompts use a wide shallow parchment surface with inline zero,
native text editing and Enter submission/Esc cancellation, without a visible
OK/Cancel row. The bitmap readout mirrors native LineEdit text because that
control's fixed-atlas clipping otherwise cuts the external font's digits.
Long questions wrap/scroll above a separate numeric row in a bounded parchment;
the stock short question remains inline.
Result parchment has no visible OK button: a fresh left/right/middle click
anywhere on screen, ordinary typing key, mapped controller Confirm/Back, Esc or
the Rest binding dismisses it and closes the rest window. Releases, repeats,
modifier-only input, mouse motion and scrolling do not dismiss it; navigation
and wheel input remain available to read long text. Input is consumed and held
gameplay controls remain quarantined until neutral. Numeric editing and required
technical settlement do not enable this informational dismiss action. Timed
sleep says "You wake up.", loiter "You have finished loitering.", and healed
completion "You are healed." A stopped heal-until says "You wake up." instead
of falsely claiming healing. Explicit reason overrides and localized `prompt.*` /
`result.*` text remain supported. Long message text scrolls and fits the viewport.
Keyboard/controller navigation shows focus decoration; mouse motion/click hides
it while native focus remains usable. Covered controls cannot activate behind
their prompt. Rebuilding hides and queue-frees the prior canvas so real button/
text-submission signals cannot free their emitter in the middle of dispatch.
See [focused polish evidence](evidence/PH-16-R1-UI-POLISH-2026-12-08.md).
The [popup/admission follow-up](evidence/PH-16-R1-POPUP-FOLLOWUP-2026-12-08.md)
checks real threat facts, outside clicks and zero/subhour/full-hour counters.
Heal-until displays the floor of actual elapsed game hours. The user's follow-up
confirmed that even a tiny recoverable deficit can consume one full game hour;
hourly recovery and Medical semantics remain unchanged.

The package-attested `rest_views.stage(provider, version, factory)` accepts the
existing trusted registration model, not a new executable mod runtime. A factory
returns a fresh unbound Control implementing `rest-view-v1`: bind, open, active,
close, back, refresh, route, retire and capabilities, with the published twelve
semantic target IDs. Signature/target validation precedes menu entry. A runtime
creation failure preserves gameplay and offers an explicit built-in view for that
opening; it neither changes configured precedence nor begins an activity. Required
owner validation/Stop/recovery remain mandatory for a replacement view.
Object argument classes and capability callback errors are checked, and a view
already queued for deletion is rejected as not fresh.
Targets describe semantics, not mandatory visible buttons: stock Back/Confirm/
Cancel use the current input handlers, and elapsed can be a tooltip/readout.

Native SAVE is **settled-only**. While rest or required settlement is unfinished,
save/quicksave cannot capture and load/return/replacement cannot abandon work.
After completion/Stop/interruption, existing CHAR v4, calendar-clock v1, MOVE v4,
NPC v3 and current other native owners capture their current facts. No new rest
payload, migration, cached safe boolean, UI pacing or finished-action history is
saved. Cold restore has zero offline time and no recovery/checkpoint replay; a
new request uses fresh threat and restriction queries. General active scheduler
SAVE and missing real-owner integrations remain unsupported.

The [December8 Status/Rest mod-support review](evidence/STATUS-REST-MOD-SUPPORT-2026-12-08.md)
records focused repairs. Rest participant binding rejects reentrant replacement;
callbacks check `rest_current` both before and after delivery and compare a scalar
registration epoch. Retirement invalidates the outstanding result before optional
guard fallback or iteration can authorize it. Epochs describe current bindings,
are not request histories, and have no native SAVE payload.
