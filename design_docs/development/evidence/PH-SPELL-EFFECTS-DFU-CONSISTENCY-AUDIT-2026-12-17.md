# Spell effects in Privateer’s Hold · DFU consistency audit · 2026-12-17 EST

**Fix the missing consequences and targeting information first.** A successful Soul Trap roll can leave a creature alive at one health without telling the player why. Ten projectile grants close the book without a firing prompt. Fire Dart's target and element give no tooltip at all in the rendered check. On defense, it is hard to tell a reflection, absorption or interception from a miss. Detect Treasure can hide the warning that Detect Enemy is about to expire.

**Coverage.** Baseline unchanged at 130 effect definitions and variants, 137 authored spells, 89 classic inputs, 23 complete conversions, 45 PH grants and 60 direct prose keys. **Lock and Open are intentional differences, excluded at your request.** After dropping their two effects, two authored spells and three classic records, this audit covers **128 effects, 155 recipes, 43 PH grants, all with prose**, including all seven recent additions. The 70 definitions without prose include 65 used by 75 ungranted recipes. No shipped PH spell is mixed. Of the 43 in-scope PH effect panels, 21 match DFU's group/subgroup text before extra price information. Only 27 popup titles match. No parchment reproduces the complete DFU text and authored layout. A large part of the difference is worth retaining because the reference sometimes prints values for mechanics it never uses.

### Suggested work orders

| Order | Commission | What the player should be able to tell | Scope |
| --- | --- | --- | --- |
| 1 | SC-01, 02, 03, 04 | Why the enemy survived, whether to aim, what the icons mean, what stopped a spell | P1. Commit-aware notices, two working hover targets, short rejection copy. Keep owner timing and secrecy. |
| 2 | SC-05, 06, 07 | What protection is ending, when a cue is due and what a paid choice did | P1 for false warnings and lost results, P2 for instructions and picker consistency. |
| 3 | SC-08, 11 | Read one representative parchment and its book panel at classic scale | P2 shared formatter first. Review Lesser Healing, Shield, an unused field and a long label before translating families. |
| 4 | SC-09, 12, 13, 14 | Know when a buff actually starts, what Chance means, what breaks concealment and which actions the spell permits | P2 stock copy and cues, including the seven. Keep the existing Light implementation. |
| 5 | SC-10, 15 | Understand a non-starter effect when granted and recognize illness without hidden information | P2 before wider grants, P3 for dormant adapters. Work by provider and preserve mod overrides. |

Each SC entry gives a bounded regression check for the future commission. The inventories extend its affected IDs, exact English titles, source files and settings. **No new gameplay decision is needed for these presentation repairs.** The choices at the end concern scope or policy beyond them.

[Findings](#confirmed-player-facing-defects) · [Meaning](#effect-meaning-and-intentional-differences) · [Prior fixes](#what-to-retain-from-the-previous-work) · [Limits](#observations-and-limits) · [Human route](#short-human-comparison) · [Paired text](#paired-text) · [Screen comparison](#screen-comparison) · [Effect index](#a-effect-index) · [45 grants](#b-ph-grants-in-learned-order) · [Other imports](#c-other-conversions) · [Other recipes](#d-other-authored-recipes) · [Conditions](#e-ordinary-condition-differences)

## Scope and evidence

Read-only audit at `d95edb270bba766076d58de0fb62519e66f87c69`. The only pre-existing local change was the untracked [assignment](../handoffs/PH-SPELL-EFFECTS-DFU-CONSISTENCY-AUDIT-PROMPT.md). No code, content, test, translation or decision changes. No implementation, acceptance or readiness change. Dates use local EST. Paths below use these roots.

- **GD** means [main_project](../../../main_project/). Short paths `ui/`, `magic/`, `session/`, `data/`, `char/`, `rule/`, `item/`, `av/`, `input/` and `combat/` start at [scripts](../../../main_project/scripts/). Content paths start at [content](../../../main_project/content/). **Book CSV** means [content/text/spellbook.csv](../../../main_project/content/text/spellbook.csv), English collection `spellbook`. An effect ID in an SC heading or table names the exact key stem `effects.<id>`. Use `.caption` or `.description`. A missing caption falls back to the definition label.
- **DFU** means the pinned [1.1.1 Assets](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/), primarily [Scripts/Game](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/). **Book**, **Box** and **HUD** are `UserInterfaceWindows/DaggerfallSpellBookWindow.cs`, `DaggerfallMessageBox.cs` and `DaggerfallHUD.cs`. **Manager** and **Broker** are `MagicAndEffects/EntityEffectManager.cs` and `EntityEffectBroker.cs`. Effect paths in A are relative to [MagicAndEffects/Effects](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/Effects/) with `.cs` appended. RSC numbers refer to **SpellBookDescription**, never Spell Maker. Unqualified DFU string keys are in `Internal_Strings`.
- **S** means current source and data. **L** means fresh GD rendered observation of the named surface. **R** means compatible December 17 GD evidence. DFU screen text and measurements are reconstructions from source, shipped English tables and equivalent settings. No live Unity or original DOS run, no matching DFU screenshot located in the inspected material. Functional assertions cannot establish pixel, audio or timing parity. High confidence means direct code/data agreement or an observed result. Medium identifies an inference or a path without a matching capture.
- This review follows [IMP-033](../tasks/IMP-033.md), [034](../tasks/IMP-034.md), [058](../tasks/IMP-058.md), [040](../tasks/IMP-040.md) and [064](../tasks/IMP-064.md), [MAGIC-001–011 and 017–027](../../design/systems/MAGIC/), [decisions](../../design/GAMEPLAY_DECISIONS.md) including PROJECT-DATA-D01 and the December 16 amendments, [GAD-02/05/08/09/11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md), [object contract](../MAGIC_OBJECT_UTILITY_CONTRACT.md), [state lifetime](../STATE_LIFETIME_POLICY.md) and [authoring guide](../../../main_project/content/magic/README.md). DFU source is MIT reference. Licensed classic inputs remain external and read-only. Short English comparisons here are evidence, no new shipped assets or rights assumptions.

## What can actually reach a player

1. `magic/definitions.gd` builds effects, variants and explicit signed mappings separately from spells. The additions in `content/magic` supply 128 included effects, 135 included spells and one access policy. `timed_free_action.json` **patches** `free-action` to `magic.timed-free-action`. Counting the old provider as unavailable would be wrong. Every included effect has one `<id>.default` variant and provider version 1.0.0. There are 15 in-scope explicit pairs. All 128 have spellmaking metadata. None flag enchanting. Only `heal-health` and `free-action` flag potions. No separate `kind=recipe` additions or nonempty effect recipe lists. “Recipe” below means a defined spell and its ordered components. Metadata does not supply a player service.
2. `data/item_spell_formats.gd:23–39`, `data/item_spell_inputs.gd:58–75` and `magic/definitions.gd:227–286`. Re-read the fingerprinted `base_data_files/arena2/SPELLS.STD` (same SHA-256 as the selected copy at `C:/Games/Daggerfall/arena2`, `d8b34e983a9c646c7e145f862f3c410a046ea889b429f84740c9ff3d3ec3dd47`). An independent read of the 89 × 89 bytes used zero-based ordinals, signed type/subtype at 0–5, element/range at 6/7, D/C/M at 14/23/32, NUL-ended names at 47, icon 72 and legacy index 73. Type −1 skips a slot. Subtype −1 corresponds to DFU 255. Check the whole recipe, supported target/element, declared fields, ordered endpoints and positive divisors. Results are source reconstructions, not a claim of live provider readiness for each actor.
3. **20 convertible, 66 unavailable** within 86 in scope. 63 have an unmapped active pair. Three map but fail target validation, #053 Banish Daedra (touch), #054 Holy Word (area-self), #055 Holy Touch (touch). The last two share legacy index 58. The native banishments are self. No partial import of the nine mixed records. Raw pairs in slot order are 032 `4/2 0/-1`, 034 `4/0 0/-1`, 065 `1/0 0/-1`, 066 `7/0 7/3 7/6`, 069 `1/2 7/2`, 070 `7/5 7/2`, 071 `1/1 9/7`, 072 `7/1 9/0`, 073 `10/9 7/2`. Even Force Bolt 034 loses the whole conversion on the second slot. Arsenic 064 starts with an empty slot. Similar names, poison profiles and unsupported classic mappings do not establish grants. The complement of the 20 IDs in B/C within the scoped records from 000–088, less 053–055, is precisely the unmapped set.
4. 135 authored recipes reference 109 effects. Imports reference eight, one shared with authored recipes. **155 single-slot recipes reference 116 distinct effects.** `session/m2_entry_provider.gd:119–120` reads [ph_geometry.json](../../../main_project/content/scenarios/ph_geometry.json) in order. 38 authored plus five imported, 43 distinct learned spells and 43 distinct effects. All are unprotected `ph-starter-loadout` grants. 33 self Magic, eight projectile Magic, two projectile Fire. The other scenario grant markers refer to pending owners. No additional ordinary stock player grant path found. A compatible learned save or explicit content grant can expose a different subset. Inventory Use and F open the same knowledge.
5. [npc/casters.json](../../../main_project/content/npc/casters.json) supplies two Imp and 15 Shaman entries, with `enemy-shock-touch` shared. 16 distinct spells, 14 effects. Two spell IDs also appear in PH and 12 effects overlap. Only `paralysis` and full `silence` are NPC-only by effect in these loadouts. No stock new-seven enemy grants. 83 authored spells and 15 convertible imports have neither stock loadout nor PH grant. A prefix such as `enemy-` or `starter-` grants nothing. `content/npc/spellcasting.json` governs selection, never the name. A character template, caster cost, delivery and receiver can further limit a defined spell.
6. The remaining 12 effects are seven other Fortify attributes and Transfer Magicka with no supplied spell, two real contact models and two unused contact mappings. The two full health effects appear through classic conversions alone. 58 direct prose keys and 14 direct captions. **All PH slots and all equipped NPC recipes have authored prose if inspected.** 70 effects fall through to generated rows only. Of these 65 occur in recipes, one is Transfer Magicka and four are contact definitions. Provider aliases supply no additional stock IDs. No missing key count alone establishes unreadability.

## Confirmed player-facing defects

### SC-01 · P1 · High · Soul Trap hides survival and capture

**Reach and trigger.** `soul-trap`, PH `starter-soul-trap` and ungranted 059. Also affects what a player sees after a marked victim takes any lethal hit, including `disintegrate`. `content/magic/object_models.json` sets `no_container=prevent`. The PH kit supplies an ordinary container. Once filled or unavailable to carry a new soul, the difference matters.

- GD `magic/soul_trap.gd:19–69,120–157`, `item/magic_utility.gd` soul access/capture, `char/lethal_events.gd:170–183`, `ui/gameplay_hud.gd:32–43,85–95`. Eligible monster, current caster, matching profile, live mark. The captured roll is **at lethal settlement**, not a 77% chance to mark at level one. A successful claim with no empty receptacle can yield `soul-trap-no-container` and 1 HP. No dedicated mark, stored-soul, failed claim or prevented-death HUD consumer found. “Without one the creature may survive.” in the book is the only advance clue. A class enemy and a monster with a humanoid shape are different cases. Do not infer eligibility from the sprite.
- DFU `Mysticism/SoulTrap.cs:47–86,112`, `Entities/EnemyEntity.cs:210–235`, RSC 1303. New incumbent gives `trapActive` “Trap active.” or `trapHumanoid` “Trap will not work on humanoids.” On death the actual branches are `trapSuccess` “Trapped soul.” or `trapFail` “Trap failed.” (1.5 s hold), and `trapNoneEmpty` “You have no empty soul traps!” (default), setting Health to 1. Do not copy the RSC phrase “target's spell”.
- **Fix.** MAGIC/CHAR/ITEM deliver the final player-owned result once to UI. Use “Trap active.”, “That creature cannot be trapped.” where disclosed, “Trapped soul.”, “Trap failed.” and prominently “You have no empty soul traps! The creature survives.” On the parchment use “Marks a monster for the duration shown. When it would die, Chance determines whether you trap its soul. A successful trap without an empty soul gem leaves it alive.” Keep the approved MAGIC-027-D13–15, D22–24 behavior.
- **Check.** Accepted mark, compatible extension, premature expiry, failed roll with death, capture into the last gem, prevented lethal at 1 HP, then retry and reload. One terminal message per resolved event. No speculative success on marking or replay after restore. Do not announce a skipped competing claim.

### SC-02 · P1 · High · The book loses the instruction to fire

**Reach.** The ten PH projectiles are Fire Dart, Silencing Dart, Lingering Flame, Soul Trap, Charm, four Pacify spells and Sphere of Negation. Applies also to manual touch, area and modded manual selections. Self has a separate route.

- GD `ui/spellbook_view.gd:352–390` closes when the player uses the selected entry (double-click, Enter or Confirm). Deferred `automatic_handoff` returns “none” for these manual entries. “Spell readied.” exists at `magic/casting.gd:294` but never reaches this initial HUD path. `input/player_magic_input.gd:17–36` *does* forward that generic line on a successful manual Recast. A successful wind-up has no reason to display. Players can wait for a spell that still needs Activate.
- DFU Book `SpellsListBox_OnUseSelectedItem` → Manager `SetReadySpell` 312–358 → HUD. Non-instant player spell gives `pressButtonToFireSpell` “Press button to fire spell.” with **0.4 s hold before scrolling**. Self sets instant cast. `AbortReadySpell` clears it.
- **Fix.** One localized manual-aim notice “Press button to fire spell.” for initial Ready, Inventory Use, replacement and Recast, after returning control. Use “Touch a target to cast.” for a touch-specific override if desired. Remove the old aim on cancel, replacement, release and session change. Keep self quiet.
- **Failures.** GD keeps the book and puts the returned reason below the frame for “Current magicka is insufficient; the selection remains available.” or “Silence prevents casting; free payment is not a bypass.” The 253 × 14 notice is a poor place for technical detail. A prior valid ready selection survives. DFU pops to HUD even on refusal and can clear readiness. Use the DFU keys `youDontHaveTheSpellPoints` “You don't have the spell points.” and `youAreSilenced` “You are silenced.” in the *actual visible surface*. Replace “No ordinary released spell is available to recast.” with “No spell to recast.” and “Unpaid cast wind-up was interrupted.” with “Your spell was interrupted.” Leave raw reasons for diagnostics. Preserve MAGIC-003-D01–06, D11–13. Do not copy DFU's clearing behavior.
- **Check.** Compare F and Inventory Use, a fresh manual selection, Recast, Abort, self, unaffordable replacement and silence during wind-up. Check the real book notice and rendered HUD at idle, through A/V release and after Back. No payment before release, no input leakage or stale prompt after restoring manual readiness.

### SC-03 · P1 · High · Two silent icon targets

GD `ui/spellbook_view.gd:160–164,325–349`, `av/spellbook_art.gd:36–57`, `content/ui/spellbook.json`. **L** on Fire Dart, 1.1 s per center. Both TextureRects use `MOUSE_FILTER_IGNORE`. Although assigned `projectile` and `fire`, both hit the backing ColorRect with an empty tooltip. Neither raw token was visible. The icon Button showed “Choose spell icon” and the effect Button showed “Lesser Damage Health”. Those positive controls matter. The latter tooltip overlays some caption pixels. The same construction covers all 43 scoped PH entries and every other stock-book recipe.

DFU Book 433–448, 572–614 uses the default tooltip when enabled. With no panel recoding, give the two rectangles mouse-aware, non-activating hover/focus targets, binding the selected values through localized Book CSV keys. Match these `Internal_Strings` values.

| GD target | DFU key and proposed text | GD element | DFU key and proposed text |
| --- | --- | --- | --- |
| self | casterOnly · Caster only | fire | fireBased · Fire based |
| touch | byTouch · By touch | cold | coldBased · Cold based |
| projectile | singleTargetAtRange · Single target at range | poison | poisonBased · Poison based |
| area-self | areaAroundCaster · Area around caster | shock | shockBased · Shock based |
| area-range | areaAtRange · Area at range | magic | magicBased · Magic based |

Use `selectIcon` “Select icon” for `labels.choose_icon`. A custom icon currently appends raw `pack / icon` IDs even when the art is missing. Prefer a disclosed pack display name or just `labels.missing_icon` “Spell icon unavailable; choose another icon.” Keep optional identity internally. DFU's missing template shows `effectNotFoundError` `<effect not found>` and its key, empty slots are blank. GD's defensive fallback is the component ID, but required missing effects or changed fingerprints normally fail publication/browse before inspection (`magic/definitions.gd:_check_spell`, `magic/spellbook.gd:99–123`). No stock raw-ID leak observed. Prefer “Effect unavailable” plus recovery for an unavailable required definition. Preserve an author's intentionally literal label.

**Check.** Repeat the four hits above and one self, touch and area entry. Assert actual hovered control and visible text after the tooltip delay, empty icons after selection clears, keyboard equivalent, replacement locale, missing pack, popup occlusion and inert clicks. String-property checks alone missed this defect.

### SC-04 · P1 · High · Defensive results vanish or merge into the wrong sentence

**Reach.** All eligible delivered slots, especially `spell-absorption`, `spell-reflection`, `spell-resistance`, `resist-*`, hostile controls, Disintegrate, NPC impacts and authored mixed/area spells.

GD `magic/health_effects.gd:230–246,268–355,461–505`, `magic/countermagic.gd:33–83`, `content/magic/counter_policy.json`. Applicability can stop the entry first. Default interception order is absorption, reflection, Spell Resistance, then applicable on-cast chance, elemental cancellation and ordinary save. On reflection the entry is retried against its sender, with original caster, current reflector and count. The final resolution need not say “reflection”. The absorbed intake can restore Magicka. Neither fact reliably yields a dedicated player line. `ui/gameplay_hud.gd:_health_resolved` only handles **player caster** and three kinds. `resisted` → “The effect was resisted.”, `chance-failed` → “The effect failed.”, `ineligible` → “No effect.” A separate `immune`, protected paralysis, zero-duration, no-condition or dissipated return can be silent. An ordinary save reducing magnitude is not necessarily a total failure.

**False combination.** All three handled lines use key `magic.ready`, context `effect-outcome`. `ui/hud_notices.gd:submit` coalesces by key and context within 0.75 s without comparing the text. Thus “The effect failed.” then “No effect.” can become **“The effect failed. x2”**. Two different language successes can retain the first name for the same reason. This is deterministic from the queue code, not a claim that the ordinary one-slot PH spell always double-fires.

DFU Manager `AssignBundle` 503–594, `TryReflection` and `TryResistance` 1207–1268. `spellAbsorbed` “Spell was absorbed.” is submitted on absorption. `spellReflected` “Spell was reflected.” comes after routing the return and `spellResisted` “Spell was resisted.” on interception by the player. Self chance failure gives `spellEffectFailed` “Spell effect failed.” External chance failure or a complete applicable save gives `saveVersusSpellMade` “Save versus spell made.” for player or flagged nonplayer delivery (`DaggerfallMissile.cs:586`). No general requirement to reveal a hidden target.

**Fix and check.** MAGIC emits a minimal committed outcome to HUD for the entitled observer. Use the three DFU interception lines, “Spell effect failed.” for an actual roll, “Save versus spell made.” only for a known save and “No effect.” for a disclosed nonapplication. Do not label a miss or a successful partial save as immunity. Include outcome and displayed substitutions in merge equivalence. Keep identical repeats eligible for the configured count. Exercise one hostile bolt against each ward, a returned hit with its own defense, full immunity, partial save, an unseen recipient and two different failures 100 ms apart. Verify what draws, the exact number of cues, no second notice on delivery recovery and no completed-event history.

### SC-05 · P1 warning logic, P2 recognition · High · Different protections hide one another

GD `magic/timed_effects.gd:105–128,665–729`, `char/vitals_view.gd:257–259,419–509`, `ui/minimal_hud_canvas.gd:169–182`. When an effective nonsuppressed record reaches the stock one-unit threshold, a later record with the same action suppresses its warning. Only elemental resistance checks for a matching element. Fortify bypasses the scan. It does not require an effective later source or compare detector category, resource pool, shield coverage, counter eligibility or loss of strength. **Detect Treasure can hide the last Detect Enemy warning**. Health regeneration can be hidden by Fatigue regeneration in authored content. Normal and True can share visual strength now but differ on the next attack. A later weaker ward may leave partial coverage. This is still MA-09.

DFU `UserInterface/HUDActiveSpells.cs:25–29,108–158,162–210,289–337` refreshes on round/assignment/removal/state, takes the largest remaining round count per bundle, blinks non-item groups below two rounds at 0.25 s toggles while unpaused, and shows names stripped of leading `!` in tooltip mode. A 24-panel pool separates self and other grids. **Keep the approved nonblinking, source-aware MAGIC-010 behavior.** A DFU blink or global minimum timer would not fix coverage.

**Fix.** Have MAGIC report effective loss by actual protected capability, pool, element, subject class and applicable strength. Suppressed contributions cannot replace real coverage. UI should distinguish “Detect Enemy expires in 1 round” from “Fire resistance weakens in 1 round”. Preserve warning-first order, a static outline and “!” plus a reachable list. Resolve once when state or the relevant time bucket changes. Avoid a new per-frame scan.

**Recognition.** Minimal mode draws a diamond for most older effects, the six recent timed profiles opt into definition art, with a count for surplus. `content/magic/additional_models.json`, `spell_icon`, and `timed_effects.gd:687–695` read the spell definition, so a personal book icon change need not follow it. The first 36 scoped PH recipes all use icon 0. Simply enabling their art would produce a row of identical icons. Propose distinct replaceable stock icons or a short name on focus and preserve the learned choice when available. Unknown/external sources keep a neutral marker and “Magical effect”. Do not infer a hidden condition from the icon. Minimal `+N` is drawn, not a button. **Pause → Vitals and effects** opens the scrollable detail view. Other configurations also expose labeled buttons. Shield shows e.g. “25/25 absorption” plus time, resistance shows “30% cancellation”, other components show round(s) or seconds and “effective”, “suppressed” or “inactive” with an optional “expiry warning”. Do not convert remaining rounds to charges.

**Check.** Stagger Enemy and Treasure by one round, then use same-category overlap, two regeneration pools, weaker covering source, Free Action over Paralysis, loss of the final True tier, six buffs and a custom icon. Compare dock and detail before and after expiry, Dispel and load. The sixth entry must remain accessible without a hidden name, a new timer, input side effect or startup toast.

### SC-06 · P2 · High on ordering, medium on perceptibility · Keep cues tied to their event

**Shared baseline and intentional differences.** All entries in B–D. GD `magic/spellbook.gd` hands the exact learned selection to `magic/casting.gd`. Selecting the row inspects it. Using it returns to play. Self auto-starts after handoff, manual waits for Activate, Abort can abandon an unpaid selection. The standard `content/magic/casting.json` wind-up is 200 ms. Recheck at release. A failed gate is no permission to debit or create an impact. Commit once, then recover for 80 ms. A paid projectile can miss. A touch needs an admissible contact. An area uses its delivery rule, then per-target entries. Recast is a new attempt, including any new cost and receipt of a target. Failure to pay, resistance after payment and cancellation after choosing are three different messages.

**Precise exceptions.** `magic/casting.gd:231–264,304–311,344–348,374–380,433–452`, `input/player_magic_input.gd:15–36` and `combat/magic_contact_world.gd:68–87,151–188`. Abort before starting is silent. During an ordinary cast it can return “Actual casting cannot be canceled as an uncast selection.” Use “You are already casting.” No-contact touch returns control to environmental interaction without displaying its internal reason or spending. Validate touch again at release. Stock reach 3, touch radius 0.25, flight speed 25 units/s, radius 0.45, life 8 s, area radius 4. Area around caster excludes the caster. A ranged area can catch its caster. Keep occlusion and rechecks. Climbing, player paralysis and taking damage alone do not cancel the PH cast. NPC paralysis is separately restricted. Silence blocks admission and release. Do not imply that a paralyzed player cannot cast a cure.

DFU Manager (243–276, 312–358, 401–439 and 2098–2142) deducts before animation, plays the cast sound and applies or launches on the player release frame. Keep GD's approved release settlement. GD `magic/casting.gd:586–629`, `av/spell_presentation.gd:134–153`, `content/magic/presentation.json`. Cast and eligible impact use separate, scoped cues. Fire, Cold, Poison, Shock and Magic use clip pairs 84/89, 85/90, 82/87, 83/88 and 81/86 respectively. Sequences use archives 375–379, record 0 for travel and 1 for impact, 5 and 15 fps. No generic self impact. No “success” inference from a hand animation, missile, flash or sound. R measured the PH hand at 120 ms (frame 3, still unpaid), release at 200 ms and one debit for the seven. Timing for other settings here is S. No synchronized audio recording.

**Why submitted notices can disappear.** `ui/gameplay_hud.gd:74–95,160–197` → `ui/hud_notices.gd:advance,submit` → `ui/minimal_hud_canvas.gd`, `content/ui/hud.json`.

- GD `magic.ready` is routine. As in DFU `DaggerfallUI.AddHUDText` → HUD → `UserInterface/PopupText.cs:24–116`, nominal seven rows, 1 s hold then 1 s scroll, 1 unit spacing, speed factor 1 + 0.8 per extra row. More input can extend a hold or the next delay. DFU's caller-specified seconds affect the scroll timer, not delayed appearance or guaranteed full visibility. DFU also has notebook handling. No equivalent automatic repeat count there.
- GD limits routine backlog to 32 waiting entries, drops the oldest waiting on overflow, expires work after 30 s and can merge repeats within 0.75 s. A merge increments the count without restarting the life. `magic.blocked` and `magic.choice` request an announcement, nominal 1.5 s. Newer same-group results can supersede even queued ones. A different occupied announcement can demote one to routine. Elapsed real time, including hidden HUD time, can age these out. No durable history or replay on load. A group replacement can be right for an obsolete aim and wrong for two different paid decisions.
- **Fix and check.** UI should request a per-line hold where DFU supplies one, e.g. “You are a shade.” for 1.5 s, with current profile defaults for ordinary results. Retire only obsolete state prompts. Deliver each entitled paid result on returning control or in its still-visible picker. Only merge identical outcomes as described in SC-04. Try two adjacent results, a busy announcement, a paused picker, an aborted wind-up and one restored flight. Observe the actual first visible frame, hold and dismissal separately from debit, impact and any silent immunity. Never delay simulation for a toast or replay a cast to make a notice visible.

### SC-07 · P1 Dispel, P2 others · High on dispatch, medium on final rendering · Results left in a hidden shell

**Shared trigger.** PH `dispel-magic`, `recall`, `identify`, `create-item`. `session/session_shell.gd:377–485,1531,1579–1620` builds `magic-choice`, a stock Godot heading and button list over play. It suspends gameplay input, simulation and capture while a required choice is pending. Use the exact current layer and token. A stale or recoverable failure can keep the panel and notice. Completing closes it and calls `native_handoff`. Normal native play hides the panel that renders `message`. A success assigned only to that property may instead show on a later shell render. Recall calls `_choice_notice`. Dispel does not. Most headings, instructions and controls are hardcoded English, even when the result uses the catalog.

| Entry and source | Current route and reference | Smallest useful repair |
| --- | --- | --- |
| `dispel-magic` · `magic/countermagic.gd` · DFU `Mysticism/DispelMagic.cs:69–134`, 1216 | “Choose one active spell to dispel. The cast's magicka has been spent.” Empty list “No eligible active spells.” Choose one spell, remove eligible contributions. Own ordinary spells automatic, external uses Chance (55% at L1), Cancel keeps cost. Tooltip can say “1 eligible contributions”. “Spell dispelled.” and “Dispel failed.” stop at shell. DFU picker is cancelable and submits `dispelMagicSuccess` “Dispel magic was a success...” or `dispelMagicFailed` “Dispel magic failed...” to HUD. | Send those two lines through `magic.choice` on committed outcome. “Choose a spell to dispel. Your own spells need no roll. Canceling will not restore your spell points.” Show the disclosed spell name once and omit the technical tooltip or use “Effects to remove · 1”. No success on Cancel. |
| `recall` · `magic/recall.gd:36–75` · DFU `Mysticism/Teleport.cs:93,258–277`, 1302, 4000/4001 | GD buttons Set Anchor, Teleport, Cancel. A missing anchor does not disable Teleport. `recall.anchor-set/missing/arrived/blocked` give “Anchor set.”, “No Recall anchor has been set.”, “You return to your anchor.” or “Recall blocked. Your anchor remains set.” Missing/blocked returns to play, spent. Successful default consumes the anchor. Different layout can return a separate reason. DFU asks “Do you want to Teleport or Set an Anchor?” and uses a box “An Anchor must be set before you can Teleport.” | Keep the four results. Replace “Destinations must remain available and unobstructed.” with “You can return only within this location. A successful return uses up the anchor.” Keep the paid Cancel warning. Localize the cross-location line and controls. Never imply global travel. |
| `identify` · `magic/object_spells.gd:115–178`, `item/magic_utility.gd:55–101` · DFU `Thaumaturgy/Identify.cs`, 1299 and `UserInterfaceWindows/DaggerfallTradeWindow.cs:956–994` | L “0 - Identify”, extra line “0 now / 5 per batch”. GD `identify.quote/funds/short/result`, checkbox list, “Identify selected”. Select up to 64 valid unidentified items, pay per nonempty accepted batch, roll per item (77% at L1), including all failures. First paid batch trains. Invalid or short before payment costs nothing. Remains or returns with new offer and count, otherwise announces. Can print “1 of 1 items identified.” DFU refunds up front, then charges for a nonempty selection, showing `totalIdentified` “{0} out of {1} identified.” in a box. | Keep both prices and “Insufficient magicka for this batch.” Show “Choose up to 64 items. Chance applies to each item.” with the actual limit. Use “1 out of 1 identified.” via existing typed counts. Keep focus and draft on a recoverable error. Avoid duplicate result on final close. |
| `create-item` · `magic/object_spells.gd:94–107`, `item/magic_utility.gd:103–141,203–208,268ff` · DFU `Mysticism/CreateItem.cs:70–92`, 1207 | “Choose one temporary item. The cast's magicka has been spent.” Approved Cancel keeps payment, DFU disallows Cancel. GD knows the chosen item and absolute expiry. Shell can receive internal `created` without visible confirmation. The parchment says only “It disappears when its duration ends.” | Optional positive line at committed insertion, e.g. “You have created {item}. It will vanish in 6 minutes.” Derive remaining game time from ITEM at display. Localize “Retry pending operation” and use “Try again” when retry is safe. A failed insertion must never announce a possession. |

**Related non-picker.** `dispel-undead` and `dispel-daedra` in PH are Banish operations. `magic/object_spells.gd:318–360` and `content/magic/object_models.json`. Independent 77% roll at L1 per eligible target strictly inside 14 units, no wall test there. Protected actors stay. A result count is internal. Keep silence about unseen actors and the existing “Banishment leaves no corpse or loot and captures no soul.” Add “Each nearby [undead creature/Daedra] within range has a separate chance of being banished, even through walls.” Supply the actual family noun. Do not use DFU's general Dispel picker or imply soul capture. DFU `Mysticism/DispelUndead.cs:50–57` and `DispelDaedra.cs` also query nearby objects, roll separately and destroy instead of killing for loot. See 1217–1218.

**Check.** Use one own and one external target with forced win/loss, no eligible spell, Cancel, one blocked arrival and one valid return, Identify zero/one successes and stale retry, Create success and interruption. Verify the visible surface *after* dismissal, the single charged amount, focus, no echoed Activate, expired item removal and no redisplay on load. One visible and one occluded banishment target must not disclose hidden counts. Keep approved MAGIC-027 choices.

## Text, layout and feedback repairs

### SC-08 · P2 · High · Keep the numbers honest and restore the parchment rhythm

**First walk-through, an older heal.** F → “5 - Lesser Healing” at 25/25 → select → target self, element magic, icon 0, panel `Heal` over `Health`, tooltip and popup “Lesser Heal Health”. Click the effect, not Ready. L saw the three-line paragraph below the gap and Back returned to that selection. Double-click the row or confirm with Enter. Self releases after the handoff. At L1 the rolled range is 6–12 points (5–10 plus 1–2), limited by missing Health. Full Health can yield zero gain. The affirmative “Restored %d health.” call at `ui/gameplay_hud.gd:90–91` is routed **off**. The cast cue and Health bar, when it changes, are the normal feedback. No timed row, post-cast popup or second dismissal. DFU `Restoration/HealHealth.cs`, 1248, also has no ordinary success toast here. Keep that silence. Both full versions use the same panel and common DFU title. In GD `classic-spell-060` gives 6–15 at L1, `086` gives 1 at L1 and 3–11 at L2. The latter uses a divisor of 2, a critical check against substituting the level itself. At opening skills the projected rows “60 - Heal” and “26 - Balyna's Balm” both exceed 25. Neither could be readied from the ordinary full pool without changing the circumstances.

**Second walk-through, no prose key.** `starter-heal-fatigue` is authored, never supplied by the PH list. With a compatible explicit grant and the same opening skills, expect “5 - Heal Fatigue”, self, Magic, icon 0. Both panel and tooltip say “Heal Fatigue”. The exact popup **ends after the divisor**. Back to the same entry. Confirm auto-casts, paid on release. `magic/resource_effects.gd:1–27` converts four displayed Fatigue points once to 256 internal units before CHAR clamps recovery. No Health notice for this pool, no lasting icon. Inspect the Fatigue meter. DFU `Restoration/HealFatigue.cs`, 1249, gives a Heal/Fatigue panel and a complete explanation. This route is reconstructed. The 5 is a calculated quote, not a live PH observation. Proposed body “Restores 4 points of Fatigue, up to the target's maximum.” Keep the numeric row even with no increase.

**Source chain and winning text.**

1. DFU `Scripts/Utility/DaggerfallSpellReader.cs` reads classic records. Broker `RebuildClassicSpellsDict` adds `SpellRecords.json` with index collision handling. Broker 855–978 → `TextManager.cs:503` resolves `Internal_Spells` by legacy index, falling back through `GetStandardSpellName` to the record. All 20 matched converted names agreed across the input, English table and localization CSV. The applied name of a learned or custom spell can differ. DFU can skip a bad slot and special-cases legacy index 10 slot zero, 3/2 → 26/−1. GD does not gain an extra imported Free Action from that rule. Its PH spell is authored.
2. Book 572–658, 730–764 uses a template's localized `GroupName` and `SubGroupName` for the panel, then **instantiates the clicked entry with its settings**. `ShowEffectPopup` passes `SpellBookDescription` plus that effect to Box `SetTextTokens`. The title is the first text of the RSC, not a caption concatenation. E.g. the two parts Heal / Health are not “Lesser Healing”. No Spell Maker descriptions used.
3. DFU `Scripts/Game/TextManager.cs:35,268,314`, `Scripts/Utility/TextProvider.cs:167ff` and `Scripts/Localization/DaggerfallStringTableImporter.cs:175ff`. The default localized English `Internal_RSC` wins on these lookups, with classic `TEXT.RSC` fallback. Collected `m_Id` → `m_Key` from `Assets/Localization/StringTables/Internal_{RSC,Strings,Spells} Shared Data.asset` and compared to the corresponding `_en.asset` strings and [master CSV files](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/). Parsed quoted multiline records and folded asset lines, not one physical row per line. All **88 distinct in-scope book RSCs** matched the English CSV after newline normalization. For `true` use runtime “True” even where the CSV spells TRUE. Custom tables and fallback locales may differ.
4. Physical CR/LF in that resource do not themselves command layout. `[/center]` terminates and centers each line, `[/end]` ends the stream. All these entries use centered lines, no authored blank separator between header and prose. CSV doubled quotes decode to one visible quotation mark. Retain literal spacing and punctuation for comparison. Box 432ff, `Scripts/Utility/MacroHelper.cs:419,1439ff`, `MacroDataSource.cs` and `MagicAndEffects/EntityEffectMCP.cs` expand decimal settings, then `UserInterface/MultiFormatTextLabel.cs` honors the justification tokens. Left alignment is available but not requested in these entries.
5. `MagicAndEffects/EntityEffect.cs:946–968` defaults every number to 1. Broker overwrites supported fields only and floors imported divisors at 1. The tokens are `%bdr %adr %cld` (Duration), `%bch %ach %clc` (Chance) and `%1bm %2bm %1am %2am %clm` (Magnitude). For a native analogue the examples put its supported settings into the DFU template. These are **matched inputs**, not claims of DFU distribution or prices. Ones left in an unsupported field are not an active duration or roll. An item, custom or differently initialized effect could carry other values.
6. GD `ui/spellbook_text.gd:6–52`, `data/text_catalog.gd:132ff`, `save/presentation.gd`. Query the resolved component ID. Title and tooltip use the effect label, caption uses `effects.<id>.caption` first. Description uses `effects.<id>.description`. Only `magic.identify`, `magic.create-item` and `magic.soul-trap` in scope have a provider alias retry on absent prose. In stock those names point straight back to the same keys. No generic family inheritance. Missing or empty rendered prose leaves title and rows. No in-scope alternate suffix changes this result.
7. Book CSV `details.duration/chance/magnitude/na/scaled_value/magnitude_value/magnitude_prose`. GD joins localized label, literal colon and one space, value, then newline in D/C/M order. Absent setting → `N/A`. Zero is present. Magnitude uses spaced ASCII hyphens, plus sign and a **hard** break before `per`. The second formatter uses “to” and “for every” in the sentence. The optional two newlines before prose create a blank line. The localized values are formulas, not current computed totals. `rule/effect_health_math.gd:4–16` uses integer division, an inclusive base and increase for magnitude, ordinary chance clamped 0–100, a separate language score. No table here should turn that score into a percent.

**Why a shared fix.** Within the 88 reference headers, 59 expand all three fields, 19 have literal N/A Magnitude only, five use full N/A formulas for Duration and Magnitude, four instead put “N/A + N/A per 1 level(s)” on Duration, and Shield alone fixes Chance to an N/A formula. Compare 1215, 1248, 1290 and 1305 below. 1269 and 1296–1298 even use a Duration divisor in Chance prose. 1290 contains “the  equivalent” and the paralysis body repeats “the”. Do not propagate a false value or a typo for visual fidelity.

**Commission.** UI and DATA should keep D/C/M order, spacing and two-line magnitude row. Keep the accurate single `N/A`. For stock English restore short centered, quoted body lines immediately after the header. Use the full RSC title where accurate, preserving the learned name separately. Use a singular “level” or “point” for exactly one, e.g. “5 points per level”, “2 points for every 3 levels”. Collapse equal endpoints in prose and omit zero gain there. Retain ranges and zeros in the numeric row. Repeating a live value is useful when it explains what one hit, round or roll does. The resistances currently interpolate an entire `details.scaled_value` into “Cancellation strength: 25 + 5 per 1 level(s) percent.” Prefer “Each incoming Fire effect may be canceled before your saving throw. Your chances add up to at most 100 percent.” See SC-14.

Example recommended Lesser Healing layout at the observed settings, with authored line endings

```text
Heal Health
Duration: N/A
Chance: N/A
Magnitude: 5 - 10 + 1 - 2
per level
"Heals the target's Health.
Restores 5 to 10 points, plus 1 to 2
per level of the caster, up to the
target's maximum Health."
```

**Check.** Capture the six pairs below using the same settings, plus Shield, a 1-point fixed roll, 0, a divisor of 2 at L1 and L2, a long translation and a literal percent, braces and quote. Check authored newlines before rendering and visible centering and final line after rendering. No duplicate paragraph, empty template, macro syntax, discarded mod wording or stray “0 to 0” in prose.

### SC-09 · P2 · High · Restore selective application feedback

`ui/gameplay_hud.gd:73–95` and `magic/health_effects.gd` currently single out accepted, positive player Shadow for `feedback.shade` “You are a shade.” Compatible extension with zero new application is silent. Two actual tiers close together can yield “You are a shade. x2”. Preserve that distinction. Other starts below can be reduced to a hard-to-identify icon, movement change, restriction or stat. Do not turn all numerical pulses into toasts.

| Affected effect IDs in A | DFU source and key, also proposed GD line | Timing and exception |
| --- | --- | --- |
| `invisibility-normal/true`, `chameleon-normal/true`, `shadow-normal/true` | `Illusion/ConcealmentEffect.cs:65–73` · `youAreInvisible` “You are invisible.”, `youAreBlending` “You are blending.”, `youAreAShade` “You are a shade.” | Incumbent player and awake alert, 1.5 s. Match Shadow for the others. Never announce an NPC-only start or a failed cast. |
| `regenerate-health` | `Restoration/Regenerate.cs:51` · `youAreRegenerating` “You are regenerating.” | 1.5 s on player start. No line per heal, expiry or load. |
| `slow-fall` | `Alteration/Slowfall.cs:97` · `slowFallActive` “Slow fall active.” | 1.5 s at effective start. Most valuable before stepping off an edge. |
| `paralysis`, `silence`, `training-silence` | `Alteration/Paralyze.cs:93`, `Mysticism/Silence.cs:93` · `youAreParalyzed` “You are paralyzed.”, `youAreSilenced` “You are silenced.” | 1.5 s on the afflicted player. Prevented or suppressed paralysis cannot be announced as active. Distinguish an actual restriction from a later denied cast. |
| All eight `drain-<attribute>` | `Destruction/DrainEffect.cs:106` · `youFeelDrained` “You feel drained.” | Default delay on disclosed player drain. No inference about a hidden disease. No equipped PH source. |

**Fix and check.** Subscribe UI to committed recipient changes. Give these lines localized, replaceable defaults. Test initial grant, same-source extension, second tier, player vs NPC, suppression, resumed restriction, last expiry, early break, paid Dispel and load. Compare the actual bar, dock and text against SC-06. Keep silent disappearance where it is clear. An optional “You are visible again.” would be wrong while even one other concealment remains. No equivalent new start toast justified solely by an unused `youAreLevitating` string.

### SC-10 · P2 before wider grants, P3 without recipes · High · Rows without an explanation

In A every `lø` is a verified fallthrough in `ui/spellbook_text.gd:describe`. **70 = 29 inflict + 4 exposure + 2 cure + 24 attribute + 11 pool**. Of them 65 appear in 75 authored recipes. No PH grant or equipped NPC spell loses a body. One provider can serve different subjects. No blind “reuse the first description for the provider”.

- **Pool and stat copy.** Start with `heal-fatigue` above, then “Restores the target's lost Magicka.”, “Drains the target's [attribute].”, “Restores lost [attribute], up to its normal value.” and “Transfers lost [pool] to the caster, up to the caster's maximum.” For a damage spell use “Reduces the target's [pool] once.” For periodic damage or regeneration use “The target loses/regains [amount] [pool] each round, starting at once.” Select the verb, amount and unit per model. A `transfer-<attribute>` repairs a deficit. It cannot promise a new Fortify bonus.
- **Condition copy.** Use SC-15 for the 29 inflict, two cure and four contact rows. No player book promise for an exposure adapter. Authored names for a spell being deliberately inspected are different from discovering what is wrong with the player.
- **Owner and check.** Book CSV and MAGIC definitions. Add stock keys by stable ID or a typed shared template after the existing exact lookup. Do not modify fingerprints to solve a missing presentation entry. Verify a fatigue grant, two different attributes, one condition, the recipe-less extension and an unknown mod provider. Ensure a package or loose override wins, a literal replacement remains literal and the generic fallback cannot imply a stock mechanic for an unknown provider.

## Screen comparison

### SC-11 · P2 legibility, P3 styling · High for dimensions, medium for clipping outside observed states

**Book geometry.** Compare Book 34–60, 186–206, 247–280, 340–498, 517–658 with GD `content/ui/spellbook.json`, `ui/spellbook_view.gd:64–92,104–197,237–353`, `av/spellbook_art.gd` and `av/creation_art.gd:105–124`. Native coordinates, before viewport scaling.

| Surface | Same or close | Difference and proposed layout |
| --- | --- | --- |
| Frame | 259 × 164, centered on a dimmed world. Classic `SPBK00I0.IMG`, `MASK04I0.IMG` and `ICON00I0.IMG` path. Delete, Up, Sort, Down and Exit sit on the original control areas. GD avoids painting a second matching caption over baked text. | DFU selects index 0 when populated. GD starts without a captured intent. Highlight the first visible learned row on entry if preserving a stable selection is impossible. Do not cast, change order or skip the owner's capture. DFU's name editing and purchase mode are separate, outside this review. |
| List | Text starts at 5,13. DFU 110 × 130, 16 rows. GD ItemList 125 × 130 with 15 reserved, 1 spacing. Cost, space, hyphen, space, learned name. Gold `#f3ef2c`, hover `#ff8228`, selected `#a2240c`, selected hover `#fe3812`. Unaffordable blends 75% toward gray in all states. | L and R show the top of a seventeenth line at the bottom. Clip to 16 complete text rows, keep the scrollbar hit area and full-name tooltip. Use a legible stock short display form only where essential. Avoid truncating a price. |
| Header and price | Name at 123,2. Current/max at 214,2. L and R show “25/25”. GD fields 88 × 10 and 42 × 10. Quote through `magic/spellbook.gd` → `magic/casting.gd` and `rule/spell_cost.gd`. Rebuild when skills, level, Magicka or maximum change. DFU player uses `FormulaHelper.CalculateTotalEffectCosts`. Buy-mode gold calculations do not apply. | GD sort and affordability use release cost. Unavailable quote “?” is distinct from zero. Identify's list tooltip and effect caption add batch terms. Keep the split. Its zero price admits the picker even if the next batch is unaffordable. DFU's trade payment model differs. No wholesale price-parity claim. |
| Images and panels | Icon 149.25,14 at 16², target 182,14 at 25 × 16, element 223,14 at 16². Three 118 × 28 panels at 138,40 / 78 / 116. Click by slot. | See SC-03. DFU centers up to 24 characters per label at local y=5 and 17 even if subgroup is empty. GD centers the whole one- or two-line block, smart-wraps, clips with ellipsis after two lines, gap 5. A single line sits about 5 units lower. Use two fixed stock origins, blank second line unless needed, leave extra scrollable slots available to mods. |
| Type and cues | Default bitmap FONT0003 at 7, advance +1. GD and DFU ordinary gold with `#5d4d0c` shadow, offset 1,1. GD falls back via `display` on missing glyphs. OpenBook 384 on entry, PageTurn 362 on edit/close. No extra ordinary inspection click. | DFU name, points and effect labels override shadow to `#2c3c3c`. GD uses brown there too. Give those labels the alternate shadow. L hover bubbles are system sans. Offer the existing localized bitmap style where legible. Never remove Unicode fallback. |

**Meaning of the labels.** The 21 matching PH captions count the base effect caption before the extra Identify price. 22 differ. A gives the actual alternatives. Use the DFU pair where accurate, e.g. “Continuous Damage” over “Health”, “Elemental Resistance” over “Fire”, “Shadow” over “Normal” or “True” and “Detect” over “Enemy”. Use a full popup title like “Continuous Damage -- Health”. Keep the current “Cure Paralysis” spelling if normalizing “Paralyzation”. Do not label Recall as unrestricted Teleport, or promise a dormant trigger for Slow Fall. Keep Tongues → Comprehend Languages and Sphere of Negation → Disintegrate. Localize a separate presentation title if needed. Never rename a learned entry to force its title to match.

**Width check.** Read-only `base_data_files/arena2/FONT0003.FNT` SHA-256 `53d4b92cfcd0d2158d9af2c2d6fa0f97736db571e80b8b2476ceae944673ef54`. Used the little-endian advances at `6 + 4 × (ASCII − 33)` plus one, synthetic space 5, height 7. See `data/classic_font.gd`, DFU `UserInterface/DaggerfallFont.cs:449,592–635`, `TextLabel.cs:388–406`. This predicts width, not a specific ellipsis glyph or exact ItemList padding.

- “5 - Lesser Fortify Strength” needs **125** in 110, the name alone 105 in 88. “5 - Lesser Regeneration” needs 111 and its name 91. “7 - Sphere of Negation” fits at 106 and 86 before padding. “Comprehend Languages” needs 102, “0 now / 5 per batch” 95. No in-scope PH base caption line exceeds 118. Two other single labels do, “Damage Fatigue Over Time” 120 and “Damage Magicka Over Time” 124. Split those at the subgroup. Current full-name label ignores mouse input, so its assigned tooltip is not sufficient. Keep the complete name available from row and keyboard focus.
- The two SC-02 English rejection messages measure **295 and 260** for a 253-wide strip. Shorten them first. L and R did not independently establish which letters get clipped on rejection.

**Parchment.** Box 29–30, 185, 432, 461, 552–575, `DaggerfallUI.cs:905–931` and `MultiFormatTextLabel.cs:220–258,337–397`. With the classic bitmap, estimate width as longest token line + 20, height as 7 × centered lines + 20, round up in 22s with minimum 132 × 44. Default parchment, 10 each side, zero leading. The book does not opt into wrapping at 288 or vertical scrolling. GD `ui/spellbook_popup.gd:3–26` computes natural size + 32, rounds in 22s and clamps width 176–286, height 66–154. Inset 14, centered Label in ScrollContainer, zero line spacing and automatic wrapping at available width. Keep bounded reflow for replacements. DFU's True Invisibility at equivalent settings even projects to 330 wide from a 308-unit sentence. Do not force overflow on a 320-wide surface.

| Comparable selection | DFU authored lines · widest advance · inferred box | Godot evidence |
| --- | --- | --- |
| Lesser Healing | 10 · 190 · 220 × 110 | L 286 × 110, 9 rows counting the gap, three soft body lines. Scroll maximum/page 63/63. All visible. |
| Heal 060 and Heal Fatigue | 10 each · 189 and 191 · 220 × 110 | S only. Full heal shares the soft paragraph format. Fatigue stops after five lines. |
| Shield | 11 · 277 · 308 × 110 | L 286 × 132, 84/84. “20 to 20 points, plus 5 to 5 points” and a lone final “duration.” No scrollbar needed. |
| Climbing and Jumping | 9 each · 247 · 286 × 88 | R 286 × 88 approximately, two body lines each. Jumping ends with “active.” alone. |
| Shadow Normal / True | 9 / 8 · 259 · 286 × 88 | R same visible bounds. Two body lines each. D1 versus D5 plus 1, both N/A on the other two rows. Tier readable. |
| Tongues | 8 · 250 · 286 × 88 | R three soft lines, breaks after “when” and “check”, last line “pacifies the enemy.” Name centered lower on the panel. |
| Disintegrate / Spell Resistance | 7 / 9 · 267 / 266 · 308 × 88 / 286 × 88 | R both show two complete body lines. Resistance wraps after “incoming”. No apparent missing bottom line. |

**Scale and gestures.** L 1280 × 800 gives 3⅓ × 4, frame about 863 × 656. R 1152 × 648 gives 2.7 × 3.24, about 699 × 531. Both use `min(w/320,h/240)` horizontally and ×1.2 vertically. R book screenshot shows the red “6 - Tongues” selection and the partial next row. L shows gold, orange hover and dark red selection simultaneously. R `active-six.png` shows five icons (two repeated color/design pairs and a blue icon), `+1` and a partially scrolling “You are a shade. x2”. It demonstrates overflow and merged presentation, not six individually identifiable buffs.

DFU description has no answer buttons. Click anywhere after the 0.0833 s guard when not swinging, or use the normal Return press/release path. GD `ui/spellbook_view.gd:450–479,518–547` uses a modal blocker, outside click or inside left release, Back, Enter/Space or Confirm. No corresponding minimum dwell found. Restores selection and focus rather than passing the gesture to gameplay. Only a scroll container is evident for long descriptions. The modal key path consumes navigation without a clear page-scroll command. That is an unverified keyboard risk, not observed loss of stock text.

**Fix and check.** Let SC-08's short authored lines drive a closer fitted box with 10-unit margins when possible. Retain wrapping, a scroll path including keyboard/controller and clear focus for long mod prose. Check first selection, long names, list bottom, 1/2/3 panels, an overflowing fourth, unavailable price, custom glyph, instant second click, inside/outside dismissal and restored focus. Distinguish click suppression from an unresponsive dialog. No menu redesign needed.

## Effect meaning and intentional differences

These are stock presentation proposals. A identifies every effect, its counterpart, caption, title and SC number. B–D supply the exact variant, target, element and numeric settings for each trigger. “L1” means caster level one unless a recipient is named. The following wording assumes those shipped models. Where a package can change a value or rule, bind the text to the winning model or let the package replace it.

### SC-12 · P2 · High · Explain which action uses Chance and which breaks concealment

See [the seven-effect evidence](PH-SEVEN-SPELL-EFFECTS-2026-12-17.md) for the December measurements. `content/magic/additional_spells.json` and `additional_models.json`, `magic/timed_effects.gd:300–385`, `magic/utility_effects.gd`, `magic/health_effects.gd:268–355,461–476`, `npc/sensing.gd`. Six timed additions plus one direct effect. **No missing description among the seven.** Keep the December mechanics. Distinguish a gate on application, an encounter bonus and an interception roll from simple duration.

| Effect and reference | What GD does and what the current text misses | Closest accurate stock wording |
| --- | --- | --- |
| `climbing` · 1278 · `Player/PlayerSpeedChanger.cs` | GD “Doubles climbing speed within movement limits and improves the chance of keeping a grip.” Six rounds. `move/climbing.gd:125–132` and `rule/climbing_formula.gd`. 1.47679 → 2.95358 m/s on the same wall, cap 3. PH's temporary guaranteed check masks the bonus, controlled 51 → 57. DFU “twice the natural rate” is close. Can take effect while already climbing. | “Doubles climbing speed up to your limit and helps you keep your grip.” No guarantee of twice the distance or of a visible PH grip change. |
| `jumping` · 1277 · `Player/AcrobatMotor.cs` | GD “Increases the height of jumps made while the spell is active.” Four rounds. `move/ground_coordinator.gd:771–785` applies the enhanced term at valid launch, +4.5 × 0.6 m/s. Reported 60 Hz height 0.55806 → 1.37805 m. Expiry in flight leaves the impulse. Slow Fall can prevent taking off. “Twice natural capacity” is unreliable. | “The target jumps higher while the spell lasts.” If space permits, “Slow Fall prevents jumping.” |
| `disintegrate` · 1215 · Manager `AssignBundle`, `Destruction/Disintegrate.cs` | “Destroys the target if the spell succeeds and the target fails to resist it completely.” Correct binary rule but sounds unconditional. Sphere 22% at impact before ordinary save, Hand of Decay 13% on touch. DFU `MagicRound` calls `SetHealth(0)`. A zero retained share cancels. Any positive share drains current HP through CHAR, including lethal intervention. Reflection can kill the caster. No automatic erasure of corpse, contents or soul. | “May slay the target outright. Only complete resistance stops a successful effect. The spell can be reflected.” See SC-01 for survival after lethal settlement. |
| `shadow-normal` and `shadow-true` · 1273/1274 · `EnemySenses.cs`, `Illusion/ConcealmentEffect.cs` | Two and six rounds respectively. GD “A successful attack or hostile spell ends the effect.” The scope of “successful” is unclear. True “Attacking or casting hostile spells does not end the effect.” DFU abort-on-attack text is broader. Neither tier makes sight impossible. | “The target melts into shadow and is hard to see. A hit or a hostile spell that takes effect ends the spell.” For True, “Attacking does not break this spell.” Avoid suggesting a darkness check if no light condition is evaluated. |
| `comprehend-languages` · 1305 · `EnemySenses.cs:521`, `Formulas/FormulaHelper.cs`, `Entities/EnemyEntity.cs` | Tongues lasts two rounds. GD “Adds the Chance value to your language score” is accurate but ambiguous under a Chance header. No translation of speech or writing. Adds **22 points to a 200-point check** at first eligible detection. No percentage roll on cast. Recast extends the incumbent without replacing the original 22 with a new bonus. No retry by losing sight. | Use “Language bonus” or retain Chance and write “Adds the value shown to your language score out of 200. When an enemy first notices you, a successful check pacifies it.” |
| `spell-resistance` · 1270 · Manager `TryResistance` | “Gives the target a chance to resist each incoming spell effect. Caster-only spells are unaffected.” Good. L1 27% for two rounds, or 52% on `classic-spell-020`. Applies per eligible incoming entry after absorption and reflection. Can stop a reflected projectile. No cast chance. | Keep the body or use “Each incoming spell effect has the chance shown of being resisted. Spells cast on the caster alone are unaffected.” Put the successful result on the HUD, SC-04. |

**Concealment and peace.** Include `invisibility-normal/true` (1260/1261) and `chameleon-normal/true` (1271/1272) from `content/magic/utility_models.json`. Existing “ordinary visual sensing”, “visual acquisition” and “qualifying physical hit” are technical. Prefer “Hides the target from ordinary sight.” and “Makes the target difficult to see.” Then the same tier-specific sentence as Shadow. Preserve counters, line of sight and awareness. In the normal eligible sight check, Invisibility prevents the visual roll, Chameleon permits 8%, then Shadow 4% if Chameleon is absent. No multiplication. One assigned percentile per applicable 62.5 ms window. Pursuit memory can survive. A positive physical hit **before** Shield or a newly accepted hostile effect, including a real extension, can break Normal even at zero final HP loss. Misses, rejected/immune work, an unaccepted zero and later pulses do not. True survives offense but can expire or be dispelled. No ordinary early-break toast found.

`rule/language_pacification.gd` and `npc/sensing.gd` use ordinary skill + floor(Personality/10), or floor(skill/10) + floor(Personality/5) for Etiquette or Streetwise. Add 10 sheathed or subtract 25 drawn, add the effective language bonus, clamp 0–200. An eligible enemy gets one check before alert or attack. DFU `languagePacified` “Pacified %e using %s skill.” has a 5 s hold. GD `encounter.pacified` produced “Pacified Orc Shaman using Orcish skill.” in a forced high-bonus route, not proof that PH always succeeds. `encounter.unseen` “You have pacified an enemy.” preserves disclosure. Keep those substitutions and give the line time to be read. Failure can produce an alert, not a second spell failure message. Peace survives buff expiry or reload.

`charm` and `pacify-animal/undead/humanoid/daedra`. GD `content/magic/utility_social_models.json`, `magic/utility_effects.gd:46–65`, `npc/enemy_construction.gd:720–722`. Both Charm and Pacify Humanoid currently suggest “a humanoid”. **This can waste a 5-point shot.** DFU `Thaumaturgy/CharmEffect.cs` and `PacifyEffect.cs` also distinguish enemy classes from humanoid monsters despite RSC 1289 promising reputation and 1285–1288 suggesting a timer. Use “May pacify an adventurer or guard.” for Charm, with examples like archer or thief, and “Attempts to pacify a humanoid monster, such as an orc.” for Pacify Humanoid. Use “an animal”, “an undead creature” or “a Daedra” for the other three. All 65% at L1 on their valid subject, subject to defenses. Add “The creature remains peaceful toward you until you attack it successfully.” Personal peace has no timed buff or FACT reward. Its owner drops protected unreleased attacks. An already flying spell remains live. Direct social success is primarily behavior, without the language-skill line.

**Check.** One measured jump before and after expiry, grip under a lower test base, Normal and True under resisted and accepted magic, a Shield-only physical loss, two attempted approaches with the same actor, a class enemy vs a humanoid monster, one intercepted return and one lethal claim. Compare captions, chance purpose, language message, selective Dispel and actual state after load. The deterministic high-bonus course tests the branch, not the ordinary odds.

### SC-13 · P2 movement and directions, P3 Light copy · High · Show what the world indicator means

**Sight and light.** `magic/utility_effects.gd:103–161`, `av/utility_magic.gd:30–123` and `content/magic/utility_models.json` against DFU `Scripts/Internal/PlayerGPS.cs:538,747–833`, `UserInterface/HUDCompass.cs` and `Thaumaturgy/Detect*.cs`, 1296–1298. DFU's registered nearby-object search and refreshed bearings are a better guide than the RSC “30' cone”. GD's “Shows directions to nearby…” is accurate. A spell does not establish a free attack through a wall. The PH entries have duration only, six rounds, no separate detection roll.

- `detect-enemy` searches enemy-class/monster actors, not proven hostility. `detect-magic` searches actors with active timed records or soul marks, not every enchanted object. `detect-treasure` searches nonempty loot containers including corpse loot, without revealing contents or granting access. Current location, distance strictly below 14, no sight test for these profiles, 100 ms refresh or relevant invalidation. Per-subject/category diamonds use horizontal bearing at y=18, red, blue and gold respectively. Aligned bearings can overlap. No “found nothing” toast is expected. Copy “Red diamonds point toward nearby enemies, even through walls.” / “Blue diamonds point toward nearby creatures under a spell.” / “Gold diamonds point toward nearby treasure, including loot on bodies.” Use the live category and presentation. Avoid color-only instructions for alternative profiles.
- `light`, 1263. DFU “Bright light source created around target.” `Illusion/LightNormal.cs:71–110` follows the player with a MagicCandle prefab 1.4 units forward. GD “Creates a following magical candle for the duration shown above. The candle illuminates without blocking movement or spells.” Stock offset 0.6, range 9, energy 1.3. The moving light, ordinary cast cue and timed entry are the feedback. No generic success line. A compatible recast extends it. Expiry and Dispel clear it. Resume reconstructs the candle. Optional “A magic candle follows the target, lighting the way.” Leave lighting design, distances and MageLight alone.

**Movement.** `content/magic/movement_models.json`, `magic/traversal.gd`, `move/traversal_motor.gd`, `move/ground_coordinator.gd`. Six rounds each in PH. The definition matrix in A is structural. `magic/health_effects.gd:269` rejects traversal on unsupported non-player actors. Do not promise unrestricted flight to an NPC because the target enum admits the recipe.

| Effect · RSC | Difference and proposed text |
| --- | --- |
| `slow-fall` · 1275 | DFU “half the natural rate” and reduced damage. GD “cancels damaging fall distance” with a stock speed parameter of 1. Use “Slows your fall and protects you from falling damage. If it ends in midair, the remaining fall can hurt you.” Last-source loss starts a fresh segment. SC-09 covers activation. |
| `levitation` · 1262 | “Collision-aware flight” is accurate engineering language. DFU “float above the ground”. Use “Lets you fly or hover. Use Jump to rise and Crouch to descend. You still need air underwater.” Use actual action labels. No wall passage. Stock speed 4. |
| `water-walking` · 1283 | “Walk on water” overpromises a solid surface. GD “standing Walk speed” is the actual speed substitution. Use “Lets you swim at walking speed. You can still drown.” |
| `water-breathing` · 1282 | DFU prose describes a cast chance. GD has none. “Protects ordinary breath” → “Lets you breathe underwater. When the last spell ends, you have a full breath.” Only restore the reserve once on losing the final source underwater. |

**Check.** A wall, one marked actor, an empty and a filled container, then a pickup and a turn. Compare marker removal, mixed overlap and SC-05 warnings. For Light check existing text, cue, one candle and last removal only. For travel check a blocked jump, midair loss, submersion under flight, two overlapping breath sources and the final reserve. A missing water route in PH is not proof of an underwater result.

### SC-14 · P2 · High · Explain duration, stacking, immunity and actual loss

**Shared rule.** `content/magic/timed.json` rounds are shared calendar boundaries of 60,000 game ms. An application close to the next boundary need not last a full first minute. `magic/timed_effects.gd:300–405` matches current caster, learned entry, fingerprint, slot, effect/variant, level and retained share for its normal source key. A compatible stock recast extends, not a second full-strength duplicate. Some effects have narrower incumbent logic, notably language. Independent sources can contribute separately, with per-model eligibility, caps and removal. The HUD's remaining rounds round up, custom seconds use their own clock. Keep “rounds” for stock combat lifetimes and “minutes” for ITEM expiry. Do not label real seconds as rounds.

| Affected family in A | Behavior, text verdict and proposed copy | Owner anchors and small check |
| --- | --- | --- |
| `damage-health`, `lesser-damage-health`, `damage-fatigue/magicka`, `heal-health`, `lesser-heal-health`, `heal-fatigue/magicka` | DFU 1212–14 can say “every round” for a direct hit. Keep the GD one-shot distinction. Fire Dart 7–12 at L1 before defenses. “Damages the target's Health once. Defenses may reduce or prevent the damage.” Healing caps at the current maximum. For unsupported Magicka analogues use the pool name. | `content/magic/health.json`, `resource_health_models.json` and `magic/health_effects.gd`, `resource_effects.gd`. Compare one hit, partial save, immunity, no missing Health and 4 Fatigue. Only applicable defenses, including Shield's Health coverage. |
| `damage-*-over-time` and `regenerate-*` | 1204–06, 1266. GD says “Each pulse” without saying when. “Restores 3 to 5 Health at once and each round while the spell lasts.” Lingering Flame “Deals 2 to 4 points of Fire damage at once and on later rounds.” Three units in PH. New effective source pulses on admission. Compatible extension gives no extra immediate tick. Retained defense and per-tick magnitude must not become a new cast or new hostility break. | `content/magic/timed.json` and `resource_timed_models.json`. Check initial, extension just before a boundary, subsequent roll, final boundary, load and two different pools. No pulse after expiry. |
| All `fortify-*` | 1232–39. “Increases target's Strength by 10 to 10 points, plus 0 to 0…” is unwieldy. “Raises the target's Strength by 10 points for 2 rounds.” Current Strength recipe only. Use the actual stat, cap, rolled range and duration. A temporary modifier is not a permanent heal. | `content/magic/timed.json` and `magic/timed_effects.gd`. Verify extension vs a separate source, effective value at cap and removal without deleting permanent attributes. |
| All `drain-*`, attribute `heal-*` and `transfer-*` | 1219–26, 1240–47, 1250–57. Missing GD body. Ordinary spell drain is persistent, healable and capped against permanent value leaving one. Repair uses eligible losses oldest first. Transfer uses actual loss to repair the caster, never promises a permanent increase. “Drains the target's Strength and restores up to that amount of your lost Strength.” Condition contributions have separate source and visibility rules. | `content/magic/attribute_models.json`, `magic/attribute_damage.gd`, `paired_transfer.gd:41–107`. Drain to the floor, transfer with no deficit, partial repair, selective removal and a hidden penalty. |
| `transfer-health/fatigue/magicka` | 1258–59 plus native extension. DFU `Destruction/TransferHealth.cs` credits the rolled magnitude. GD ratio 1:1 after actual loss and living receiver check, capped by headroom. No claim the target loses only what the caster needs. “Drains the target's Health and restores up to that amount of your lost Health.” | `content/magic/resource_health_models.json`, `magic/paired_transfer.gd:81–126`. Test zero loss, near full capacity, receiver retirement and recovery between loss and gain. |
| `free-action`, `paralysis`, `cure-paralysis` | 1276 “Cures” and 1211's chance are wrong for these settings. Current “suppresses existing paralysis” and “no ongoing immunity” are good. “Prevents paralysis and lets you move while earlier paralysis wears off.” New ordinary paralysis checks immunity and protection first. Two-round PH suppression may end before the underlying restriction. Cure removes eligible paralysis even while suppressed, without a Chance setting. | `content/magic/timed_free_action.json`, `timed.json`, `counter_models.json`, `magic/health_effects.gd:272–275`, `countermagic.gd`. NPC touch, blocked delivery, underlying countdown, cure under suppression and later exposure. Verify the ability to act through the real input gate independently of spell eligibility. |
| `silence`, `training-silence` | 1267 “making casting spells impossible”. “Prevents the target from readying or releasing spells.” One round and 100 base chance still allow defenses. PH Silencing Dart uses the cheaper chance coefficient, 18/25, same native Illusion model as full Silence. Reference file is Mysticism. Rejection is not permission to cancel an already released projectile. | `content/magic/timed_costs.json`, `timed.json`, `magic/casting.gd`. One attempted release across Silence, recovery, later successful release and actual full-cost NPC path. Do not alter global pricing. |
| `shield` | 1290. GD explains “ordinary physical and magical Health damage” but omits **falls**. Six rounds, 25 capacity at L1. “Absorbs up to 25 points of damage from blows, spells or falls. Recasting adds to the shield up to its original strength and extends its duration.” DFU `Alteration/Shield.cs:53–87` also caps additions at the original pool. Depletion ends useful coverage. No promise against a drain or disintegration. | `content/magic/defense_models.json`, `magic/shield_absorption.gd:9–25,49–50`, `timed_effects.gd:357`, `move/ground_coordinator.gd:1252`. Try a landing, hit it, check current/starting, top up, bypass with a drain, deplete, verify physical reveal even at zero net loss. |
| Five `resist-*` | 1227–31. GD cancels matching entries before ordinary save, compatible sources add to 100%. No RSC guarantee of half damage on failure. L1 Resist Fire 30%, six rounds. Cold is labeled Frost, Magic corresponds to Magicka in DFU. **Poison copy is too narrow** at “Poison spell effect”. Native compound protection also covers disease and contact. DFU `Alteration/ElementalResistance.cs:86` groups DiseaseOrPoison. “May prevent poison or disease before your saving throw.” Keep poison-element damage covered too. | `magic/health_effects.gd:288–343`, `magic/condition_contacts.gd:60–75`, `timed_effects.gd`. At 0/100 compare two elements, ordinary and contact disease, a remaining weaker contributor and removal. |
| `spell-absorption`, `spell-reflection`, `spell-resistance` | 1268–70. PH first two six rounds, nominal 55% at L1. Eligible strongest per stage, not cumulative. Absorption uses live defender level, separate innate interior Destruction eligibility, full single-entry headroom and own-return payment limit. “May turn incoming spells into Magicka if you can hold the full amount.” Keep the refund limit. Reflection's “finite reflection limit” → “Each incoming effect may be returned to its sender once.” Resistance in SC-12. | `content/magic/counter_policy.json`, `counter_models.json`, `magic/countermagic.gd:33–83`. Try insufficient capacity, equal-strength tie, different school permission, return at limit and a self cast. Never consume a new roll or quote for the UI. |

### SC-15 · P2 before exposure grants, P3 dormant contacts · High · Distinguish exposure from diagnosis

`inflict-poison-*` (12), `inflict-disease-*` (17), `exposure-disease-*-hit` (4), `cure-poison` and `cure-disease`. `content/magic/condition_spells.json`, `condition_models.json`, `condition_contacts.json`, `condition_profiles.json` and `content/combat/physical.json:6–23,933,1124`. DFU `Poisons/PoisonEffect.cs:226–289`, `Diseases/DiseaseEffect.cs:157–179` and `Formulas/FormulaHelper.cs:OnMonsterHit` provide the closest non-book paths. There is no assigned player SpellBookDescription for these exposure profiles. Cure has 1210/1209.

- **Pre-cast.** Unassigned exposure recipes show three N/A rows and no body. No settings does not mean automatic infection. Twelve poisons allow living player/NPC from level 1. Seventeen diseases require a player of at least level 2. A normal outward disease projectile aimed at an NPC is **ineligible**. Do not grant or advertise it as a player attack without a separate gameplay decision. “Exposes the target to [poison]. Symptoms may be delayed.” / “Can infect an eligible player with [disease].” Only disclose an authored spell's own name to the authorized inspector.
- **Contact.** A positive physical component can trigger rat 5% or giant bat 2%, then susceptibility, poison ward and binary disease save. Level-one PH cannot acquire these diseases. Each chooses equally among Plague, Stomach Rot and Brain Fever. Zombie and mummy mappings have a separate eleven-profile list, no shipped contact found activating them. They are data, not additional PH spells. Keep the corrected rat list and no invented transformation. `magic/condition_contacts.gd:48–78` is distinct from casting. Do not show preparation, whiff or training for contact.
- **Progression.** `magic/conditions.gd:106–121,185–240,314–394,477–494`. Hidden initially, duplicate same-profile active exposure redundant. At a resolved living player tick, “You feel unwell.” via `magic.ready`, context `condition-symptom`. Repeated ticks may merge. The first may merely expose “Illness symptoms” or “Poison symptoms”, “Symptoms”, “Treatment may be needed”. Stock never identifies by tick. DFU `youFeelSomewhatBad` “You feel somewhat bad.”, default delay for poison, 2.5 s for disease. Localize that wording and timing at the same permitted boundary. No new pre-symptom HUD row, detector label, named cure diagnosis or identifying icon.
- **Ending.** See E for the different onset, day boundary, count, payload and completion rules. Poison may leave “Repairable effects remain” after temporary positives end. Disease clears on cure or its finite endpoint. Do not assume all lost pool points return. Cure's C80+5/1 is a single 85% L1 attempt over matching eligible records, not independent per ailment. “Attempts to cure the target's ordinary [poisons/diseases]. It gives no lasting protection.” A successful empty attempt can return `no-condition` without a HUD result. Keep silent about hidden negatives.
- **Check.** One L1 rejection and L2 rat route, a timed poison, repeat exposure, skipped time, living vs lethal final tick, same-family cure, no match, residue, reload before onset and after symptoms. Compare the actual Vitals and status strings, authorized disclosures, remaining amount and queue. No early diagnosis or new notice on load.

## Reconciliation, decisions and verification limits

### What to retain from the previous work

Compared the [December 16 audit](PH-MAGIC-SYSTEM-AUDIT-2026-12-16.md), [follow-up repairs](PH-MAGIC-FOLLOWUP-2026-12-16.md) and [December 17 addition](PH-SEVEN-SPELL-EFFECTS-2026-12-17.md) to the current dispatch and data. The earlier audit counted 122 effect definitions and 135 authored spells. The follow-up added `training-silence`, giving 123 effects without a new spell. Seven new definitions required only two new authored recipes. Five grants reuse actual converted records. The seven added seven prose keys, two encounter keys and the shade line, taking the Book CSV from 112 to 122 data rows. The 38 prior PH grants became 45 before this review's exclusions. The old report's statement about all-zero icons does not describe the seven. Past tests are evidence at their named boundaries, not approval.

| Previous | Current scoped verdict |
| --- | --- |
| MA-01 | Outside the revised scope. |
| MA-02 | **Partial.** Recall now explicitly submits the committed result to HUD. Dispel still assigns the shell string. `tests/magic_seven_cases.gd:354–355` asserts and clears that property. This does not demonstrate a visible line in play. SC-07. |
| MA-03 | **Unresolved.** No dedicated explanation for the 1 HP outcome. SC-01. |
| MA-04 | **Corrected.** `magic/timed_effects.gd:353–385` and `health_effects.gd:461–476` distinguish new/extended hostile effect from an unaccepted zero. Keep the accepted extension and positive physical hit separately. SC-12. |
| MA-05 | **Corrected.** `magic/definitions.gd:209–225` now rejects conflicting post-cast choices with their slot and provider before publication. Preserve mixed nonconflicting recipes. The diagnostic is for data authors. |
| MA-06 | **Corrected for PH.** The old 37 was beyond 25. L confirms 18 on the distinct training spell. Enemy cost unchanged. SC-14. |
| MA-07 | **Corrected for the split price and training.** L confirms 0 now / 5 per batch, S confirms first positive batch award. Picker clarity and grammar remain SC-07. |
| MA-08 | **Original scoped missing bodies closed.** Identify, Create Item, Soul Trap and both banishments have prose. The guide now documents `magic.objects`, replacement and patching. Remaining mod title, hardcoded picker, alias behavior and separate unassigned gaps are SC-07, 08, 10, 11. |
| MA-09 | **Partial.** Six newer timed icons and an accessible detail path help. Coverage suppression and older recognition remain SC-05. |
| MA-10 | Still an unverified moving-intercept question at `npc/spellcasting.gd:216–225`, outside this text audit. No aim change recommended here. Prior MP work is not requalified. |

No new regression in the previously corrected paths was established. SC-02/03/04 are current defects, without proof of the revision that introduced them. Do not undo the tuned hostile classification, source-specific timing, revised costs, actor eligibility or native outcome rules to mimic a reference sentence.

### Boundaries for later work

- **Safe to commission now.** First SC-01–04, then SC-05–07, then the stock formatter, family text and captures. Scope the first work order to one eligible soul claim, one manual projectile, four hover targets and the three counter results. Keep every later step small and independently reviewable.
- **No blocking decision.** Recommended defaults are honest N/A, readable singulars and fixed amounts, classic short quoted paragraphs, distinction between a spell name and its effect, no extra success toast for routine heals, no hidden-effect disclosure. Optional choices are individual replacement icon art and extra creation or last-coverage feedback. For a visual-only follow-up use the stock parchment at the two scales above before commissioning the rest.
- **Separate gameplay calls only if wanted.** Whether to expand the unsupported disease recipient set, add translation or change the jump multiplier, adopt a different reflection limit, provide global travel, distribute unassigned spells or replace the tuned balance must be decided outside a text repair. Recommend leaving all unchanged. No Spell Maker, general menu, Light redesign or new mechanics requested. Intentional exclusions remain out.
- **Localization and mods.** Keep `magic.definitions`, spell/entry/variant IDs, model and content fingerprints, authored settings, icon choice, grants and manual order independent of display copy. Resolve via DATA at the current publication and locale, then its base language. Keep package and loose winners above shipped defaults. `ui/spellbook_view.gd:phrase` respects custom literal profile wording. Extend the existing `spellbook` collection. Keep current `:string:plain` fields and single-pass literal insertion through `save/presentation.gd`. Add version-compatible separate keys for a new substitution set, never reinterpret a mod label, raw percent, punctuation or brackets as macro code. Use a neutral fallback when the owner has no disclosure. Check one intentionally renamed effect, missing optional art, locale override, typed price replacement and incompatible required mapping.
- **State.** `magic/native_persistence.gd`, `casting.gd:680–778`, `timed_native.gd`, `conditions_native.gd`, `object_native.gd`, `recall.gd` and `npc/sensing.gd`. MAGIC keeps learned current state for book, Recast and SAVE, current validated selection/phase or paid flight for the next legitimate edge or receiver. No restored input edge. A restored flight must resume without re-debit, training or replayed release. Timed sources, remaining shield, signs, next pulse and hidden symptoms feed CHAR, MOVE, TIME, sensing and UI until expiry, removal, cure, depletion or retirement. Keep active mark until spent, expired or removed, actual captured soul and created item in ITEM custody until their gameplay ends, current anchor until replaced/consumed, current peace until broken or retired. No re-roll to repaint the dock.
- **In-flight records.** Exact payment, impact, lethal and choice operations remain only for their outstanding owner/consumer and retry. Foreign/stale callbacks fail. Finish or cancel through the actual handler. No crossing an open required picker or unsettled delivery into a new capture. Release work after last required acknowledgement. Keep UI queues session-scoped, bounded and ephemeral. No receipt log, persisted toast queue, new polling, validation bypass, save migration or gameplay mutation by the formatter. [Casting](../MAGIC_CASTING_PIPELINE_CONTRACT.md) and [utility and social](../MAGIC_UTILITY_SOCIAL_CONTRACT.md) define the joins.

### Observations and limits

- **S.** Read-only joins of shipped additions and applicable patch, variants, grants, NPC spell IDs, costs, signed records and both text pipelines. Each scoped definition has exactly one matching `magic.casting` effect cost entry. Source compatibility and actor availability are different checks. No comprehensive gameplay, mod, performance, corpus or platform run.
- **L.** New, ignored evidence root `main_project/tests/.runs/ph-spell-audit-20261217-2207/` only. Godot 4.7.2 official `ed1daf0bf`, D3D12 Forward+, Intel UHD 630, max 60 fps. Isolated user storage. Reviewed the selection launcher and `tests/spellbook_polish_cases.gd:91–158`. One disposable `observe.gd` loaded `scenes/startup.tscn` with `fixture.json`, `magic-selection-v1`, `mode=m2-entry`, `stage=polish`, interactive hold, DATA opening clock, fixed 32 zero bytes and `C:/Games/Daggerfall/arena2`. Required a completed three-effect setup, live book, 71 entries and observed 25/25. The extra 26 are fixture review entries. They do not extend PH's ordinary grants. Logged real row strings, highlighted current grants in the stock view, sent viewport hover motion and used the inspection and Back handlers. This was not a human mouse run or fresh casting course.
- L evidence includes `observer-engine.log`, `hover-{target,element,icon,effect}.png`, `starter-lesser-healing.png`, `starter-shield.png` and `starter-identify.png`. Run reached `AUDIT done` and process exit 0. **Observer teardown was not clean.** Quitting during interactive hold printed Jolt shape, instance, resource and allocator diagnostics. Do not count it as a passing suite or attribute the teardown to ordinary play. Its before-quit images and hit results are the evidence. After owned process exit, checked containment, activity and links on this root, removed only its reproducible shader cache and retained 24 small logs, images, fixture and settings files (1,050,677 logical bytes total). No historical cleanup.
- **R.** Existing `main_project/tests/.runs/magic-utility-rendered-72d495cf888f4f2faa571979f850ab58/`, `seven-book-fixture.json`, `seven-book-result.json` and `source-identity.json`. Same engine revision, classic source, opening clock/seed, `magic-utility-v1`, `m2-entry`, stage `seven-book`. Earlier result 168 checks, including real PH, F, selection, inspection, dismissal and paid casting with controlled advancement and refills. Recorded Git head `9914c10ee3d384ed05bdf3ff3f91edc83d22bdd8`, with work in progress. Compared recorded digests to current files. Of 93 relevant files selected by spellbook, additional, PH geometry, HUD, magic directories, seven/utility fixtures or text catalog, only the outer `tests/magic_utility_cases.gd` differs. Checked current dispatch to `tests/magic_seven_cases.gd`. The stage body, book, English CSV, settings, HUD, font adapter, session shell, entry provider, pricing and presentation match. Reused its specific visible states and recorded assertions only. Inspected `book-comprehend-languages.png`, the seven `description-*.png` captures and `active-six.png`. Other controlled outcomes in SC-12 are explicitly from the earlier report.
- **Unknown.** No live DFU screen, sound recording, exact cross-engine timing, DOS equivalence, alternative font/locale, mouse/controller parity on very long passages, all post-choice screens, every defensive interaction, mod substitution, non-player delivery or independent cold restore verified anew. No claim that a projected box is a measured DFU screenshot. No new headless qualification, integration matrix, export build or broad performance test. Comprehensive qualification and Windows debug/release exports remain **deferred, awaiting explicit user instruction and authorization**. No parent, PH-21 or milestone progress awarded.

### Short human comparison

Explore Privateer's Hold, press F and select Lesser Healing. Click Heal / Health and compare the first pair below, then Back. Hover Fire Dart's target, element and icon. Double-click the spell, look for a firing prompt, then press C to Abort before casting. Reopen F, inspect Tongues and Sphere of Negation and compare what “20 + 2” means. For a short visible result check, cast Shadow (True), then Dispel Magic and select it. Compare the dock before and after with the text actually visible on return. This costs 18 at the recorded opening prices. Default F, C and Q (Recast) are in `input/action_bindings.gd:31–32`.

## Paired text

Verbatim stock paragraph and header reconstructions unless a rendered wrap is called out. Every DFU line break below is authored. In GD the empty line and the magnitude divisor break are authored. Only Lesser Healing's sentence breaks below are automatic. Further long lines in GD examples are intentionally left unwrapped to show the source. DFU defaults in unused fields illustrate the template behavior explained in SC-08.

### Lesser Healing · starter-lesser-healing · RSC 1248

Godot at 1280 × 800, including soft wraps

```text
Lesser Heal Health
Duration: N/A
Chance: N/A
Magnitude: 5 - 10 + 1 - 2
per 1 level(s)

Heals target's Health. Target will regain 5 to 10
points, plus 1 to 2 points for every 1 level(s) of the
caster up to its current maximum.
```

DFU with matched settings, reconstructed

```text
Heal Health
Duration: 1 + 1 per 1 level(s)
Chance: 1 + 1 per 1 level(s)
Magnitude: 5 - 10 + 1 - 2
per 1 level(s)
"Heals target's Health.
Target will heal 5 to 10 points of Health,
plus 1 to 2 points for every 1 level(s)
of the caster until target's Health
is at its normal level."
```

### Heal · classic-spell-060 · RSC 1248

Godot before soft wrapping

```text
Heal Health
Duration: N/A
Chance: N/A
Magnitude: 1 - 10 + 5 - 5
per 1 level(s)

Heals target's Health. Target will regain 1 to 10 points, plus 5 to 5 points for every 1 level(s) of the caster up to its current maximum.
```

DFU reconstructed

```text
Heal Health
Duration: 1 + 1 per 1 level(s)
Chance: 1 + 1 per 1 level(s)
Magnitude: 1 - 10 + 5 - 5
per 1 level(s)
"Heals target's Health.
Target will heal 1 to 10 points of Health,
plus 5 to 5 points for every 1 level(s)
of the caster until target's Health
is at its normal level."
```

### Heal Fatigue · starter-heal-fatigue · RSC 1249

Godot before soft wrapping

```text
Heal Fatigue
Duration: N/A
Chance: N/A
Magnitude: 4 - 4 + 0 - 0
per 1 level(s)
```

DFU with matched settings, reconstructed

```text
Heal Fatigue
Duration: 1 + 1 per 1 level(s)
Chance: 1 + 1 per 1 level(s)
Magnitude: 4 - 4 + 0 - 0
per 1 level(s)
"Heals target's Fatigue.
Target will heal 4 to 4 points of Fatigue,
plus 0 to 0 points for every 1 level(s)
of the caster until target's Fatigue
is at its normal level."
```

### Jumping · classic-spell-036 · RSC 1277

Godot before soft wrapping

```text
Jumping
Duration: 3 + 1 per 1 level(s)
Chance: N/A
Magnitude: N/A

Increases the height of jumps made while the spell is active.
```

DFU reconstructed

```text
Jumping
Duration: 3 + 1 per 1 level(s)
Chance: 1 + 1 per 1 level(s)
Magnitude: 1 - 1 + 1 - 1
per 1 level(s)
"Causes target to jump at twice natural capacity.
After being cast, spell remains active for 3 round(s),
plus 1 round(s) for every 1 level(s) of caster,
and will trigger when target jumps."
```

### Tongues · classic-spell-045 · RSC 1305

Godot before soft wrapping

```text
Comprehend Languages
Duration: 1 + 1 per 1 level(s)
Chance: 20 + 2 per 1 level(s)
Magnitude: N/A

Adds the Chance value to your language score when an enemy first detects you. A successful check pacifies the enemy.
```

DFU reconstructed

```text
Comprehend Languages
Duration: 1 + 1 per 1 level(s)
Chance: 20 + 2 per 1 level(s)
Magnitude: N/A + N/A per N/A level(s)
"Caster can comprehend any written or spoken tongue
so long as the spell is active. The spell lasts for
1 round(s), plus 1 round(s) per 1
level(s) of the caster."
```

### Sphere of Negation · classic-spell-051 · RSC 1215

Godot before soft wrapping

```text
Disintegrate
Duration: N/A
Chance: 20 + 2 per 1 level(s)
Magnitude: N/A

Destroys the target if the spell succeeds and the target fails to resist it completely.
```

DFU reconstructed

```text
Disintegrate
Duration: N/A + N/A per 1 level(s)
Chance: 20 + 2 per 1 level(s)
Magnitude: N/A + N/A per N/A level(s)
"Causes target to disintegrate.
Base chance of success is 20, plus 2 for every 1 level(s)
of the caster."
```

## A. Effect index

Each row is one **effect**. B–D are the **spells** and slots that reference it. A learned entry also has owner identity, order, origin, protection and chosen icon. It is not a new definition.

- **Reach** P only 31, PN 12 also equipped by NPCs, N only 2. C 2 imported without a shipped grant. A 69 authored recipes' effects with no equipped grant. H 2 actual hit routes subject to eligibility. D 2 contact mappings without current activation. V 8 definitions with no recipe. S/L/R are evidence for that path or the named surface above, not a blanket runtime pass.
- **Provider** omits `magic.`. Every effect variant is `<effect>.default`. Targets `all` means self, touch, projectile, area-self and area-range, `out` omits self. Element M means Magic, PM means Poison or Magic, `all` means all five in SC-03. A structural permission does not bypass a recipient check. The seven unassigned Fortify definitions accept Duration and Magnitude, Transfer Magicka accepts Magnitude, contacts have no setting fields.
- **Reference** type/subtype uses the signed convention. A leading `~` means an analogue only, no GD import binding. A dash means no assigned pair. The four `∅` resource extensions cite the nearest pool template only. Poison/disease refer to the non-book families in SC-15. File paths and RSC numbers identify exact sources. `L` after a number is the count of DFU centered lines including the title.
- **Wording and layout** `c` = direct caption, `l` = effect label fallback, `p` = direct authored paragraph in Book CSV, `ø` = generated rows only, missing explanation per SC-10. Slash between caption parts is a line break. Bullet separates caption from popup title, omitted in GD if identical. `=` matches the corresponding GD part, dash means no direct comparison. The shared SC-08 row order matches, quoted line layout and body differ for every comparable paragraph. SC-11 applies to all book rows. SC-02 to 04 and 06 cover common player input, delivery and presentation as applicable. The last column points to additional findings by SC number. `≈` means common purpose with limits above, `Δ` a rule, reach or disclosure difference. Neither certifies exact numeric parity. Unobserved branch outcomes remain S only.
- **File lookup.** In `content/magic/` the families use `{additional,attribute,condition,counter,defense,movement,object,resource,timed,utility}_spells.json` and matching `_costs.json`. See also `definitions.json`, `enemy_spells.json`, `casting.json`, `health.json`, `timed.json`, `timed_free_action.json`, individual `_models.json` files including `resource_health_models.json`, `resource_timed_models.json`, `recall_models.json` and `utility_social_models.json`. Disintegrate goes through direct Health delivery. Exact IDs are searchable across those files.
- **B–D settings.** D duration, C Chance or special power, M magnitude. `D3+1/2` means 3 + 1 × floor(level/2). `M5–10+1–2/1` uses inclusive base and increase ranges and the same divisor rule. An en dash here denotes endpoints, the live formatter uses spaced hyphens. Omitted setting → N/A. A dash alone means no settings, including several non-numeric outcomes. All included recipes have one slot. Variant in B–D is the spell variant, separate from the effect variant. NPC spells also learned in PH appear once, in B.

### Which targeting limits differ from DFU

Compared each assigned analogue's `AllowedTargets` and `AllowedElements` with Broker constants 41–48 and the GD definition. Of the 91 with a specific book counterpart, 54 match both masks and 37 differ as below. The remaining 37 consist of four pool extensions and 33 non-book condition or contact analogues. The DFU fields describe allowed combinations, not a promise about every stock invocation. In particular, do not infer current player access from them. No change of target masks or balance is proposed.

| Scoped exceptions | DFU targets / elements | GD targets / elements | Consequence for player text |
| --- | --- | --- | --- |
| Eight attribute drains and `paralysis` | out/all | all/M | Do not assume every learned variant must be a hostile Fire projectile. Use its actual target and element. |
| Eight attribute transfers | out/M | all/M | A definition can admit a self target. Never promise net gain when caster and recipient coincide. |
| `cure-poison`, `cure-disease` | all/M | all/PM | Authored cures use self/M. Element and ailment are separate. |
| `slow-fall`, `levitation`, all three detectors | self/M | all/M | PH uses self/M. Keep player-only traversal and authorized bearings. DFU's Levitate also has enemy motor code despite the crafting mask. |
| `soul-trap`, `charm` | out/all | out/M | Actual PH projectile is Magic. Creature eligibility matters more than the sprite or school. |
| `damage-fatigue`, `damage-magicka` and all three periodic damage effects | out/all | all/all | Never infer the recipient or element from the word “Damage”. Lingering Flame really is Fire. |
| `transfer-health`, `transfer-fatigue` | out/M | out/all | Preserve actual element on the tooltip even when the affected resource is the same. |
| `training-silence` and `silence` | all/all | all/M | GD element Magic is separate from its Illusion pricing. |
| `regenerate-health` | all/M | all/all | Do not hardcode Magic for alternate deliveries. |
| `light` | self/M | all/M | Keep player feedback for the PH candle. No implied actor or lighting redesign. |

The per-effect lookup follows. `SC-08` and `SC-11` apply to every inspectable row in addition to the last column.

| Effect | Reach | Provider & limits | Pair · DFU file · RSC · lines | GD source, caption • title | DFU caption • title | Behavior · SC |
| --- | --- | --- | --- | --- | --- | --- |
| `chameleon-normal` | PN S | timed-chameleon all/M | ~23/0 Illusion/ChameleonNormal 1271 · 9L | lp Chameleon | Chameleon/Normal • Chameleon (Normal) | Δ break rules · 05,09,12 |
| `chameleon-true` | P S | timed-chameleon all/M | ~23/1 Illusion/ChameleonTrue 1272 · 8L | lp True Chameleon | Chameleon/True • Chameleon (True) | Δ break rules · 05,09,12 |
| `charm` | P S | charm out/M | ~34/-1 Thaumaturgy/CharmEffect 1289 · 9L | lp Charm | = • = | Δ actor peace · 12 |
| `climbing` | P S/R | timed-climbing all/M | 28/-1 Alteration/Climbing 1278 · 9L | lp Climbing | = • = | ≈ grip/speed · 12 |
| `comprehend-languages` | P S/R | timed-comprehend-languages self/M | 44/-1 Mysticism/ComprehendLanguages 1305 · 8L | lp Comprehend Languages | = • = | Δ encounter · 09,12 |
| `create-item` | P S | create-item self/M | 2/-1 Mysticism/CreateItem 1207 · 7L | lp Create Item | = • = | Δ temporary · 07 |
| `cure-disease` | A S | condition-cure-disease all/PM | ~3/0 Restoration/CureDisease 1209 · 7L | lø Cure Disease | Cure/Disease • Cure -- Disease | Δ matching cure · 10,15 |
| `cure-paralysis` | PN S | cure-paralysis all/M | ~3/2 Restoration/CureParalyzation 1211 · 7L | lp Cure Paralysis | Cure/Paralyzation • Cure -- Paralysis | Δ no Chance · 14 |
| `cure-poison` | A S | condition-cure-poison all/PM | ~3/1 Restoration/CurePoison 1210 · 7L | lø Cure Poison | Cure/Poison • Cure -- Poison | Δ matching cure · 10,15 |
| `damage-fatigue` | A S | resource-damage all/all | ~4/1 Destruction/DamageFatigue 1213 · 8L | lø Damage Fatigue | Damage/Fatigue • Damage -- Fatigue | ≈ single pool · 10,14 |
| `damage-fatigue-over-time` | A S | timed-damage-over-time all/all | ~1/1 Destruction/ContinuousDamageFatigue 1205 · 9L | lø Damage Fatigue Over Time | Continuous Damage/Fatigue • Continuous Damage -- Fatigue | ≈ periodic · 05,14,10 |
| `damage-health` | C S | damage-health out/all | 4/0 Destruction/DamageHealth 1212 · 9L | cp Damage/Health • Damage Health | = • Damage -- Health | ≈ single hit · 04,14 |
| `damage-health-over-time` | PN S | timed-damage-over-time all/all | ~1/0 Destruction/ContinuousDamageHealth 1204 · 9L | cp Damage Over Time/Health • Damage Health Over Time | Continuous Damage/Health • Continuous Damage -- Health | ≈ periodic · 05,14 |
| `damage-magicka` | A S | resource-damage all/all | ~4/2 Destruction/DamageSpellPoints 1214 · 9L | lø Damage Magicka | Damage/Spell Points • Damage -- Spell Points | ≈ single pool · 10,14 |
| `damage-magicka-over-time` | A S | timed-damage-over-time all/all | ~1/2 Destruction/ContinuousDamageSpellPoints 1206 · 9L | lø Damage Magicka Over Time | Continuous Damage/Spell Points • Continuous Damage -- Spell Points | ≈ periodic · 05,14,10 |
| `detect-enemy` | P S | timed-detection all/M | ~39/1 Thaumaturgy/DetectEnemy 1297 · 9L | lp Detect Enemy | Detect/Enemy • = | ≈ bearings · 05,13 |
| `detect-magic` | P S | timed-detection all/M | ~39/0 Thaumaturgy/DetectMagic 1296 · 9L | lp Detect Magic | Detect/Magic • = | ≈ bearings · 05,13 |
| `detect-treasure` | P S | timed-detection all/M | ~39/2 Thaumaturgy/DetectTreasure 1298 · 9L | lp Detect Treasure | Detect/Treasure • = | ≈ bearings · 05,13 |
| `disintegrate` | P S/R | disintegrate out/all | 5/-1 Destruction/Disintegrate 1215 · 7L | lp Disintegrate | = • = | ≈ lethal · 01,04,12 |
| `dispel-daedra` | P S | banish self/M | 6/2 Mysticism/DispelDaedra 1218 · 7L | lp Dispel Daedra | Dispel/Daedra • Dispel -- Daedra | Δ banish · 07 |
| `dispel-magic` | P S | dispel-magic self/M | ~6/0 Mysticism/DispelMagic 1216 · 7L | lp Dispel Magic | Dispel/Magic • Dispel -- Magic | Δ paid picker · 07 |
| `dispel-undead` | P S | banish self/M | 6/1 Mysticism/DispelUndead 1217 · 7L | lp Dispel Undead | Dispel/Undead • Dispel -- Undead | Δ banish · 07 |
| `drain-agility` | A S | attribute-drain all/M | ~7/3 Destruction/DrainAgility 1222 · 9L | lø Drain Agility | Drain/Agility • Drain -- Agility | Δ actual loss · 10,14 |
| `drain-endurance` | A S | attribute-drain all/M | ~7/4 Destruction/DrainEndurance 1223 · 9L | lø Drain Endurance | Drain/Endurance • Drain -- Endurance | Δ actual loss · 10,14 |
| `drain-intelligence` | A S | attribute-drain all/M | ~7/1 Destruction/DrainIntelligence 1220 · 9L | lø Drain Intelligence | Drain/Intelligence • Drain -- Intelligence | Δ actual loss · 10,14 |
| `drain-luck` | A S | attribute-drain all/M | ~7/7 Destruction/DrainLuck 1226 · 9L | lø Drain Luck | Drain/Luck • Drain -- Luck | Δ actual loss · 10,14 |
| `drain-personality` | A S | attribute-drain all/M | ~7/5 Destruction/DrainPersonality 1225 · 9L | lø Drain Personality | Drain/Personality • Drain -- Personality | Δ actual loss · 10,14 |
| `drain-speed` | A S | attribute-drain all/M | ~7/6 Destruction/DrainSpeed 1224 · 9L | lø Drain Speed | Drain/Speed • Drain -- Speed | Δ actual loss · 10,14 |
| `drain-strength` | A S | attribute-drain all/M | ~7/0 Destruction/DrainStrength 1219 · 9L | lø Drain Strength | Drain/Strength • Drain -- Strength | Δ actual loss · 10,14 |
| `drain-willpower` | A S | attribute-drain all/M | ~7/2 Destruction/DrainWillpower 1221 · 9L | lø Drain Willpower | Drain/Willpower • Drain -- Willpower | Δ actual loss · 10,14 |
| `exposure-disease-bat-hit` | H S | condition-disease all/PM | — disease | lø Disease Bat Hit | — | Δ contact only · 15 |
| `exposure-disease-mummy-hit` | D S | condition-disease all/PM | — disease | lø Disease Mummy Hit | — | Δ contact only · 15 |
| `exposure-disease-rat-hit` | H S | condition-disease all/PM | — disease | lø Disease Rat Hit | — | Δ contact only · 15 |
| `exposure-disease-zombie-hit` | D S | condition-disease all/PM | — disease | lø Disease Zombie Hit | — | Δ contact only · 15 |
| `fortify-agility` | V S | timed-fortify all/M | ~9/3 Restoration/FortifyAgility 1235 · 10L | cp Fortify Attribute/Agility • Fortify Agility | = • = | ≈ timed stat · 14 |
| `fortify-endurance` | V S | timed-fortify all/M | ~9/4 Restoration/FortifyEndurance 1236 · 10L | cp Fortify Attribute/Endurance • Fortify Endurance | = • = | ≈ timed stat · 14 |
| `fortify-intelligence` | V S | timed-fortify all/M | ~9/1 Restoration/FortifyIntelligence 1233 · 10L | cp Fortify Attribute/Intelligence • Fortify Intelligence | = • = | ≈ timed stat · 14 |
| `fortify-luck` | V S | timed-fortify all/M | ~9/7 Restoration/FortifyLuck 1239 · 10L | cp Fortify Attribute/Luck • Fortify Luck | = • = | ≈ timed stat · 14 |
| `fortify-personality` | V S | timed-fortify all/M | ~9/5 Restoration/FortifyPersonality 1237 · 10L | cp Fortify Attribute/Personality • Fortify Personality | = • = | ≈ timed stat · 14 |
| `fortify-speed` | V S | timed-fortify all/M | ~9/6 Restoration/FortifySpeed 1238 · 10L | cp Fortify Attribute/Speed • Fortify Speed | = • = | ≈ timed stat · 14 |
| `fortify-strength` | PN S | timed-fortify all/M | ~9/0 Restoration/FortifyStrength 1232 · 10L | cp Fortify Attribute/Strength • Fortify Strength | = • = | ≈ timed stat · 14 |
| `fortify-willpower` | V S | timed-fortify all/M | ~9/2 Restoration/FortifyWillpower 1234 · 10L | cp Fortify Attribute/Willpower • Fortify Willpower | = • = | ≈ timed stat · 14 |
| `free-action` | P S | timed-free-action all/M | 26/-1 Restoration/FreeAction 1276 · 6L | lp Free Action | = • = | Δ suppression · 05,14 |
| `heal-agility` | A S | attribute-repair all/M | ~10/3 Restoration/HealAgility 1243 · 10L | lø Restore Agility | Heal/Agility • Heal Agility | Δ repair · 10,14 |
| `heal-endurance` | A S | attribute-repair all/M | ~10/4 Restoration/HealEndurance 1244 · 10L | lø Restore Endurance | Heal/Endurance • Heal Endurance | Δ repair · 10,14 |
| `heal-fatigue` | A S | resource-heal all/M | ~10/9 Restoration/HealFatigue 1249 · 10L | lø Heal Fatigue | Heal/Fatigue • = | ≈ single pool · 10,14 |
| `heal-health` | C S | heal-health all/M | 10/8 Restoration/HealHealth 1248 · 10L | cp Heal/Health • Heal Health | = • = | ≈ one heal · 14 |
| `heal-intelligence` | A S | attribute-repair all/M | ~10/1 Restoration/HealIntelligence 1241 · 10L | lø Restore Intelligence | Heal/Intelligence • Heal Intelligence | Δ repair · 10,14 |
| `heal-luck` | A S | attribute-repair all/M | ~10/7 Restoration/HealLuck 1247 · 10L | lø Restore Luck | Heal/Luck • Heal Luck | Δ repair · 10,14 |
| `heal-magicka` | A S | resource-heal all/M | — ≈ Restoration/HealFatigue 1249 · 10L | lø Heal Magicka | Heal/Fatigue • Heal Fatigue | ∅ pool extension · 10,14 |
| `heal-personality` | A S | attribute-repair all/M | ~10/5 Restoration/HealPersonality 1245 · 10L | lø Restore Personality | Heal/Personality • Heal Personality | Δ repair · 10,14 |
| `heal-speed` | A S | attribute-repair all/M | ~10/6 Restoration/HealSpeed 1246 · 10L | lø Restore Speed | Heal/Speed • Heal Speed | Δ repair · 10,14 |
| `heal-strength` | A S | attribute-repair all/M | ~10/0 Restoration/HealStrength 1240 · 10L | lø Restore Strength | Heal/Strength • Heal Strength | Δ repair · 10,14 |
| `heal-willpower` | A S | attribute-repair all/M | ~10/2 Restoration/HealWillpower 1242 · 10L | lø Restore Willpower | Heal/Willpower • Heal Willpower | Δ repair · 10,14 |
| `identify` | P S/L | identify self/M | 40/-1 Thaumaturgy/Identify 1299 · 7L | lp Identify | = • = | Δ batch · 07 |
| `inflict-disease-blood-rot` | A S | condition-disease all/PM | — disease | lø Blood Rot Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-brain-fever` | A S | condition-disease all/PM | — disease | lø Brain Fever Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-caliron-s-curse` | A S | condition-disease all/PM | — disease | lø Caliron's Curse Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-cholera` | A S | condition-disease all/PM | — disease | lø Cholera Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-chrondiasis` | A S | condition-disease all/PM | — disease | lø Chrondiasis Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-consumption` | A S | condition-disease all/PM | — disease | lø Consumption Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-dementia` | A S | condition-disease all/PM | — disease | lø Dementia Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-leprosy` | A S | condition-disease all/PM | — disease | lø Leprosy Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-plague` | A S | condition-disease all/PM | — disease | lø Plague Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-red-death` | A S | condition-disease all/PM | — disease | lø Red Death Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-stomach-rot` | A S | condition-disease all/PM | — disease | lø Stomach Rot Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-swamp-rot` | A S | condition-disease all/PM | — disease | lø Swamp Rot Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-typhoid-fever` | A S | condition-disease all/PM | — disease | lø Typhoid Fever Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-witches-pox` | A S | condition-disease all/PM | — disease | lø Witches' Pox Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-wizard-fever` | A S | condition-disease all/PM | — disease | lø Wizard Fever Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-wound-rot` | A S | condition-disease all/PM | — disease | lø Wound Rot Exposure | — | Δ player disease · 10,15 |
| `inflict-disease-yellow-fever` | A S | condition-disease all/PM | — disease | lø Yellow Fever Exposure | — | Δ player disease · 10,15 |
| `inflict-poison-aegrotat` | A S | condition-poison all/PM | — poison | lø Aegrotat Exposure | — | Δ poison · 10,15 |
| `inflict-poison-arsenic` | A S | condition-poison all/PM | — poison | lø Arsenic Exposure | — | Δ poison · 10,15 |
| `inflict-poison-drothweed` | A S | condition-poison all/PM | — poison | lø Drothweed Exposure | — | Δ poison · 10,15 |
| `inflict-poison-indulcet` | A S | condition-poison all/PM | — poison | lø Indulcet Exposure | — | Δ poison · 10,15 |
| `inflict-poison-magebane` | A S | condition-poison all/PM | — poison | lø Magebane Exposure | — | Δ poison · 10,15 |
| `inflict-poison-moonseed` | A S | condition-poison all/PM | — poison | lø Moonseed Exposure | — | Δ poison · 10,15 |
| `inflict-poison-nux-vomica` | A S | condition-poison all/PM | — poison | lø Nux Vomica Exposure | — | Δ poison · 10,15 |
| `inflict-poison-pyrrhic-acid` | A S | condition-poison all/PM | — poison | lø Pyrrhic Acid Exposure | — | Δ poison · 10,15 |
| `inflict-poison-quaesto-vil` | A S | condition-poison all/PM | — poison | lø Quaesto Vil Exposure | — | Δ poison · 10,15 |
| `inflict-poison-somnalius` | A S | condition-poison all/PM | — poison | lø Somnalius Exposure | — | Δ poison · 10,15 |
| `inflict-poison-sursum` | A S | condition-poison all/PM | — poison | lø Sursum Exposure | — | Δ poison · 10,15 |
| `inflict-poison-thyrwort` | A S | condition-poison all/PM | — poison | lø Thyrwort Exposure | — | Δ poison · 10,15 |
| `invisibility-normal` | PN S | timed-invisibility all/M | ~13/0 Illusion/InvisibilityNormal 1260 · 9L | lp Invisibility | Invisibility/Normal • Invisibility (Normal) | Δ break rules · 05,09,12 |
| `invisibility-true` | P S | timed-invisibility all/M | ~13/1 Illusion/InvisibilityTrue 1261 · 8L | lp True Invisibility | Invisibility/True • Invisibility (True) | Δ break rules · 05,09,12 |
| `jumping` | P S/R | timed-jumping all/M | 27/-1 Alteration/Jumping 1277 · 9L | lp Jumping | = • = | ≈ takeoff · 12 |
| `lesser-damage-health` | PN S/L | damage-health out/all | ~4/0 Destruction/DamageHealth 1212 · 9L | cp Damage/Health • Lesser Damage Health | = • Damage -- Health | ≈ tuned hit · 04,14 |
| `lesser-heal-health` | PN S/L | heal-health all/M | ~10/8 Restoration/HealHealth 1248 · 10L | cp Heal/Health • Lesser Heal Health | = • Heal Health | ≈ tuned heal · 14 |
| `levitation` | P S | timed-levitation all/M | ~14/-1 Thaumaturgy/Levitate 1262 · 8L | lp Levitation | Levitate • Levitate | Δ movement · 13 |
| `light` | P S | timed-light all/M | ~15/-1 Illusion/LightNormal 1263 · 8L | lp Light | = • = | ≈ candle · 13 |
| `pacify-animal` | P S | pacify out/M | ~33/0 Thaumaturgy/PacifyEffect 1285 · 9L | lp Pacify Animal | Pacify/Animal • = | Δ actor peace · 12 |
| `pacify-daedra` | P S | pacify out/M | ~33/3 Thaumaturgy/PacifyEffect 1288 · 9L | lp Pacify Daedra | Pacify/Daedra • = | Δ actor peace · 12 |
| `pacify-humanoid` | P S | pacify out/M | ~33/2 Thaumaturgy/PacifyEffect 1287 · 9L | lp Pacify Humanoid | Pacify/Humanoid • = | Δ actor peace · 12 |
| `pacify-undead` | P S | pacify out/M | ~33/1 Thaumaturgy/PacifyEffect 1286 · 9L | lp Pacify Undead | Pacify/Undead • = | Δ actor peace · 12 |
| `paralysis` | N S | timed-paralysis all/M | ~0/-1 Alteration/Paralyze 1202 · 11L | lp Paralysis | Paralyze • = | ≈ control · 04,09,14 |
| `recall` | P S | recall self/M | ~43/-1 Mysticism/Teleport 1302 · 10L | lp Recall | Teleport • Teleport | Δ local travel · 07 |
| `regenerate-fatigue` | A S | timed-regeneration all/M | — ≈ Restoration/Regenerate 1266 · 10L | lø Regenerate Fatigue | Regenerate • Regeneration | ∅ pool extension · 10,14 |
| `regenerate-health` | PN S | timed-regeneration all/all | ~18/-1 Restoration/Regenerate 1266 · 10L | cp Regenerate • Regenerate Health | = • Regeneration | ≈ periodic · 05,09,14 |
| `regenerate-magicka` | A S | timed-regeneration all/M | — ≈ Restoration/Regenerate 1266 · 10L | lø Regenerate Magicka | Regenerate • Regeneration | ∅ pool extension · 10,14 |
| `resist-cold` | A S | timed-elemental-resistance all/M | ~8/1 Alteration/ElementalResistance 1228 · 9L | lp Resist Frost | Elemental Resistance/Frost • Elemental Resistance -- Frost | Δ per-entry cancel · 04,05,14 |
| `resist-fire` | PN S | timed-elemental-resistance all/M | ~8/0 Alteration/ElementalResistance 1227 · 9L | lp Resist Fire | Elemental Resistance/Fire • Elemental Resistance -- Fire | Δ per-entry cancel · 04,05,14 |
| `resist-magic` | A S | timed-elemental-resistance all/M | ~8/4 Alteration/ElementalResistance 1231 · 9L | lp Resist Magic | Elemental Resistance/Magicka • Elemental Resistance -- Magic | Δ per-entry cancel · 04,05,14 |
| `resist-poison` | A S | timed-elemental-resistance all/M | ~8/2 Alteration/ElementalResistance 1229 · 9L | lp Resist Poison | Elemental Resistance/Poison • Elemental Resistance -- Poison | Δ per-entry cancel · 04,05,14 |
| `resist-shock` | A S | timed-elemental-resistance all/M | ~8/3 Alteration/ElementalResistance 1230 · 9L | lp Resist Shock | Elemental Resistance/Shock • Elemental Resistance -- Shock | Δ per-entry cancel · 04,05,14 |
| `shadow-normal` | P S/R | timed-shadow all/M | 24/0 Illusion/ShadowNormal 1273 · 9L | lp Shadow (Normal) | Shadow/Normal • = | Δ break rules · 05,09,12 |
| `shadow-true` | P S/R | timed-shadow all/M | 24/1 Illusion/ShadowTrue 1274 · 8L | lp Shadow (True) | Shadow/True • = | Δ break rules · 05,09,12 |
| `shield` | PN S/L | timed-shield all/M | ~35/-1 Alteration/Shield 1290 · 11L | lp Shield | = • = | Δ pool/top-up · 05,14 |
| `silence` | N S | timed-silence all/M | ~19/-1 Mysticism/Silence 1267 · 9L | lp Silence | = • = | ≈ control · 04,09,14 |
| `slow-fall` | P S | timed-slow-fall all/M | ~25/-1 Alteration/Slowfall 1275 · 10L | lp Slow Fall | Slowfall • Slowfall (Normal, Trigger) | Δ movement · 13,09 |
| `soul-trap` | P S | soul-trap out/M | 12/-1 Mysticism/SoulTrap 1303 · 11L | lp Soul Trap | = • = | Δ lethal claim · 01 |
| `spell-absorption` | PN S | timed-spell-absorption all/M | ~20/-1 Restoration/SpellAbsorption 1268 · 10L | lp Spell Absorption | = • = | Δ defense · 04,05,14 |
| `spell-reflection` | PN S | timed-spell-reflection all/M | ~21/-1 Thaumaturgy/SpellReflection 1269 · 9L | lp Spell Reflection | = • = | Δ defense · 04,05,14 |
| `spell-resistance` | P S/R | timed-spell-resistance all/M | 22/-1 Thaumaturgy/SpellResistance 1270 · 9L | lp Spell Resistance | = • = | Δ defense · 04,05,14,12 |
| `training-silence` | P S | timed-silence all/M | ~19/-1 Mysticism/Silence 1267 · 9L | lp Silence | = • = | ≈ control · 04,09,14 |
| `transfer-agility` | A S | attribute-transfer all/M | ~11/3 Destruction/TransferAgility 1253 · 9L | lø Transfer Agility | Transfer/Agility • = | Δ actual loss · 10,14 |
| `transfer-endurance` | A S | attribute-transfer all/M | ~11/4 Destruction/TransferEndurance 1254 · 9L | lø Transfer Endurance | Transfer/Endurance • = | Δ actual loss · 10,14 |
| `transfer-fatigue` | A S | resource-transfer out/all | ~11/9 Destruction/TransferFatigue 1259 · 9L | lø Transfer Fatigue | Transfer/Fatigue • = | Δ actual loss · 10,14 |
| `transfer-health` | A S | resource-transfer out/all | ~11/8 Destruction/TransferHealth 1258 · 9L | lø Transfer Health | Transfer/Health • = | Δ actual loss · 10,14 |
| `transfer-intelligence` | A S | attribute-transfer all/M | ~11/1 Destruction/TransferIntelligence 1251 · 9L | lø Transfer Intelligence | Transfer/Intelligence • = | Δ actual loss · 10,14 |
| `transfer-luck` | A S | attribute-transfer all/M | ~11/7 Destruction/TransferLuck 1257 · 9L | lø Transfer Luck | Transfer/Luck • = | Δ actual loss · 10,14 |
| `transfer-magicka` | V S | resource-transfer out/all | — ≈ Destruction/TransferFatigue 1259 · 9L | lø Transfer Magicka | Transfer/Fatigue • Transfer Fatigue | ∅ pool extension · 10,14 |
| `transfer-personality` | A S | attribute-transfer all/M | ~11/5 Destruction/TransferPersonality 1255 · 9L | lø Transfer Personality | Transfer/Personality • = | Δ actual loss · 10,14 |
| `transfer-speed` | A S | attribute-transfer all/M | ~11/6 Destruction/TransferSpeed 1256 · 9L | lø Transfer Speed | Transfer/Speed • = | Δ actual loss · 10,14 |
| `transfer-strength` | A S | attribute-transfer all/M | ~11/0 Destruction/TransferStrength 1250 · 9L | lø Transfer Strength | Transfer/Strength • = | Δ actual loss · 10,14 |
| `transfer-willpower` | A S | attribute-transfer all/M | ~11/2 Destruction/TransferWillpower 1252 · 9L | lø Transfer Willpower | Transfer/Willpower • = | Δ actual loss · 10,14 |
| `water-breathing` | P S | timed-water-breathing all/M | ~30/-1 Alteration/WaterBreathing 1282 · 9L | lp Water Breathing | = • = | Δ movement · 13 |
| `water-walking` | P S | timed-water-walking all/M | ~31/-1 Thaumaturgy/WaterWalking 1283 · 7L | lp Water Walking | = • = | Δ movement · 13 |

## B. PH grants in learned order

Numbers before the hyphen are the observed PH owner quotes at 25/25 in the interactive review. The parenthesized # is the legacy spell index, never part of the label. The last column notes exact reuse of the spell ID. Other NPC spells may still use the same effect.

| Spell ID | List / name | Variant | Target / element / icon | Slot 1 | Settings | NPC |
| --- | --- | --- | --- | --- | --- | --- |
| `starter-lesser-healing` | 5 - Lesser Healing | starter | self / magic / 0 | lesser-heal-health | M5–10+1–2/1 | — |
| `starter-fire-dart` | 5 - Fire Dart | starter | projectile / fire / 0 | lesser-damage-health | M6–10+1–2/1 | — |
| `starter-fortify-strength` | 5 - Lesser Fortify Strength | native-timed | self / magic / 0 | fortify-strength | D2+0/1 M10–10+0–0/1 | — |
| `starter-free-action` | 10 - Free Action | native-timed | self / magic / 0 | free-action | D2+0/1 | — |
| `starter-silence` | 18 - Silencing Dart | native-timed | projectile / magic / 0 | training-silence | D1+0/1 C100+0/1 | — |
| `starter-regeneration` | 5 - Lesser Regeneration | native-periodic | self / magic / 0 | regenerate-health | D3+0/1 M3–5+0–0/1 | — |
| `starter-lingering-flame` | 5 - Lingering Flame | native-periodic | projectile / fire / 0 | damage-health-over-time | D3+0/1 M2–4+0–0/1 | — |
| `starter-shield` | 7 - Shield | native-defense | self / magic / 0 | shield | D5+1/1 M20–20+5–5/1 | — |
| `starter-resist-fire` | 9 - Resist Fire | native-defense | self / magic / 0 | resist-fire | D5+1/1 C25+5/1 | — |
| `starter-spell-absorption` | 15 - Spell Absorption | native-counter | self / magic / 0 | spell-absorption | D5+1/1 C50+5/1 | — |
| `starter-spell-reflection` | 15 - Spell Reflection | native-counter | self / magic / 0 | spell-reflection | D5+1/1 C50+5/1 | — |
| `starter-cure-paralysis` | 5 - Cure Paralysis | native-counter | self / magic / 0 | cure-paralysis | — | — |
| `starter-dispel-magic` | 13 - Dispel Magic | native-counter | self / magic / 0 | dispel-magic | C50+5/1 | — |
| `starter-light` | 5 - Light | native-utility | self / magic / 0 | light | D5+1/1 | — |
| `starter-invisibility-normal` | 5 - Invisibility | native-utility | self / magic / 0 | invisibility-normal | D5+1/1 | Shaman |
| `starter-invisibility-true` | 5 - True Invisibility | native-utility | self / magic / 0 | invisibility-true | D5+1/1 | — |
| `starter-chameleon-normal` | 5 - Chameleon | native-utility | self / magic / 0 | chameleon-normal | D5+1/1 | Shaman |
| `starter-chameleon-true` | 5 - True Chameleon | native-utility | self / magic / 0 | chameleon-true | D5+1/1 | — |
| `starter-detect-enemy` | 5 - Detect Enemy | native-utility | self / magic / 0 | detect-enemy | D5+1/1 | — |
| `starter-detect-magic` | 5 - Detect Magic | native-utility | self / magic / 0 | detect-magic | D5+1/1 | — |
| `starter-detect-treasure` | 5 - Detect Treasure | native-utility | self / magic / 0 | detect-treasure | D5+1/1 | — |
| `starter-charm` | 5 - Charm | native-utility | projectile / magic / 0 | charm | C60+5/1 | — |
| `starter-pacify-animal` | 5 - Pacify Animal | native-utility | projectile / magic / 0 | pacify-animal | C60+5/1 | — |
| `starter-pacify-undead` | 5 - Pacify Undead | native-utility | projectile / magic / 0 | pacify-undead | C60+5/1 | — |
| `starter-pacify-humanoid` | 5 - Pacify Humanoid | native-utility | projectile / magic / 0 | pacify-humanoid | C60+5/1 | — |
| `starter-pacify-daedra` | 5 - Pacify Daedra | native-utility | projectile / magic / 0 | pacify-daedra | C60+5/1 | — |
| `starter-slow-fall` | 5 - Slow Fall | native-traversal | self / magic / 0 | slow-fall | D5+1/1 | — |
| `starter-levitation` | 5 - Levitation | native-traversal | self / magic / 0 | levitation | D5+1/1 | — |
| `starter-water-walking` | 5 - Water Walking | native-traversal | self / magic / 0 | water-walking | D5+1/1 | — |
| `starter-water-breathing` | 5 - Water Breathing | native-traversal | self / magic / 0 | water-breathing | D5+1/1 | — |
| `starter-recall` | 5 - Recall | native-traversal | self / magic / 0 | recall | — | — |
| `starter-identify` | 0 - Identify | native-object | self / magic / 0 | identify | C75+2/1 | — |
| `starter-create-item` | 5 - Create Item | native-object | self / magic / 0 | create-item | D5+1/1 | — |
| `starter-soul-trap` | 5 - Soul Trap | native-object | projectile / magic / 0 | soul-trap | D5+1/1 C75+2/1 | — |
| `starter-dispel-undead` | 5 - Dispel Undead | native-object | self / magic / 0 | dispel-undead | C75+2/1 | — |
| `starter-dispel-daedra` | 5 - Dispel Daedra | native-object | self / magic / 0 | dispel-daedra | C75+2/1 | — |
| `starter-climbing` | 5 - Climbing | native-playtest | self / magic / 1 | climbing | D5+1/1 | — |
| `classic-spell-036` | 5 - Jumping (#38) | classic | self / magic / 1 | jumping | D3+1/1 | — |
| `classic-spell-051` | 7 - Sphere of Negation (#55) | classic | projectile / magic / 2 | disintegrate | C20+2/1 | — |
| `classic-spell-042` | 5 - Shadow Form (#45) | classic | self / magic / 15 | shadow-normal | D1+1/1 | — |
| `starter-shadow-true` | 5 - Shadow (True) | native-playtest | self / magic / 15 | shadow-true | D5+1/1 | — |
| `classic-spell-045` | 6 - Tongues (#49) | classic | self / magic / 44 | comprehend-languages | D1+1/1 C20+2/1 | — |
| `classic-spell-037` | 7 - Spell Resistance (#39) | classic | self / magic / 11 | spell-resistance | D1+1/1 C25+2/1 | — |

## C. Other conversions

**Projected prices in C and D.** For comparison, these two tables show the list string if granted to the same actor with all casting schools at 10 and ordinary full payment. They are not learned rows or evidence of an NPC's debit. A projection over 25 exceeds the opening pool. Twelve of the fifteen additional imports exceed it.

Recalculated from `rule/spell_cost.gd:5–29`, `magic/casting.gd:187–220` and the matching `magic.casting` coefficient records. Use a fixed basis or truncate each offset + a × start + b × floor(increase/divisor), taking truncated midpoints for magnitude. Apply floor(basis × max(0,110 − school skill)/400) per effect. Sum, multiply by 1 for self/touch, 1.5 for projectile, 2 for area-self or 2.5 for area-range, truncate, minimum 5 per nonempty bucket. Identify has a separate deferred bucket. An independent read-only calculation matched all 43 observed release prices in B. Lesser Healing basis 8 → 2 → 5. Training Silence 51 → 12 → 18, versus 101 → 25 → 37 for the full model with the same hypothetical skills. Prices in play always come from the current owner quote.

| Spell ID | List / name | Variant | Target / element / icon | Slot 1 | Settings | NPC |
| --- | --- | --- | --- | --- | --- | --- |
| `classic-spell-002` | 32 - Frostbite (#3) | classic | touch / cold / 2 | damage-health | M1–9+1–3/2 | — |
| `classic-spell-006` | 81 - Wizard's Fire (#7) | classic | projectile / fire / 2 | damage-health | M1–15+1–4/1 | — |
| `classic-spell-007` | 64 - Shock (#8) | classic | touch / shock / 2 | damage-health | M1–20+1–4/1 | — |
| `classic-spell-013` | 82 - Fireball (#14) | classic | area-range / fire / 2 | damage-health | M1–1+1–7/1 | — |
| `classic-spell-015` | 166 - Ice Bolt (#16) | classic | projectile / cold / 2 | damage-health | M1–35+1–5/1 | — |
| `classic-spell-019` | 240 - Ice Storm (#20) | classic | area-range / cold / 2 | damage-health | M1–30+1–5/1 | — |
| `classic-spell-020` | 13 - Spell Shield (#22) | classic | self / magic / 1 | spell-resistance | D1+1/1 C50+2/1 | — |
| `classic-spell-023` | 142 - Fire Storm (#25) | classic | area-self / fire / 2 | damage-health | M1–20+1–5/1 | — |
| `classic-spell-027` | 172 - Toxic Cloud (#29) | classic | area-self / poison / 2 | damage-health | M1–25+1–5/1 | — |
| `classic-spell-029` | 129 - Lightning (#31) | classic | projectile / shock / 3 | damage-health | M1–25+1–5/1 | — |
| `classic-spell-030` | 292 - Gods' Fire (#32) | classic | projectile / fire / 2 | damage-health | M1–50+10–10/1 | — |
| `classic-spell-052` | 5 - Hand of Decay (#56) | classic | touch / magic / 39 | disintegrate | C10+3/1 | — |
| `classic-spell-059` | 5 - Soul Trap (#62) | classic | touch / magic / 36 | soul-trap | D10+2/1 C10+5/1 | — |
| `classic-spell-060` | 60 - Heal (#64) | classic | self / magic / 3 | heal-health | M1–10+5–5/1 | — |
| `classic-spell-086` | 26 - Balyna's Balm (#97) | classic | self / magic / 3 | heal-health | M1–1+2–10/2 | — |

## D. Other authored recipes

The numeric prefixes here use C’s hypothetical player comparison. Only the last column indicates a real NPC loadout. An unassigned spell can still require a compatible actor, delivery mode and eligible recipient.

| Spell ID | List / name | Variant | Target / element / icon | Slot 1 | Settings | NPC |
| --- | --- | --- | --- | --- | --- | --- |
| `enemy-cure-paralysis` | 5 - Cure Paralysis | native-counter | self / magic / 0 | cure-paralysis | — | Shaman |
| `enemy-damage-fatigue` | 5 - Damage Fatigue | native-resource | projectile / magic / 0 | damage-fatigue | M4–4+0–0/1 | — |
| `enemy-damage-fatigue-over-time` | 5 - Damage Fatigue Over Time | native-resource | projectile / magic / 0 | damage-fatigue-over-time | D5+1/1 M4–4+0–0/1 | — |
| `enemy-damage-magicka` | 5 - Damage Magicka | native-resource | projectile / magic / 0 | damage-magicka | M8–8+0–0/1 | — |
| `enemy-damage-magicka-over-time` | 5 - Damage Magicka Over Time | native-resource | projectile / magic / 0 | damage-magicka-over-time | D5+1/1 M8–8+0–0/1 | — |
| `enemy-fire-dart` | 5 - Fire Dart | enemy | projectile / fire / 0 | lesser-damage-health | M3–6+0–0/1 | Shaman |
| `enemy-fortify-strength` | 5 - Shaman Strength | native-timed | self / magic / 0 | fortify-strength | D2+0/1 M8–8+0–0/1 | Shaman |
| `enemy-heal-fatigue` | 5 - Heal Fatigue | native-resource | self / magic / 0 | heal-fatigue | M4–4+0–0/1 | — |
| `enemy-heal-magicka` | 5 - Heal Magicka | native-resource | self / magic / 0 | heal-magicka | M8–8+0–0/1 | — |
| `enemy-lesser-heal` | 5 - Lesser Healing | enemy | self / magic / 0 | lesser-heal-health | M6–10+0–0/1 | Shaman |
| `enemy-lingering-flame` | 5 - Shaman Lingering Flame | native-periodic | projectile / fire / 0 | damage-health-over-time | D3+0/1 M1–2+0–0/1 | Shaman |
| `enemy-magic-dart` | 5 - Magic Dart | enemy | projectile / magic / 0 | lesser-damage-health | M2–4+0–0/1 | Imp |
| `enemy-paralysis` | 25 - Shaman Paralysis | native-timed | touch / magic / 0 | paralysis | D1+0/1 C100+0/1 | Shaman |
| `enemy-regenerate-fatigue` | 5 - Regenerate Fatigue | native-resource | self / magic / 0 | regenerate-fatigue | D5+1/1 M4–4+0–0/1 | — |
| `enemy-regenerate-magicka` | 5 - Regenerate Magicka | native-resource | self / magic / 0 | regenerate-magicka | D5+1/1 M8–8+0–0/1 | — |
| `enemy-regeneration` | 5 - Shaman Regeneration | native-periodic | self / magic / 0 | regenerate-health | D3+0/1 M2–3+0–0/1 | Shaman |
| `enemy-resist-cold` | 9 - Shaman Resist Frost | native-defense | self / magic / 0 | resist-cold | D5+1/1 C25+5/1 | — |
| `enemy-resist-fire` | 9 - Shaman Resist Fire | native-defense | self / magic / 0 | resist-fire | D5+1/1 C25+5/1 | Shaman |
| `enemy-resist-magic` | 9 - Shaman Resist Magic | native-defense | self / magic / 0 | resist-magic | D5+1/1 C25+5/1 | — |
| `enemy-resist-poison` | 9 - Shaman Resist Poison | native-defense | self / magic / 0 | resist-poison | D5+1/1 C25+5/1 | — |
| `enemy-resist-shock` | 9 - Shaman Resist Shock | native-defense | self / magic / 0 | resist-shock | D5+1/1 C25+5/1 | — |
| `enemy-shield` | 7 - Shaman Shield | native-defense | self / magic / 0 | shield | D5+1/1 M20–20+5–5/1 | Shaman |
| `enemy-shock-touch` | 5 - Shock Touch | enemy | touch / shock / 0 | lesser-damage-health | M3–6+0–0/1 | Imp Shaman |
| `enemy-silence` | 37 - Shaman Silence | native-timed | projectile / magic / 0 | silence | D1+0/1 C100+0/1 | Shaman |
| `enemy-spell-absorption` | 15 - Spell Absorption | native-counter | self / magic / 0 | spell-absorption | D5+1/1 C50+5/1 | Shaman |
| `enemy-spell-reflection` | 15 - Spell Reflection | native-counter | self / magic / 0 | spell-reflection | D5+1/1 C50+5/1 | Shaman |
| `enemy-transfer-fatigue` | 5 - Transfer Fatigue | native-resource | projectile / magic / 0 | transfer-fatigue | M4–4+0–0/1 | — |
| `enemy-transfer-health` | 5 - Transfer Health | native-resource | projectile / magic / 0 | transfer-health | M8–8+0–0/1 | — |
| `starter-cure-disease` | 5 - Cure Disease | native-condition | self / magic / 0 | cure-disease | C80+5/1 | — |
| `starter-cure-poison` | 5 - Cure Poison | native-condition | self / magic / 0 | cure-poison | C80+5/1 | — |
| `starter-damage-fatigue` | 5 - Damage Fatigue | native-resource | projectile / magic / 0 | damage-fatigue | M4–4+0–0/1 | — |
| `starter-damage-fatigue-over-time` | 5 - Damage Fatigue Over Time | native-resource | projectile / magic / 0 | damage-fatigue-over-time | D5+1/1 M4–4+0–0/1 | — |
| `starter-damage-magicka` | 5 - Damage Magicka | native-resource | projectile / magic / 0 | damage-magicka | M8–8+0–0/1 | — |
| `starter-damage-magicka-over-time` | 5 - Damage Magicka Over Time | native-resource | projectile / magic / 0 | damage-magicka-over-time | D5+1/1 M8–8+0–0/1 | — |
| `starter-drain-agility` | 5 - Drain Agility | native-attribute | projectile / magic / 0 | drain-agility | M6–6+0–0/1 | — |
| `starter-drain-endurance` | 5 - Drain Endurance | native-attribute | projectile / magic / 0 | drain-endurance | M6–6+0–0/1 | — |
| `starter-drain-intelligence` | 5 - Drain Intelligence | native-attribute | projectile / magic / 0 | drain-intelligence | M6–6+0–0/1 | — |
| `starter-drain-luck` | 5 - Drain Luck | native-attribute | projectile / magic / 0 | drain-luck | M6–6+0–0/1 | — |
| `starter-drain-personality` | 5 - Drain Personality | native-attribute | projectile / magic / 0 | drain-personality | M6–6+0–0/1 | — |
| `starter-drain-speed` | 5 - Drain Speed | native-attribute | projectile / magic / 0 | drain-speed | M6–6+0–0/1 | — |
| `starter-drain-strength` | 5 - Drain Strength | native-attribute | projectile / magic / 0 | drain-strength | M6–6+0–0/1 | — |
| `starter-drain-willpower` | 5 - Drain Willpower | native-attribute | projectile / magic / 0 | drain-willpower | M6–6+0–0/1 | — |
| `starter-heal-agility` | 5 - Restore Agility | native-attribute | self / magic / 0 | heal-agility | M6–6+0–0/1 | — |
| `starter-heal-endurance` | 5 - Restore Endurance | native-attribute | self / magic / 0 | heal-endurance | M6–6+0–0/1 | — |
| `starter-heal-fatigue` | 5 - Heal Fatigue | native-resource | self / magic / 0 | heal-fatigue | M4–4+0–0/1 | — |
| `starter-heal-intelligence` | 5 - Restore Intelligence | native-attribute | self / magic / 0 | heal-intelligence | M6–6+0–0/1 | — |
| `starter-heal-luck` | 5 - Restore Luck | native-attribute | self / magic / 0 | heal-luck | M6–6+0–0/1 | — |
| `starter-heal-magicka` | 5 - Heal Magicka | native-resource | self / magic / 0 | heal-magicka | M8–8+0–0/1 | — |
| `starter-heal-personality` | 5 - Restore Personality | native-attribute | self / magic / 0 | heal-personality | M6–6+0–0/1 | — |
| `starter-heal-speed` | 5 - Restore Speed | native-attribute | self / magic / 0 | heal-speed | M6–6+0–0/1 | — |
| `starter-heal-strength` | 5 - Restore Strength | native-attribute | self / magic / 0 | heal-strength | M6–6+0–0/1 | — |
| `starter-heal-willpower` | 5 - Restore Willpower | native-attribute | self / magic / 0 | heal-willpower | M6–6+0–0/1 | — |
| `starter-inflict-disease-blood-rot` | 5 - Blood Rot Exposure | native-condition | projectile / poison / 0 | inflict-disease-blood-rot | — | — |
| `starter-inflict-disease-brain-fever` | 5 - Brain Fever Exposure | native-condition | projectile / poison / 0 | inflict-disease-brain-fever | — | — |
| `starter-inflict-disease-caliron-s-curse` | 5 - Caliron's Curse Exposure | native-condition | projectile / poison / 0 | inflict-disease-caliron-s-curse | — | — |
| `starter-inflict-disease-cholera` | 5 - Cholera Exposure | native-condition | projectile / poison / 0 | inflict-disease-cholera | — | — |
| `starter-inflict-disease-chrondiasis` | 5 - Chrondiasis Exposure | native-condition | projectile / poison / 0 | inflict-disease-chrondiasis | — | — |
| `starter-inflict-disease-consumption` | 5 - Consumption Exposure | native-condition | projectile / poison / 0 | inflict-disease-consumption | — | — |
| `starter-inflict-disease-dementia` | 5 - Dementia Exposure | native-condition | projectile / poison / 0 | inflict-disease-dementia | — | — |
| `starter-inflict-disease-leprosy` | 5 - Leprosy Exposure | native-condition | projectile / poison / 0 | inflict-disease-leprosy | — | — |
| `starter-inflict-disease-plague` | 5 - Plague Exposure | native-condition | projectile / poison / 0 | inflict-disease-plague | — | — |
| `starter-inflict-disease-red-death` | 5 - Red Death Exposure | native-condition | projectile / poison / 0 | inflict-disease-red-death | — | — |
| `starter-inflict-disease-stomach-rot` | 5 - Stomach Rot Exposure | native-condition | projectile / poison / 0 | inflict-disease-stomach-rot | — | — |
| `starter-inflict-disease-swamp-rot` | 5 - Swamp Rot Exposure | native-condition | projectile / poison / 0 | inflict-disease-swamp-rot | — | — |
| `starter-inflict-disease-typhoid-fever` | 5 - Typhoid Fever Exposure | native-condition | projectile / poison / 0 | inflict-disease-typhoid-fever | — | — |
| `starter-inflict-disease-witches-pox` | 5 - Witches' Pox Exposure | native-condition | projectile / poison / 0 | inflict-disease-witches-pox | — | — |
| `starter-inflict-disease-wizard-fever` | 5 - Wizard Fever Exposure | native-condition | projectile / poison / 0 | inflict-disease-wizard-fever | — | — |
| `starter-inflict-disease-wound-rot` | 5 - Wound Rot Exposure | native-condition | projectile / poison / 0 | inflict-disease-wound-rot | — | — |
| `starter-inflict-disease-yellow-fever` | 5 - Yellow Fever Exposure | native-condition | projectile / poison / 0 | inflict-disease-yellow-fever | — | — |
| `starter-inflict-poison-aegrotat` | 5 - Aegrotat Exposure | native-condition | projectile / poison / 0 | inflict-poison-aegrotat | — | — |
| `starter-inflict-poison-arsenic` | 5 - Arsenic Exposure | native-condition | projectile / poison / 0 | inflict-poison-arsenic | — | — |
| `starter-inflict-poison-drothweed` | 5 - Drothweed Exposure | native-condition | projectile / poison / 0 | inflict-poison-drothweed | — | — |
| `starter-inflict-poison-indulcet` | 5 - Indulcet Exposure | native-condition | projectile / poison / 0 | inflict-poison-indulcet | — | — |
| `starter-inflict-poison-magebane` | 5 - Magebane Exposure | native-condition | projectile / poison / 0 | inflict-poison-magebane | — | — |
| `starter-inflict-poison-moonseed` | 5 - Moonseed Exposure | native-condition | projectile / poison / 0 | inflict-poison-moonseed | — | — |
| `starter-inflict-poison-nux-vomica` | 5 - Nux Vomica Exposure | native-condition | projectile / poison / 0 | inflict-poison-nux-vomica | — | — |
| `starter-inflict-poison-pyrrhic-acid` | 5 - Pyrrhic Acid Exposure | native-condition | projectile / poison / 0 | inflict-poison-pyrrhic-acid | — | — |
| `starter-inflict-poison-quaesto-vil` | 5 - Quaesto Vil Exposure | native-condition | projectile / poison / 0 | inflict-poison-quaesto-vil | — | — |
| `starter-inflict-poison-somnalius` | 5 - Somnalius Exposure | native-condition | projectile / poison / 0 | inflict-poison-somnalius | — | — |
| `starter-inflict-poison-sursum` | 5 - Sursum Exposure | native-condition | projectile / poison / 0 | inflict-poison-sursum | — | — |
| `starter-inflict-poison-thyrwort` | 5 - Thyrwort Exposure | native-condition | projectile / poison / 0 | inflict-poison-thyrwort | — | — |
| `starter-regenerate-fatigue` | 5 - Regenerate Fatigue | native-resource | self / magic / 0 | regenerate-fatigue | D5+1/1 M4–4+0–0/1 | — |
| `starter-regenerate-magicka` | 5 - Regenerate Magicka | native-resource | self / magic / 0 | regenerate-magicka | D5+1/1 M8–8+0–0/1 | — |
| `starter-resist-cold` | 9 - Resist Frost | native-defense | self / magic / 0 | resist-cold | D5+1/1 C25+5/1 | — |
| `starter-resist-magic` | 9 - Resist Magic | native-defense | self / magic / 0 | resist-magic | D5+1/1 C25+5/1 | — |
| `starter-resist-poison` | 9 - Resist Poison | native-defense | self / magic / 0 | resist-poison | D5+1/1 C25+5/1 | — |
| `starter-resist-shock` | 9 - Resist Shock | native-defense | self / magic / 0 | resist-shock | D5+1/1 C25+5/1 | — |
| `starter-transfer-agility` | 5 - Transfer Agility | native-attribute | projectile / magic / 0 | transfer-agility | M6–6+0–0/1 | — |
| `starter-transfer-endurance` | 5 - Transfer Endurance | native-attribute | projectile / magic / 0 | transfer-endurance | M6–6+0–0/1 | — |
| `starter-transfer-fatigue` | 5 - Transfer Fatigue | native-resource | projectile / magic / 0 | transfer-fatigue | M4–4+0–0/1 | — |
| `starter-transfer-health` | 5 - Transfer Health | native-resource | projectile / magic / 0 | transfer-health | M8–8+0–0/1 | — |
| `starter-transfer-intelligence` | 5 - Transfer Intelligence | native-attribute | projectile / magic / 0 | transfer-intelligence | M6–6+0–0/1 | — |
| `starter-transfer-luck` | 5 - Transfer Luck | native-attribute | projectile / magic / 0 | transfer-luck | M6–6+0–0/1 | — |
| `starter-transfer-personality` | 5 - Transfer Personality | native-attribute | projectile / magic / 0 | transfer-personality | M6–6+0–0/1 | — |
| `starter-transfer-speed` | 5 - Transfer Speed | native-attribute | projectile / magic / 0 | transfer-speed | M6–6+0–0/1 | — |
| `starter-transfer-strength` | 5 - Transfer Strength | native-attribute | projectile / magic / 0 | transfer-strength | M6–6+0–0/1 | — |
| `starter-transfer-willpower` | 5 - Transfer Willpower | native-attribute | projectile / magic / 0 | transfer-willpower | M6–6+0–0/1 | — |

## E. Ordinary condition differences

Join each profile to `inflict-<profile>` in A. Current data in `content/magic/condition_profiles.json`. These are designer-facing values, never a proposal to expose an undiscovered condition. Onset and ticks are inclusive configured ranges. Poison uses relative minute units, disease daily boundaries. “Ongoing” means until cured. Multiply the shared tick roll by each payload roll and any indicated scale before intake. Fatigue here uses internal sixty-fourths, including the small unscaled disease losses. Actual losses are subject to defenses and remaining pools. See SC-15.

| Profile | Onset | Cadence | Ticks | Tick roll | Payload · action and factor | End |
| --- | --- | --- | --- | --- | --- | --- |
| poison-nux-vomica | 4 | 1 | 3–10 | 1 | health damage 2–11 | residual |
| poison-arsenic | 10 | 1 | 20–1000 | 1 | health damage 2, endurance penalty 1 | residual |
| poison-moonseed | 0 | 1 | 1–4 | 1 | health damage 1–9 | residual |
| poison-drothweed | 5–10 | 1 | 5–30 | 1 | strength penalty 5–9, agility penalty 1–4, speed penalty 1–4 | residual |
| poison-somnalius | 0 | 1 | 2–10 | 1 | fatigue damage 10–99 ×64 | residual |
| poison-pyrrhic-acid | 0 | 1 | 1–2 | 1 | health damage 1–29 | residual |
| poison-magebane | 2 | 1 | 5–20 | 1 | willpower penalty 1–4, magicka damage 5–14 | residual |
| poison-thyrwort | 0 | 1 | 1–3 | 1 | willpower penalty 5–19, personality penalty 10–19 | residual |
| poison-indulcet | 2–12 | 1 | 2–6 | 1 | fatigue damage 10–99 ×64, luck bonus 4–9 | residual |
| poison-sursum | 1–4 | 1 | 2 | 1 | intelligence penalty 10–29, strength bonus 5–19 | residual |
| poison-quaesto-vil | 2–12 | 1 | 1–4 | 1 | willpower penalty 1–3, fatigue heal 5–9 ×64 | residual |
| poison-aegrotat | 0 | 1 | 5–20 | 1 | endurance penalty 1–4, magicka heal 5–9 | residual |
| disease-witches-pox | 0 | 1 | ongoing | 2–10 | strength penalty 1, endurance penalty 1, health damage 1 | clear |
| disease-plague | 0 | 1 | ongoing | 3–30 | strength penalty 1, willpower penalty 1, agility penalty 1, endurance penalty 1, personality penalty 1, speed penalty 1, luck penalty 1, health damage 1, fatigue damage 1, magicka damage 1 | clear |
| disease-yellow-fever | 0 | 1 | ongoing | 5–10 | willpower penalty 1, endurance penalty 1, health damage 1 | clear |
| disease-stomach-rot | 0 | 1 | ongoing | 1–5 | health damage 1 | clear |
| disease-consumption | 0 | 1 | ongoing | 2–10 | strength penalty 1, willpower penalty 1, agility penalty 1 | clear |
| disease-brain-fever | 0 | 1 | ongoing | 1–5 | willpower penalty 1, personality penalty 1, health damage 1 | clear |
| disease-swamp-rot | 0 | 1 | ongoing | 2–10 | strength penalty 1, willpower penalty 1, agility penalty 1 | clear |
| disease-caliron-s-curse | 0 | 1 | 3–18 | 5–10 | strength penalty 1, agility penalty 1, speed penalty 1 | clear |
| disease-cholera | 0 | 1 | ongoing | 5–30 | strength penalty 1, intelligence penalty 1, willpower penalty 1, agility penalty 1, endurance penalty 1, personality penalty 1, speed penalty 1, luck penalty 1, health damage 1, fatigue damage 1, magicka damage 1 | clear |
| disease-leprosy | 0 | 1 | ongoing | 5–30 | strength penalty 1, intelligence penalty 1, willpower penalty 1, agility penalty 1, endurance penalty 1, personality penalty 1, speed penalty 1, luck penalty 1, health damage 1, fatigue damage 1 | clear |
| disease-wound-rot | 0 | 1 | ongoing | 2–4 | strength penalty 1, endurance penalty 1, health damage 1 | clear |
| disease-red-death | 0 | 1 | ongoing | 2–10 | endurance penalty 1, personality penalty 1, fatigue damage 1 | clear |
| disease-blood-rot | 0 | 1 | 3–18 | 5–10 | willpower penalty 1, personality penalty 1, health damage 1 | clear |
| disease-typhoid-fever | 0 | 1 | ongoing | 2–10 | intelligence penalty 1, endurance penalty 1, health damage 1 | clear |
| disease-dementia | 0 | 1 | ongoing | 2–10 | intelligence penalty 1, willpower penalty 1, personality penalty 1 | clear |
| disease-chrondiasis | 0 | 1 | ongoing | 5–10 | intelligence penalty 1, magicka damage 1 | clear |
| disease-wizard-fever | 0 | 1 | 3–18 | 2–4 | intelligence penalty 1, magicka damage 1 | clear |
