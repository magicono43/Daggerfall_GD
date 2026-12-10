# Object utility spell delivery — 2026-12-10

The requested remaining utility spell increment and concluding
[mod support review](MAGIC-OBJECTS-MOD-REVIEW-2026-12-10.md) are implemented and
targeted-verified. The [owner contract](../MAGIC_OBJECT_UTILITY_CONTRACT.md)
describes supported extensions, commitment, lifetime and SAVE boundaries.

Start **2026-12-10 12:13:06 EST (UTC−05:00)**. Initial estimate 4–7 hours.
Initial HEAD `cd729a5795c9ba0e080dcf267fd746957b2592a4`; working tree initially
clean. Changes remain uncommitted. Parent IMP/milestone and human acceptance
remain open. End **2026-12-10 14:50 EST (UTC−05:00)**; elapsed approximately
**2 hours 37 minutes**.

## Delivered behavior

- **Open / Lock:** paid preparation, captured power and remaining charges, real
  MOVE target/access and LOC lock/motion, explicit choice when both powers exist,
  cancellation, effects display and Abort Spell. Reopened dialogs have distinct
  scoped tokens; stale owner callbacks cannot operate or cancel a later dialog.
- **Identify:** stock knowledge-safe carried-item picker; separate deferred batch
  debit in mixed spells; per-item assigned rolls and durable ITEM knowledge.
  Empty, stale and unaffordable selections cannot pay or roll. Interrupted paid
  delivery resumes without another debit, roll or practice event.
- **Create Item:** 29 stable, body-filtered choices, normal ITEM construction and
  capacity/custody, cancelable confirmation and no automatic equipment. Absolute
  expiry survives supported transfer/split/merge/native restoration. TIME expiry
  removes equipment references, completes CHAR/COMBAT source changes, cancels an
  unreleased attack and collects an emptied ground pile.
- **Soul Trap:** explicit monster-body/soul models and caster-specific current
  marks; captured chance, compatible extension, counter-magic removal, detection
  and hostility consumers. Ordinary CHAR prevention precedes ordered soul claims.
  One successful claim fills that caster's actual eligible individual container;
  a successful claim without one stops the lethal attempt at one health under
  the replaceable baseline policy. Competing NPC/player claims never share the
  player's inventory implicitly.
- **Dispel Undead / Daedra:** loaded-location group/range query, independent
  retained rolls and actual NPC/CHAR/ITEM/MOVE/MAGIC retirement. No damage, corpse,
  ordinary loot, kill credit or soul capture is generated. Minimal persistent
  source absence prevents the banished actor regenerating on supported load.

DATA publishes seven models, seven spell definitions, 29 creation choices and
nine explicit soul definitions through normal atomic composition and package/
loose precedence. Costs, settings, body mappings, soul properties and supported
policies are replaceable; adding arbitrary executable providers is separate.
The PH development outfits grant the seven spells and one ordinary individual
soul container alongside the existing spellbook.

Required native participants are `base/object-spells` /
`magic-objects-native-v1` and `base/item-utility` / `item-utility-native-v1`.
NPC native v4 adds minimal banished-source absence. Older NPC formats are
incompatible; no migration or receipt history is added. Native preflight checks
exact source/spell/component/model compatibility, cross-owner facts and current
deadlines. Hydration restores current facts without applying spells, paying,
rolling, repeating item/soul creation or restarting lifetime.

## Focused verification

Godot **4.7.2 Windows**, real current DATA composition and read-only classic input
at `C:/Games/Daggerfall/arena2`. Maintained launcher:
`main_project/tools/verify_magic_objects.ps1`, separate `-Mode headless` /
`-Mode rendered` commands and named `-Stage`. Each run has disposable APPDATA,
LOCALAPPDATA, mods/native storage, fixture/engine/source identities and logs.
Reports below live beneath `main_project/tests/.runs/`; counts are assertions,
not a claim that unrelated features were tested.

| Course | Headless report / assertions | Independent rendered report / assertions |
| --- | --- | --- |
| Ordinary PH baseline, stock Create/Identify/effects | `magic-objects-headless-1282583f967d4a22ba046f262673722a` / **50** | `magic-objects-rendered-83ae6a4b8c3b459b9ad94cf5d0eaaad2` / **54** |
| Actual PH door ray, motion and prepared choice | `magic-objects-headless-b41d94f62949412ebb01e12086d3cfff` / **52** | `magic-objects-rendered-4e05bb3621774ce5a9f3ea35e9fba924` / **49** |
| Drawn-source/attack expiry, transferred arrows, same-instant work | `magic-objects-headless-66a8441ece7d4c69a99077ed869c77b7` / **44** | `magic-objects-rendered-d002c80ad4e7464a9cec199b1c755f5d` / **44** |
| No-container lethal prevention and release | `magic-objects-headless-299bfea527b544b58da80d9d14c38656` / **43** | Covered by rendered competing-caster review below |
| Undead banishment | `magic-objects-headless-9e45ee6fe933427391d16974e70dc4f8` / **28** | Actual skeleton absence/reconstruction in rendered native course |
| Daedra banishment and presentation removal | `magic-objects-headless-d0b2d05abed64a24b451884e1719d180` / **28** | `magic-objects-rendered-1c3426e350d54157991ca310ac8170be` / **31** |
| Native writer/warm loads; independent cold reader | `magic-objects-headless-4e180140261e44aa9efe24b6dc2cba2e` / **114 + 46** | `magic-objects-rendered-e0f653f4626b4b23975c7a97c3c7887d` / **118 + 49** |
| Actual package/loose overrides and recovery review | `magic-objects-headless-4b28eedf522442d08421486ab0523311` / **128** | `magic-objects-rendered-868e3b08cbdd4d0fa81793a2995d607a` / **129** |
| Invalid creation reference; no partial publication | `magic-objects-headless-f3359137f5f74540b1d47da8ec4784f6` / **3** | DATA admission check; no new rendered behavior |

The baseline retains all **41** current PH residents and complete current adapter
composition. One thousand object point queries took **31,136 μs**, with catalog
build count **1 → 1**; initial preparation was **19,616,892 μs**. These are one
focused observation, not a new performance budget or general scaling certificate.

Other utility courses use an explicitly published isolated one-actor encounter,
real actors and actual owners. The test-only initial-pool laboratory binds the
real CHAR interface; after native reconstruction the fixture uses actual remaining
magicka. Door tests navigate to the existing upper-central-hall survey marker and
require the genuine physics ray. No LOC lock, motion, ITEM, death, target-defense
or native provider is replaced. Input is automated, not a physical-device test.

Native courses use stock save/load selection and require a **changed session ID**.
A rejected load that leaves outgoing readiness intact cannot pass. Three snapshots
exercise prepared powers/live claims/temporary gear, banished absence and captured
soul/knowledge, with four warm loads and three independent cold loads. Restored
state/practice matches and reconstruction draws no RNG or re-emits an application.

Rendered captures were reviewed for the prepared-powers panel, stock creation/
Identify choices, two-power door choice, mod-added arrow choice, actual Daedra
before/after removal and covered native load. The details focus fix reconciles
the live scope after registering its window; the final baseline verifies the
scroll can receive focus without the earlier focus warning. Reviewed load
captures show the confirmation cover; they do not establish continuous physical
observation of every frame or qualify arbitrary graphics/device configurations.

## Source identity and evidence reuse

`magic-objects-dev/final-source-audit.json` compares all selected report hashes
with the delivered sources and preserves every changed path. The final headless
native and soul-empty runs and final rendered mod review match **all** recorded
runtime/content/fixture inputs exactly; all selected classic-input hashes match.

Earlier results retain their original identities. Their specific visual/behavioral
evidence is reused only where the later changes do not affect it. Final changes
after the rendered baseline and latest door course only clear provisional native
tickets on retirement (four owner/native files). Later expiry-course changes
concern window focus, door dialog identities, source/native guards and review
assertions; they do not change expiry mechanics or its presentation. Earlier
rendered native evidence covers presentation and reconstruction; subsequent
consumer-release authentication and retirement cleanup are independently verified
by the final exact-source headless native and rendered review runs. Invalid
publication's DATA validators/content are unchanged by those runtime fixes.
Earlier headless banishment is supplemented by actual final native skeleton
absence and rendered Daedra removal. No older report is relabeled as a pass for
a later version or used to close comprehensive verification.

## Repairs and retained failures

The concluding review repaired ten findings; see its linked finding/evidence
record. Implementation also repaired actual missing `magic.conditions` and
`item.loot` reference projections, player-vs-custodian identity, expiry terminal
dispatch, container scanning, temporary-item ground/native admission and real
source-removal/hostility/detection consumers. Assertions and admission checks
remain authoritative.

All original failures remain among the 49 owned roots. Representative failures:
`00a0b17d7f78469e94891a932f2ffef9` (missing condition references),
`0fae87cb6c9846b099f20348c4685725` (wrong custody),
`b9be0c8feb5341c68926deea3d28f758` (wrong TIME terminal kind),
`96f9401c1be8442389d01d7cb0060ae7` (missing loot reference),
`37c6932a6d1747f8ac55a03e70f3bebe` (native expiry admission) and
`bdf407bb6f75449ba488046b5638ce28` (false global soul-body uniqueness).
Use the full headless/rendered prefix in the cleanup manifest to locate each.

Fixture failures were corrected separately: pre-publication queries, unsupported
multi-NPC fixture, an opening marker without a visible door, actual female body
assumptions, wrong attack direction, non-detached native expectations and use of
the initial-pool provider after restore. Failed logs/captures remain failed.
Early successful baseline runs with a focus warning are superseded by the
54-assertion rendered baseline, not relabeled as warning-free.

## Provenance, retention and outstanding gates

Configuration/costs/chance/durations/soul strength are explicit project-authored
baseline choices. Stable classic keys and the 29-item creation inventory use
read-only DFU 1.1.1 MIT behavioral evidence; provenance and intentional differences
are recorded in the contribution rows. Baseline soul strength is explicitly 100;
this is not a claim of original value fidelity. No reference, base or external
classic files were changed.

After owned jobs exited and ordinary non-elevated engine/decoder inventory was
empty, exact containment/no-reparse checks guarded deletion of **14 reproducible
shader-cache directories: 89 files / 11,998,664 logical bytes**. All other inputs
and evidence remain in place: **1,602 files / 15,170,102 logical bytes**, excluding
the small separate audit directory. Independent verification checked every
retained SHA-256 and target absence. See
`magic-objects-dev/{cleanup-plan,cleanup,cleanup-verification}.json`. No copied
project/full build/export was made. Allocated/free-space savings were not measured.
Unrelated run roots and real player data were excluded.

Supported scope excludes artifact/automatic equipped Star and general item-origin
magic, exterior entry and separately protected/magical source locks, claimed
QUEST banishment, commerce, unloaded external custody, full crafting and arbitrary
new script/provider capabilities. Pure NPC utility is exercised through actual
owners; an explicit self-target mod alias qualifies competing-caster arbitration,
not autonomous baseline NPC spell selection. Provisional reconstruction tickets
clear on retirement by source inspection and ordinary teardown; injected
post-hydration abort qualification is not claimed.

Comprehensive feature/project checkpoints, broad regression/stress/performance/
platform/corpus sweeps and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**. Full
IMP-033/034/042/058/064, other item actions, milestone and human acceptance remain
open. This bounded delivered subset can be consumed within its documented owner
interfaces; it does not waive its parents' other dependencies or acceptance gates.
