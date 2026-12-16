# Privateer's Hold contextual interactions · December 16, 2026

[MOVE-019-D10](../../design/GAMEPLAY_DECISIONS.md#move-019-interview-decisions)
records the user's updated Info rule. It supersedes the quiet unlocked-door,
ordinary loot and Direct-control expectations in the December 15 handoff.
The [full DFU matrix and lock investigation](PH-INTERACTION-MODES-AND-LOCKS-2026-12-15.md#dfu-interaction-comparison)
remain the companion trace, including static and mobile civilians, quest
resources, private and shop containers, buildings, ladders, readable shelves,
bulletin boards and custom activations. The Godot observations there predate
this change. The table below replaces those rows for supported dungeon hits.

## 8 · What a fresh release does

The columns describe the stock Godot result. The final column gives the
corresponding DFU path and differences. DFU evidence comes from reading
the supplied 1.1.1 source. Godot evidence uses the Windows checks below.
The DFU method and line references are in
[PlayerActivate.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerActivate.cs).
Distances are metres. A description is a top popup, a lock assessment or
distance warning appears mid-screen, and ordinary motion has no popup.

| Target | Grab | Talk | Info | Steal | Reach, effects and DFU comparison |
|---|---|---|---|---|---|
| Living enemy | Type | Type | Type | Quiet | ActivateMobileEnemy 799–841. Sight ray. DFU also allows one eligible class pickpocket at 3.2. No theft provider here. |
| Named monster corpse | Loot | Loot | Dead type | Loot | ActivateLootContainer 925–960. Loot within 3.75 opens Remove for that body. Info at sight range leaves contents alone. |
| Class corpse | Loot | Loot | Dead person | Loot | Same method. Class identity selects anonymous text even if the living type was named. |
| Only eligible arrows | Collect | Collect | Describe | Collect | Same distances. DFU takes its single arrow stack. ITEM checks eligibility and capacity, reports partial/full and can leave a remainder. |
| Empty, still responsive | Empty once | Empty once | Describe again | Empty once | Lines 942–969. A loot attempt at 3.75 reports no treasure and retires both ordinary responses. |
| Dismissed empty body | Quiet | Quiet | Quiet | Quiet | DFU disables a sphere collider if present. Here the current empty death stays addressable for custody, quest owners and future contents. |
| Ordinary treasure or player drop | Open | Open | Open | Open | ActivateLootContainer 865–960. At 3.2 open that pile in Remove. No implicit transfer. Only public WORLD piles qualify for Info. |
| Unlocked stationary door | Toggle | Toggle | Toggle | Toggle | ActivateActionDoor 682–702 and ToggleDoor. Within 3.2, open or close once. |
| Ordinary lock | Assess | Assess | Assess | Pick | Same door path, within 3.2. Current skill and eligibility determine text. Only a permitted attempt draws and practices. |
| Held or restricted lock | Explain | Explain | Explain | Explain | Current restriction wins. See companion comparison for DFU's silent retry, key and magic branches. |
| Prepared Open or Lock | Use | Use | Normal door response | Physical mode | DFU tries prepared effects before mode dispatch. Here only an admitted Grab/Talk toggle can use one. Two prepared powers retain the choice prompt. |
| Direct control | Trigger | Trigger | Trigger | Trigger | Update 378–383 → DaggerfallAction.Receive. 3.2, accepted Direct triggers 2/6/7/9, follow validated links. |
| Linked-only surface or busy chain | No motion request | Same | Same | Same | Receive/Play. No direct start on a linked-only target. No queued reversal while busy. |
| Out of reach or nearer wall | Too far or quiet | Same | Same | Same | Update 311–445. A wall wins. No second target. DFU and stock MOVE now use 3072 classic units (76.8 m) for enemy and corpse descriptions. See the range follow-up below. |

### Why descriptions appeared to be missing

* DFU applies several component checks to one hit. Its non-person quest
  guard (323–338) excludes Info independently of Direct actions. MOVE
  resolves the nearest solid or query area at release and revalidates the
  binding, visit, pose and sight. Info skips quest activation and replacement
  routes. A private, shop, required quest or denied access cannot inherit
  the public pile shortcut. Existing explicit spell arbitration stays separate.
* The previous NPC profile provided only a generic Info description and
  the HUD filtered it. DFU calls TextManager.GetLocalizedEnemyName, selects
  a/an by first letter and uses PopupMessage. EnemyDeath.CompleteDeath and
  GameObjectHelper.CreateLootableCorpseMarker / CreateLootContainer retain
  the enemy type and class flag. Corpse Info uses AddHUDText. Both paths
  reach PopupText. There is no consumed-Info bit.
* DaggerfallInventoryWindow (718–725) calls GameObjectHelper.RemoveLootContainer
  (852) when the last item leaves. It removes only random treasure or drops.
  Taking arrows also returns before the empty check can run again. The next
  non-Info click on empty remains gives the one-time response. SerializableLootContainer
  saves the name and class flag. Its record does not specify a disabled collider.
  Here we deliberately preserve dismissal for the same saved empty death.
* ChangeInteractionMode (1394–1423) ignores reselecting a mode. Keys 1–4
  resolve steal, grab, info and dialogue. The fourth internal mode stays
  `talk`. The mid-screen template is “Interaction is now in {mode} mode.”
  The English strings come from the supplied
  [Internal_Strings.csv](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/Internal_Strings.csv)
  lines 22–28 and 47–51. DaggerfallUI.SetMidScreenText (783) and
  DaggerfallHUD (25, 175, 353) use a centered label at 146/200 and a 1.5 s
  default. Stock HUD retains the matching anchor and duration. DFU's
  LargeHUD adjustment is outside this view. Enemy labels follow
  TextManager.GetLocalizedEnemyName (430), direct list index below 128
  and 43 + ID − 128 for classes. The nine records cover Rat (two),
  Giant Bat, Orc, Skeletal Warrior, Thief, Archer, Imp and Orc Shaman.
  See the [MIT notice](../../../main_project/content/npc/DFU_LICENSE.txt).

## 21 · Locks and opening

The source is placement 00001, record 00284, model 55005. Raw 16 gives
index 1 and lock **2**. At level 1 with skill 10, the pick chance is
**5%**. Grab, Talk and Info all show “This lock has nothing to fear from you...”
without rolling, practicing, moving or spending a charge. Steal's same-skill
restriction and practice survive native reload. See the companion report
for difficulty boundaries, exact percentages and current spell/held feedback.

The prior [opening observations](PH-INTERACTION-MODES-AND-LOCKS-2026-12-15.md#21--opening-the-source-lock)
still apply to the unchanged pick, combat and prepared power algorithms.
The stock bash chance is **18%** on every eligible attempt. Controlled 18
opened, 19 failed, with no cumulative weakening. Open at power 1 consumed
one paid charge and left 2. Controlled power 2 opened it. Neither case fell
through to a second toggle. This pass checks the changed Info path even
with Open ready on the unlocked cave door. Balance, source lock lookup,
RNG, combat and power calculation remain unchanged.

## Mod support review and owner boundaries

The earlier hard restrictions on NPC descriptions, Info and Direct controls
prevented profiles from expressing these interactions. The current adapters
retain stable record IDs and shallow field replacement. Use complete nested
groups when patching a field. No unrestricted action or new script capability
was added.

| Resolved input | Consumer and checks |
|---|---|
| NPC archetype `public_name` | NPC projects the current living type or retained death type by session and actor. No sprite, identity string or inventory name fallback. A controlled installed Archer record exercises a/an and class anonymity. Missing names retain generic disclosure. |
| `move.interactions` ordinary / npc-visible | MOVE reads `sight`, modes, reach, labels and feedback. Optional `empty_body` falls back to `empty` for older complete feedback groups. Keeps empty-container language separate. Legacy `describe` remains available. Descriptive reach cannot extend a physical action. |
| `loc.mechanisms` ordinary / privateers-hold | `toggle_unlocked` permits the unlocked Info action. Legacy `info` keeps inspection. Missing `direct_modes` retains Grab/Talk. Neither can grant linked-only activation. Installed pick and bash fields survive later loose label and guarded model 55005/raw 16 lock overrides. |
| `ui.hud` minimal and `magic.objects` open | UI renders the chosen mode template, enemy/body routes and lock text. The permission to display a description grants no access. Installed two-charge Open is preserved by disabled Talk. Grab uses one charge on insufficient power. |

The installed `interaction.fixture` package and later loose files resolve to
lock 10, exact 30%, the longer two-sentence loose message, and a successful
roll 15 under the tuned bash offset 25. The mod's Examine label and
“A weathered cache.” are visible without a window. Its shortened 0.5 m Grab
reach yields “You are too far away...” at the same source. An invalid
`modes.info = inspect` fails composition with package and field attribution.
Direct validator checks include duplicate Direct modes, unsafe door Info,
missing name placeholder, multiline public name, NPC loot, legacy profiles,
invalid lock thresholds, pick, bash, lookup, wording and Open charges.
These edits did not change the publisher, source guard matching, immutable
content lock or mod execution permissions.

The [retrieval contract](../WORLD_RETRIEVAL_CONTRACT.md) describes custody,
providers and release. One optional flag in the existing corpse presentation
records the present empty state. It clears on a content change or retirement
of that death. Native capture includes the flag and restore emits no prior
click. NPC and LOC definitions are fingerprinted. Older content saves may
be incompatible. No migration or completed activation journal was introduced.
MOVE holds a mode, current press and bounded in-flight access as before.
HUD notices expire or are superseded. A scoped sequence distinguishes fresh
enemy/body rows even when two labels match.

**Cost and behavior.** On the same 00284 landing with a 60 fps cap the
December 15 reference recorded zero canvas draws and zero HUD submissions
in 12 idle frames, then one draw and three submissions for three Grab
releases. Both working runs matched both counts. The new description
path uses current NPC and corpse indexes on release. Existing area/solid
rays, frame synchronization and content record counts are unchanged.
Ordinary Info actions pay the normal owner validation and sight checks.
No startup timing, stress or worst-case latency claim.

## Focused verification

Windows, Godot 4.7.2 stable ed1daf0bf, base `a2aa590` plus working changes.
Rendered runs use D3D12 Forward+ on Intel UHD Graphics 630. The launchers
record runtime hashes against the disposable fixtures and the installed
classic files stay read-only. The stock clock and zero seed use the existing
PH setup. The lock selectors retain the deterministic material prefixes in
the companion report. The controlled retrieval course uses its own approved
player, class and weight fixtures. The DFU comparison is static source
analysis. All play below uses Godot's input and owner interfaces.

* `subjects` walks from Explore to the actual cave rat. The population
  fixture uses fixed ticks and explicitly delivers each viewport edge.
  It holds the actor still between mode observations. Grab, Info and Talk
  identify enemy-18 at 0.877 m. Steal has no fallback. The same actor's
  empty remains at 1.121 m give two separate “You see a dead Rat.” rows,
  then one “The body has no treasure.” on Grab. All four modes submit
  zero further click notices before and after an independent process load.
  The three rendered captures show the top text and the separate mode line.
* The controlled Archer exercises “You see an Archer.”, anonymous corpse
  text, partial capacity, last-arrow text, another successful Info after the
  last transfer and silence only after an empty attempt. It establishes the
  class path without depending on an Archer spawning in that Explore run.
* `interaction` walks to 00091 and toggles it twice with Info.
  `locks-modes` reaches 00091 at 1.415 m with Open prepared, opens without
  spending it, cancels the power and closes by switching to Talk while held.
  A second release cannot repeat it. A real four-coin drop binds its original
  remote through Info. Survey treasure 00218 opens in Remove in all four
  modes with unchanged contents. Info and Steal operate control 00231
  and its linked panel 00230. The lift probe boards from the upper hall,
  triggers 00301 by Info, checks indirect 00304 and busy input with no
  queued reversal. Neither Survey route is an ordinary start.
* `locks-feedback` exercises all four keys, both cycles, repeated selection,
  switching during a hold, modal cancellation, current lock responses, an
  obstructing solid, stale input, retry and cold load. `locks-mod` and
  `locks-invalid` cover the publication and consumer cases above.
* Two early setup failures were excluded. Stopped physics queued the rat
  clicks until explicit delivery was added. A pile dropped underfoot needed
  a short step back for the actual pile to be under the reticle. The fixed
  checks require those target identities before asserting a response.

### Run ledger

**350 headless and 351 rendered passing assertions** in the initial
runs before the descriptive range extension. Many assertions cover the same behavior in both configurations.
These totals exclude superseded and failed setup runs. The headless
engine's root certificate store diagnostic was present. No network operation
is part of these local checks. Rendered captures reviewed include live-rat,
rat-body, empty-body, mode-dialogue, lock-grab and review-lock (two lines
out of two, including the percentage).

Use `main_project/tools/review_ph_hud.ps1 -Mode headless -Stage subjects`
or the HUD stage in the first column. Repeat with `-Mode rendered`. The lift
row uses `verify_ph_lift.ps1 -Mode headless -Focus interaction` or rendered.
Retrieval uses `review_world_retrieval.ps1 -Feedback` with and without
`-Headless`. Suffixes complete the local roots under `main_project/tests`
in `.runs/ph-hud-{mode}-`, `.checks/ph-lift-{mode}-` and
`.runs/world-retrieval-` respectively.

| Focus | Headless / rendered | Headless suffix | Rendered suffix |
|---|---|---|---|
| subjects + cold reader | 51+19 / 54+20 | `9873cca727f24178a0ec519955a65ff0` | `eadbd108cdd548379f8fae535067ccb4` |
| locks-feedback + cold reader | 81+13 / 84+14 | `e70dd4e866d0408d85ca7ef0abe054e4` | `baf1bc02d5534c8f9bdbc2b8d98738e5` |
| locks-modes | 48 / 48 | `0ffb41dbb7cf4254a3e00a00cb364156` | `293d1ddfbe4e48f699895f95f9fb3427` |
| interaction | 28 / 33 | `cbc25d0ae97443c9b1929a92df702d9e` | `7789858c4ffd401cbb13c077f0454a41` |
| locks-mod | 29 / 30 | `77aebab2c83841ba98f72924d7af36e1` | `d5532c917b4042b8b261b558701fa76b` |
| locks-invalid | 15 / schema only | `a524a6308fc14ddab2ffc0e138031c81` | — |
| lift interaction | 32 / 34 | `c78a9e0ec5664d7ba482c4c4ff9ba2ee` | `1de3f7c8e8ac4c48bae8ff058ed0f4c1` |
| retrieval feedback | 34 / 34 | `8f91739fd9db412b934bfd51e9bd005a` | `250f5dc8c0fa497f943bcbbd9002f795` |

The 21 exact run roots retained 5,671,890 logical bytes, including 15
captures, process records, logs, reports and verified input archives.
The six earlier roots outside the table were headless HUD
`a5976552afd049038549049cbe83eacd` (initial validation),
`06fbaa407b7249669a433f74ebbec3ec` and
`44a022fc55f44b87be2a1dd177a7b90a` (the two setup failures),
`a9a8c2edf069439c885908baab9b8488` and
`34c0bbd809294b8aba6e5b0fc03c1940` (initial passes), and retrieval
`e459a0001717486a8a5b4b16f5f273f7` (initial pass).
The separate parse log is under `.checks/ph-context-20261216-081404`.
No historical storage was compacted.

## Descriptive range follow-up

The user subsequently requested DFU's full sight range. In
[MeshReader.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/MeshReader.cs)
line 58, GlobalScale is 0.025. PlayerActivate lines 75 and 313 use a
3072-unit ray. ActivateMobileEnemy (799) and corpse Info (927) apply no
shorter descriptive limit. The 3.75 m corpse check comes after the Info
return. Our earlier 32 m cutoff came from MOVE's first ray and DATA's
validation. No Godot limitation required it.

Stock `npc-visible.info_reach.npc` and `ordinary.info_reach.corpse` now
both specify 76.8 m. The former covers Grab, Talk and Info, the latter
only Info. No physical value changed. See the
[mod example and bounds](../WORLD_RETRIEVAL_CONTRACT.md) for complete
nested group patches. The 1024 m validation ceiling on descriptive fields
is a project guard for modded physics queries. It is separate from stock
range and does not extend visibility or load distant actors.

**Cost check.** DATA makes one pass over the winning interaction profiles
at candidate completion, two stock records and three in the controlled
course. It retains one maximum for that candidate ticket. MOVE takes one
small published index read on activation. The initial hit still uses two
rays (solid and area) and no idle scans. Their stock extent grows from 32
to 76.8 m. The per-target reach and sight checks still apply, including
when revalidating an earlier hit. Longer casts may encounter more geometry.
No timing or large-world scaling claim. No new records, domains, recurring
jobs or native state.

**Controlled reach checks.** A controlled eye position, a real enemy
capsule and its own corpse area isolate the metre boundary without finding
a 77 m corridor in PH. The pre-change run `616c6c0c81174d5dbaf99a8ff75d4f31`
reported 32 for both profiles and missed both targets at 76.78 m. With
the change, measured enemy/body hits were 76.781/76.780 m in both modes
of verification. The test checks 2 cm inside and outside each limit, a
nearer solid at 34 m, stale hit rejection and all three loot modes at
3.77 m with no quest attempt or window. The subsequent close retrieval
still works. A package set 84/41 m and a loose override won only the
living range at 88 m. Hits at 87.980/40.980 m succeeded. At 41.02 m
the same corpse was too far even though the ray reached 88 m.

The range follow-up passed **166 headless and 166 rendered assertions** on
the same Windows/Godot base with the updated sources. These totals exclude
the pre-change reproduction. The first two rows use the retrieval launcher
above with and without `-Headless`. The third uses the PH HUD launcher and
checks actual door, treasure, drop and Direct control inputs. The long
distances were exercised in the controlled course only.

| Selector | Each mode | Headless suffix | Rendered suffix |
|---|---|---|---|
| `-Feedback` | 58 | `6d91a0b46df94a8eaa0ae3559b50989a` | `76e662a2fb2e41deaff9c25014d08dcf` |
| `-Feedback -RangeMod` | 60 | `450264ea696549d19492abe6fd7a6194` | `cd12dac4412b43aa9b5c617919a6cb97` |
| `locks-modes` | 48 | `7b22d84fd7674f26bce589add48eff02` | `c90fb4210de647e48bece6faf147af50` |

The seven follow-up roots retain 472,873 logical bytes of reports,
logs and verified archives. The parse log is under
`.checks/ph-range-20261216-085430`. Older evidence remains untouched.

### Human retest

1. Start a fresh Explore Privateer's Hold session. Aim at the first living
   rat. Try 2, 3 and 4 with separate left-button releases. Check the top
   type description and the three centered mode labels. Brackets cycle.
2. On its remains, click twice in Info. Use Grab on the empty body, then
   alternate Info and Grab. The prior lines can still scroll away, but no
   new line should be added. Taking the last item alone leaves Info available.
3. In Info, try the nearby unlocked cave door from close range, then a
   treasure pile or some dropped coins. Check for one door motion and the
   correct remote in Remove. At the locked landing, compare Grab, Info and
   Talk before a pick. With Open prepared, Info should leave it ready.

No new content provider for civilian dialogue, theft, exterior buildings,
boards, private/shop transactions or quest execution. Existing targeted
checks do not qualify the broader population, lift traversal, combat, SAVE,
mod or platform suites. Comprehensive checkpoints, broad regressions,
Windows exports and formal acceptance remain deferred pending separate
explicit user authorization.
