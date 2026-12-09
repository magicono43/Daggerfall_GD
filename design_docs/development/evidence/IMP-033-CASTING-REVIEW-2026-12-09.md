# IMP-033 — Controlled casting review

From the repository root in PowerShell 7:

```powershell
& ./main_project/tools/verify_magic_casting.ps1 -Mode rendered -Stage review -Interactive
```

This uses Godot 4.7.2, the default external classic source at
`C:/Games/Daggerfall/arena2`, and disposable storage under
`main_project/tests/.runs/magic-casting-rendered-*`. Use `-ClassicSource` if needed.
No export, installed game data or real player storage is modified.

The automated warmup then starts a **fresh** Explore PH visit with five explicitly
controlled spells. Their receiver records delivery; it does not heal, damage,
apply conditions or teach baseline enemies magic. Payment and ordinary player
release practice use the actual CHAR owner. The ordinary project profile still
has an empty learned book and its default spellbook-item requirement.

1. Open with F or Character Sheet → Spellbook. Inspect current cost and sort by
   cost/name/manual order. Inspection and cancellation are free.
2. Ready **Controlled Fire — self**. The book returns to gameplay and requests one
   automatic cast. Observe the two mirrored hands, release and short recovery.
   Magicka changes at release; no health gain is claimed.
3. Ready a ranged or area spell. Selection waits for a **fresh left-click**;
   the menu click cannot also cast. Observe the matching elemental hand frames.
   Delivery is physically checked and recorded. Projectile/impact visuals,
   real effects and their sound/defense integration remain later work.
4. C cancels uncast readiness freely. **X** draws weapons from an uncast selection;
   it cannot interrupt actual casting or queue a draw afterward. Q re-enters
   normal readiness for the last ordinary released spell.
5. Pause during wind-up/recovery, wait, then resume. Paused wall time cannot finish
   the cast. Failed touch/contact or insufficient magicka leaves valid readiness
   with feedback and requires fresh input. Start a new Explore PH visit for fresh
   review pools after spending them.
6. Save during an unpaid wind-up or after a ranged release, then load. Wind-up is
   canceled with a fresh-input selection; paid state/recovery/flight continue
   without another release, payment or practice award. Older magic v1 generations
   are intentionally incompatible; no migration is provided.

The NPC API is qualified with an explicitly controlled coordinator using an actual
resident's own CHAR context. Autonomous enemy spell selection, cadence, real
effect admission and appropriate baseline spell grants remain IMP-041/058/034
integration work. No physical-controller or human acceptance result is inferred
from the simulated input checks. Close the game window to finish review.

See the [casting contract](../MAGIC_CASTING_PIPELINE_CONTRACT.md) and
[execution ledger](IMP-033-CASTING-2026-12-09.md). Comprehensive qualification,
broad regressions/corpus sweeps and all Windows exports remain deferred awaiting
explicit user instruction and authorization.
