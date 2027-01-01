# M3 playtest 02 · Assignment AC · Swing and miss audio

## Assignment

Investigate [report 23](M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md#ac-swing-and-miss-audio). The player hears a faint pop toward the end of the longsword sound even in DFU. Here the pop seems stronger and the sound seems more staticky throughout, **possibly most noticeable while attacking a target**. Weapon grouping and pitch were hypotheses. Treat the roughness during playback and the terminal pop as two observations that may have different causes.

Prioritize a real single-target attack and compare it with a clean air swing. Find the earliest stage at which any extra noise appears. Make a small, verified correction if one is clear. The user is comfortable leaving this alone if it matches DFU, remains inconclusive or needs disproportionate work. Report that outcome with evidence. Avoid speculative audio processing or a combat redesign.

Follow [AGENTS.md](../../../AGENTS.md), [implement-increment](../../../.agents/skills/implement-increment/SKILL.md) and the [shared rules](M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md#shared-rules-for-every-assignment). Recheck status, diffs and history against `195a19c5`. [AB is accepted](../evidence/M3-PLAYTEST-02-AB-2027-01-01.md#user-acceptance). [M3](../MILESTONES.md#m3) remains open for human testing and M4 stays on hold.

## Identify the sound first

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md) and the read-only [pinned DFU 1.1.1 scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/). Compare `WeaponManager.SetWeapon`, `ItemHelper.ConvertItemToAPIWeaponType`, `DaggerfallUnityItem.GetSwingSound` and `SoundClips` with [first-person art](../../../main_project/content/combat/first_person.json) and [combat feedback](../../../main_project/content/combat/feedback.json). Art and sound are independent. Check the actual equipped profile and published winner.

| Weapon | ITEM profile | Godot art | DFU sound and physical ordinal | Local DAGGER.SND numeric ID | Frames |
| --- | --- | --- | --- | --- | --- |
| Dagger | `dfu-item-113` | dagger | SwingHighPitch · 106 | 374 | 1,287 |
| Shortsword | `dfu-item-116` | blade | SwingHighPitch · 106 | 374 | 1,287 |
| Longsword | `dfu-item-120` | blade | SwingMediumPitch · 347 | 91 | 2,519 |

These are different recordings. Dagger versus shortsword controls for a sprite change with the same clip. Shortsword versus longsword controls for a sound change with the same sprite family. Keep the mappings. Never substitute numeric record ID for ordinal.

- **Pitch and volume.** `FPSWeapon.PlaySwingSound` sets pitch from `AttackSpeedScale`. Its initializer and both weapon entries in each of `PlayerAdvanced.prefab` and `PlayerStandalone.prefab` are 1. DFU passes spatial blend 0 and volume scale 1.1 through `DaggerfallAudioSource.PlayOneShot` and `AudioSourceExtensionMethods.PlayOneShotWhenReady`. Check the actual Godot voice pitch, playback speed, mix rate, gain and duration. Separate swing animation speed from sample playback. Avoid blindly copying gain or changing pitch.
- **Source.** `SndFile.ReadWaveData` and `SoundReader.GetAudioClip` read the entire unsigned 8-bit mono record at 11,025 Hz and center it as `(byte - 128) / 128`. [classic_sound.gd](../../../main_project/scripts/data/classic_sound.gd) and [audio_clip.gd](../../../main_project/scripts/av/audio_clip.gd) should give equivalent signed 16-bit PCM via `(byte - 128) * 256`. A read-only inspection found 80 trailing centered zero samples in 106 and 125 in 347. Check the signal before that silence as well as the actual mixer tail. A zero final sample alone cannot settle the pop question.

## Test the two playback paths

Follow `WeaponManager.Update` → `MeleeDamage` → `WeaponDamage` through the actual return value. DFU plays the free swing when no enemy was hit. A contacted enemy can return true even on zero damage, with swing or parry handled inside `WeaponDamage`. Separate attack voice, environmental sound, impacts and defender reactions.

In [combat_feedback.gd](../../../main_project/scripts/av/combat_feedback.gd), `_process` can submit `swing:<attack>` when [player presentation](../../../main_project/scripts/combat/player_attacks.gd) reports a non-bow marker. Separately, `physical.component_settled` calls `present`. A failed roll without a defender parry can select the same swing ordinal for a component’s `:impact` voice. The first uses listener-relative `player-swing`, the second positional `world-impact` at the swing origin. The IDs differ. `_melee_missed` handles enemies. **Check for audible overlap before diagnosing duplication.** Two slightly offset copies can change the sound even below clipping.

Honor [COMBAT-012](../../design/systems/COMBAT/COMBAT-012.md), [AV-008](../../design/systems/AV/AV-008.md), [AV-009](../../design/systems/AV/AV-009.md), [settled feedback](../FIRST_PERSON_FEEDBACK_CONTRACT.md#settled-cues-randomness-and-preferences) and [local audio](../M2_LOCAL_PRESENTATION_CONTRACT.md#audio-ownership-and-routing). Preserve [C’s multi-target behavior](../evidence/M3-PLAYTEST-01-C-2026-12-29.md#settlement-and-presentation). Its two legitimate rat misses used a claymore and ordinal 105. Never deduplicate by waveform, proximity or frame alone. Preserve every reached component, marker timing, recovery, cleave, retries, costs, wear, health, gameplay RNG and SAVE. Keep cosmetic work under [state lifetime](../STATE_LIFETIME_POLICY.md).

## Get a decisive comparison

1. Use Windows Godot 4.7.2 and disposable storage. Stage a created player with the actual weapons beside one quiet, non-parrying enemy. Exercise normal equip, ready and attack input. Start with longsword against one target, contrasting failed roll and landed strike with a near miss outside contact geometry and empty air. Repeat the revealing comparison with shortsword and dagger. Hold aim, distance, environment, mix settings and device constant. Control the encounter or rolls only as needed and label overrides. **No full PH walkthrough, long loot search or broad weapon matrix.**
2. Before editing, capture attack and component IDs, outcome, source profile, selected ordinal or export, route, actual starts and offsets, gain, competing voices, interruptions, stop reason and release. Follow [local_audio.gd](../../../main_project/scripts/av/local_audio.gd) through preparation, cached stream, per-voice copy, playback, pause and retirement. Compare isolated decode, one normal play, overlapping plays and real gameplay. If two voices coincide, isolate each in a disposable comparison while preserving combat and compare with the unmodified mix.
3. Use a short rendered `AudioEffectCapture` following [the scenery audio fixture](../../../main_project/tests/ph_scenery_audio_cases.gd). Match elapsed time and sample rate before comparing waveforms. Check actual stereo frames, mix rate, no dropped frames, levels before clipping, duration, discontinuities and noise during the body versus the tail. Include quiet margins. Listen to level-matched examples where possible. Keep unmodified levels for clipping analysis. Exclude unrelated background audio from diagnostic clips. Distinguish source inspection, rendered engine mix, actual DFU listening and device output. State unavailable comparisons. Submission counts alone cannot prove sound quality.
4. If evidence isolates an unintended extra voice, correct only that emission while preserving valid per-target feedback and true misses. Check one two-target swing and exact retry. If the cause lies in playback, fix only the proven boundary. Avoid global fades, denoising, gain cuts, loop repairs on one-shots or changes to shared PCM. Verify any fix with matched before/after captures and a normal run with probes off.

## Focused verification and delivery

[ph_melee.gd](../../../main_project/tests/ph_melee.gd) supplies short real encounters. Its existing `prop-miss` controls accuracy and equips a claymore. Both `ph_melee.gd` and [the inherited setup](../../../main_project/tests/ph_prop_impact.gd) target `dfu-item-122`. Verify the real equipped ID, reach and outcome for each new case before comparing audio. Add a narrow case or reuse [sampled_swing](../../../main_project/tests/ph_combat_cases.gd) for the three requested weapons. [local_audio_clip_cases.gd](../../../main_project/tests/local_audio_clip_cases.gd) currently checks metadata for 106 but omits 347. Use [combat_feedback_cases.gd](../../../main_project/tests/combat_feedback_cases.gd) for owner checks as relevant. Keep new fixtures in launcher identity. These independent PowerShell 7 commands exercise the existing miss control from the repository root.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus prop-miss
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus prop-miss
```

Run focused headless assertions and independent rendered audio checks for AC. Reuse [unaffected evidence](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10). For recurring changes compare matched idle, first-use and repeated swing costs, decodes, active voices and retirement before and after. Preserve live Effects gain, mute, pause, independent cursors and priority limits. Use fresh-process restoration if a changed boundary affects it. Apply [launch cache rules](../TARGETED_VERIFICATION.md#launch-cache-requalification) on generator edits or pin mismatch and run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock` for shipped DATA domain, resource or count changes.

Link a compact AC evidence note in the queue. Give a separate verdict for static and pop, actual commands, identities, capture paths, unresolved limits and a short player listening route. Keep classic data and references read-only. Keep any recordings local and uncommitted. Update affected contracts, run `& ./tools/validate_documentation_indexes.ps1` and `git diff --check`, then [clean eligible task outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy). Leave acceptance to the user. PH-25, comprehensive qualification, broad regression, integration, performance, stress and platform sweeps and Windows debug/release exports remain **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md) even if stock needs no change. Trace [combat policy](../../../main_project/scripts/data/combat_feedback.gd) and [audio profiles](../../../main_project/scripts/data/local_audio_policy.gd) from validation and publication through actual playback. Use an installed `av.combat-feedback:profiles/stock` change to `swing_sources` for one weapon, then a loose winner. Preserve peer entries when patching the shallow map. Prove an exact provider/key audio export and a distinguishable `av.local-audio` gain or routing override reach the correct real voices. Verify the unaffected blade and legitimate overlaps still work.

Check invalid or missing export attribution, atomic rejection and corrected preparation, content locks, optional omission and cache isolation. No correction may overwrite a mod or unrelated clip. Document supported overrides, repair in-scope defects, repeat affected checks and finish with findings and limitations.
