# Named disease status and daily damage · 2026-12-19

Requested follow-up to [ordinary conditions](../MAGIC_CONDITIONS_CONTRACT.md)
and [Status](../STATUS_INFO_CONTRACT.md). The user saw generic wording
and apparently uniform attribute penalties. MAGIC-021-D03, D07–12 govern
progression, disclosure and restoration. The generic diagnosis was a bug.
The shared penalty matches DFU.

## Reference and comparison

Read-only source under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets`, DFU 1.1.1
MIT. This comparison uses source, localization data and Godot renders.
No equivalent Unity screenshot or original executable run was available.

* `Scripts/Game/MagicAndEffects/Effects/Diseases/DiseaseEffect.cs`,
  `UpdateDisease`, `IncrementDailyDiseaseEffects` and
  `GetClassicDiseaseData` establish silent incubation up to the next
  calendar day, one inclusive damage roll per disease per elapsed day
  and one common multiplier across enabled channels. Damage to fatigue
  uses internal units. Caliron's Curse, Blood Rot and Wizard Fever draw
  3–18 days at admission. The other 14 are ongoing until cured.
  Finite cleanup and healable source penalties remain governed by the
  approved project rules. Flavor text describing lingering symptoms
  does not add new penalties.
* `Scripts/Game/DaggerfallUI.cs` lines 1615–1703 joins Status page two
  and character sheet Health to the same health box. The latter calls
  it from `UserInterfaceWindows/DaggerfallCharacterSheetWindow.cs`.
  An incubating disease contributes no description. The first daily
  progression enables the named description. Idle, undisclosed health
  uses record 18. `Scripts/API/TextFile.cs` lines 469–494 appends a
  newline between records. `MultiFormatTextLabel.cs` also advances
  after each centered line, leaving a blank line between paragraphs.
* The HUD deliberately says “You feel somewhat bad.” with a 2.5-second
  hold. The existing `feedback.condition-symptom` text and caller
  already do this. The project can merge rapid identical HUD notices
  with a count. No change to sound, input, dismissal or poison messaging.
  DFU appends a single record 117 for active poison. The project retains
  its more detailed poison and residue messages.
* All 17 paragraphs in the pinned `StreamingAssets/Text/Master Localization CSV Files/Internal_RSC.csv`
  (SHA-256 `7c804e9b09910d2638daca9a09007ff4eb2276e2c81338da4c72ed50a9a520f6`)
  matched records 100–116 in the selected external Bethesda
  `TEXT.RSC` (SHA-256 `cdbf1d8caced2888eac2b131185ef508de431ad3b2bb86fe973c5981164d4b52`)
  after normalizing centered lines. The project reads the user's
  installation through the existing classic reader. The game ships
  the record selectors and uses no new asset bundle.

## Implementation

The [stock profiles](../../../main_project/content/magic/condition_profiles.json)
all had `identify_on_tick` false. Symptoms stayed anonymous throughout
the illness. Each stock disease now identifies on the first successful
tick and has its own `knowledge.status_record`. MAGIC still filters hidden
conditions before any text lookup. Identified active diagnoses use the
current locale and the [documented catalog override](../../../main_project/content/magic/README.md#ordinary-poison-and-disease)
before DATA reads that single record. Text is plain, bounded and
centered by the existing stock views. Unsupported descriptions fall
back to the identified label and symptom text. Old custom profiles
without selectors keep their authored disclosure policy.

MAGIC owns each current illness, its source, phase, disclosure and
outstanding delivery. CHAR receives the actual resource costs and timed
attribute sources retain remaining penalties. A retry retains the selected
amount until delivery, then releases work. Status never requests a roll or
mutates knowledge. SAVE reconstructs current conditions and their damaged
attributes through existing owners. No history, cache of player diagnoses or
new save schema. The existing guard compares the complete resolved profile.
An older save containing one of the changed stock diseases, even during
incubation, may therefore fail native validation. No migration or bypass
was added. Poison profiles, onboarding levels, damage formulas, course
lengths, susceptibility and treatment rules did not change.

## Targeted evidence

Windows, Godot 4.7.2 stable ed1daf0bf, base `fbc4700` plus local edits.
Use `main_project/tools/verify_magic_conditions.ps1 -Mode <mode> -Stage <stage>`.
Runs use isolated storage. Each directory retains the input hashes, fixture,
process outcome and individual assertions. The [profile check](../../../main_project/tests/disease_profile_cases.gd)
compares all 17 normalized paragraph digests, headings and line counts to
DFU. It checks the daily ranges, active channels and coefficients in order,
including internal fatigue, and all finite durations. The
[playable fixture](../../../main_project/tests/condition_disease_cases.gd)
uses controlled, paid self-casts in the existing conditions course.
It lowers the minimum level to one for Witches' Pox and Consumption only.
Ordinary stock disease susceptibility remains level two and up.

With 32 zero bytes of initialization material, day one took 8 points
each of strength, endurance and health for Witches' Pox. Day two took
another 7 from each. Consumption separately took 8 from strength,
willpower and agility. Total losses were 23 strength, 15 endurance,
15 health, 8 willpower and 8 agility. Exactly three condition draws
served all three events. Cure removed both penalties and diagnoses,
kept the lost health and prevented further ticks. The locale override
applied only after identification. An intervening Status read neither
drew randomness nor exposed a waiting second disease.

Reviewed the 1152×648 captures `disease-hidden-status.png`,
`disease-pox-status.png`,
`disease-both-status.png` and `disease-both-health.png`. The stock
parchment shows centered yellow lines, a blank separator and both
complete descriptions without clipping. The HUD shows its separate
generic message. These captures are from the controlled fixture.
The later native-only test stages do not change its game files,
presentation, fixture setup or assertions.

The independent native writer captured one active and one incubating
illness 1,000 calendar ms before midnight. The reader restored their
exact states, existing damage and the single visible paragraph without
drawing random numbers or emitting symptoms. A normal 100 ms simulation
step crossed the boundary and delivered two symptoms, two new draws and
both descriptions. The first attempt found a missing visit index because
the controlled fixture disables automatic processing. Native condition
tests now prepare the map through its ordinary owner before capture.
The second attempt used the writer's test-only time provider after restore.
The final pair uses restored gameplay time. Neither failed pair counts
as a pass. No save guard or gameplay clock was relaxed.

Status runs on demand. Hidden records do no paragraph I/O. The measured
operation is 16 full English Status queries using the complete adapter
composition and installed classic data. In the successful native pair,
the writer took 8,307 µs with a hidden illness and 12,001 µs with one
named illness. The fresh reader took 15,493 µs with two named illnesses.
Each query returned the expected text without consuming randomness.
These short samples compare states, including a process change. They
do not establish a timing budget or worst-case latency for large modded
lists. There is no new idle work or startup scan. Shipped domain,
resource and record counts are unchanged. Comparing the parsed stock
file to the base found only the two knowledge fields changed on 17 rows.

Run directories under `main_project/tests/.runs/` follow.

| Isolated root | Stage | Outcome |
| --- | --- | --- |
| `magic-conditions-headless-ce70c9ef602740e5800c0d9ab371c103` | calendar | 57 passed, finite illness, repair and terminal handling |
| `magic-conditions-headless-9be23539bf804246b438ecdf8915e8de` | disease | 218 passed |
| `magic-conditions-rendered-b16b44a040b0425787afd26b2d62080f` | disease | 222 passed, independent rendered run |
| `magic-conditions-headless-406f8548fbb345468578f35cea2507e4` | disease-native | Failed at writer setup, no reader |
| `magic-conditions-headless-77d4a406afec4ae886de8c35a9f1c0b4` | disease-native | Writer passed, reader failed at test clock step |
| `magic-conditions-headless-e8c16b53b79c48358ec53b4a6199ff89` | disease-native | 25 writer and 19 fresh reader passed |
| `magic-conditions-headless-33d9f731ebaf4139862a6438ac8201a8` | mod-review | 94 passed, custom symptoms, disclosure, cures and native validation |

The launcher now includes both preloaded test helpers in the input
manifest for every stage. That metadata-only expansion leaves prior
disease results valid. Windows emitted its usual root certificate store
diagnostic. These checks use local files. All child processes exited.
Verified `disposable-inputs.zip` archives preserve non-cache inputs in
each listed root. Released the inactive storage copies and caches.
Kept logs, reports, reviewed captures and `direct-compaction.json`.
No historical roots were included.

Comprehensive conditions and milestone qualification, wider regression
and platform sweeps, and Windows debug and release exports remain
deferred, awaiting explicit user instruction and authorization.
No change to parent readiness.
