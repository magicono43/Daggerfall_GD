# Immediate healing and damage — focused review

Run the ordinary Godot 4.7.2 project and choose **Explore Privateer's Hold**.
Fresh entry now carries a real Spellbook and learns **Lesser Healing** and
**Fire Dart**. No special mod or qualification package is needed. The small
native starter values use the same production effect owners as supported data
definitions; they are intentional baseline choices, not vanilla spell parity.

1. Press **B** for Inventory and inspect the carried Spellbook. Press **F** or
   use Character Sheet → Spellbook. Both spells should be listed with current
   cost; on the unchanged Explorer each costs 5 magicka. Inspection is free.
2. After taking some damage, Ready **Lesser Healing**. This self spell requests
   one cast automatically. Watch the HUD hands, then actual health gain and
   magicka debit at release. Excess healing is discarded at current maximum;
   a full-health cast still spends its cost. Healing does not resurrect a dead
   player or restore magicka/fatigue.
3. Ready **Fire Dart**, aim at a living creature and use a **fresh left-click**
   after returning to gameplay. Hands play at release; actual damage waits for
   physical projectile contact. Walls and current defenses matter. A miss,
   resisted entry or valid zero result remains paid. Positive NPC damage uses
   the existing hurt/death presentation and real CHAR death/remains flow.
   Traveling projectile sprites, impact spell VFX and dedicated effect audio
   remain later work, so there is no visible flying bolt to follow yet.
4. **Q** re-enters ordinary readiness for the last released spell. **C** cancels
   uncast readiness; **X** draws a weapon from uncast readiness. Pause freezes
   wind-up/recovery. No action is queued by holding the selector's Ready click.
5. Save after a released projectile or during paid recovery, then load. Current
   health, magicka, learned knowledge and book custody restore; flight/recovery
   continue without another payment, healing, practice or hostile event. An
   unpaid wind-up loads as readiness requiring fresh input. Magic native v3 is
   intentionally incompatible with older magic saves; no migration is supplied.

For a disposable review with isolated player storage, run from the repository
root in PowerShell 7:

```powershell
& ./main_project/tools/verify_magic_health.ps1 -Mode rendered -Stage review -Interactive
```

Its automated warmup performs a real heal with explicit fixture wound setup,
then starts a fresh ordinary PH visit with only the two starter spells. It uses
the external classic source at `C:/Games/Daggerfall/arena2` by default; override
`-ClassicSource` if needed. Close the game window to finish. This command performs
no export and uses a new `main_project/tests/.runs/magic-health-rendered-*` root.

Shared enemy-caster hooks now deliver these real effects using each actor's own
captured level and configured payment policy. The maintained tests deliberately
grant spells and issue NPC decisions; ordinary rats have not been taught spells
and autonomous spell choice/cadence remains IMP-041 work. Timed effects,
regeneration and complete defensive spells remain open. Simulated controls and
reviewed rendered captures do not establish human or physical-device acceptance.

See the [current contract](../MAGIC_IMMEDIATE_HEALTH_CONTRACT.md) and
[focused evidence/deferred gates](MAGIC-HEALTH-2026-12-09.md). Comprehensive checks,
catalog sweeps and every Windows export remain deferred awaiting explicit user
instruction and authorization.
