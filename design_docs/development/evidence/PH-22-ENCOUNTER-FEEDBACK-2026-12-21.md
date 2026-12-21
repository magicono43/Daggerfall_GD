# PH-22 / PH-24 — Encounter and combat feedback, December 21, 2026

Focused Windows contribution for review on `main` at `4678f21469cb118374f6cb757402b67e058b64ef`.
The [assignment](../handoffs/PH-22-DFU-ENCOUNTER-AND-COMBAT-FEEDBACK-CONSISTENCY-PROMPT.md)
was the pre-existing untracked file. No parent status changes. The [dated
NPC-012-D03 amendment](../../design/GAMEPLAY_DECISIONS.md#npc-012-interview-decisions)
changes only successful language disclosure. See [NPC-012](../../design/systems/NPC/NPC-012.md),
[the sensing boundary](../NPC_SENSING_CONTRACT.md), [HUD](../../../main_project/scripts/ui/GAMEPLAY_HUD.md),
[retrieval](../WORLD_RETRIEVAL_CONTRACT.md) and [archery](../PHYSICAL_ARCHERY_CONTRACT.md).

## What the player sees

For a successful first detection these are independent top rows. Hearing
uses controlled noise acquisition. Ordinary stock play also has a nonvisual
route through a failed attempt to remain hidden.

| Accepted observation | Stock English |
| --- | --- |
| Orc Shaman hears | Pacified Orc Shaman using Orcish skill. |
| Imp sees or detects a stealth clue | Pacified Imp using Impish skill. |
| Archer detects a stealth clue | Pacified Archer using Etiquette skill. |
| Thief sees | Pacified Thief using Streetwise skill. |

The original hearing reproducer reached `accepted-hearing`, peace, a single
language draw and the five-second hold, but produced “You have pacified an
enemy.” Sensing previously limited its public lookup to sight. The named
template was already correct. The generic key remains useful for deliberately
anonymous feedback.

## Pinned comparison and intentional differences

References are to [DFU 1.1.1 Assets/Scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/),
under `Game/` except where specified, and the [master Internal_Strings.csv](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/Internal_Strings.csv).
DFU code and English reference strings use the pinned Daggerfall Workshop MIT
source under PROJECT-DATA-D01. Original art, fonts and audio remain external
Bethesda data. No extraction into shipped assets, edits to the reference or
classic data, or new dependency. The French example is authored test content.

| Trigger and DFU caller | Text key | Previous → reviewed behavior | Check |
| --- | --- | --- | --- |
| First eligible detection, `EnemySenses.FixedUpdate` 506–530 | `languagePacified` | Sight named, other successes anonymous, shared spell route → public type and skill for each success, independent top route, five-second initial delay. No failure message. | hearing, approach, pair, language, save and reader |
| Unsheathed bow without a usable arrow, `FPSWeapon` 361–365 | `youHaveNoArrows` | “No eligible arrows.” → “You have no arrows.” on a fresh refused attack, mid-screen for 1.5 s. DFU automatically sheathes. COMBAT-007-D10/D15 retain drawn intent here. | ammo, ammo-text, summoned |
| Grab, Talk or Info on a living enemy, `PlayerActivate.ActivateMobileEnemy` 799–838 | `youSeeA`, `youSeeAn` | Retain “You see a Rat.” or “You see an Archer.” in the top stack. First letter in aeiouAEIOU selects an. Unsupported Steal used to announce “This interaction is not available.” It now quietly terminates in reach. DFU ignores non-class enemies and can pickpocket classes. PH has no pickpocket or dialogue owner. | subjects, retrieval |
| Corpse Info, `PlayerActivate.ActivateLootContainer` 865, 925–932 | `youSeeADeadPerson`, `youSeeADead` | Retain “You see a dead person.” for a class and “You see a dead Rat.” for a creature, top. | subjects, retrieval |
| Empty body, arrow-only transfer, out of range, same caller 939–951 | `theBodyHasNoTreasure`, `youCollectArrows`, `youAreTooFarAway` | Retain “The body has no treasure.” once and “You pluck your arrows out of the corpse.” after full transfer, top. Retain “You are too far away...” mid-screen. Partial capacity stays with ITEM. | subjects and reader, retrieval, dfu |
| Actual mode change, `PlayerActivate.ChangeInteractionMode` 1394–1423 | `interactionIsNowInMode` | Retain “Interaction is now in info mode.” and the other lower-case labels steal, grab, dialogue. Mid-screen. Reselecting does nothing. | subjects, dfu |
| Successful hand change and readiness, `WeaponManager` SwitchHand action 268 → `ToggleHand` 698–707 and `ToggleSheath` 944 | `usingLeftHand`, `usingRightHand` | Retain “Using weapon in left hand.” then “Using weapon in right hand.” at the top. Successful draw and sheath have no text. | dfu |
| Player's ineffective weapon, `Formulas/FormulaHelper` 574–580 | `materialIneffective` | Retain “The material of the weapon you are using is ineffective.” at the top once per operation. No such text for NPC attacks, misses, duplicates or stale delivery. | dfu and R35/R42 |
| Committed improvement, `Entities/PlayerEntity` 1372–1389 | `skillImprove` | Retain “Your Destruction skill has improved.” and subsequent rows in classic order at the top on the first drawable frame after Rest. Practice alone stays quiet. | progress-skills |

The successful hand message follows the actual hand commitment. DFU checks
`InputManager.ActionComplete` (634, release) and calls `ToggleHand`. Here
`player_combat_input.edge` submits the existing logical start to COMBAT and
reports an accepted hand immediately. Kept those controls and the original
admission gates. Rejections remain separate. Likewise, unchanged MOVE reach
and occlusion checks precede the quiet unsupported Steal response.

### Detection and lifetime

`Entities/EnemyEntity.GetLanguageSkill` 491 delegates to
`Formulas/FormulaHelper.GetEnemyEntityLanguageSkill` 2808. Burglar, Rogue,
Acrobat, Thief, Assassin and Nightblade use Streetwise, other classes
Etiquette. Orcs use Orcish and Imps Impish. `CalculateEnemyPacification` 357
takes live skill and Personality with integer divisors 10 and 5 for social
skills, full skill and Personality divided by 10 for creature languages.
The weapon term is +10 sheathed or −25 drawn, plus any active Comprehend
Languages bonus. One bounded 200-outcome draw resolves the attempt.
DFU's `TextManager.GetLocalizedEnemyName` 430 indexes `enemyNames` by monster
ID or 43 + class ID − 128. `Utility/TextProvider.GetSkillName` 410 resolves
the skill. `languagePacified` replaces %e and %s, preserving case and period.

Godot uses the actual archetype public name and body language through
`enemy_construction.interaction_subject` and `encounter_language`. Checked
`content/npc/casters.json` (dungeon-imp, dungeon-orc-shaman),
`archers.json` (dungeon-archer), `dungeon_enemies.json` (dungeon-thief)
and `stronghold.json` (dungeon-warrior). Each links to its corresponding
`-body`. Career labels come from `char.career:policy/stock.skills`.
No sprite, location, private ID or inferred label is used. Public naming
does not supply sight, a target, position, map marker, loot or effect knowledge.

* NPC stores first-encounter eligibility and current peace, failure or break
  for targeting and alert decisions through the resident lifetime. No changes to
  detection, QUEST exclusions, language calculation, combat, expiry or hostility.
  Successful peace blocks that initial attack and alert, cancels unreleased
  hostile intent and leaves independent observers and released payloads alone.
* Each pending encounter carries the disclosure decision made on detection.
  COMBAT and spell cancellation settle first. CHAR acknowledges and releases
  practice. Only unfinished work survives a retry, with native capture fenced.
  Consume the pending item before calling listeners. Guard both the original
  interval and practice recovery against recursive advance. A session counter
  gives each success a distinct presentation context without an actor ID.
  No delivery history. Release the counter on retirement.
* HUD can filter or format, never decide eligibility. The presenter retains
  only finite display work until expiry, supersession, saturation or retirement.
  The existing CHAR skill batch waits for a drawable frame and clears on delivery
  or retirement. Native state carries current encounter facts and practice.
  No cursor, popup, pending skill text or roll history enters SAVE. A changed
  resolved sensing policy fails compatibility. The shipped policy still omits
  the optional field, preserving the previous resolved shape. No migration.
* The original three uses for success, one for creature failure and zero for
  social failure remain. A qualifying hostile action can break peace without
  another attempt. Reacquisition, later Tongues, expiry and cold hydration
  cannot generate another language result. Magical protection uses its own
  caster relationship. No automatic language check for casting alone.

## Timing, renders and input

`DaggerfallUI.cs` 759, 767 and 820 send AddHUDText and PopupMessage into
`UserInterface/PopupText.cs` 25–115. Default delay and scroll are one second
each. The seven-row threshold accelerates the timer by 0.8 per excess row.
A five-second request during a hold takes the maximum. During scroll it
extends the *next* delay. An isolated result is halfway off at 5.5 s and
gone at 6 s. A later arrival can keep the whole stack up. These are initial
delays, with no guarantee of five seconds at the front of a busy stack.
`UserInterfaceWindows/DaggerfallHUD.cs` 25, 51 and 353 use mid-screen y=146
of 200 for 1.5 s. No click or key is needed for dismissal.

Kept the [H1 adaptations](PH-22-H1-DFU-FOLLOWUP-2026-12-05.md#dfu-source-evidence-and-adaptation)
for seven rows plus the outgoing one, 32 waiting entries, 30-second relevance,
monotonic expiry while hidden, same-outcome merging within 0.75 s, explicit
supersession and no journal. Repeating a single outcome updates its count.
Two actors never share that context. Cut-short aim prompts previously could
leave a queued result with a negative scroll timer. Canceling an aim row
halfway through scroll now promotes the waiting result with 4.5 s of delay
remaining. Checked the isolated hold, both arrival phases, cancellation,
retirement, frame partitioning, dismissal and a twelve-row burst. Required
recovery controls and owner prompts retain their own lifetimes.

**Visual review.** Compared the 1152×648 stock Godot captures below against
the pinned source measurements. No paired original DFU screenshot was
available for these states. `DaggerfallUI.cs` 52, 60, 81 and 156 specify
the default ink, shadow, offset and FONT0003. Kept the external bitmap font,
9-unit size, one-unit shadow and spacing. Replaced the approximate yellow
and translucent black with RGB 243/239/44 and 93/77/12. At 2.7 px per
reference unit the first stock row begins near y=11, successive rows are
about 27 px apart and announcement glyphs begin near y=474. Rows center
on x=576. The aperture clips the outgoing row at the frame edge.

* `approach.png`, `heard.png`, `pacified.png` and `encounter-stack.png`
  show the exact single and consecutive lines. Nonvisual refers to the
  **observer's** accepted sense. The camera can still face the enemy.
* `translated.png` shows two long accented names. The existing non-ASCII
  fallback font wraps each message over two centered lines. All four lines
  fit above the simultaneous bitmap Info announcement with no overlap.
* `live-rat.png` and `empty-body.png` show the type and two intentional
  Info clicks followed by a single empty response. `dfu-native-hand-stack.png`
  and `dfu-burst-scroll.png` show consecutive changes and top clipping.
  Both `no-arrows.png` captures show mid-screen text independent of equipment
  rows. `skill-popups.png` shows Destruction, Restoration, Alteration in
  that order, even though the test supplied the practice thresholds in reverse.
* Real input checks cover mode changes and left-click activation, selecting the same mode,
  right-button hold and release, replenishment with a fresh edge, X and Z.
  A `frame_pre_draw` observer checks the first visible skill batch after Rest.
  The later Illusion gain follows the same path. The practice thresholds
  are controlled. No skill algorithm, recent markers or mastery changes.
* No popup audio request in DFU's calls or in the HUD. Verified unchanged
  audio submission count and focus owner across the paired translated
  detections. Draw can still play equipment audio. Sheathing, empty hands
  and restoration retain their own silence. Combat still owns impact audio.
  No speaker listening test, pixel-level comparison to a running DFU build,
  arbitrary-font coverage or human read-time acceptance.

## Mod support review

The [real encounter package builder](../../../main_project/tests/encounter_feedback_cases.gd)
writes `Mods/Encounter/mod.json`, version 1.0.0 of `encounter.review`, and
activates it via the ordinary mod owner before preparing the candidate.
It exercises `data.npc-sensing-v1`, `data.npc-archetypes-v1`,
`data.hud-profiles-v1`, `data.creation-career-v1`, `text-catalog-v1` and
`locale-fonts-v1`. The examples below use stock balance. The deterministic
fixture sets both weapon adjustments to 200 for guaranteed successes.
The failure exercise uses −200 when drawn. No such changes are shipped.

For the older sight-only behavior, include this JSON in the package's
content list. Replace the complete nested language field.

```json
{
  "domain": "npc.sensing", "path": "policies", "operation": "patch",
  "entries": [{"id": "stock", "value": {"language": {
    "enabled": true, "feedback": true, "disclosure": "sight",
    "break_on_hostile": true, "sheathed": 10, "drawn": -25,
    "social_skill_divisor": 10, "social_personality_divisor": 5,
    "personality_divisor": 10, "success": 3, "failure": 1, "social_failure": 0
  }}}]
}
```

A later `Overrides/disclosure.json` with this same document and `"all"`
in place of `"sight"` wins. Omission of `disclosure` also means all.
Old policies lacking the entire language field stay disabled.
`enabled: false` excludes the encounter. `feedback: false` leaves successful
peace and practice intact without emitting the presentation signal.

* Patch `public_name` on `npc.archetypes:catalog/dungeon-imp` to
  “Émissaire des anciennes forteresses du nord de la baie d’Iliaque”.
  Copy the entire `skills` field of `char.career:policy/stock` and change
  `impish.label` to “Langue des anciens”. Skill labels are required.
  Omitting optional `public_name` from the Orc in a complete replacement
  catalog proved a legitimate unnamed success supplies neither type nor skill.
  Full resource replacement must retain other referenced records.
* Copy the entire `notices` object, including `routes`, from the effective
  `ui.hud:profiles/minimal`. A partial nested map does not inherit the
  other routes. Set `magic.ready` to `off` with `encounter.pacified` set
  to `routine` or omitted for older profiles. The reverse combination
  permits spell readiness while muting both language forms. The separate
  NPC switch suppresses the signal even with an enabled HUD.
* A trusted replacement view receives detached display data. Mutating its
  rows and policy did not alter the live route, original text or protection.
  This is a data-isolation check on the registered view interface, with no
  claim of sandboxing arbitrary trusted code.

With a registered French locale and font roles, use these catalog rows.
The final row is the separate [empty-bow package](../../../main_project/tests/archery_cases.gd)
example for English.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,spellbook,fr,encounter.pacified,add,en,false,false,enemy:string:plain|skill:string:plain,false,{skill:string:plain} — paix conclue avec {enemy:string:plain}.
text-catalog-v1,text-token-v1,spellbook,fr,encounter.unseen,add,en,false,false,,false,Un adversaire a été apaisé.
text-catalog-v1,text-token-v1,hud,en,combat.ammunition,replace,en,false,false,,false,The quiver is empty.
```

The sight-only package delivered one named and one anonymous line. The
later loose override delivered two named lines. Both cases settled six
Impish uses after one sight and one clue, with three total perception
draws. Separate Thief feedback suppression and Archer exclusion gave
three and zero uses respectively. A translation declaring the correct
signature but dropping the skill in its body fell back to English with
the responsible provider in diagnostics. An attempted change of the
immutable signature rejected the candidate. Unsupported disclosure
(including explicit null, non-string and invalid strings) and unknown
route values fail validation. The invalid package exposed the exact file,
package and omission token for each failure. No partial live definitions.
Omitting only those edits preserved the later loose hearing range of 22
and the valid package policy. Old omission and commit tickets failed.
Existing `skill.improved` test additions remain possible. The only new
shipped catalog key is `hud:combat.ammunition`.

## Focused verification

Windows, warmed Godot 4.7.2 stable official `ed1daf0bf`,
console SHA-256 `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Direct project runs, 60 fps cap, fresh disposable storage, DATA opening clock.
Rendered observations used D3D12 Forward+ on Intel UHD 630. The shared
launcher identities record the actual code and content at each execution.
Headless logs can include the known Windows root-certificate-store warning.
No script or engine errors counted as a pass.

* `seven-hearing` sets sight and stealth ranges to 0.1 m, enables noise
  acquisition and guarantees success in the isolated Shaman encounter.
  Normal PH has noise acquisition false, alternate none. A prior contact
  can permit hearing. W generated actual movement noise. One draw, three
  uses, no visual sample, active destination, target or initial alert.
  Verified the exact visible row, dismissal and stale-session rejection.
* `seven-approach` uses the ordinary Survey upper central hall, 42 sources,
  default roster, real W movement, sheathed weapon and no Tongues. Only seed
  and frame stepping are controlled. With 0x6d and 31 zero bytes the Imp's
  accepted stealth clue came at approximately 1.33 m. Remaining hidden had
  chance 0 and roll 8. The next draw resolved the language attempt. Two
  logical perception draws in total, three Impish uses, one displayed row.
* `seven-language` and `seven-save` use the single Shaman fixture. Stock
  Tongues supplied 22 and no language result by itself. The failure received
  one Orcish use. Late casting and restored sight could not retry. Controlled
  200-point success settled before attack and alert, with one named popup.
  The fresh reader checked current state, zero synthetic draws, unchanged
  practice, no repeated notice through expiry or a hostile mark breaking peace.
  The later headless reader also checks the target, alerts and cursor explicitly.
* `encounter-pair` uses real actors and staged poses in the complete
  Explore layout. A lost CHAR acknowledgement left two deliveries and
  blocked capture. Retrying the same owner interval completed two awards
  (six uses), two draws and two distinct notices. No retry reroll, repeated
  cancellation, residual delivery entries or recursive observation. Then
  one Archer clue, a Thief sighting, an unnamed Orc, an unmapped Rat and
  a fresh Thief under a failing score gave seven draws and five callbacks
  in total. The Rat can still alert. Social failure gave zero practice.
  This fault is injected at the interval boundary, outside normal shell
  recovery. It does not qualify arbitrary service-loss recovery.
* `class` and `dot` exercise real paid social spells and subsequent hostility.
  `ammo` uses a controlled finite volley with real equipment and input.
  `ammo-text` begins empty. The refused edge has no attack, cost, cooldown or
  practice. Holding through replenishment cannot fire. `summoned` distinguishes
  later inventory loss. Only the player's input owner sends this semantic
  refusal. NPC ammunition, released flights and inventory custody are unchanged.
* `subjects` walks the real Rat route. Empty dismissal survives a new
  process. `dfu` also probes typed too-far and other unavailable responses
  at the MOVE-to-HUD boundary. The material checks use controlled settled
  components and the ordinary AV and HUD handlers. Kept duplicate, miss,
  stale, NPC, later-cue and operation-release cases separate.

### Evidence carried forward

[Context interactions](PH-CONTEXT-INTERACTIONS-2026-12-16.md)
`world-retrieval-6d91a0b46df94a8eaa0ae3559b50989a` and
`world-retrieval-76e662a2fb2e41deaff9c25014d08dcf` cover the controlled
Archer, anonymous class corpse, full and partial arrow handling, blocked ray
and 3.77 m refusal (58 checks per mode). The new branch runs only for an
in-range unavailable Steal on a live WORLD NPC. Those other routes,
published reach and transfer owners did not change.
[Ambient Vampire](PH-08-16-AMBIENT-ROSTER-2026-12-20.md) R35
`ph-rest-headless-45ab88b8fd7c47579bd50dc50175797d` and R42
`ph-rest-rendered-a9a01dbaa1f44eeb8b6fda98c6242518` establish real steel
immunity versus ordinary silver and bare-hand misses with unchanged COMBAT
and AV attribution. [Weapon draw](PH-WEAPON-DRAW-AUDIO-2026-12-08.md)
`ph-weapon-draw-rendered-1f69c6766a9948d2b96357d2f14f104f` covers the
unchanged draw signal, actual playback and silent restore. These are older
observations, each limited to its stated boundary.

[Earlier magic](PH-SEVEN-SPELL-EFFECTS-2026-12-17.md#exact-run-ledger)
`13878a543f1943ed8ce93a85521cfe97`, `62a0e20aad744b9b9927289b18715587`
and [HUD](PH-HUD-UPDATES-2026-12-12.md#ordinary-hud-checks)
`b5576a8f31d24afebded498e9f19f55e` do not prove the amended disclosure,
colors, independent routing or new timing assertions. Rechecked those
boundaries below. The later aim fix affects prompt removal during scrolling.
Its headless timing check, rendered hearing and independent spell-route
checks cover that change. It leaves earlier hand, mode, empty-body, equipment,
skill and ordinary non-aim observations usable. Final sensing DATA removed
a redundant explicit default, invalidating the intermediate stock identity.
The earlier headless hearing proof used explicit `"all"`. Rendered hearing,
both final upper-hall checks and the final stock audit used the omitted
default. The legacy sight-only profile filtered spell readiness, so it
had no active aim row whose removal could invalidate those observations.
The fixture-only mapping correction removes the original stock variant from
a synthetic DOT effect. Only the two affected spell selectors needed repair.
No production validation was relaxed.

## Cost and shipped inventory

The [follow-up investigation](#follow-up-on-the-suspected-regression)
tests the timing differences in these initial runs and records the fixes.

From the repository root before editing and after integration, with no
competing test, extra observer, frame detail or profiler, ran
`& ./main_project/tools/review_ph_hud.ps1 -Mode headless -Stage settled`.
Each matched sample used the five-block **Explore Privateer's Hold** route,
32 zero seed bytes, DATA opening time, warmed imports, fresh disposable
storage and the same capped executable. Each of these exact directories
under `main_project/tests/.runs/` retains `source-identity.json`,
`settled-fixture.json` and `settled-result.json`.

| Root | both_1000_usec | vitals_1000_usec | prepare_usec | effect revision changes / 30 frames |
| --- | ---: | ---: | ---: | ---: |
| `ph-hud-headless-0f1fae6d06064fc28ed5a5ce2c13e431` | 101,402 | 40,746 | 14,482,045 | 6 |
| `ph-hud-headless-5eee456ccd16456d90772fb920064d30` | 109,901 | 43,124 | 14,135,244 | 5 |
| `ph-hud-headless-477a24cec83a4f2ba9f92d76086ed716` | 103,437 | 38,643 | 15,484,338 | 6 |

Offline comparison of 1,000 vitals plus HUD refresh pairs gives +8,499 µs
(+8.38%) for the first post-change sample. Repeated the same selector to
investigate. The repeat with identical post-change source hashes gave
+2,035 µs (+2.01%) versus baseline. The unchanged vitals-only timing varied
in both directions. All three had zero redundant layout or input applications
and zero empty-effect rebuilds. No steady-state formatter or additional
processing loop, actor walk, catalog scan or query was added. The extra
profile entry is loaded at bind. Shadow setup happens at label creation.
Both post-change paired times were higher. These few samples cannot resolve
a small recurring regression from run variability. Preparation moved in both
directions. No performance budget or improvement claim.

Separate `-Stage burst` run `ph-hud-headless-e8d995f0cb5542c7823b2bd545bc21e9`
used the actual HUD consumer with twelve controlled Imp deliveries in the
same full composition. Twelve synchronous idle pairs took 1,629 µs. Twelve
pairs each with one submission took 10,515 µs, including first formatting,
typed lookup and presentation (8,886 µs extra overall). All twelve were
distinct, eleven waiting, eight in the visible packet. This measures
formatter, queue and presenter work, excluding detector simulation, GPU
frame time and human response. A named event still reads a detached career
policy record. Extra cost can grow with authored labels and concurrent
successes. Keep reads on new deliveries and avoid caching across DATA locks.

The original HUD identity covers 728 inputs. The updated launcher includes
the 13 CSV inputs as well. The shared engine hash and matched settings are
unchanged. `main_project/tests/.checks/ph22-feedback-01a29a9e/measurement-comparison.json`
records fixture, result and source-identity hashes. The inventory command
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
first caught exactly `text.catalogs:hud` 3 → 4. Reviewed total 40,650 → 40,651.
Both corrected audits passed, including the final shipped shape, with
73 domains and 94 resources unchanged. No other inventory change.

## Exact run ledger

All roots below are children of `main_project/tests/.runs/`. Run a selector
with `& ./main_project/tools/<launcher>.ps1 -Mode <mode> -Stage <stage>`.
Use `review_ph_hud` for ph-hud, `verify_magic_utility` for magic-utility,
`verify_archery` for physical-archery, `verify_ph_rest` for ph-rest and
`profile_launch` for launch-audit. Modes appear in the root names.
Numbers are passing assertions. A second count is a separate process.
Failed rows record reproduction or investigation only.

| Run root | Stage | Result | Observation |
| --- | --- | ---: | --- |
| `ph-hud-headless-0f1fae6d06064fc28ed5a5ce2c13e431` | `settled` | 19 | Pre-edit matched baseline. |
| `magic-utility-headless-47c02bab3f8046de8a784d2c2946d6a3` | `seven-hearing` | Failed | Expected pre-fix failure. Heard, one draw, anonymous line. |
| `launch-audit-headless-9727d8a097aa4afd8a27bac4211f1afc` | `stock` | Failed | Expected inventory mismatch. HUD catalog +1. |
| `launch-audit-headless-efdc69cbcc044461a050829794187375` | `stock` | 11 | Reviewed count, before reverting explicit default on shipped sensing. |
| `magic-utility-headless-c0318769fdf443efbd862a9f4233652f` | `seven-approach` | Failed | Fixture miss. Cave start and 80 ticks had no eligible encounter. |
| `magic-utility-headless-5e329c8149da4cad8a4f33f0a91a66ab` | `seven-hearing` | Failed | Sampled canvas before the next process frame. |
| `magic-utility-headless-09258b9e5f5d41c8b17b70ac79006365` | `seven-approach` | 8 | Upper hall exploratory success, superseded by exact draw and display checks. |
| `magic-utility-headless-56ff6cbcd28f4e208d95e1610bf10353` | `seven-hearing` | 17 | Hearing now named. Corrected display sampling. |
| `physical-archery-headless-43bf652f03764be887cb64cb4c40a9a7` | `ammo` | 235 | Depletion, refusal and held input. |
| `physical-archery-rendered-d82cf880ff924689a2186ede3263c9c2` | `ammo-text` | 142 | Custom text, held replenishment and fresh attack. |
| `magic-utility-rendered-dab713ca195a460d8437e0174e99742e` | `seven-save` | 65 + 26 | Rendered writer and separate reader. Named once, restore quiet. |
| `ph-hud-headless-cc5398b0e452458781652d8153069146` | `dfu` | 60 | Initial timing, hand, mode and material checks. |
| `ph-hud-rendered-213a8b9a8a454c53ba6eb6ae09d9f7ab` | `dfu` | 73 | Actual stock hand, mode and burst captures. |
| `ph-rest-rendered-d9abf230fc96433d8e8c5c315109ca12` | `progress-skills` | Failed | Fixture parse failure. Inherited stock_route collided with test method. |
| `magic-utility-headless-b7f61e40abca4e2883fb932469a6d341` | `encounter-pair` | Failed | Incomplete replacement fixture omitted referenced archetypes. |
| `ph-rest-rendered-f760b82efc234069b96aa0f76de78cdd` | `progress-skills` | 29 | First drawable frame, two batches and practice-only silence. |
| `magic-utility-headless-1f73f9a3a22644b888c13fcc5cf49863` | `encounter-pair` | 36 | Recovered acknowledgement, two Imps and neighbouring actors. |
| `ph-hud-rendered-f794a65753864136afe8748c85050ba2` | `subjects` | 76 + 28 | Live clicks, remains, empty dismissal and separate reader. |
| `magic-utility-headless-fb1adb676e49478fb91bc1ad314e4375` | `encounter-mod` | 34 | Sight-only package, legacy HUD, French and detached view. |
| `magic-utility-headless-5871e2b1f42a40bfa4f526484f43b151` | `encounter-invalid` | Failed | Fixture expected provider field on a CSV diagnostic. |
| `magic-utility-headless-592a83d60aa14c979e2228c4f538ea1e` | `encounter-muted` | 28 | HUD muted independently of readiness and NPC switches. |
| `magic-utility-headless-6535770330ab4d4fad48196e9957034d` | `encounter-invalid` | 22 | Atomic rejection, source attribution, omissions, stale tickets. |
| `magic-utility-headless-7240a30b433e46629af31158b026e5aa` | `seven-language` | 72 | Failure, concealment, real sight reacquisition and late Tongues. |
| `magic-utility-headless-95e1a65976d24f2399a281fc9f267357` | `seven-approach` | 11 | Exact stock clue, separate draws, one Imp row. |
| `magic-utility-rendered-3847aedd56334c71a65f75ec22563948` | `encounter-loose` | 34 | Later override, two translated names, simultaneous Info. |
| `magic-utility-rendered-ae2a140cd08c49a1b062d7ab4cdd7f2f` | `encounter-pair` | Failed | Extra failure fixture expected a randomly selected Warrior. |
| `magic-utility-rendered-b94f1b54e8464966b87ec8f61417c531` | `seven-approach` | 12 | Stock upper hall and rendered row. |
| `magic-utility-rendered-bb4ee3a71c7f411e879e093334e4332c` | `seven-hearing` | 18 | Controlled hearing, isolation and expiry. |
| `magic-utility-rendered-4ed1a3331ead47988362a79c9416fc1b` | `encounter-pair` | 42 | Two fixed Thieves replace the random prerequisite. Retry, anonymous Orc, social failure and unrelated alert. |
| `magic-utility-headless-dba648b9035c4f57b48dc1bda21e72a1` | `class` | Failed | Fixture cloned a stock classic mapping after changing its variant. |
| `magic-utility-headless-831ca808086240ce8f540f1f35004788` | `dot` | Failed | Same shared test mapping rejected before entry. |
| `ph-hud-headless-a568bbf258374ab8a39f8a0e635889c9` | `dfu` | 64 | Includes scrolling aim cancellation, too-far and other refusals. |
| `magic-utility-headless-50190c187efc45b6a96791f28444c385` | `class` | Failed | Fixture assumed empty history despite a prior failed first detection. |
| `physical-archery-rendered-92f3479ff90e4757b8aa1b8523738e43` | `ammo` | 237 | Rendered stock wording after the last volley. |
| `physical-archery-headless-fbe75716d601470189cfa275ef6e80f3` | `summoned` | 265 | Inventory loss during draw follows the release cooldown path. |
| `magic-utility-headless-c69bed2fb08a4f2bb1b9d91e24e07d8f` | `class` | 23 | Real Charm leaves existing failure unchanged and issues no language notice. |
| `magic-utility-headless-4966420d208e44399ea8a3cd3416b533` | `dot` | 94 | Magical Pacify alone stays quiet through real casting. |
| `magic-utility-headless-e8b8bd5c943247eb94311fbecc8e0b0f` | `seven-save` | 64 + 27 | Headless writer and cold reader with extra target, alert and cursor checks. |
| `launch-audit-headless-ecf6e37048894cab9955be6ddac59a71` | `stock` | 11 | Final stock inputs and reviewed inventory. |
| `ph-hud-headless-5eee456ccd16456d90772fb920064d30` | `settled` | 19 | Post-integration matched comparison. |
| `ph-hud-headless-e8d995f0cb5542c7823b2bd545bc21e9` | `burst` | 9 | Isolated burst versus idle with real HUD formatting. |
| `ph-hud-headless-477a24cec83a4f2ba9f92d76086ed716` | `settled` | 19 | Isolated repeat to investigate timing variation. |

## Files and retention

* Runtime under `main_project/scripts/` — `data/sensing_policy.gd`,
  `npc/sensing.gd`, `move/world_interaction.gd`, `input/player_combat_input.gd`,
  `ui/gameplay_hud.gd`, `ui/hud_notices.gd`, `ui/minimal_hud_canvas.gd`.
  DATA under `main_project/content/` — `ui/hud.json`, `text/hud.csv`.
* Test changes in `main_project/tests/` — `magic_seven_cases.gd`,
  `magic_utility_cases.gd`, new `encounter_feedback_cases.gd`,
  `archery_cases.gd`, `hud_dfu_checks.gd`, `ph_hud_cases.gd`,
  `ph_interaction_cases.gd`, `ph_progression_cases.gd`, `stock_composition.gd`.
  Launcher selectors and identities in `tools/verify_magic_utility.ps1`,
  `tools/verify_archery.ps1`, `tools/review_ph_hud.ps1`.
* Documentation includes this ledger, the decision and NPC-012, HUD,
  sensing, retrieval and physical archery contracts, the PH review and
  IMP-019/020/021/026/039/041/064. No reference material, classic input,
  approval status or gameplay formula change.
* Only the 42 named run roots and
  `main_project/tests/.checks/ph22-feedback-01a29a9e/` belong to this session.
  The latter retains parser logs, commands, process IDs, comparison and
  compaction records. Verified exited children, inactivity, containment,
  absence of reparse points and archive recovery hashes. Two stock runs
  self-compacted. Compacted the remaining 40, preserving reports, failures,
  captures, identities and recoverable inputs. No copied builds or active
  payload directories remain in the run roots. Retained 461 files with
  28,974,924 logical bytes there, plus 8 check files with 30,380 bytes.
  No historical-root cleanup, global inventory or allocated-byte measurement.

## Human route and follow-up

1. Start fresh in **Explore Privateer's Hold**. Sheathe with X if needed.
   Approach a mapped creature such as an Imp without attacking. An eligible
   success is automatic. Failure is silent. Leaving and returning to that
   enemy will not retry. A Rat is unmapped.
2. On a new start, before the enemy detects you, use F and ready **Tongues**
   by double-clicking or pressing Enter with enough magicka. Let the self
   cast complete and approach while the effect is active. This changes a
   chance, so neither unaided nor aided play guarantees the popup.
3. For reproducibility run
   `& ./main_project/tools/verify_magic_utility.ps1 -Mode rendered -Stage seven-approach`.
   It selects **Survey: Upper central hall** and uses W with the fixed seed
   above. For isolated sound use the same command with `-Stage seven-hearing`.
   That case explicitly enables noise acquisition. Neither is a guarantee
   about an arbitrary new game's first random roll.
4. Use 3, aim at an unobstructed enemy and left-click for Info. Compare
   2 Grab and 4 Talk, then 1 Steal in reach. Only a mode change should
   announce Steal. Use Z twice to compare actual hand changes.
5. At the title choose **Bow and arrows** and start a fresh Explore run.
   Sheathe with X. Use B, choose Equip, equip the carried Long Bow in the
   right hand and exit Inventory. Draw with X as needed. Fire the usable
   arrows with right mouse button presses and releases. After the last
   shot recovers, start a fresh attack and hold it. Expect one warning.
   Replenish and use fresh input to fire.
   The shorter controlled alternative is
   `& ./main_project/tools/verify_archery.ps1 -Mode rendered -Stage ammo`.

**Priorities for further review**

1. Human PH-22 review of readability and audio in ordinary combat, including
   a matched DFU screenshot if available. Extend long-name coverage to smaller
   viewports and other scripts if needed.
2. Keep class pickpocketing and dialogue behind their approved owners.
   Keep the [separate mastery window and fanfare](PH-29-PROGRESSION.md#skill-popups-and-recent-rows-december-17-2026)
   deferred. No balance, spell, loot or wider interaction redesign here.
3. PH-25, comprehensive feature or project qualification, broad regression,
   integration, performance and platform sweeps and Windows debug/release
   exports remain **deferred, awaiting explicit user instruction and
   authorization**. No human acceptance, parent, joint gate or milestone
   closure is implied.

## Follow-up on the suspected regression

**December 21, 2026.** The committed PH-22 HUD showed no reproducible
settled slowdown against its parent. The earlier +8.38% and +2.01% isolated
differences prompted this investigation. The pre-existing work below was
measurable in both versions. This follow-up changes presentation cost only.

### Paired test

Started from a clean `e8fdc4d1b26f7b8f4e483363905201be90406b28`.
Compared the HUD at `4678f21`, PH-22 at `e8fdc4d` and the working version
against the same live player, camera, fonts and vitals view after ordinary
five-block Explore entry. Used the same warmed Windows Godot 4.7.2 build,
headless at a 60 fps cap, stock Minimal HUD, DATA opening time, 32 zero
seed bytes and isolated storage. No other test or profiler ran concurrently.

* A temporary test loaded the two committed presenters, notice queues,
  reserve animations, canvases and HUD profiles directly from verified Git
  blobs. Only the two preload paths changed in each archived presenter.
  Bound both to the current session and warmed each of the three HUDs with
  100 refresh pairs. Required the expected colors and route difference, the
  same other packet fields and a visible, notice-free HUD before timing.
* Each round timed 500 synchronous `vitals_view.refresh()` and HUD
  `_process(0.0)` pairs per version. Ran all six orders four times, with
  no gameplay step between calls. All versions kept the same canvas packet
  and rebuilt no empty effects. Additional event tests used only PH-22 and
  the working tree because earlier versions merged distinct actor successes.
* The first run included an unchanged working tree as a control. Median
  paired differences between the two commits across the three runs were
  −0.15%, +0.07% and −0.37%. Across 72 matched batches the median was
  −0.16%. The two copies of unchanged PH-22 differed by +0.17% in the
  control run. The original 8% observation is consistent with timing
  variability. This comparison isolates HUD code and presentation data.
  It does not compare entire historical executables or estimate game FPS.

### Measured changes

Final comparison with PH-22, in **milliseconds per batch**. Each time
column is a median. Percentages are medians of paired relative changes.

| Matched work | PH-22 | Revised | Change | Faster pairs |
| --- | ---: | ---: | ---: | ---: |
| 500 settled refreshes | 49.888 | 46.438 | −6.93% | 24 / 24 |
| 12 pacifications and refreshes | 7.668 | 3.878 | −49.08% | 8 / 8 |
| 500 refreshes holding 12 messages | 56.142 | 51.125 | −9.01% | 8 / 8 |

The slowest final settled batch took 51.749 ms versus 52.381 ms in PH-22.
The first burst including label preparation took 6.220 ms versus 9.715 ms.
The held rows remained live with eleven waiting, eight visible and a positive
hold timer. Timings include formatting, queue and presentation work on new
messages. They exclude detection and GPU drawing.

### What changed and why

* The normal HUD tick was the same in the parent and PH-22. It rebuilt
  three nested reserve dictionaries and filtered even an empty queue on
  each frame. The new [reserve animator](../../../main_project/scripts/ui/vital_animation.gd)
  publishes immutable layers only on change. The [notice queue](../../../main_project/scripts/ui/hud_notices.gd)
  expires waiting entries in place, including out-of-order deadlines.
  The visible rows need no queue slice or second formatting of the top line.
  Neither change skips hidden expiry, owner reads, camera updates or redraw
  when an animation moves.
* The [presenter](../../../main_project/scripts/ui/gameplay_hud.gd) previously
  requested a detached copy of the full career policy for every named
  pacification. A hundred such reads took 27–28 ms. The first named
  pacification or visible skill batch now keeps just 35 labels. A registry
  or publication change invalidates those labels before use. Failure is
  retryable. Each event still resolves its localized message. Retirement
  drops both caches. No action history, SAVE, gameplay or DATA change.
* Isolating 1,000 operations in the control and final runs gave 8.775 →
  4.604 ms for settled reserve observation, advance and projection,
  1.103 → 0.499 ms for empty notice ticks and 52.582 → 45.599 ms for the
  HUD alone. These measurements overlap. The first revision already cut
  paired settled time by 6.74%. The final run supersedes its timings and
  covers the further changes to waiting rows and the hold boundary.
  Moving animation frames still rebuild layers. Larger authored queues
  still cost more to scan. No startup or render-time improvement claimed.

### Focused reruns and retention

Repeated the original headless `review_ph_hud.ps1` selectors outside the
diagnostic. The independent `settled` runs measured 102.152 → 94.508 ms
(−7.48%) for 1,000 pairs, 38.482 → 38.695 ms for vitals alone and
13.948 → 13.911 s for preparation. Both observed six effect revisions
over 30 frames, no empty rebuilds and no redundant layout or input
applications. The final `burst` measured 1.308 ms for twelve idle pairs
and 6.909 ms with twelve distinct submissions, including the first lookup.
The earlier PH-22 run above measured 10.515 ms. Prefer the paired results
for attribution.

[HUD cases](../../../main_project/tests/ph_hud_cases.gd) now check settled
reuse outside the timed window, no eager reads, a single full policy read
for twelve requests, replacement, failure, recovery and retirement.
[DFU cases](../../../main_project/tests/hud_dfu_checks.gd) exercise mixed
expiry times, old packet isolation, hold, interpolation, maximum and
disabled transitions. The [replacement view](../../../main_project/tests/encounter_feedback_cases.gd)
can still write its detached reserve layers without changing the HUD.
Seven PNGs matched the earlier PH-22 captures byte for byte across
`review_ph_hud.ps1` (loss, gain, settled, initial burst and hand stack),
`verify_magic_utility.ps1` (translated encounter) and `verify_ph_rest.ps1`
(skill popups). This checks for visual changes against the earlier Godot
build. The human and DFU comparison limits above still apply.

All nine processes exited successfully. Roots under `main_project/tests/.runs/`
include fixtures, source identities, reports and logs. Each final check
and the final paired run used identical hashes for the three changed
runtime files. The engine hash was constant across all nine runs.

| Check | Passed | Exact root |
| --- | ---: | --- |
| Settled, committed | 19 | `ph-hud-headless-00f5df840dd8428097eac3784b97067a` |
| Paired, unchanged control | 37 | `ph-hud-headless-b914b5ce2a5a48d7921702dc8a856a1e` |
| Paired, first revision | 37 | `ph-hud-headless-9bd8ded164394382a790b13b196fee36` |
| Paired, final | 53 | `ph-hud-headless-23f7b9d1361040b0b836f016eb890c10` |
| Settled, final | 24 | `ph-hud-headless-ed5631c8266344f58a0abfe1894e7afb` |
| Burst, final | 18 | `ph-hud-headless-a9ee7f2a0304441dbae33b20eae743ad` |
| Rendered `dfu` | 85 | `ph-hud-rendered-8d4b3e5b926b47a2b780307f2bf03280` |
| Rendered `encounter-loose` | 36 | `magic-utility-rendered-011777cd406142aba501d6fc013dad96` |
| Rendered `progress-skills` | 29 | `ph-rest-rendered-238555d281f244f6b10c31c3fd0feb63` |

The temporary `paired` selector was removed before the maintained reruns.
`main_project/tests/.checks/ph22-cost-225354/` retains the verified
diagnostic archive, source identities, hook and runtime patches, comparisons,
commands and cleanup records (9 files, 59,325 logical bytes). The nine run
roots retain 99 files, 2,592,979 logical bytes after verified compaction.
No older runs were cleaned. No broad regression or platform sweep, export,
parent or milestone qualification was run. These remain deferred pending
explicit user instruction and authorization.
