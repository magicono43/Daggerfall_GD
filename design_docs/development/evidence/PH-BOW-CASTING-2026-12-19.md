# Player spell casting during archery · 2026-12-19

DFU permits both. A readied spell or the casting hands pause a bow
attack. A cooldown that has already started continues to elapse.
The [subsequent direct spellbook change](PH-SPELLBOOK-DRAW-2026-12-19.md)
supersedes the held-bow menu cancellation described below for that book only.
See the [archery contract](../PHYSICAL_ARCHERY_CONTRACT.md#player-ordering-and-release-commitment),
[spell pipeline](../MAGIC_CASTING_PIPELINE_CONTRACT.md), [COMBAT-007](../../design/systems/COMBAT/COMBAT-007.md)
and the user's [D04 amendment](../../design/GAMEPLAY_DECISIONS.md).

## Pinned source and project boundaries

Read-only DFU 1.1.1 (MIT), relative to
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts`.

* `Game/DaggerfallUI.cs` 572–579 and `Game/MagicAndEffects/EntityEffectManager.cs`
  228–270, 312–359 and 401–435 handle the book, Recast and activation
  without a bow attack or cooldown veto.
* `Game/WeaponManager.cs` 205–259 sets and checks an absolute cooldown
  deadline. A ready spell or playing hands hide the weapon and return
  before the frame-3 held bow checks, cancellation and firing at 349–433.
  `Game/FPSWeapon.cs` 251–287 and 492–555 advance bow frames and draw
  ticks only while shown. See also `Utility/WeaponBasics.cs` and the
  [release trace](IMP-041-ARCHERY-SOURCE-2026-12-10.md).
* `Game/FPSSpellCasting.cs` uses 40 ms hand frames, release at 200 ms and
  finish at 280 ms. We preserve fractional bow time and resume on the
  next eligible interval, with no catch-up for the final hand interval.
  Comparison is against source. Unity's exact coroutine phase, original
  executable behavior and speaker output were not measured.
* The project retains attack-start cooldown capture, the ten-second limit
  counted from full draw and the release cue at commitment (DFU sounds
  frame 4). COMBAT-001-D13 still cancels a physically held draw on input
  context loss, including a menu or focus loss. Q preserves that hold.
  Press-to-fire and deliberate release already in progress survive the book.
  With a ready spell, left click uses MAGIC. Repeated activation during the
  hands cannot cancel the bow. Without a spell, fresh Activate cancels as before.

## Owner behavior and cost

[Player COMBAT](../../../main_project/scripts/combat/player_attacks.gd)
accepts a spell between settled steps. MAGIC owns selection, payment,
release and recovery. The existing attack holds its frame, full-draw time,
mode, source and marker until spell abort or recovery. Deliberate Attack
release may end a hold while hidden. Ordinary source loss, restrictions,
completion and cancellation still release the attack through COMBAT.
An outstanding technical release still blocks the handoff. A forced loss of
projectile acknowledgement followed by retry emitted and paid for one shot.

A 400 ms interval spanning the release marker needs no MOVE settlement
while suspended and needs it again on resumption. This avoids repeated
flushes during long targeting. The guard uses scalar current spell lookups
for an active attack, with no new idle work, scans, queues or histories.
This measures requested work, not frame latency. Existing resolved bow
profiles, timing hooks, input mappings, spell definitions, AV replacement
points and NPC decisions remain unchanged. No new resources or save fields.

## Focused checks

Base `9210149` plus the [melee repair](PH-CAST-DURING-SWING-2026-12-19.md),
Windows Godot 4.7.2 stable `ed1daf0bf`, 32 zero seed bytes, opening clock,
ordinary PH bow kit, stock book and input. The original guard rejected
Lesser Healing at 125 ms and again during cooldown with
`physical_action_busy`. The hidden bow still released an arrow.

* After repair the same bow stayed at 125 ms through hand samples at
  120, 200 and 280 ms. No shot at 312 ms of bow time. At 313 ms, arrows
  went from 30 to 29 and fatigue from 6400 to 6389, with one practice
  point per skill and one release cue. Recast paused follow-through
  while the released arrow continued. Cooldown began across 437.5 ms.
  During another cast 140,530,613 ns remaining became 40,530,613 ns
  after 100 ms. Expiry under the hands queued no shot.
* Held and quick-release cases covered self Recast, deliberate release
  while hidden, 600 ms of aiming Fire Dart, Q then left click at full
  draw, extra click, ordinary cancellation, C to abort and focus loss.
  The held timer stayed at 12.5 ms through the aimed cast.
* The rendered run retained `bow-draw.png`, `bow-casting.png` and
  `bow-return.png`. The 1152×648 stock captures show only the expected
  layer. BGRA pixels from x=74 to the right edge matched exactly before
  and after, excluding the changed magicka bar. The hand image differed.
* A save at 100 ms of draw and 220 ms of paid casting restored the
  captured 1,326,530,613 ns cooldown and 60 ms of hand recovery without
  another payment or arrow. Q worked during restored cooldown. The later
  edit to held Activate and added aimed tests do not affect this
  press-to-fire self spell, save payload or reader.

Run `main_project/tools/verify_archery.ps1` with `-Stage casting` separately
in headless and rendered modes, and `-Mode headless -Stage casting-native`
for the two processes. The last row uses `verify_spell_presentation.ps1`
with `-Mode headless -Stage swing`. Exact roots under `main_project/tests/.runs/`
retain input, engine and source identities, results, captures and logs.

| Run root | Result |
| --- | --- |
| `physical-archery-headless-0ed0e7cff128450b84689c119923035a` | Reproduced both rejections and hidden arrow release |
| `physical-archery-headless-4d15a060c34245a698d2083ff0b1a947` | 209 passed before adding the aimed case |
| `physical-archery-headless-4d62398862b9412586112b9f6fd558ed` | 133 writer and 17 fresh reader checks passed |
| `physical-archery-headless-965077a7fef546b6904513c9d490e4f0` | 291 passed including aimed priority |
| `physical-archery-rendered-fbaf64cc53224f43a5350149dbbddc8a` | 297 passed including rendered frames |
| `spell-presentation-headless-086ad95cd69241b39d32f00e5c34b6c7` | 115 passed on the shared player guard and pause path |

Godot reported the Windows root certificate store diagnostic during
local startup. The tests used local resources. After child exit, verified
the six inactive roots, archived and checked non-cache inputs, and removed
disposable storage and caches. Each retains `disposable-inputs.zip` and
`direct-compaction.json`. Comprehensive combat and magic qualification,
broader regression and platform checks, and Windows debug and release
exports remain deferred awaiting explicit user instruction and authorization.
No parent or milestone acceptance change.
