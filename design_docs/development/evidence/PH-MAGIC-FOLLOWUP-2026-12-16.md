# PH magic follow-up, 2026-12-16

[Assignment](../handoffs/PH-MAGIC-AUDIT-FOLLOWUP-PROMPT.md) ·
[prior audit](PH-MAGIC-SYSTEM-AUDIT-2026-12-16.md) ·
[decision amendments](../../design/GAMEPLAY_DECISIONS.md) ·
[working mod examples](../../../main_project/content/magic/README.md)

Windows, Godot 4.7.2 stable ed1daf0bf, uncommitted work over
`03af22b3e24212e343fc01625ebd61affbf64047`. Paths in the implementation
notes start at `main_project/`. The supplied audit and both prompts are
unchanged. All fixture writes used disposable roots. Sources are project
configuration and the approved user changes. The existing media adapters
read local classic assets. No new external material, binaries or licenses.
The standing DFU MIT references remain in the original data provenance.

## Player behavior and ownership

* DATA publishes one `starter-open` and one `starter-lock`. Both are fixed
  Magic projectiles. A designer can instead author either as Magic touch
  or explicitly retain prepared self magic. There is no extra starter grant,
  per-cast toggle or new missile implementation. Both direct operations
  must be singletons. A sibling could otherwise survive a refunded miss.
* MAGIC owns the unpaid ready selection and wind-up. F or Inventory Use closes
  into the aim notice. Recast selects the same released spell for fresh aim.
  Activate consumes the edge. Abort can cancel a pending direct wind-up.
  Normal actor touch still falls through on no eligible actor. Door touch
  requires both the unobstructed contact volume and a forward witness at
  admission and again at release. A refusal retains readiness without debit,
  a last-spell update or practice.
* At release MAGIC captures current skill, power, definition, authored
  settings, aim and actual debit. AV uses the existing presentation profile.
  MOVE binds only the first hit to a current physical door or its open leaf.
  The visit, ticket, incarnation, revision, definition, capabilities, player
  access and stationary state must agree with LOC. Looking elsewhere during
  flight has no effect. A numerically strong lock is still an attempt.
  A guarded layout override can explicitly set `magic_protected`. Its model
  and raw lock must match. No special power is inferred from an unknown provider.
* A valid contact pays and trains once. Apply the single stock chance
  min(100, 75 + 2 × level), then compare the locked difficulty to captured
  level or set the unlocked door's difficulty to that level. LOC owns
  lock state, unlock sound and opening or closing requests. Clearance
  can delay motion without reverting the committed lock. Invalid impacts
  and expiry draw nothing. CHAR recovers at most the original debit up to
  current capacity. There is no lockpicking award, activation or actor effect.
* A prepared self spell retains charge, power and replacement rules. Its
  practice waits for the first eligible use. The two-power picker uses the
  existing Grab/Talk and Info behavior. Canceling the picker preserves the
  powers. Abort removes preparations. The prepared policy does not change
  direct delivery. A future LOC-003 static entrance needs MOVE-020 lock
  persistence. The spell cannot move static art, enter, transport, authorize
  access or bypass LAW. Entry remains a distinct interaction.
* Recall reports the committed local result after the choice closes. Cancel
  stays quiet. A blocked arrival preserves the old anchor. A successful one
  applies the authored consume flag. MOVE permits the settled PH mechanism
  bridge only after checking for pending motion work and attached support.
* Identify displays release cost in the list and both costs in the effect
  panel. Sorting and color use release affordability. The picker shows
  available magicka, batch price and the completed count, including zero
  successes. Invalid selections and insufficient funds keep the picker open.
  Each valid batch pays once. Only the first positive payment earns the
  Identify contribution. Other entries retain their normal release awards.
  The active practice policy controls school aggregation, payment basis and
  integer ratios. A same-school heal still trains immediately.
* Timed effects report actual source creation or lifetime extension. MAGIC
  uses accepted hostile work for concealment and matching peace. The sensing
  provider also checks that decision before reacting. Later damaging pulses
  can alert an unprotected target but cannot break renewed protection.
  No new scan runs during idle intervals. Positive physical D0 still uses
  COMBAT's own route.
* The replaceable `training-silence` alias uses the same Illusion model,
  recipient, duration, chance and defenses as Silence. Only the chance
  coefficient changes from 1 to 0.5. The ordinary skill-10 quote is 18.
  No global pricing or starting-stat changes. The separate enemy spell
  retains the original cost model and quote 37. Seven missing descriptions
  now have text, with separate prepared and training copy.

## State lifetime and SAVE

| Owner and current work | Consumers and release |
| --- | --- |
| Casting readiness and wind-up | Input and release use the current learned entry. Replacement, interruption where applicable, Abort or release ends this input attempt. A loaded selection requires a new edge. Recast points to the actual release independently of awards. |
| Released projectile and receiver ticket | Collision uses remaining travel and the original payload. The health receiver owns one pending delivery until contact or expiry settles. Live door work is dropped on terminal player death or retirement. No credit transfers to the next session. |
| Door result in delivery | The roll, LOC result and outstanding CHAR practice or refund are retained only during recovery. Advance phases before acknowledging results. Release the vital receipt after confirmation. Emit one result, finish the receiver and remove the flight. No replay on restore. |
| Prepared source | Charges persist until used, canceled, replaced or retired. Retain original practice terms only until first eligible use. Shared-school awards clear the matching entitlement. The source may still have remaining charges. |
| Identify choice and ITEM batch | The current token, offered choices and pending entitlement serve only the open picker. Exact paid selection and unfinished ITEM decisions survive a lost reply. Release each decision after the item write and erase the entitlement after practice. Advance token and clear the batch on acknowledgement. Cancel cannot drop committed work. |
| Recall | Only the current local anchor survives a completed picker. Replace on successful capture, consume according to policy on arrival or release on retirement. |
| HUD and AV | Presentation uses scoped finite notices and current flight descriptors. Late results cannot overwrite a newer aim. Neither presentation work nor completed outcomes enter SAVE. |

Object snapshots use `magic-objects-native-v2`. Earlier charged shapes are
incompatible. The nested casting v2 flight shape adds an operation only for
direct doors. Validate the current definition, learned source, player,
payment, captured power, practice and effect fingerprints, flight dimensions
and lifetime before replacement. Bind the restored session and current
content ticket afresh. Open pickers and incomplete commitments block capture.
Required changed spell and model fingerprints also reject incompatible
snapshots. No migration or conversion of a charge to a flight.

## Focused routes and investigation

The asset, engine and file identities live with each run. The launchers check
unchanged inputs over each successful process. All checks below use real
production owners and PH geometry unless identified as fixture data or
a controlled assertion. The headless selector controls and rendered checks
are independent. The editor executable's Windows certificate-store diagnostic
was present at startup. It did not affect these offline runs.

* On the PH landing, `placement-00001/record-00284`, model 55005,
  raw 16 resolves to difficulty 2. The HUD course uses real F, Enter,
  Activate, Q and C input. At level 1 a blocked shot fully refunds. The
  next paid roll fails, then a successful chance fails the power check.
  Each genuine attempt spends 5, trains Mysticism once, draws once, leaves
  lockpicking unchanged and keeps the door shut. At controlled level 2
  the cast spends 5, trains once, unlocks and requests opening. The
  character actually walks through. The earlier interaction target becomes
  stale. Inspected captures show “Cast at a locked door.”, “Unlock Failed.”,
  “Lock is too powerful.” and “Unlock Successful.” including after turning
  away. Inventory Use reaches the same aimed selection and restores gameplay
  control. The prepared version is a separate explicit content override.
* The first range setup backed the caster against a wall at the landing.
  A second setup in the upper hall exposed a genuine stone jamb hit on a
  clear centre ray. The first solid was a static shape before the leaf.
  Both refunded correctly. Kept the stock 0.45 m projectile radius. Setup
  now finds clearance for the sphere while actual casts still sample the
  live view. At `placement-00005/record-00001` a 0.4 m lateral aiming
  adjustment clears the jamb. The tests check Lock on closed and open leaves,
  Open on the secured door, delayed contact after turning, wrong state,
  replenishment between debit and refund, and recovery after LOC, practice
  and CHAR credit. A current-lock rejection also leaves practice and
  draws unchanged. The touch course turns away during wind-up and requires
  fresh input, then unlocks, opens and closes the actual landing door.
* The contacts course uses a controlled 2 m/s, 1 s life. It checks stale
  revision, overlapping shots, pause, ordered expiry, one refund per
  flight, no expiry impact cue, older results behind a newer readiness
  prompt and terminal player death via a real spell. A separate Explore
  fixture uses a live rat for both a real paid Silence and a harmless door
  interception. Its first cast uses the original 25-point pool with no
  refill, leaves 7 and refuses the next Dart without spending.
* The flight writer rejects changed debit, substituted operation, missing
  school terms, source substitution, changed rules and wrong speed. Two
  ordinary pre-impact generations restore in another process, one each
  for a miss and a successful hit. The readied second selection still
  needs input. The reader observes the exact remaining travel, no launch
  replay, one impact and no extra payment, refund or award on the next step.
* The billing course opens pure Identify at zero, tries unaffordable,
  empty, duplicate and stale submissions, cancels, then mixes a real heal
  with a zero-chance Identify. Recovery after payment, ITEM and practice
  preserves one batch price. Two failed batches charge twice, show
  “0 of 1 items identified.” and award Identify once. The same-school
  variant awards the ordinary component separately. The authorship case
  also recovers a successful item change through the actual stock checkbox.
  The first rendered list clipped the name after a long quote. The revised
  view shows “0 - Identify” alongside “0 now / 5 per batch” in the effect
  panel at 0/25. Inspected the popup, picker and result.
* The old Recall guard rejected every registered moving-support provider,
  even on ordinary settled PH ground. Narrowed that guard without dropping
  the support, reconstruction, clearance or motion-debt checks. The test
  initializes the real automap before saving while automatic physics is
  suspended. Verified no-anchor wording, quiet cancellation, capture,
  blocked and successful arrival, reusable and consumed anchors and native
  restoration without another payment. Inspected the gameplay no-anchor
  notice and paid picker.
* The MA-04 package is independent of the rejected MA-05 package. A first
  test order changed the original DOT resistance draws. It produced a
  zero modified pulse and a distinct next source. Restored the original
  controlled sequence before adding the refusal tests. The recovered DOT
  now damages, extends the same source without a new initial pulse, breaks
  matching peace on admission and preserves renewed peace and concealment
  on later pulses. Actual zero-duration self Silence preserves Normal
  Invisibility. Actual accepted Silence breaks Normal and the overridden
  True Chameleon while leaving True Invisibility. Healing and buffs
  preserve all four. Focused decision inputs separately check rejected
  applications, zero admitted drain, zero modified strength, absorption
  and periodic events. These input assertions do not constitute a new
  qualification of all defense providers.

## Cost and scaling

The original moving sweep exposes a point and safe/unsafe fractions.
The initial overlap query already returns colliders. Reuse those bindings.
A second ray from the current camera could miss a radius hit, go through
a wall or select a different target after a turn. For a moving solid
hit only, resolve at the unsafe boundary with one bounded overlap query.
Reject ambiguous and saturated results. The opt-in aggregate observer
stores counts, never per-frame histories. No extra per-frame targeting
pass or persistent scene scan was introduced.

| Physics calls per swept step | One nearby blocker | Four coincident blockers |
| --- | ---: | ---: |
| Ordinary clear / impact | 2 / 2 | 2 / 2 |
| Door clear / solid impact | 2 / 3 | 2 / 3 |
| Door initial overlap | 1 | 1 |

The sweep uses MOVE's existing batched actor poses and earliest capsule
fractions. The solid wins ties. A successful door touch additionally
requires its separate forward-ray witness. The counts above are projectile
queries and exclude setup, touch witnesses and analytical capsule math.

The stock composition check first surfaced exactly 33 new records. One
`training-silence` row each in magic.definitions, magic.casting and
magic.timed plus 30 spellbook text entries account for 39,708 → 39,741.
The 70 domains and 88 resources remain unchanged. The reviewed inventory
was updated after reconciliation. A fresh stock run passed all 11 checks.

The existing control and growth stages used one real rat in an isolated
PH encounter, a fixed zero seed, 60 Hz physics, 60 FPS cap, headless,
skill 10, a paused book and 50 magicka via controlled intelligence on
both sides. The full DATA adapter set was active. Growth adds eight
authored grants to the same catalog. Six loops capture every learned
entry, quote it, then separately rebuild the list and verify agreement.
Times are milliseconds unless marked. Each warm column is the median
of the last five loops. Each preparation observation measures one
`select_folder` call through validation, separate from the consumer.

| Rows and build | Preparation (s) | First quote / rebuild | Warm quote / rebuild | Paid Dart course |
| --- | ---: | ---: | ---: | ---: |
| 38 before | 16.147 | 14.117 / 15.932 | 16.177 / 16.624 | 46.255 |
| 38 after | 15.566 | 13.657 / 15.821 | 13.935 / 15.709 | 32.190 |
| 46 before | 16.414 | 18.148 / 21.107 | 17.454 / 18.952 | 34.861 |
| 46 after | 15.543 | 17.416 / 18.538 | 17.111 / 17.908 | 32.985 |

All rows agreed. No observed growth beyond the extra list work or obvious
shift to preparation or the first measured loop. The single-cast course
includes fixture and scheduling time. Every Dart hit `enemy-1`, paying
37 before and 18 after. The new probe counted one two-query clear step
and one two-query impact on both after runs. The earlier sweep used those
same calls by inspection. This sample cannot establish a general speedup
or a frame budget. The original audit P loop used a different population
and fixture. Its 13.11 / 14.28 medians are background only. Larger
catalogs, full crowds and platform timing remain unmeasured here.

## Further reproductions and repairs

* A stale physical fixture omitted the current thief and archer bow
  tactics. Kept those tactics alongside its authored NPC casts. The
  refreshed course reached real D0 but stalled waiting for another
  hostile cast. A short assertion at the first spell showed a one-point
  Shield debit, zero health loss and an incorrect non-hostile decision.
  `scripts/magic/health_effects.gd` now treats actual consumption of
  protection as meaningful. Spell Absorption is still an interception.
  The repaired physical course passes 92 assertions covering the
  Shield debit, D0, commitments and restored peace.
* The dedicated refusal route additionally drove real casts through
  `scripts/magic/timed_effects.gd`, resource owners and the shared
  hostility decision. The first strength drain used the available
  attribute. The second requested 1,000 and admitted zero. It preserved
  Normal Invisibility, as did the resisted area spell, missed projectile
  and actual self-absorption. It checked the current NPC's protection
  after resistance and release of all unfinished work.
* The first rendered prepared HUD passage exposed a stale CHAR revision
  when activation trained during pending MOVE work. In
  `scripts/magic/object_spells.gd` the prepared path now settles the
  actor boundary before an award and rechecks the current power, door
  and access. `scripts/char/actor_state.gd` also rejects a practice write
  against a reserved revision. The rendered landing rerun
  passed 58 checks including passage. The separate rendered doors case
  passed 58 checks including the two-power choice. Inspected the
  “Lock Successful.” result after that picker closed.
* The longer range course initially assumed a distant door was absent
  from the interaction projection. It could still be identified. The
  test now checks the actual 3.2 m policy against door distance. In the
  rendered course the door centre was 6.09 m away. Inspected the missile
  near 2 and 4 m, then the result after turning. The renamed Lock popup
  showed a 100% chance and the custom label. A delayed list focus request
  could run with an effect description already open. Guarded the callback
  against every modal in `scripts/ui/spellbook_view.gd` and added a
  rendered popup focus and dismissal check.

## Concluding mod support review

**The review found one more text routing defect.** A custom LOC profile
worked, but a text replacement could be skipped by a single prepared
activation or the two-power picker. This affected visible wording and
localization. `scripts/magic/object_spells.gd` now identifies a prepared
operation on its own result. `scripts/move/world_interaction.gd` carries
that distinction to the HUD. `scripts/session/session_shell.gd` and
`scripts/ui/gameplay_hud.gd` share the door lookup with direct casts.
A normal mechanism can also return `locked` and must keep its own message.
The `doors` regression uses the same loose “WARD secured.” override for
a single activation and the actual choice, plus a controlled ordinary
interaction with that same result code.

* **Publication and attribution.** Inspected the path from discovered,
  enabled manifests through ordered patches, candidate validation,
  immutable point queries and content locking. In
  `scripts/magic/definitions.gd` a common resolved-provider check now
  rejects two executable choice providers, including Recall with Identify,
  or any sibling on a direct door. `scripts/magic/health_effects.gd`
  enforces the same rule. Structural inspection still worked. In the
  controlled `conflict` candidate an enabled package introduced a second
  choice, a duplicated direct component and a missing reference. A loose
  name change on each row did not take blame. Both conflicting slots
  were named. Omitting the responsible `objects.fixture` contribution
  from `spells.json` rebuilt the spells and retained all three names.
  The bad candidate published nothing. Replacing the active publication
  was separately refused and Recall still resolved. These are distinct
  checks of invalid publication and the live content lock.
* **Targets, cost and presentation.** `scripts/data/object_spell_rules.gd`
  accepts a supported subset of the fixed targets with Magic. Package
  grants drove both touch choices. The projectile route followed
  `magic.casting` through `scripts/magic/casting.gd` and CHAR. A loose
  price of 9 earned 4 under half of actual debit on a valid hit.
  Intervening restoration to 24 allowed just one point back on a miss
  at maximum 25. It earned no practice. The ordinary Magic profile in
  `av.spells` supplied a 0.88 m flight height. Inspected “Seal the portal”
  in the description and “Sealed by MAGIC.” after contact. The supported
  art change used the production flight renderer.
* **Prepared powers, guarded targets and Identify.** The `authoring`
  route published a guarded raw-16 landing and a named prepared alias.
  Real projectile and single activation refusals showed “WARD holds.”
  without consuming an attempt. The loose `magic.objects` change won
  over two package charges. After verifying the guard the fixture
  explicitly cleared just that protection to test the remaining rules.
  The too-strong lock stayed locked, charges went 3 → 2 → 1 and only the
  first use trained. The self bundle with Identify used the actual
  checkbox. After ITEM recovery the paid item disclosed “Runed vessel”.
  The French lookup returned “Trois essais.” Inspected the rendered
  English popup “Three tries. Use a door.” and its focus check. The
  separate rendered `locks-mod` route verified real mode precedence,
  two-charge preparation and the installed LOC line “The tumblers hold fast.”
* **Utility and defenses.** The reusable `magic.counter` Recall policy
  reached actual arrival and the current anchor snapshot. The loose
  `magic.timed` break flag affected only its selected Chameleon source.
  The independently priced Illusion alias reached the same timed
  receiver. The `refusal` fixture also drove the modified defense and
  price models through publication and game owners. The appearance
  course used a deliberately expensive loose control for the low-funds
  color, leaving the new starter usable.
* **Lifetime and compatibility.** Inspected immutable profile reads,
  content locking, release of outstanding awards, charge and flight
  validation in `scripts/magic/{object_native,casting,native_persistence}.gd`.
  The native and flight tests exercise real saves with disposable
  storage. Effect, practice or charge policy changes cannot silently
  reinterpret the corresponding pending state. No new script capability,
  executable provider, adapter, asset format or trust setting was added.

The repaired prepared path passed 59 headless and 61 rendered
assertions. The protected authoring case passed 62 headless and the
installed LOC response passed 30 rendered checks after the same change.
The earlier 65 rendered authoring assertions include modal focus,
dismissal, the localized alias and the explicit protection. No actionable
mod support defect remains in the reviewed scope. Unverified boundaries
are listed below.

## Reproduction and limits

Use PowerShell from the repository root. For example, run
`& ./main_project/tools/verify_magic_objects.ps1 -Mode rendered -Stage direct`.
Choose the matching mode from the root name and the stage in the ledger.
The native and flight writers launch their corresponding reader. These launchers cover the following routes.

* `verify_magic_objects.ps1` for direct and prepared spells, touch,
  contacts, starter, control, growth, billing, publication and SAVE.
* `verify_magic_utility.ps1` for dot, refusal and physical.
* `verify_magic_traversal.ps1` for recall.
* `verify_magic_selection.ps1` for item-use and appearance-native with its reader.
* `review_ph_hud.ps1` for the landing and prepared variants.
* `profile_launch.ps1` for the stock inventory only.

For human review, enter the PH lock landing. With the door in view use F,
select Open and press Enter. Check the prompt, then Activate once. Q readies
the released spell again. C aborts. Compare the level-1 power refusal after
a successful roll with level 2 on the same lock. After opening, aim at
the open leaf for Lock. Try Inventory Use for the spellbook. In Explore,
inspect Identify, open at zero and compare with a funded batch on an
unknown item. Try Recall before setting an anchor, then set one, move and
return. For the prepared style use the guide's self patch in a disposable
profile and activate the door in Grab or Talk. Check Info separately.

**Interrupted process.** The last rendered direct recheck first exited
with Windows status 0xC0000374 after logging the two enabled packages.
There was no assertion report or script diagnostic. The clean retry
passed all 52 checks, including the direct text overrides. The source
identities, parsed fixture settings apart from the disposable root, 17
package files and four loose files matched. The list focus warning was
absent on this run and the prepared popup rerun. The failed process
does not count as a pass. Its cause remains unresolved.

**Coverage reuse.** The ledger records every attempt, including setup
failures. Later observations supersede earlier results only where the
path changed.

* The first landing setup lacked range for its beyond-touch assertion.
  The revised landing checks actual passage after the leaf swings.
  The longer upper hall shot independently verifies range. Rendered `locks-open`
  covers 49 checks and the later headless run 45 including the Abort
  prompt check. The expanded flight writer/reader replaces the initial
  pair with 49 / 42 checks, including a selection before impact. Prepared
  native validation and the appearance reader remain separate cases.
* Both modes exercised touch, projectile, Identify, Recall, DOT, prepared
  activation and the starter. The final rendered billing case includes
  the additional same-school award. The new refusal cases and controlled
  overlap counts were headless. The tests with actual player input and
  screenshots complement those deterministic owner checks. Fault switches
  simulate lost responses at specific owner boundaries.
* The last presentation changes affect popup focus and the resolution
  of prepared text. The dedicated modal, guard, prepared single, picker
  and installed-profile checks cover these paths. They change no
  publication inputs, flight or save fields, contact math, charge or
  practice decisions. The corresponding earlier observations are reused.
  Each root identifies the inputs used by that particular run.
* Inspected the updated branch of `tests/automap_ph_route.gd` and its
  `tests/ph_lift_physics_cases.gd` casting helper. It readies and attempts
  the actual spell, waits 22 frames, then the route waits for motion.
  Only a previously unlocked door needs ordinary activation. The full
  automap journey was not rerun. Its traversal assertion remains in place.

The custom Spell Maker and purchase flow (IMP-047), static entrances
(LOC-003 / MOVE-020), exterior transitions, LAW, quest and artifact
exceptions and container spells remain outside this delivery. MA-03,
MA-09, MA-10, general Dispel feedback and the MP backlog remain separate.
Soul Trap received prose only. Its survival behavior and notices did not
change. No wider mod, language, media, defense or platform certification.
Comprehensive qualification, broad regression, stress/platform sweeps and
Windows debug/release exports remain **deferred, awaiting explicit user
instruction and authorization**. No parent task, joint gate or milestone
is closed.

## Retained evidence

The ledger covers 63 exact task-owned roots. After all launchers exited,
checked location, activity and reparse points. Preserved reports, source
identities, logs, captures and unique fixture or save inputs. Verified
archive members by SHA-256 before removing generated working copies and
reproducible caches in 61 roots. One successful stock launcher had
already compacted its own outputs. The tools root holds the exact list,
parser log and cleanup script. No disposable user, roaming or local
directory remains. Retained 694 files, 21,707,107 logical bytes at
cleanup. The prior audit and all unrelated roots were untouched.
Global storage was not measured.

## Changed files

Repository-relative paths, including this note.

* `design_docs/design/` — `GAMEPLAY_DECISIONS.md`
* `design_docs/design/systems/MAGIC/` — `MAGIC-003.md`, `MAGIC-004.md`, `MAGIC-005.md`, `MAGIC-012.md`, `MAGIC-024.md`, `MAGIC-025.md`, `MAGIC-027.md`
* `design_docs/design/systems/MOVE/` — `MOVE-018.md`, `MOVE-021.md`
* `design_docs/development/` — `MAGIC_CASTING_PIPELINE_CONTRACT.md`, `MAGIC_DEFINITIONS_SELECTION_CONTRACT.md`, `MAGIC_OBJECT_UTILITY_CONTRACT.md`, `MAGIC_SPELL_PRESENTATION_CONTRACT.md`, `MAGIC_TRAVERSAL_RECALL_CONTRACT.md`, `MAGIC_UTILITY_SOCIAL_CONTRACT.md`
* `design_docs/development/evidence/` — `PH-MAGIC-FOLLOWUP-2026-12-16.md`
* `design_docs/development/tasks/` — `IMP-033.md`, `IMP-034.md`, `IMP-042.md`, `IMP-058.md`, `IMP-064.md`
* `main_project/content/loc/` — `mechanism_profiles.json`
* `main_project/content/magic/` — `README.md`, `object_spells.json`, `timed.json`, `timed_costs.json`, `timed_spells.json`
* `main_project/content/text/` — `spellbook.csv`
* `main_project/content/ui/` — `hud.json`
* `main_project/scripts/char/` — `actor_state.gd`
* `main_project/scripts/combat/` — `magic_contact_world.gd`
* `main_project/scripts/data/` — `mechanisms.gd`, `object_spell_rules.gd`
* `main_project/scripts/item/` — `magic_utility.gd`
* `main_project/scripts/loc/` — `mechanisms.gd`
* `main_project/scripts/magic/` — `casting.gd`, `definitions.gd`, `health_effects.gd`, `native_persistence.gd`, `object_native.gd`, `object_spells.gd`, `recall.gd`, `timed_effects.gd`, `utility_effects.gd`
* `main_project/scripts/move/` — `placement_authority.gd`, `world_interaction.gd`
* `main_project/scripts/session/` — `m2_encounter_facts.gd`, `native_local_provider.gd`, `session_shell.gd`
* `main_project/scripts/ui/` — `gameplay_hud.gd`, `hud_notices.gd`, `spellbook_text.gd`, `spellbook_view.gd`
* `main_project/tests/` — `automap_ph_route.gd`, `magic_object_cases.gd`, `magic_traversal_cases.gd`, `magic_utility_cases.gd`, `ph_lock_cases.gd`, `physical_spellbook_cases.gd`, `spellbook_appearance_cases.gd`, `stock_composition.gd`
* `main_project/tools/` — `review_ph_hud.ps1`, `verify_magic_objects.ps1`, `verify_magic_utility.ps1`

## Root ledger

Paths relative to `main_project/tests/.runs/`. The ledger includes unsuccessful
investigations for diagnosis only. The stages map to the launchers
above. Each paired writer and reader shares a root but runs in separate
processes. The retained results include exact test inputs and observations.

| Root | Stage | Outcome and assertions |
| --- | --- | --- |
| `ph-magic-followup-1632` | parser and evidence tools | No gameplay run |
| `magic-objects-headless-bd8ab869de5146c48e10a379534f9c0b` | control | Pass 29 |
| `magic-objects-headless-0f711857353c4e7b99626229fd24694e` | growth | Pass 29 |
| `launch-audit-headless-ae8d2b41d80e440cacb169fd9b852ef0` | stock | Failed course, 11 |
| `launch-audit-headless-8e06c0e95f1e46d6b649e805ae84e89d` | stock | Pass 11 |
| `magic-traversal-headless-01caf7663c5c472eae8e9f47f8d79ff4` | recall | Failed course, 105 |
| `magic-traversal-headless-34fb8b08a75649fcb71229628dc15a3a` | recall | Failed course, 146 |
| `magic-traversal-headless-1077645ec42846379454007b21e064fc` | recall | Pass 157 |
| `ph-hud-headless-268bfd016e214f34a538e5c57b4093ca` | locks-open | Failed course, 40 |
| `ph-hud-headless-b25d3405c87c4e309b9e3691ef22e96d` | locks-open | Pass 44 |
| `magic-objects-headless-06656bb49f794e0682e5ee37869d6b79` | doors | Pass 52 |
| `magic-utility-headless-5334eeb1aab541f18aa86d6037259d1d` | dot | Failed course, 88 |
| `magic-objects-headless-ce09e6aa0164483d864aa2e1877695e6` | conflict | Pass 7 |
| `magic-objects-headless-c3194d7659084d0d939c3b9f3d9a027f` | touch | Pass 32 |
| `magic-objects-headless-612791784c044142a5828283a6465c7e` | direct | Failed course, 23 |
| `magic-objects-headless-cdc2b44c78c44d828803da497dbf269f` | billing | Pass 37 |
| `magic-utility-headless-8ae9a280c6334d459cb8d9fc9dd5f9a8` | dot | Pass 92 |
| `magic-objects-headless-82172c65ec694f79a4dbbd1dcdfcb72a` | direct | Failed course, 23 |
| `magic-objects-headless-3ec7b7751a2c48a99f6eeb0ac7bba546` | starter | Pass 19 |
| `magic-objects-headless-2100d025ac00436a8240b18f04463676` | direct | Pass 47 |
| `magic-objects-headless-ab5f84b07826452aa9c231ac7b98244f` | flight / flight-reader | Pass 41 / Pass 38 |
| `magic-objects-rendered-55cbd3a7311d48d5b813e2bf0fed02e2` | billing | Pass 40 |
| `ph-hud-rendered-20d6649c14d540a9ae83d8e1e08c9832` | locks-open | Pass 49 |
| `magic-objects-headless-7db5c3f328e7472eabda57394a6cebc4` | contacts | Pass 48 |
| `magic-objects-rendered-aee7419981684b54bfdd940f5ddb689f` | direct | Pass 48 |
| `magic-objects-rendered-5838898a29bb46f0858dc871b927da58` | starter | Pass 23 |
| `magic-objects-rendered-ee87dc846e7f408aae275fa514de7cd8` | billing | Pass 40 |
| `magic-selection-rendered-cf536d7f304142bab6f3aab9b4372794` | item-use | Pass 74 |
| `magic-objects-headless-4082653f718f4c62b7fdaece067d32a6` | authoring | Pass 60 |
| `magic-objects-headless-48fdf8357a4645469335f8cca686b378` | billing | Pass 40 |
| `magic-utility-rendered-e40559cc32c34b72905febbfe5c5073f` | dot | Pass 92 |
| `magic-traversal-rendered-748fb993d1cd4802bbe137e7f60b0d6e` | recall | Pass 161 |
| `magic-objects-rendered-4d80687d64614fb0827e3b17dd4d039f` | touch | Pass 32 |
| `magic-objects-headless-6ae22ae390b14503ab09d0c037b9b33e` | flight / flight-reader | Pass 49 / Pass 42 |
| `magic-objects-headless-c6ab8a27149a469aae3800d3a14f20d8` | doors | Pass 55 |
| `magic-objects-headless-03e4ba4018844c24bf7bebaf75fdbaad` | native / native-reader | Pass 114 / Pass 46 |
| `ph-hud-headless-5b83b3cee0394e099876e9ef5295e528` | locks-open | Pass 45 |
| `magic-utility-headless-a6ce21820f6d4cbb96adafca79c30cca` | physical | Failed course, 1 |
| `magic-utility-headless-e30d24bb11b943cd9664924231fe7acf` | physical | Failed course, 64 |
| `magic-objects-headless-bc682f4990a84aafb7d1489167bffd77` | touch | Pass 32 |
| `magic-objects-headless-28535beb4719402e8102262e2ecfc69d` | direct | Failed course, 47 |
| `ph-hud-rendered-8de3e5e5f14f4fd092e44457936d0419` | locks-prepared | Failed course, 37 |
| `magic-selection-rendered-a7aea0a1a16b410783fb62d8d72fb08b` | appearance-native / appearance-reader | Pass 77 / Pass 15 |
| `magic-utility-headless-d5c98c4325e943108ca4061613fa1204` | physical | Failed course, 64 |
| `ph-hud-rendered-6b0eef791e8c4f5ebf4fb21610dea34a` | locks-prepared | Pass 58 |
| `magic-objects-rendered-a0cd82d3f1d94d1aab7a36a5ebf60b7e` | doors | Pass 58 |
| `magic-objects-headless-8b232bb18fff42c8bf5fd2a045acb2c5` | conflict | Pass 14 |
| `magic-utility-headless-21c1452c74084802a24122db89a771dc` | physical | Pass 92 |
| `magic-utility-headless-941d7f16b54a41d6bed5c5178c97a5a3` | dot | Pass 92 |
| `magic-objects-rendered-7105bfb1cc7a41afb1d55ba82d97a580` | billing | Pass 43 |
| `magic-objects-rendered-01ba7c7626c74326b2f680e80b5370b2` | direct | Pass 52 |
| `magic-utility-headless-f160964099104a72a26534c409b367cf` | refusal | Pass 44 |
| `magic-objects-headless-287ec20610ea4b36b7784ed77f24b2bc` | direct | Pass 47 |
| `magic-objects-headless-29cfbd2c1a14408b8b5af04537a7cd8e` | control | Pass 29 |
| `magic-objects-headless-164ff368447543e59324ba7bc6b61ce8` | growth | Pass 29 |
| `ph-hud-rendered-97349d6636a24b06b4bbc26d3f4c16b5` | locks-mod | Pass 30 |
| `magic-objects-rendered-bfdb7f6dc14346f1a64f0db678e54dd2` | authoring | Pass 65 |
| `magic-objects-headless-cbccb7c494774ab0b2fc7efb4247af00` | doors | Pass 59 |
| `magic-objects-headless-8841ef535d3e400e857e584bcde50308` | authoring | Pass 62 |
| `magic-objects-rendered-85e406648f5949e488162d69f00c6876` | doors | Pass 61 |
| `ph-hud-rendered-4e740e3496d04351a0ad04e7586e49a5` | locks-mod | Pass 30 |
| `magic-objects-rendered-0c3655e37c9f4b318cf4cc8c6e2623c6` | direct | Process exit 0xC0000374, no result |
| `magic-objects-rendered-17ce0907125e40baab7f8cfc8d286a64` | direct | Pass 52 |
