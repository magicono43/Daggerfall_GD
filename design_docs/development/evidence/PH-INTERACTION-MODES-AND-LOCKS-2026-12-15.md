# Privateer's Hold interaction modes and locks · December 15, 2026

Playtest notes 8 and 21, [assignment](../handoffs/PH-INTERACTION-MODES-AND-LOCKS-PROMPT.md).
Limited to the existing PH interactions under [IMP-021](../tasks/IMP-021.md),
[IMP-042](../tasks/IMP-042.md) and [IMP-064](../tasks/IMP-064.md).

## DFU interaction comparison

Static code trace of the local DFU 1.1.1 snapshot, starting in
[PlayerActivate.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerActivate.cs).
No Unity or original-executable run. Numbers in the first column refer to this
file. Ranges in metres use `MeshReader.GlobalScale = 0.025`. **Ray** means the
76.8 m ray with no additional distance test. **Quiet** means no response from
that handler. A matching handler on the same object may still respond.

`Update` (214–452) changes mode on ActionStarted, excludes cursor over large HUD,
guards ready spells, cast fallthrough and click delay, then uses ActionComplete
with cursor or camera. It tests one physics hit in order. The non-person quest
reach failure and missing building directory return from Update. Most handler
returns stop only that check. Touch readiness specifically suppresses the mobile
person and enemy checks. Where distance is checked the usual rejection is
mid-screen “You are too far away...”. Direct and registered custom actions skip
quietly when out of reach. The table assumes no readied cast or prepared effect
except where specified.

| DFU hit and source method | Grab | Talk | Info | Steal | Reach, condition and consequence |
|---|---|---|---|---|---|
| Non-person quest resource · Update 323–338 | Click | Click | Skip click | Click | 3.2 even in Info. TriggerQuestResourceBehaviourClick → DoClick. Does not suppress a separate Direct check. |
| Building face · ActivateBuilding 456 | Quiet | Quiet | Discover, HUD name | Quiet | Ray. Directory lookup. Closed qualifying stores/guilds also give hours popup. |
| Locked exterior building door · ActivateStaticDoor 485 | Locked popup + lock text | Same | Same | Pick | 3.2. Discover. Exterior Open first. Retry at or below failed skill shows difficulty. Fresh pick practices, compares exterior chance strictly greater than roll, records failure or proceeds to entry with success feedback. Lock text uses interior formula. |
| Unlocked exterior entrance · 511–632 | Enter | Enter | Enter | Enter | 3.2. Discovery, possible greeting/shop quality, transition. |
| Inside building / outside dungeon · 633–647 | Transition | Transition | Transition | Transition | 3.2. Exit building or enter dungeon with GPS. |
| Inside dungeon exit · 648–664 | Exit or prompt | Same | Same | Same | 3.2. Small cart and wagon prompt setting offer wagon access or exit. |
| Prepared action door · ActivateActionDoor 682, HandleLockEffect/HandleOpenEffect 1011 | Lock then Open priority | Same | Same | Same | 3.2. First incumbent consumes the branch. Lock reports existing lock or assigns level and can request close. Open below. |
| Closed ordinary lock · 697–702, ToggleDoor → Open | Difficulty | Difficulty | Difficulty | Pick | 3.2. Mid-screen text. Same failed skill is quiet. Genuine pick practices once, popup on failure/success, unlock sound and toggle on success. |
| Held lock ≥20 · same | Magic text | Magic text | Magic text | Failure popup | 3.2. No ordinary pick roll. |
| Stationary unlocked / open action door · same | Toggle | Toggle | Toggle | Toggle | 3.2. Motion with optional cue and authored action. Valid first-use DoorText can defer opening before even testing the lock. |
| Moving action door · same | Quiet | Quiet | Quiet | Quiet | 3.2. Both ToggleDoor and AttemptLockpicking return. Prepared handlers precede them. |
| Direct action · Update 378–383 → DaggerfallAction.Receive | Send Direct | Send Direct | Send Direct | Send Direct | 3.2. Active, enabled, idle chain and Direct/Direct6/MultiTrigger/Collision09. Play normally activates successor before sound and delegate, except input text delays succession. |
| Linked-only action / wrong trigger · same | Quiet | Quiet | Quiet | Quiet | Direct fails None, Door, Attack and pure collision flags. ActivateNext sends ActionObject, bypassing the flag test. |
| PH secret bookcase · RDBLayout, Receive, Play | Trigger | Trigger | Trigger | Trigger | 3.2 on control 00231 (trigger 2, action 30) → linked 00230 (0, rotation 8). Clicking the linked panel alone is quiet. Separate from readable furniture. |
| Random treasure, dropped loot, generic · ActivateLootContainer 865 | Inventory | Inventory | Inventory | Inventory | 3.2. Set remote target and post Inventory. Loot handler reseeds Unity RNG from frame count before type dispatch. |
| Shop shelves · 878 | Trade or steal | Same | Same | Same | 3.2. Restock if due and emit loot event. Open shop → buy window, closed → shelf stealing Inventory. |
| Owned house or qualifying ship container · 900 | Inventory | Inventory | Inventory | Inventory | 3.2. Marks for serialization, skips private prompt. |
| Other house container · 909 | Ask | Ask | Ask | Ask | 3.2. Stock if due. Empty quiet. Otherwise set remote, private property Yes/No, Yes opens Inventory. |
| Corpse with ordinary loot · 925 | Inventory | Inventory | Describe | Inventory | 3.75 except Info at Ray. Info requires entityName, HUD “dead person” for a class, dead + name for a creature. Unnamed quiet. |
| Empty corpse · 942 | Empty HUD | Empty HUD | Describe | Empty HUD | Same distances. Non-Info disables sphere collider if present. |
| Sole arrow stack · 948 | Collect | Collect | Describe | Collect | Same distances. Non-Info transfers all and adds HUD line. |
| Bulletin board · ActivateBulletinBoard 705 | News | News | News | News | 6.4. Message box with location and any news. |
| Static NPC · ActivateStaticNPC 741, StaticNPCClick 1511 | Click | Click | Display name | Click | 6.4 except Info at Ray via PresentNPCInfo HUD. Fade blocks click. Quest click/listener can take precedence over service, guild, merchant or conversation UI. |
| NPC with ShowText or ShowTextWithInput · 743 | Action only | Same | Same | Same | Suppress normal NPC handler even for Info. Earlier Direct must separately qualify at 3.2. |
| Mobile civilian · ActivateMobileNPC 770 | Talk | Talk | Talk | Pickpocket | 6.4 talk. Theft once within 3.2, then quiet. |
| Living enemy class · ActivateMobileEnemy 799 | Describe | Describe | Describe | Pickpocket | Ray for localized name popup with a/an. Theft once at 3.2. |
| Living creature · same | Describe | Describe | Describe | Quiet | Same popup. Steal requires EnemyClass. |
| Ladder · ActivateLaddersAndShelves 843 | Climb | Climb | Climb | Climb | 3.2. ClimbLadder requires building and appropriate marker. Relocate and FixStanding, else quiet. |
| Readable bookshelf · 858 | Read | Read | Read | Read | 3.2. DaggerfallInterior attaches component. ReadBook checks guild/temple library access, denial box or picker → reader. Ladder wins if both. |
| Registered model/flat · Update 427–441 | Callback | Callback | Callback | Callback | Name match through closing bracket. Provider range defaults to 3.2, provider owns response. |
| IPlayerActivable · 442–445 | Activate | Activate | Activate | Activate | Ray, no additional gate here. Component owns response. |
| Bare solid / no hit | Quiet | Quiet | Quiet | Quiet | No second ray to find a target beyond an obstruction. |

`Pickpocket` (1610) tallies skill, checks chance, then shows gold or nothing
valuable on success. Failure gives a popup and civilian crime/guards or enemy
hostility. These branches are evidence for comparison only.

### Door detail

* [DaggerfallActionDoor.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallActionDoor.cs)
  127–222, 255–308 and PlayerActivate 977–1007 lead to
  [Internal_Strings.csv](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/Internal_Strings.csv)
  59–64 and 95–104. Below 30, 30–34 and 35–44 select numbered
  `lockpickChance1`, `2`, `3`. From 45 through 94 use zero-based
  `(chance − 45) / 5` with integer division into the separate multiline
  `lockpickChance` list. At 95+ use index 9, already used from 90. At lock 20+
  use `magicLock` instead. DaggerfallUI.SetMidScreenText (783) defaults to 1.5 s.
  PlayerActivate mode notices share that surface. Pick results use PopupMessage.
* `Utility/RDBLayout.cs` 1175–1176 selects the 16-entry table by raw byte >> 4.
  `Game/Formulas/FormulaHelper.cs` 232–250 uses live skill + 5 × (level − lock),
  clamped to 5–95 for interiors. `Game/Utility/Dice100.cs` 15–23 uses 0..99
  below chance, equivalent to the project's 1..100 inclusive success boundary.
* `Game/WeaponManager.WeaponEnvDamage` 453 can send Attack and separately call
  AttemptBash. DFU plays the optional bash cue, toggles an open door, otherwise
  rolls 20 − lock if not held, even for unlocked doors. Toggle itself guards
  motion. Dungeon castle hostility can follow. COMBAT-006 deliberately uses
  one classified contact, ignores moving doors and skips success draws for
  unlocked, open or held doors.
* [Open.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/Effects/Mysticism/Open.cs)
  StartWaitingForDoor checks spell chance except item sources. TriggerOpenEffect
  compares current level, with the interior Skeleton Key bypass. It reports
  insufficient power, toggles a closed unlocked door, then cancels the effect.
  PH uses paid, captured power, explicit choice and charge consumption only on
  eligible attempts under [MAGIC-027](../MAGIC_OBJECT_UTILITY_CONTRACT.md).
  No new special-item, protected lock or exterior provider is implied.

## Godot behavior by report

### 8 · Mode dispatch

Measured with Godot 4.7.2 on Windows, with the supplied project and pinned
external PH geometry. **Live** below means real application, game owners,
target ray, collision and viewport events injected by a fixture. The stock
title path used Explore and actual walking. **Landing** means a new visit
through a stock Survey control with a convenient position. **Trace** means
source inspection, supplemented where indicated by existing evidence. No
desktop keyboard, focus or human comfort qualification is implied.

| PH state | Grab | Talk | Info | Steal | Evidence and reach in metres |
|---|---|---|---|---|---|
| Closed natural lock | Difficulty | Difficulty | Difficulty | Pick | Landing 00284. 3.2, Info 8. Restricted retry and held text below. |
| Stationary unlocked door | Toggle | Toggle | Quiet | Toggle | Live 00091, Info then Talk. Grab also used in closing 00284. Steal fallback traced. Same distances. |
| Moving door | Busy | Busy | Quiet | Busy | Same. Landing with Open. No queued reversal. |
| One prepared power | Attempt instead of toggle | Same | Read only | Physical mode | 3.2 for use. Landing Open, disabled Talk mod and held cases below. |
| Both prepared | Choose | Choose | Read only | Physical mode | Landing, including cancellation and stale callbacks. |
| Direct PH control | Trigger | Trigger | Quiet | Rejected | Trace and [D1](IMP-042-D1-2026-12-03.md). 3.2, Info 8. Trigger 2 on 00231 can move 00230. No implicit quest click. |
| Linked-only panel | No direct action | Same | Quiet | No direct action | Trace. No activation capability or prepared substitution. |
| Treasure, ordinary container or ground drop | Remove window | Unavailable | Generic, quiet | Unavailable | 3.2. Landing, actual pile 00218, others traced. ITEM verifies the exact remote. Empty non-treasure can use empty feedback. |
| Occupied remains | Remove window | Unavailable | Generic, quiet | Unavailable | 3.75, including Info. Access and current corpse identity required. |
| Empty / eligible arrow-only remains | Empty popup / take fitting quantity + popup | Unavailable | Generic, quiet | Unavailable | Same. No implicit transfer of bound, quest or enchanted stacks. |
| Activated living enemy | Unavailable | Unavailable | Generic, quiet | Unavailable | 6.4, Info 12.8. No disclosed class, creature or personal name provider here. |
| Out of reach / nearer wall | Too far / quiet | Same | Same | Same | First solid wins. Landing with shortened range and controlled nearer obstruction. A stale request cannot bind a new target. |

The PH scope deliberately keeps Info free of gameplay activation. Generic
descriptions, busy and unavailable diagnostics stay off in the stock HUD.
A permitted description can be enabled by a HUD author without authorizing
contents, names or another action. No new dialogue, crime, pickpocket, LAW,
quest, shop, exterior discovery/transition, board, ladder, book or general
custom callback provider. The controlled private/trade routes in the
[retrieval contract](../WORLD_RETRIEVAL_CONTRACT.md) do not establish those
integrations. This differs from DFU even where its Info would open a window,
trigger an action or spend a readied effect.

SessionShell delivers fresh mode presses to MOVE. InteractionTargets binds
the current areas to their owners. WorldInteraction compares the nearest
area with the nearest solid on the same 32 m aim, then applies the narrower
profile reach and sight tests. The order is 1 Steal,
2 Grab, 3 Info, 4 Talk. Right bracket advances in that order and left bracket
reverses it. Repeated current mode stays quiet. A left press held in Steal,
switched to Info and released twice made one inspection, zero picks. Opening
Inventory while held cancelled it. From Explore, walked to 00091 and checked
quiet unlocked Info, then held through a change to Talk and released twice.
One motion completed and the old target failed validation. At 00218, no
unexpected window or ITEM change on Info, Talk or Steal, then Grab bound the
actual stock remote. MOVE resolves a fresh release, compares binding, visit,
revision, sight and access, then dispatches to LOC or ITEM. No scan was added.

### 21 · Missing feedback

Before any pick or spell, same view and source door, the baseline returned
`mechanism.described` for both locked toggles. The HUD correctly filtered
that key. Grab was blank. Talk left “Interaction mode: Talk.” visible.
Only Info became `mechanism.lock_info` and displayed “The door is locked.
This lock is very difficult.” LOC now identifies the actual operation with
`locked` or `lock_info`. MOVE forwards it without a second projection.
The HUD notice owner routes those keys to the shared 1.5 s announcement.
New interaction announcements supersede the old one. Repetition left no
waiting notices. Steal pick results use the separate routine popup.

Grab, Talk and Info all read **“This lock has nothing to fear from you...”**
at the measured 5%. Verified the lower and upper end of every resolved
band, including 95. No duplicate prefix, roll, practice, lock revision,
motion or prepared charge change from repeated inspection. The response
for a restricted retry explicitly says to improve Lockpicking. Stock hides
percentages. The threshold list and held/success/failure wording use the
local DFU 1.1.1 MIT resources identified above. Retry and spell messages
are project text. See [profile](../../../main_project/content/loc/mechanism_profiles.json).

**Cost check.** Same survey, zero material, 60 fps cap, 12 idle physics
frames then three fresh Grab releases, measured at the HUD canvas draw
signal and submitted notices. Both modes went from 0/0 idle and 0/0 active
to **0/0 idle and 1/3 active**. The visible repeated text reused the draw.
These are event counts, not frame timings. A lock description walks at most
16 validated labels (13 stock) once per inspection. No new frame callback,
target index rebuild, ongoing timer, or request history. No domain, file or
record inventory change. No startup timing or broad performance claim.

### 21 · Opening the source lock

The launcher checked each source in the PH geometry manifest against the
installed classic files and held them read-only. On fresh visits the landing
was (11.2, 20.109, −41.6), aiming at centre (12.725, 20.325, −41.6), ray
contact 1.5213 m. **placement-00001/record-00284**, model 55005, raw 16
(0x10) → high nibble 1 → lookup[1] = 2. The shipped layout has no override.
Corrections require both matching model and raw byte. D1's installed lock 3,
1.4 s and exact chance with later loose lock 2 and 1.3 s are separate fixtures.
Here stock uses 1.5 s, level 1, live skill 10, no extra modifiers, one
practice and hidden percentage. Separate fresh states, unless specified.

| Operation | Starting lock → result | Delivery and actual motion |
|---|---|---|
| Steal, initial failure | 2 → 2, failed skill 10 | One percentile, practice 0 → 1. No motion. Same-skill retry spends neither, also after cold restore. |
| Controlled improvement on that visit | 2 → 2, failed skill 11 | Changed only live CHAR skill after saving. One new attempt, chance 6%, practice 1 → 2. No motion. |
| Steal, controlled roll 5 | 2 → 0 | One percentile, practice 0 → 1. Open requested, endpoint nonblocking, walked through and back. |
| Unarmed, roll 19 | 2 → 2 | One draw, failure, stationary. Further eligible swing took one new draw and opened from the original 2. Walked through. |
| Equipped, roll 18 | 2 → 0 | One draw, first impact succeeded. Motion reached nonblocking open, walked through. |
| During opening, then open, then closed unlocked | 0 → 0 | Busy, no queued reversal. Subsequent impacts closed then opened. No success draws. |
| Controlled real Lock at power 20 on reclosed picked door | 0 → 20 | Held message. Steal and a real swing kept 20, no pick practice, success roll or motion. |
| Open at power 1 | 2 → 2 | Paid 5 magicka, 25 → 20. Insufficient power consumed one charge. No motion or fallback. |
| Open at controlled power 2 | 2 → 0 | Paid 5, 25 → 20. One charge. Opening requested, then settled with layer 0. Actual capsule reached x = 13.56 beyond the door. |

RULE-009 derives both inspection and pick from `loc.lockpick-raw` and
`loc.lockpick-chance`. **clamp(10 + 5 × (1 − 2), 5, 95) = 5%**.
Only an admitted pick draws. A failed skill is a LOC visit fact, retained
across the same visit's supported native restore. A higher current skill
allows another try. LOC retains the assigned pick only through CHAR practice
delivery. Settled state restores without replay. The reader loaded generation
2 of slot 1 in a separate process, including Steal and practice 1.

The stock interior bash chance is **clamp(20 − 2, 0, 100) = 18%**.
A first-swing success is plausible. No balance change proposed. B Inventory
equipped the existing steel right-hand item through stock controls for the
armed case. X and the right-button gesture led through player COMBAT →
PhysicalSettlement.player_contact / _player_mechanism → LOC.bash. One 11-unit
CHAR fatigue debit and one environment event per committed swing. The
controlled lost acknowledgement, changed target and repeated identical
impact checks rejected substitution, reused the assigned result without a
second draw, then released pending delivery. LOC still requires original
binding and ordinary eligibility. Wrong-trigger surfaces return before RNG
(trace). The tested runtime strength ≥20 previously reached the physical
player paths despite the existing source and NPC exclusion. Held eligibility
now agrees. No new provider for protected source doors.

F opened the ordinary spellbook. The fixture highlighted the shipped
`starter-open` grant and called the stock ready control. Deterministic initial
material selected successful paid preparation. It did not grant a spell or
set a charge directly. Power 2 and 20 used a transient controlled level in
the running visit. Fresh entry is level 1. No such character was persisted.
Info and a nearer blocker preserved preparation. An extra mouse release
neither charged nor toggled. A paid recast during opening remained prepared
after a busy hit. With both Open and Lock prepared the real choice was
cancelled, reopened, rejected the prior token and rejected a newly obstructed
target with both charges intact. No expiry, motion scheduler, crushing,
settlement, or schema change. The mechanism fingerprint includes the full
profile, so pre-change saves can be incompatible. No migration was added.

## Mod support review after the initial fixes

The real selected package `interaction.fixture` 1.0.0 and separate
`Overrides` files used the ordinary discovery and validation path. No script
or native permission added. All keys below are existing record identities.

| Resolved owner and extension point | Review outcome |
|---|---|
| `move.interactions:profiles` ordinary / npc-visible → MOVE + HUD | Separate mode labels, permitted descriptions, normal and Info reach. Package Info label “Examine”, allowed pile text “A weathered cache.” via enabled route. Grab at the same aim was out of range at 0.5 m. Stock generic descriptions stay off. |
| `loc.mechanisms:layouts` privateers-hold → DATA plan + LOC | Package lock 9, later loose 10 won at the same 55005/raw 16 binding. No change to original bytes, model or stable placement. Mismatched inputs still fail before applying corrections. |
| `loc.mechanisms:profiles` ordinary → LOC + RULE | Package pick offset +65 gave 10 + 5 × (1 − 10) + 65 = 30. Loose labels won. The installed exact flag remained. “The tumblers resist your touch. A steadier hand might have better luck. (30%)” fit in two of two lines at 1152 × 648. Package bash offset 25 yielded 15% at lock 10, stock would give 10%. Controlled 15 succeeded on one draw from 10. |
| `ui.hud:profiles` minimal → HudNotices + GameplayHUD | The semantic key governs the route, independently of localized text. Installed description announcement appeared. Checked before/after, Open and long-label captures visually. Existing mod replacements of the entire routes map must include wanted new keys. Unlisted keys stay off. |
| `magic.objects:profiles` open → MAGIC + LOC | Captured level, replacement on recast, package two charges. Real stock preparation. Disabled Talk originally spent one, confirmed in failed mod run f287aea5. Fixed MOVE to consult the resolved LOC toggle mapping before offering MAGIC. Now both remain, Grab spends one and shows “The tumblers hold fast.” C cancels. No change to power calculation or permission checks. |

`data.nonmagical-mechanisms-v1`, `data.world-interaction-v1`,
`data.hud-profiles-v1` and `data.magic-objects-v1` remain the package
capabilities. DATA retains field attribution and validates whole nested groups.
The optional `lock_text` group has eight bounded, nonblank messages. Profiles
omitting it retain compatibility defaults. Explicit difficulty messages start at
zero and increase. No language-specific prefix is added to a mod's message.
A 256-character validation bound does not guarantee two-line fit for every
language, scale or override.

Installed invalid Info = inspect stopped publication before the menu.
The issue named `interaction.fixture`, `move.json`,
`move.interactions:profiles#ordinary`, “Four explicit mappings with pure Info
required.” Separate direct validator negatives covered Info = pick, blank
response, duplicate threshold, inverted pick bounds, fractional bash, short
lookup and zero Open charges. Checked acceptance of an older complete profile
without the new group. No unrelated installer, runtime or hot-reload claim.

## Focused verification ledger

Windows, base `848daf6ea6e73ad06e97955052c221121b30ab61` plus working
changes. Godot 4.7.2 stable official ed1daf0bf, console SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Rendered D3D12 Forward+ on Intel UHD Graphics 630. Each PH run records
source hashes, fixture, stage, process exit and assertions. Source material
is 32 zero bytes except deterministic little-endian prefixes selected offline
by the cases, with remaining bytes zero. Pick/edges 31010000, Open 0c000000,
unarmed b5200000, armed 4d020000, mod 97040000. See the actual observations
for the overrides to the launcher's default seed description. No live RNG
rewind. Movement, casts and attacks use the game clock and real owners.

The selected passing runs contain **342 headless and 338 rendered assertions**.
The two modes intentionally cover many of the same behaviors. From the
repository root, use
`& ./main_project/tools/review_ph_hud.ps1 -Mode headless -Stage locks-feedback`
or the other selectors below. Use `-Mode rendered` separately.
Feedback launches its own cold reader. The
last row uses `& ./main_project/tools/review_world_retrieval.ps1 -Feedback`
with and without `-Headless`. Counts are independent passing assertions
per course. IDs complete the exact local paths
`main_project/tests/.runs/ph-hud-{headless|rendered}-<id>` or
`main_project/tests/.runs/world-retrieval-<id>`.

| Selector | Headless / rendered | Headless ID | Rendered ID |
|---|---|---|---|
| locks-modes | 25 / 25 | `e2479901b27040ed81bca71cd973dd2e` | `3cf6b574fdc94b78af08bff83cffcd4c` |
| locks-feedback + locks-reader | 77 + 13 / 79 + 14 | `29dfd0780d5f439ab1cfa7fdce9f2a92` | `b451eebb7fc340a4a0289c0c8f8c2845` |
| locks-physical | 28 / 28 | `5062f596191f441aae6393fb35c7d9d5` | `055d6c32229f4ad39fc634586ba3cfdf` |
| locks-bash | 46 / 46 | `00af3c5157f143efaa021a0f572ed67d` | `00face19cb1444bcb9e6c4eb066fb004` |
| locks-edges | 31 / 31 | `4b4fbca65df44cb1b0135a5235e8df48` | `cc25773b9c624fca8b96000c71d82f74` |
| locks-open | 54 / 56 | `c3b3e666d4b84605a145c21f3b650cfc` | `3ad4bc1ac5024d58a417bf9c31e5d925` |
| locks-mod | 28 / 29 | `c70aabb2850b43d4972af850a9543d86` | `d2c85ec7975f4484b8dd37bd7db3e817` |
| locks-invalid | 10 / — | `a85f548de41b47eeb78ec423ac159686` | No graphics dependency |
| Retrieval -Feedback | 30 / 30 | `397034110eac4a5091db610b2cdfa429` | `5dc6aaabf6e14bc288b1e488c3e94b9e` |

Controlled retrieval used a real living NPC, real death and corpse, ITEM,
capacity and activation input with controlled absent collaborators. It
verified pure living and corpse Info, partial weighted-arrow transfer, exact
quantities, no inventory fallback, empty target retention, distinct notice
keys and no reroll. These checks cover the owner results and routing policy.
There was no separate visual inspection of corpse popups. Fixed the inherited
test-only flight mapping and required QUEST rest guard in this retrieval
fixture. No production NPC, rest or loot change.

Headless modes, feedback, bash and Open predate the disabled-Talk repair.
Stock Grab/Talk still map to toggle, Steal and Info still cannot spend
preparation. Their tested behavior is unchanged. Rechecked the specific
disabled-mode regression in both modes and ran the rendered courses with
the repair. The later input gate wait changes only setup. The additional
pick walk and moving-strike instrumentation were rerun in both modes.
For a moving leaf there is no bash cue. A counter spanning the entire
swing initially included unrelated combat activity. The short case now
denies LOC its random lease for that impact and requires busy with no cue.
For eligible hits, the counter spans the synchronous bash cue through
environment delivery. Earlier successful bash and mod counts measure
that same interval. [D1](IMP-042-D1-2026-12-03.md) supplies historical
direct/linked and obstruction context. [MAGIC](MAGIC-OBJECTS-2026-12-10.md)
covers the earlier spell-locked fixture with extended reach. Neither was
rerun as a broad course or substituted for the natural-lock tests.

Baseline reproductions, setup failures, earlier iterations and superseded
runs are listed separately below. The blank Grab and old Info captures are
in 9933b0c0. Compare `lock-grab.png` and `lock-info.png` in b451eebb,
`review-lock.png` in d2c85ec7 and `open-1.png` / `open-2.png` in 3ad4bc1a.
Initial failures included a blocked input gate, JSON numeric type mismatch,
recast chance, swing timing and shared counters, two fixture parse faults
and stale retrieval prerequisites. Stopped only the stalled fixture child.
One headless Open process (d42fd211) exited abnormally after assertions.
Its cause was not established. The fixture restores its entropy provider
after use. Clean independent reruns passed. The abnormal exit is excluded.
The launcher tolerates the known sandbox root certificate store diagnostic.

```text
ph-hud-headless-31a74f8beb624d768b852f39fb468adb
ph-hud-rendered-07ababd55d6b4ad78207c0e919d4d716
ph-hud-rendered-9933b0c0747d4bfea7d471791b199edc
ph-hud-headless-a2091537ca294171b923eec4c0252662
ph-hud-headless-b608eb1a99164b3ba0c37276210da970
ph-hud-headless-51fd9e9ec46b474294d705ab4de3556a
ph-hud-headless-d42fd21125254feda86d6c2e7d584d92
ph-hud-headless-40108cd77b4a4f17a920e8b4a778d1cc
ph-hud-headless-8cec7dd184004a9aafee91f18b40a118
ph-hud-headless-f287aea584bf4a39a33bbac02f77d4d3
ph-hud-headless-98abb85970cb4b24a4c0360a9ec1a6b9
ph-hud-headless-73b1e032f4dd410a895536af7ad4e69d
ph-hud-rendered-1b7df3e5e3064070ba2017eb8a76342d
ph-hud-rendered-59e0e040fde04572889c64368c5efede
ph-hud-rendered-ddf4acf96c644a2c8bf998c432554d3b
world-retrieval-be43c9d0095d4e7bafcf3e4c4f4553dd
world-retrieval-ad342ea6c78b4073b8fc3644b74403a5
world-retrieval-13d9577de1bf4517924e91bb162fe6ca
```

All 35 exact inactive roots above were compacted after process exit, with
containment and reparse checks. Preserved 344 non-cache entries in locally
verified recoverable archives. Remaining 367 files include nine PNGs,
receipts, fixtures and logs, 4,247,940 logical bytes in total. No copied
build, remaining disposable subtree or historical storage sweep. No changes
to player settings, active mods, saves, external data or reference material.

## Human retest and limits

1. In a fresh session use **Survey: Physical lock — review landing**. Face
   the wood door with bars. Use 2, 3 and 4 in turn and release left mouse
   after each. Each should show the same difficulty at skill 10. Hold the
   button in 1, switch to 3, release. It should still only inspect.
2. Try 1 and release again. A failed pick gives a retry restriction until
   skill improves. Use separate fresh visits for physical strikes and Open.
   One lucky first hit is possible. In F choose Open, ready it and check
   preparation. With 3 inspect, then with 2 activate. At level 1 expect
   insufficient power. At power 2 expect opening, then walk through.
3. From **Explore Privateer's Hold**, approach the cave door. Info should
   leave it still and quiet. Talk can open it. At a treasure pile Grab
   should open Remove. Info should leave the inventory closed.

The comparison links, modified Markdown links, whitespace, JSON routes and
all 13 band strings plus held and both pick results were checked locally
against the working tree and the read-only CSV.

No new parent or milestone acceptance. Comprehensive feature and integration
checkpoints, broad regression, performance and platform sweeps, Windows debug
and release export builds and qualification, and formal acceptance remain
**deferred awaiting separate explicit user instruction and authorization**.
