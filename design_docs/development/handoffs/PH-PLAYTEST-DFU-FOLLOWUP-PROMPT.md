# Privateer's Hold playtest follow-up — December 15, 2026

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Investigate, fix and verify the issues below** in the existing Explore
Privateer's Hold experience. Start with the rat kill that ended my run.
Work through the remaining groups in order, keeping unresolved items visible.
This is an implementation request. You can begin immediately.

Follow [AGENTS.md](../../../AGENTS.md) and the
[human playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md). Check the
working tree and use the [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md)
to find the current tasks, decisions and evidence for each group. My December 15
DFU observations below supersede guesses in the December 14 notes. Check what
our current build actually does before changing it. Leave the rest of the
first-run list, PH-21 and the formal PH-25 checkpoint for separate work.

## 1. Rat death at the junction of two sloped edges

I reproduced this near the end of the dungeon. Kill the rat **in the corner
where two slightly sloped wall edges meet**. A single angled edge misses the
important detail. I saw “Some remains are not ready to inspect.” The pause
interface stayed on screen, gameplay continued and I couldn't dismiss it.

- Compare the corner with a single slope and open floor. Trace death through
  corpse placement, inspection readiness and the UI error path. Placement is
  a suspected cause. Establish where the failure actually starts.
- Fix the underlying failure and the stuck interface. Verify the rat dies once,
  the remains are reachable and inspectable, and loot is neither lost nor
  duplicated. Avoid a special case for this rat or corner.
- Exercise a recoverable failure independently so a successful placement
  can't hide the UI bug. Prefer a brief nonblocking message. Verify input,
  cursor and actual pause state agree, including on the next Escape press.
  Preserve diagnostics and genuine blocking errors.

## 2. Casting during paralysis and climbing

I confirmed both behaviors in DFU. Correct any restrictions in our input,
spell selection, targeting or cast execution that conflict with these findings.

- **Paralysis permits all otherwise valid spells**, including self-cast and
  outward-targeted spells. This resolves the contradictory first-run note.
  Verify a self-cast and a targeted cast while paralysis is still active.
  Keep restrictions on movement and other unrelated actions intact.
- **Climbing permits spellcasting.** Weapons are automatically put away,
  weapon attacks are unavailable and no message appears. The weapon behavior
  already looks right here. Preserve it and check casting during the climb.
- Check normal costs and effects, cancellation and return to ordinary control.
  Don't bypass unrelated casting rules to make these cases work.

## 3. What should be audible while paused

In DFU this applies to Inventory, Character Sheet, pausing text popups and
the Escape menu. Our dungeon music currently stops on pause.

| Source | Expected during pause |
| --- | --- |
| Background music | Keeps playing continuously, including across a loop. |
| Nearby looping emitters such as torches | Remain audible and keep playing. |
| Enemy sounds | Let an active clip finish. Start no new calls while paused. |
| Intermittent dungeon ambience | Let an active clip finish. Start no new events while paused. |

Check pausing mid-clip, waiting past its end and resuming. Listen for restarts,
duplicate loops or a burst of overdue sounds. Keep gameplay paused throughout.
If intermittent ambience is still absent, record that limit and leave the full
soundscape for its own assignment.

## 4. Enemy distance and human combat sounds

- **Distance.** DFU enemy sounds get quieter farther away. Our volume seems
  nearly constant. Compare the same call at near, middle and far positions
  with matching settings. Check the emitter, listener and attenuation before
  changing range. Call frequency sounded about right on retest. Keep the
  cadence unless separate evidence shows a defect.
- **Human enemy classes.** In DFU they make audible attack swings and
  occasionally grunt. The Archer grunting is valid. Check for missing swing
  cues and preserve occasional grunts without playing one on every attack.
- **Player misses.** When my weapon attack misses a human enemy in DFU, I
  hear a parry-like sound. Trace which combat result triggers that cue.
  Distinguish it from an enemy swinging, a hit and a swing at empty air.
  Keep combat outcomes unchanged by audio feedback.

## 5. Quick consecutive attacks and the Archer hitch

- **Attack timing.** Some human enemy classes in DFU occasionally attack
  several times in quick succession. I haven't noticed this in our build.
  Trace the relevant DFU behavior and compare actual attack timing, animation
  and damage events in our build. Identify which classes and conditions apply.
  “Combo” describes the impression. Check existing timing and data before
  proposing a new mechanic. Correct a demonstrated mismatch within approved
  combat rules and verify ordinary attacks still work.
- **Archer performance.** I saw a large frame hitch when an Archer fired an
  arrow at me. Reproduce it with first and subsequent shots. Separate the
  firing frame, projectile creation, audio, flight and impact as needed.
  Compare with existing caster hitch evidence only if the traces point to a
  shared cause. Measure the same encounter before and after any fix and
  preserve shot timing, projectile behavior and hit results.

## Verification and handoff

Use the repository's DFU tracing and implementation workflows where relevant.
Preserve moddability, shared owner boundaries and 60 Hz physics. Keep source
data read-only. Explain any material gameplay or architecture conflict before
changing it and continue independent work. I can start a fresh session if
needed. Use isolated test storage and leave my saves, settings and mods alone.

Start with a small reproducer, add maintained coverage for missed defects,
then check the affected ordinary route. Use focused independent headless and
rendered checks as applicable, including actual playback for audio changes.
Follow [performance guidance](../PERFORMANCE_ENGINEERING.md) for recurring
work and hitches. Reuse valid evidence. Leave comprehensive checks, broad
sweeps and exports deferred pending explicit authorization.

Update affected evidence and leave changes uncommitted. Report fixes, behavior
that already matched, unresolved findings, changed files and targeted results.
Give me the shortest in-game retest for each change and flag anything that
needs a relaunch or fresh visit.
