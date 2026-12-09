# Spell projectile/impact mod support review

User request: review the newly delivered spell presentation and resolve issues.
Started **11:54:28 AM EST (UTC−05:00), December 9, 2026**, with a 45–90 minute
estimate. Reviewed the existing uncommitted presentation delivery atop HEAD
`3c3e686cac27da9c2812cdb7885b1f648ab3190d`; it was preserved. The prior broad magic
mod review retains its separate scope and evidence. Godot remains 4.7.2
`ed1daf0bf`; no native adapter, library or toolchain changed.

## Findings and repairs

1. **P2 — Valid logical audio targets rejected before menu publication.**
   `data/spell_presentation.gd` checked only authored `media.assets:targets`
   records. Audio targets declared by an AV owner, including `spellbook.open`,
   have no authored row until overridden. Aliases were also checked literally
   rather than through MEDIA's canonical identity. A valid profile using these
   references could fail the entire candidate. MEDIA now exposes a narrow
   detached `{id,type}` declaration query; startup binds the actual media owner
   in either enable order. The spell validator checks selected canonical DATA
   targets first, then the declared baseline type. It reports the offending
   reference and still rejects absent/wrong-type targets. This loads no script,
   invokes no baseline decoder during validation and grants no executable API.
2. **P2 — Failed optional impact evicts valid active feedback.**
   `av/spell_presentation.gd.present` evicted the oldest impact before trying to
   decode the new optional sequence. With a one-impact budget, a mod's unavailable
   classic record removed the still-playing valid contact and created nothing.
   Preparation now precedes cosmetic eviction; classified failure preserves the
   existing cue. Independent valid audio and actual casting/effects are unchanged.

The scope is the promised `av.spells` DATA sprite/audio surface, supported media
references, stable native/classic spell identities, publication/locking,
accessibility, finite cue lifetime and native reconstruction. Meshes, particles,
lights, trails and arbitrary executable VFX remain documented future work;
internal safety bounds are not claimed as unrestricted customization.

## Trace and verification

The maintained `spell_presentation_mod_cases.gd` uses actual installed package
and captured loose declarations/media, complete current startup composition,
ordinary PH entry, actual casting/geometry/health/CHAR and the real presenter.
It replaces/reorders/renames the complete profile resource, maps native and
converted classic spells, declares a new local-audio route, resolves a baseline
target/alias and an authored target with loose audio, and uses a nonzero steady
frame plus loose sprite geometry. Null visuals/clips exercise explicit omission.
Clinical grants, payload values, pool setup and clock driving are controlled;
they do not represent an autonomous enemy AI or new ordinary loadout.

Focused commands use `tools/verify_spell_presentation.ps1` stages `mod-review`,
`mod-invalid` and `mod-native`; the latter supplies a separate reader process.
All roots are isolated under `main_project/tests/.runs/`, with source/input hashes,
engine logs, assertions and captures. No real user mod/profile or classic source
is edited.

| Check | Evidence/result | Scope limit |
| --- | --- | --- |
| Initial target rejection | `spell-presentation-headless-301c5949b6334f33bb329d05c1c22b50` reproduces exactly three valid target/alias failures | Failed reproduction, not a pass |
| Optional impact eviction | `spell-presentation-headless-50d60dbbb3a945b08ecd4ddfcaa1c77b` reaches real overlapping contacts and loses the valid cue | Failed reproduction; classic-cast fixture setup also needed correction |
| Installed override / real owner and same-process native integration | 190 passed; `spell-presentation-headless-5e6b0f09380f414d99ae9d03d5da83a1` | Real player/NPC casting, classic heal, null cues, overlap failure and current SAVE |
| Rendered override / accessibility / mixer | 165 passed; `spell-presentation-rendered-69940c43df3c42c0ae7df44be91a9e13` | Reviewed actual sprite captures and mixed audio; physical listening remains human review |
| Invalid targets, alias replacement and identities | 11 passed; `spell-presentation-headless-2c9a9006518649cd9998ce7f26579304` | Atomic pre-menu rejection/recovery; canonical replacement resolves through alias |
| Fresh-process native/current cosmetic profile | 28 passed; same final native root | New 0.75m sprite height applies to restored flight, replacing writer's 0.55m profile silently |

The initial fixture mistakenly placed loose payloads outside the established
`Overrides/media/` intake and used a classic subtype from an unrelated fixture.
Those were fixture errors, corrected before the isolated target reproduction.
An initial repair also bound media before its normal later enable step; the
actual startup-order check exposed that and binding was completed at both
composition points. Original failure logs/results remain retained. They do not
count as successful qualification. The initial classic fixture also exceeded the
actual caster's magicka (rejected correctly); a new one-point classic source is
decoded from consistent raw bytes and costs five through the unchanged real cost
model. The first cosmetic-reader attempt edited loose bytes after automatic
startup had already captured them. Staging that edit before controller.start
correctly exercises a new application's intake. One fixture job was stopped to
replace an unavailable guessed NPC-roster call with the actual enemy owner API;
its incomplete result is retained and is not a pass.

The final native run measured 1,000 detached target-declaration queries at 1,356µs
total with the complete current adapter/data composition and real mods present.
Spell reference validation took 141µs plus 1,721µs for its detached input projection;
the isolated pre-fix target reproduction took 138µs plus 1,749µs. These are bounded
observations, not latency acceptance budgets or a broad performance claim. The
new declaration lookup performs no decode or catalog reconstruction. Original
delivery evidence for unchanged codecs, gameplay and earlier bounds remains
version-scoped; this review does not claim to repeat the whole prior matrix.

The rendered check used D3D12 Forward+ on Intel UHD Graphics 630. Reviewed
`spell-flight.png` / `spell-impact.png` show the authored sprites at real flight
and contact positions. The actual spatial mixer capture contains 6,656 stereo
frames at 48kHz, peak 0.144256; mute/unmute changes that active voice. The package
tone/sprites are verification media, not shipped asset changes. Live nonzero
steady-frame and Blood preferences, null suppression, current resource provenance,
and exact NPC spatial casting pass. Edits to loose profile/image files during the
run are not adopted; return to title retains the content lock.

## Remaining gates and cleanup

Human acceptance, parent tasks/M3,
full source-catalog qualification, comprehensive regression/integration/stress/
performance/platform checks and all Windows debug/release exports remain open.
Comprehensive checks and exports are **deferred, awaiting explicit user
instruction and authorization**. This mod review does not authorize them.

Compacted 10 exact owned inactive GUID roots after all launchers returned and
ordinary engine/decoder inventory was empty. Removed 311 disposable files /
3,211,824 logical bytes after verifying 304 archived unique-input members and
88 retained evidence hashes. Independent post-cleanup verification checked the
archives, evidence and absence of disposable payloads. Retained 98 files /
2,068,795 logical bytes in those roots, excluding the small shared audit;
allocated storage is unmeasured. Original failures, source/fixture identities,
native/mod/settings inputs, separate writer/reader loose policy snapshots,
reviewed images and actual mixed-audio captures remain. Exact containment and
no-reparse checks guarded removal. No copied project, full build or export was
created or retained; no unrelated root, user profile, reference/base/external
data or installed tool was removed.

Audits are in `main_project/tests/.runs/spell-presentation-mod-dev/`: exact owned
manifest, deletion plan/result, independent cleanup-verification.json,
source-freshness.json and retention.json. All 522 recorded files match the final
native, rendered and invalid-content evidence, including fixtures and launcher.
No code changed after those passing runs. Changes remain uncommitted for review.

The metadata-only retention sample is 23,335,310,736 logical bytes /174,049 files,
with no reparse traversal; its eight largest older consumers remain protected.
No historical content audit or deletion was performed. All local links in the
13 changed/new Markdown documents validate; final `git diff --check` passes.

Completed **12:17:50 PM EST (UTC−05:00), December 9, 2026**;
elapsed 23 minutes 22 seconds. Both concrete defects are repaired; no unresolved defect
remains in this reviewed bounded sprite/audio scope. Changes remain uncommitted.
