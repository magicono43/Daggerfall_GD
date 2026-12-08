# Weapon-specific unsheathe audio — December 8, 2026

User playtesting reported that drawing weapons lacked DFU's weapon-specific sound
and explicitly authorized the repair. Started **18:35:56 EST (UTC−05:00)** with a
clean working tree. Estimated20–35 minutes after scope inspection. This is a
focused COMBAT-001 / AV presentation repair; parent acceptance and separately
authorized comprehensive/export gates are unchanged.

## Reproduction and DFU trace

Ordinary Explore Privateer's Hold, actual stock Inventory equip and documented
Ready Weapon input **X** reproduce the missing sound. The baseline report
`ph-weapon-draw-headless-176ad36729cb48d98f35ba579d679462/result.json` records15/16
assertions passing, with only “successful unsheathe submits weapon audio:
dfu-item-113” failing: expected1 live draw voice, actual0. No engine/script error
occurred. Existing equipment audio decoded and the weapon actually became drawn;
the missing owner-to-AV hook caused the silence. No evidence attributes it to the
preceding Character Sheet work.

Pinned `reference_material/daggerfall-unity-1.1.1-cve-2025/` evidence:

- `Assets/Scripts/Game/WeaponManager.cs#ToggleSheath` plays activate audio only
  after toggling to unsheathed, excluding Melee/None. `SetMelee` assigns None;
  `SetWeapon` assigns the selected weapon's `GetEquipSound` to `DrawWeaponSound`.
- `Assets/Scripts/Game/FPSWeapon.cs#PlayActivateSound` resets pitch to1 and plays
  that assigned clip; visual polling is not the trigger.
- `Assets/Scripts/Game/Items/DaggerfallUnityItem.cs#GetEquipSound` groups the
  weapon templates; `Assets/Scripts/SoundClips.cs` supplies these selectors:

| Family | Weapon templates | DAGGER.SND ordinal |
| --- | --- | --- |
| Short blade | Dagger, Tanto, Wakazashi, Shortsword |377 |
| Long blade | Broadsword, Longsword, Saber, Katana |378 |
| Two-handed blade | Claymore, Dai-Katana |379 |
| Staff | Staff |380 |
| Mace/hammer | Mace, Warhammer |413 |
| Flail | Flail |414 |
| Axe | Battle Axe, War Axe |415 |
| Bow | Short Bow, Long Bow |416 |

These are physical archive **ordinals**, distinct from numeric record IDs. The
existing `item.equipment:profiles/equip-sounds` data and registered
`inventory.equip.<family>` baseline targets already use the correct explicit
ordinal selector. The repair reuses them rather than introducing another table.
Reference/base/external classic data remain read-only; no original audio is copied
into shipped content. Data provenance now includes DFU's draw callers as well as
the original equip helper; DFU source MIT attribution remains recorded.

## Repair and supported customization

`player_attacks.request_ready` keeps all existing admission, spell, hand,
preparation and attack behavior. After a successful live false-to-true drawn
transition it emits `weapon_readied` with current session, actor and selected ITEM
source. No cue is emitted on rejection, sheathing, hand changes, passive visibility
restoration or native reconstruction. Equipment-delay toggling remains allowed,
without making the hidden weapon attack-ready early.

`combat_feedback` consumes the live transition, rechecks current scope/player,
drawn intent and source, resolves the existing equipment family and submits that
media target to local audio. The scalar `drawn_intent()` check avoids copying an
attack/contact tree for a single presentation fact. The UI/view does not select a
weapon or mutate gameplay. Empty/natural hands are silent.

Existing package/captured-loose DATA mapping, palette ordinals and media target
overrides apply to unsheathe audio. Optional `audio.draw` selects a local audio
profile; absence inherits `audio.swing` and its existing fallback. Validation and
reference closure cover the added profile identity. Stock uses listener routing,
Effects volume/mute, eligible simulation time and the existing swing priority.
Inventory equip sounds, swings and impacts retain their separate triggers.

| State / owner | Purpose and consumer | Release / SAVE |
| --- | --- | --- |
| Successful transition packet / COMBAT | Synchronous optional AV delivery of actual selected source | Not retained; no receipt, replay queue or SAVE field |
| Draw playback ID cursor / AV | Unique IDs among current finite voices, including rapid fresh draws | Scalar resets on scope retirement; no dedup/action history or native state |
| Current playback / local audio, active voice reference / AV | Actual decoded stream instance and eligible finite playback; the existing active-voice list enables AV retirement cleanup | Existing completion/budget/stop or retirement; AV retirement stops its draw voices before resetting its ID cursor; expiry drops active references |
| Optional `weapon-draw` diagnostic / AV | One useful current playback failure | Next successful mapped draw or scope retirement; no gameplay hold or native state |
| Existing family definitions / DATA and media cache / AV | Resolved immutable content and decoded resource reuse | Existing publication/provider lifetime and audio scope disposal |

Missing optional playback never rejects an otherwise valid ready request, obtains
a required-art hold or queues a later sound. Native serialization and restore
formats are unchanged; restoring drawn intent remains silent.

## Focused verification and limits

`verify_ph_weapon_draw.ps1` is a direct launcher, with no preceding combat suite.
It uses real ordinary PH entry, stock Inventory controls, current logical X input,
fixed seed/DATA opening clock and isolated disposable storage. Source identities
pin current runtime scripts/content, tests, engine/native DLLs and classic inputs,
including DAGGER.SND. A run rejects source changes and script/engine errors beyond
the known OS certificate-store diagnostic.

The fixture verifies four actually equipped stock families (dagger, mace, axe,
claymore), actual listener `AudioStreamPlayer` instances and exact resolved stream
bytes, silence on sheathe/empty hands, held echo, repeated render polling, input
rejection, unchanged vitals/practice/custody and optional playback failure/recovery.
Eight family resources independently match pinned DFU archive ordinals and decoded
PCM. This is not a claim of actually equipping all18 weapon templates or completing
bow attack gameplay. Stock also performs one actual settled native save/load,
checks drawn intent without replay, and rejects an old-scope callback.

The independent installed-mod course remaps dagger to bow through a real package,
supplies a generated project-authored WAV export and captures a loose media-target
replacement. The real unsheathe handler must use that mapping and stream. This
checks the production override path rather than a mocked selector.

Run roots below are under `main_project/tests/.runs/`:

| Root | Result |
| --- | --- |
| `ph-weapon-draw-headless-5c2dd734e95b4d4ca70a6f32d40f96a3` | Initial fixture parse error from redeclaring an inherited `stage`; corrected. Stopped only its known owned engine process; incomplete logs preserved. |
| `ph-weapon-draw-headless-176ad36729cb48d98f35ba579d679462` | Original product reproduction,15/16 assertions; missing draw voice described above. |
| `ph-weapon-draw-rendered-6a0d3d8752cb4cc098e250b1d9dcfc11` | Incomplete fixture: nonexistent PackedByteArray `sha256_text` helper. Replaced with supported HashingContext. |
| `ph-weapon-draw-rendered-6bc15d9b62a64ce48c696698441b793d` | Development run reached110 checks with eight incorrect comparison expectations. The test used numeric record IDs and compared8-bit media bytes to16-bit classic bytes. Corrected the independent oracle to explicit archive ordinals and canonical signed16-bit PCM; production sound selection was already correct. |
| `ph-weapon-draw-rendered-732eb0b3171942a5a04f566886ed302b` |118 passing development Windows/D3D12 assertions, including native continuation. Replaced the AV drawn-state read with the narrower scalar projection afterward. |
| `ph-weapon-draw-headless-7c685c2fa80441d4bb482789863bbefe` |88 passing development installed-mod assertions, real mappings/replacement stream, optional failure and retirement. |
| `ph-weapon-draw-rendered-f2371bd7ccdb4c20b220ad3cdfbc6b56` |118 passing development rendered assertions after the scalar-query refinement. Lifecycle review then added draw cues to AV's existing active-voice list so direct AV retirement stops them before a cursor reset. |
| `ph-weapon-draw-rendered-409f908d3ce44acbb7c8c43d14836409` |All121 assertions passed, but run correctly rejected engine errors from the controlled failure adapter omitting the playback `voices` interface. Completed the fixture adapter by sharing/delegating the real live-voice interface; real production local audio already provides it. Logs preserved; not counted as a passing run. |
| `ph-weapon-draw-headless-7a380751aa214fce9cc4e9bf23f0449c` |91 passing final-code installed-mod assertions, including active draw cleanup on direct AV retirement, silent rebinding and a subsequent fresh draw. |
| `ph-weapon-draw-rendered-1f69c6766a9948d2b96357d2f14f104f` |121 passing final-code Windows/D3D12 assertions, real playback and stock8-family sample/ordinal comparison, optional failure/recovery, AV retirement/rebind and actual silent native continuation. |

Final-code independent headless/rendered commands total **212 passing assertions**.
Headless uses the engine's headless audio environment. Both final launchers passed
their error/freshness checks; prior development passes are supporting evidence,
not additional final-code qualification.
Hardware listening/user playtesting remains the user's appearance/audio acceptance.
No broad combat regression matrix, comprehensive checkpoint, stress sweep or
Windows export ran; these remain **deferred, awaiting explicit user instruction
and authorization**. This repair changes no parent/milestone readiness.

Reproduce in PowerShell7:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_weapon_draw.ps1' -Mode rendered -Stage stock -TimeoutSeconds 240
```

Use `-Mode headless -Stage mod` for the independent installed replacement case.

Changed production: `scripts/combat/player_attacks.gd` (live notification/scalar
read), `scripts/av/combat_feedback.gd` (optional playback/current-voice cleanup),
`scripts/data/combat_feedback.gd` and `content/combat/feedback.json` (optional
draw routing), `content/items/equipment_sounds.json` (source provenance), plus the
direct fixture selector in `scripts/startup/startup_shell.gd`. New maintained
`tests/ph_weapon_draw_cases.gd` / `tools/verify_ph_weapon_draw.ps1`, both contracts,
IMP-019 contribution notes and this evidence accompany the repair. Changes are
uncommitted; no branch switch, commit, push, dependency or native build occurred.

Compacted10 exact owned inactive roots after all launchers returned and ordinary
engine/decoder inventory was empty. Removed119 disposable files /7,716,448 logical
bytes after verifying83 archived unique-input members and78 retained evidence
hashes. Retained98 files /13,496,129 logical bytes in those roots, excluding the
small shared ledger; allocated storage unmeasured. Reports, original failures,
source/fixture identities, necessary captures and unique disposable inputs remain.
Containment/no-reparse and archive/hash checks guarded runtime-tree removal. No
earlier/unrelated root, real player storage, shared cache or reference/base/external
input was touched. Receipts and final freshness:
`main_project/tests/.runs/ph-weapon-draw-dev/cleanup-verification.json` and
`freshness.json`. All491 recorded runtime inputs remained unchanged at final
review; `git diff --check` passed. Comprehensive/export gates remain deferred.

Completed **18:57 EST (UTC−05:00)**, approximately21 minutes elapsed.
