# Periodic health effects — bounded native contract

The [December 10 resource extension](MAGIC_RESOURCE_EFFECTS_CONTRACT.md) adds
explicit fatigue/magicka pools and input units. Strongest selection groups by
action and pool and compares converted accepted power. Earlier statements that
other pools reject describe the original health-only increment.

User authorization: 2026-12-09, regeneration and damage over time through the
casting pipeline and shared enemy hooks, followed by a mod-support review/repairs.
Authority: MAGIC-006/007/008/009/010/017/018, IMP-034 and IMP-058. This extends
the [timed contract](MAGIC_TIMED_EFFECTS_CONTRACT.md); parent tasks remain open.

MAGIC owns current periodic contributions in `timed_effects.gd`. The existing
health receiver executes initial and scheduled payloads through its actual CHAR
and RNG bindings. This is not a synthetic cast. CHAR owns health, prevention,
death and actual loss/gain. TIME owns chronological publication and interruption.
UI/AV consume committed outcomes and ordinary casting/projectile/impact events.

The two first-party providers are `magic.timed-regeneration` and
`magic.timed-damage-over-time`, version 1.0.0. Effect definitions require duration
and magnitude. `magic.timed:profiles` supplies the family model, including
`pulse: {interval_units, magnitude: per-tick|fixed, defense: retained}` by
default. Duration and interval independently use the selected timing profile's
units. Interval is a positive integer up to 1,000,000. Existing timing
profiles support shared calendar boundaries and relative calendar/gameplay time,
with explicit advance/freeze behavior during authorized simulated time.

Positive duration admits one initial payload. The default N-round model then
pulses on subsequent shared minute boundaries strictly before expiry: N−1 later
payloads, no extra cleanup hit/heal. Relative profiles use the application phase;
shared profiles align the interval to its global period. Zero duration creates
no contribution or payload. Default magnitude is fresh inclusive base/increment
draws per genuine pulse using captured caster level and the admission-time
retained percentage. Fixed mode retains initial raw magnitude. No tick recaptures
caster stats, payment, interception or casting practice. Full-health ticks
discard excess. Ordinary damage does not break regeneration.

IMP-034 adds two explicit alternatives for **later** pulses. Use
`full-after-admission` for 100 percent or `save-each-pulse` for a fresh
RULE-017 save on an external living recipient. The latter retains
`periodic.save_origin` for the permission check. A disallowed save uses
full power. MAGIC checks the current defender, retaining each assigned
percentage only through that pulse's intake and release. Native preflight
checks the saved origin against the required source. Initial intake still
uses admission in either case. An unfinished pulse blocks capture.

Source-local extension/refresh preserves power, defense, attribution and next
phase without an initial payload or magnitude reroll. The source includes caster,
captured learned-entry/fingerprint, component ordinal, effect/variant, level and
retained percentage. Independent contributions remain distinct; replacement
admits a fresh initial payload/phase. Strongest periodic contributions compare
accepted mitigated initial magnitude within the same action; older ties win.
Suppressed sources age and advance phase without payload/RNG/backlog. They resume
only at a subsequent genuine pulse. Removal never reverses settled health.

At a timestamp, recipients sort by stable actor ID. Expiry for that recipient
precedes pulses; pulse ties sort by contribution application order. Each TIME
dispatch processes at most one recipient/payload, so scheduler passes can yield
without dropping same-instant work. All due work at a committed timestamp settles
before moving forward. Player death stops at that timestamp. A positive periodic
health loss during sleep/loiter interrupts that activity; zero loss does not.
The existing first-party TIME/MOVE bridge supports this composition only; it
does not qualify arbitrary due-owner profiles or rollback performed movement.

Current state retains captured power/attribution, accepted comparison strength,
expiry, next whole/fraction phase and a scalar pulse sequence. A pulse executor
holds only the current request, assigned draws, CHAR result and outstanding
reaction/release steps. It releases them immediately after the timed consumer
accepts the result. Timed admission and TIME dispatch similarly retain only their
outstanding consumer result. No completed tick/cast history or dedup set exists.
Recipient death/removal ends future pulses; original caster disappearance does
not end an independent accepted spell. Session retirement clears all work.

Native `magic-timed-native-v3` captures settled current state, never initial or
completed pulse work. Restore validates provider/model/clock/power and CHAR links,
preserves next phase and emits no synthetic cast, health payload or practice.
Unsupported earlier timed-native versions and changed required models/rates
reject safely; no silent deletion, refresh or guessed migration is provided.
Paid casting recovery and released flights retain their existing SAVE boundaries;
unfinished pulse/reaction/TIME work must settle before native capture.

Verification and review evidence will be recorded with delivery. Comprehensive
feature/project checks, broad matrices and Windows debug/release exports remain
deferred, awaiting explicit user instruction and authorization.
