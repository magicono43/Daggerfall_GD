# PH-29 skill advancement and level rewards

**December 29, 2026.** [Playtest E](evidence/M3-PLAYTEST-01-E-2026-12-29.md)
follows earned Stealth practice into the saved Rest mode. Compare the
committed endpoint with the last eligible evaluation in milliseconds.
At stock settings 21,600,000 ms is too early and 21,600,001 ms qualifies,
including prior adventuring. Ordinary sleep adds no sensing intervals.

**M3 travel.** The [current trip](evidence/IMP-059-FAST-TRAVEL-2026-12-23.md) can authorize
one CHAR-013 evaluation at a successful living endpoint after verified
placement and any cautious recovery. Require the exact activity, actor,
session, phase and committed endpoint. Both paces use the same CHAR
evaluation as rest. Ranked practice checks only when elapsed time
strictly exceeds the policy interval (360 minutes by default). Live mode
keeps its own evaluation. Interruption grants neither completion step.
TIME advances phase only on synchronous owner success and drops the
request at reveal. CHAR keeps current practice, advancement instant,
pools and any actual pending level reward. No rest record is created.

The [assignment](handoffs/PH-SKILL-ADVANCEMENT-AND-LEVELING-PROMPT.md) brings
forward part of [IMP-039](tasks/IMP-039.md). See the [focused checks and human
retest](evidence/PH-29-PROGRESSION.md). This delivery covers the playable
authored player and ordinary level rewards.

## Player route

Load Game continues the saved mode. The [PH-22 title](evidence/PH-22-MAIN-MENU-2026-12-21.md)
has no scenario selectors. The checked PH test fixture accepts
`vanilla-ranked-v1` or `live-ranked-v1` in the fresh intent and otherwise
uses the scenario default. Before New Game, Settings / Setup offers live
skill advancement during play. The default remains `vanilla-ranked-v1`.
The creator samples `creation/live_advancement` on opening, includes the
selected mode in its immutable request and preserves it through Retry.
The completed skill evaluation, including biography, supplies CHAR's
starting values and ranked sum with zero practice. The created character's
native origin retains starting values for advancement and restore checks.
A later preference change cannot alter saved progression. See the
[entry evidence](evidence/PH-22-CREATED-ENTRY-2026-12-21.md).
N opens the Character Sheet. Level
normally shows a single parchment line with the percentage toward the next
unearned level, rounded down. Current practice stays private.

The December 17, 2026 user revision supersedes the original PH-29 opening
and presentation instructions. When the default skill check runs after sleep
and an unprepared level is due, dismissing the result opens the selected
sheet immediately. This includes Stop and enemy interruptions. Play the
LevelUp gong when the owner prepares the reward. A mod may require quiet
conditions for Rest via `progression.reward.rest_requires_safety` or disable
all automatic entry with `progression.reward.automatic` set to false.
Live gains during recovery retain the ordinary safety checks. A guarded
dismissal preserves the reward for later. On an unsafe deliberate opening the sheet gives a
reason and offers Claim Reward to retry. Live play outside Rest never forces
the sheet open. Loading and passive refresh cannot open or prepare a reward.

The stock sheet previews the proposed level, health limit and working
permanent attributes. Select an attribute to move the counter. Its upper
and lower arrows spend and refund a point. Green values mark changes.
Fatigue and capacity preview the selected formulas. Exit confirms only when
all spendable points have been assigned. Capped remainder requires explicit
discard. A later queued level needs a separate Claim Reward. The last Exit
returns to play. No preview grants benefits.

Set the optional boolean `detailed_progression` on `ui.character:profiles`,
record `default`, to restore the detailed progress, Skill Requirements and
allocation pages. The [sheet contract](CHARACTER_SHEET_CONTRACT.md) includes
the patch. A deferral-enabled profile always offers Later in the full editor.

## Ownership and order

- [CHAR-012](../design/systems/CHAR/CHAR-012.md) and the
  [activity contract](ORDINARY_ACTIVITY_STATE_CONTRACT.md) retain the existing
  admission, costs, batching, practice cap and acknowledgement rules. Movement
  including climbing, Medical recovery, physical combat, spell schools,
  lockpicking and Stealth submit accepted counters to CHAR together per
  settlement. Rejected attempts and previews have no award path. The common
  writer rejects obsolete starting counters. Live evaluation only runs for
  positive changes in this commit. It has no frame timer.
- [CHAR-013](../design/systems/CHAR/CHAR-013.md) receives TIME's required
  [end participant](REST_ACTIVITY_CONTRACT.md). Living, positive sleep at
  completion, Stop or interruption qualifies only when actual endpoint minus
  last check is strictly greater than the configured interval in game
  milliseconds. Default is 21,600,000 ms. A valid empty check also advances
  the clock. Refusal, zero elapsed, loiter, death, popup dismissal and live
  mode skip this conversion. Live Medical can still advance during recovery.
  MOVE retains its relative activity origin. The separate advancement instant
  starts at the absolute opening calendar time.
- [RULE-007](../design/systems/RULE/RULE-007.md) uses permanent S, skill factor k,
  class factor c in unsigned 16.16, actual level L and fixed reflex r in Q16.
  T = floor(S × k × c × growth^L × scale) + 1. The stock growth is 1.04 and
  scale is 0.4. Compare floor(raw × r) with T. Q = ceil(T / r) in raw units.
  The existing reflex helper supplies the integer comparison. Near an integral
  product a base-1000 integer calculation resolves the floor. Reject unsupported
  inputs before conversion, including nonfinite products or values above
  70 trillion. A raw requirement beyond the activity cap is labeled in the UI.
- Stage every candidate against the same initial Primary mastery. A Primary
  already at 100 restricts gains to 95 by default. Two Primaries at 99 can
  both reach 100. The effective ceiling also respects each permanent maximum.
  Stock qualifying counters clear even if blocked. Subthreshold counters stay.
  Carryover charges Q for each point and recomputes T at the new skill.
  A blocked skill either retains practice or pays once and stops. CHAR updates
  signed skill projections by the permanent delta and publishes the gains
  together after commitment. The HUD gives each improved skill its own line.
  No level or draw occurs in this check.
- [CHAR-014](../design/systems/CHAR/CHAR-014.md) ranks finalized starting values
  once for S0 and current permanent values for S. Sum the top configured count
  in each tier, weight one each, breaking ties by stable ID. Defaults are 3
  Primary, 2 Major, 1 Minor. Candidate = floor((S − S0 + 28) / 15).
  Retain the greater of previous earned and candidate. Queue only the newly
  earned interval. Loss and recovery cannot earn it again. The next target is
  S0 + step × (earned + 1) − offset. Temporary bonuses never enter S.
  The current visit retains enemy assignments. New construction and combat
  read the actual claimed level.
- [CHAR-015](../design/systems/CHAR/CHAR-015.md) checks current living control,
  action custody, suspension, rest and timed effects before sheet pause and
  again on admission. Combat, archery, casting and NPC threat also gate
  ordinary claims. Under D10 the automatic default Rest route skips these
  quiet conditions only while TIME delivers the current living sleep result
  and its endpoint matches CHAR's last default check for the same actor and
  session. A deferred draft cannot use this exception. Only the current
  sheet's own pause is excluded. The allocation has a separate scoped CORE
  hold even with UI pause disabled. Revalidate exact ownership after gate
  notifications and before commitment. A covered or stale control cannot
  spend or confirm.
- Prepare two inclusive progression draws once for the head claim. Points
  default to 4–6. The HP roll runs from floor(class HP / 2) to class HP.
  Gain = max(1, roll + floor(permanent Endurance / 10) − 5), using Endurance
  at preparation. Validate derived stats, active timed sources and current
  pools before publishing attributes, base HP, actual level and queue together.
  Current health stays unchanged. The next reward sees the newly committed
  Endurance. A failed confirmation keeps the prepared values. Explicit
  reconciliation discards stale edits, takes current permanent attributes as
  the new start and preserves original rolls and health gain.

## Records and native continuation

| Owner and fact | Consumers and purpose | Release |
| --- | --- | --- |
| CHAR current skills, practice, mode, S0, current sum, earned, actual, clock, permanent attributes and base HP | Activity, RULE, sheet, combat, NPC entry and native SAVE use current values | Consume qualifying counters per profile. Replace current facts only on owner commit. Retire with actor |
| CHAR ordered ordinary claims, each identified by kind and earned level | Allocation and SAVE need every earned, unclaimed level | Remove only the confirmed head. No completed reward history |
| CHAR optional `recent_skills` set | The sheet highlights the current skills raised since its last ordinary exit. Native SAVE carries the outstanding marks. | Union actual permanent gains by skill ID. Remove on ordinary sheet exit or actor retirement. No timestamps, counts or rewards. |
| HUD undelivered skill IDs and mastery flags | The Rest result draws vitals only and allocation hides the HUD | Combine repeated IDs until the first drawable HUD frame, then submit to UI-007 and release. Discard on retirement. Absent from SAVE. |
| CHAR one draft with head identity, class HP, pool, roll, Endurance, gain, starting and working attributes | UI edits and owner validation. SAVE carries it only after supported deferral | Preserve through rejection and deferral. Delete at confirmation or actor retirement |
| CHAR active sheet ticket, edit generation and CORE token | Reject stale controls, block other admission and save while allocating | Release on confirmation, enabled deferral or retirement. Never serialized |
| Rest view opening earned target and TIME's settled outcome | Detect a new live gain or match a default checkpoint on dismissal | Clear on synchronous close delivery or retirement. Never serialized |
| AV level voice | Play one interface cue while allocation pauses the world | Release on playback completion, ordinary voice eviction or session retirement. No SAVE entry or replay on draft resume |
| Sheet selection and projected limits | Present the active CHAR draft without changing gameplay | Replace on edit, release on completion or teardown. Never serialized |
| CHAR exact TIME end request | TIME reconciles a lost response without repeating the end check | Release on acknowledgement or scope retirement. Excluded during active rest |
| CHAR resolved career tiers and factors | Avoid repeated catalog reads in live batches | Replace on content, actor selection or class change. Clear on retirement. Rebuild on demand |
| UI detached projections, controls and HUD feedback | Display gains, a reason, requirements or current draft | Replace on edit or navigation, expire notices, clear on close or retirement. Never replay on load |

Only settled native saves are supported. CHAR validates practice bounds, policy
and content compatibility, ranked sum, claim sequence, deferred budget, roll
and gain, claimed health bounds and sources. A missing `recent_skills` means
no highlights. When present each entry must name a supported skill with a
true flag and a permanent value above its starting value. The native provider joins career,
reflexes, S0, possible earned range and both clocks against the selected scenario
and restored TIME before replacement. Under GAD-06 already assigned values
survive load. Hydration consumes no rolls. Future unassigned decisions use
the restored session's new gameplay random source. See
[GAD-06](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-06--random-streams-and-retained-outcomes). No stream replay or saved
action tree is required. Start a fresh character for pre-PH-29 saves. The
outer CHAR v4 tag remains, but old definitions and payloads are incompatible.

## Authoring

`actor.baseline:policy#player` in
[baseline.json](../../main_project/content/actors/baseline.json) owns one
complete `progression` member. Patch replaces a whole top-level member. Package
order applies before loose files. A higher-priority progression patch must
include every factor and setting it wants to retain. Changes require a fresh
launch and compatible character. A failed candidate cannot publish. Repair
loose bytes and restart, or explicitly omit the reported contribution for
this candidate if the remaining definitions validate.

| Field | Supported values |
| --- | --- |
| factors | One integer 1–10,000 per supported skill. Added skills also need corresponding permanent bounds, starting limits and authored assignments |
| interval_minutes, growth_milli, scale_milli | 0–1,000,000, 1,000–2,000 and 1–10,000 respectively. Divide the latter two by 1,000 |
| cap, mastery, restricted_at, restrict | 1–1,000,000 global cap. Positive mastery at most cap. Restricted threshold 0 through mastery. Boolean restriction switch |
| carryover, consume_blocked, max_gains | Two Booleans. Reset requires one gain. Carryover allows 1–1,000 |
| counts, step, offset | Primary and Major 0–3, Minor 0–6. At least one contributor. Step 1–12,000,000. Offset from step through twice step minus one to start at level one |
| reward | Ordered pool_min and pool_max in 0–10,000. hp_divisor 1–65,535, endurance_divisor and hp_min 1–10,000, hp_offset −10,000 through 10,000. Booleans automatic and defer. Optional boolean rest_requires_safety defaults to false. artifact_points 0–10,000 is reserved for a distinct future reward |

The supported level domain ends at 1,024. DATA checks the conservative maximum
ranked range, threshold arithmetic and cumulative HP for playable careers.
`actor.inputs:catalog#class-16.data` supplies the 3/3/6 skill identities, class
HP and positive `advancement_fixed_16_16`. Replace the complete data member.
`char.identity:policy#stock.reflexes` supplies all five coupled profiles.
`session.scenarios:catalog#privateers-hold-geometry.actor.policy` uses
`captured-progression-policy-v1` with `vanilla-ranked-v1` or `live-ranked-v1`.
The title picker can override that initial choice. Career tiers still use the
classic skill index set. The established
`char.growth` hook can replace the Endurance modifier. A selected trusted
provider receives permanent Endurance in `value` with a neutral 1/1 ratio.
It takes precedence over the built-in endurance_divisor and hp_offset.
The roll range and hp_min still apply. The preview, sheet, preparation
and deferred validation use that selection. Only the built-in formula is
known to be monotone. For other providers, native claimed HP validation
uses the configured minimum and overall actor domain without reconstructing
past attributes. No new executable hook or untrusted code loader was added.

### Working example

Place this manifest in `Mods/Growth/mod.json` under the configured mod root.

```json
{"manifest_version":1,"id":"example.growth","name":"Growth","version":"1.0.0",
 "content":["growth.json"],"capabilities":["data.actor-baseline-v1"]}
```

Run this PowerShell from the repository root and save its JSON output beside
the manifest as `growth.json`. Enable the package before entering the menu.

```powershell
$base = Get-Content -Raw main_project/content/actors/baseline.json | ConvertFrom-Json
$r = $base.entries[0].value.progression
$r.factors.medical = 4
$r.carryover = $true
$r.max_gains = 3
$r.consume_blocked = $false
$r.reward.automatic = $false
$r.reward.defer = $true
@{domain='actor.baseline'; path='policy'; operation='patch'
  entries=@(@{id='player'; value=@{progression=$r}})} | ConvertTo-Json -Depth 12
```

To keep automatic opening and require safety on interrupted sleep, keep
`automatic` true and add this line before serializing the progression block.

```powershell
$r.reward | Add-Member -NotePropertyName rest_requires_safety -NotePropertyValue $true -Force
```

The default `character.skills` notice route is `routine`. A HUD profile
can select `off` or `announcement` in `notices.routes`. Each line uses a
distinct stable skill context, in classic index order followed by additional
IDs. The existing merge, capacity and expiry policies apply after submission.
The `character` text collection accepts `skill.improved` and `skill.mastered`
with one `skill:string:plain` reference to the resolved career label.

The [character profile](CHARACTER_SHEET_CONTRACT.md) controls the cue
independently. Set `level_up_sound` to false to turn it off. To use a
different clip, declare an audio export and replace the
`character.level-up` media target. The `progress-mod` fixture demonstrates
both declarations with a private sample.

For a loose override, change Medical to 3 in the first example's output and place the complete
contribution in `Overrides/growth.json`. The [maintained fixture](../../main_project/tests/ph_progression_cases.gd)
exercises this precedence plus a class factor of 65,536, average reflex of
49,152, altered ranks, caps, costs, reward rules and a trusted view. Register
trusted [sheet factories](CHARACTER_SHEET_CONTRACT.md) before DATA preparation
on every launch. The fixture reuses the stock implementation with a distinct
factory and reversed order. Replacement views must call CHAR's detached
`level_projection`, pre-opening `rewards.safety`, scoped `begin` and ticketed
`request`. Registration checks declarations and signatures. It cannot prove
a trusted author's behavior. Stock labels follow the character catalog and
career names. Detailed numeric explanations use built-in English formatting.

## Provenance and outstanding providers

Static evidence from the pinned MIT-licensed DFU 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/`
includes `Entities/DaggerfallSkills.cs` GetAdvancementMultiplier for the 35
factors, `Entities/PlayerEntity.cs` RaiseSkills and AlreadyMasteredASkill,
`Formulas/FormulaHelper.cs` BonusPool, CalculateSkillUsesForAdvancement, level
and HP calculations, and `UserInterfaceWindows/DaggerfallCharacterSheetWindow.cs`
UpdatePlayerValues and CheckIfDoneLeveling for presentation. The installed
classic CLASS16.CFG supplies class data including the 16.16 value at bytes
54–57. No external source, asset or classic data file was changed or bundled.
The implementation uses project rules for simultaneous mastery, mathematical
floor, separate earned levels, safe preparation, atomic confirmation and
scoped randomness. It avoids DFU's iteration-dependent tie, early HP/level
mutation and frame reseeding.

Future travel must submit its own qualified actual endpoint through TIME and
the same CHAR check. Future permanent grants or reductions must rerank through
the shared eligibility rules. The creation preview has no playable final
grant handoff yet. ITEM/MAGIC must atomically consume an artifact and enqueue
its own ordered entitlement without level or ordinary HP gain. Native validation
currently accepts ordinary levels only. Wider scheduling, training, lodging,
quest and effect integrations remain with their assigned owners.
