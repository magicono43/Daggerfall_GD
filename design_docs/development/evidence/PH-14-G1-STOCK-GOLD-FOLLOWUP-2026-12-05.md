# PH-14 G1 — stock Gold and dropped-loot follow-up

**2026-12-06 loot presentation:** [Remove default and extra-info polish](PH-14-LOOT-MODE-DETAILS-2026-12-06.md)
selects Remove on real loot entry and keeps gold/ordinary-item transfer statuses
out of hover details. Focused rendered/headless evidence is recorded separately.

**2026-12-06 follow-up:** [Starting purse and mouse focus](PH-14-STARTING-GOLD-FOCUS-2026-12-06.md)
adds 150 physical gold to fresh PH kits and preserves mouse styling while editing
and confirming Gold. Earlier zero-fund entry evidence below is historical;
source-only regression fixtures now state their zero-purse override explicitly.

Implemented for user review from the user's five DFU screenshots and explicit
request to revise the default Gold control, carried presentation, pickup sound,
remote Info and shared dropped-item piles, followed by mod review/repairs.
Started **2026-12-05 23:11:06 EST (UTC−05:00)** against clean
`13d9d0756118209fa658530c09ec2bfc8f486a36`. Changes remain uncommitted.
Implementation and focused checks completed **2026-12-06 00:06:44 EST**,
elapsed **55 minutes 38 seconds**. User acceptance remains open.

## DFU trace and authorized mapping

Pinned local DFU 1.1.1 source is evidence; no original-executable parity claim or
mutation of reference/classic sources is made. The user's request authorizes this
default behavior. Images are visual references, not extra instructions.

| Trigger | Pinned source / result | Recreation mapping |
| --- | --- | --- |
| Gold click | `Assets/Scripts/Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`, `GoldButton_OnMouseClick` / `DropGoldPopup_OnGotUserInput`: record 25 numeric prompt, initial `0`; reject nonpositive/excess; add coin stack to current remote and debit player GoldPieces | Stock prompt starts immediately, preserves category/mode, zero cancels; exact transfer debits actual ITEM stacks into the currently checked remote |
| Gold hover | Same file, `GoldButton_OnMouseEnter` / `UpdateItemInfoPanelGold`: amount and carried gold weight in extra info | Read-only ITEM projection into the stock detail area; no Gold tooltip or backpack balance label |
| Coin pickup | Same file, `DoTransferItem`: currency becomes carried GoldPieces and plays `SoundClips.GoldPieces` | Hide primary carried rows, keep ITEM physical facts/count/value/weight; committed remote pickup submits interface audio once |
| Audio selector | `Assets/Scripts/SoundClips.cs`: `GoldPieces = 361` | Logical `inventory.coin.pickup` audio target using external DAGGER.SND ordinal 361; replaceable through media |
| Ground pile | Inventory `OnPush`/`OnPop` uses one dropped collection; `Assets/Scripts/Utility/GameObjectHelper.cs::CreateDroppedLootContainer` chooses a sprite and `PlayerMotor.FindGroundPosition()` | First explicit drop commits a new pile under the player and binds its remote. Further drops in that open inventory are explicit deposits to that target. Closing releases interaction; it does not defer custody commitment |
| Sprite candidates | `Assets/Scripts/Internal/DaggerfallLootDataTables.cs::randomTreasureIconIndices` | The 20 default TEXTURE.216 records are DATA-authored billboard profiles, selected once and retained by WORLD |

The exact default records are **0, 20, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31,
32, 33, 37, 43, 44, 45, 46, 47**, not the larger user-selectable `dropIconIdxs`
list. Checked external metadata supplies dimensions/scales. Billboard size follows
DFU `MeshReader.GetBillboardMesh` (integer-truncated scale/256 adjustment,
0.025 m/classic unit), with a bottom pivot at the supported floor. Classic pixels
remain external. DFU metadata is MIT-derived and provenance is recorded in DATA.

## Ownership and lifetime

Carried gold is visually hidden in the stock mode, not moved into another mutable
wallet. ITEM owns actual coin records and aggregate denomination transfers. A
Gold draft retains current source IDs/revisions/counts only until confirmation,
cancel or retirement. Exact multi-stack debit builds one normal collection plan,
rechecks source selection/access/capacity and commits once. Different denomination
and origin identities remain distinct. No mint, exchange or permanent receipt is
introduced.

WORLD retains current pile identity/container/layout/visit/support and selected
billboard profile. Cosmetic entropy is separate from gameplay RNG and is never
resampled on render/rebind/load. MOVE owns under-player placement, collider reach,
line of sight and access lease. ITEM owns contents. UI retains the current remote
only while that inventory interaction is open. An empty disposable pile releases
after lease/delivery completion; nonempty piles survive closure/scene/native.

Existing G1 piles without a presentation field use a stable source-216/0 fallback
without rerolling or changing physical facts. New piles retain the selected
profile. Required profile/image availability is checked before drop commitment
and native replacement. No LAW/QUEST success stub, bank/wagon or full reset/exit
system is supplied.

## Mod extension and verification ledger

`inventory-currency` (`currency-view`) selects `balance` or `stacks`, primary
denomination, required localized text references and logical pickup sound. The
stock `balance` mode hides its primary carried rows. Other denominations remain
ordinary rows; explicit `stacks` mode retains the earlier denomination interface.
Presentation policy is excluded from ITEM's mechanical save fingerprint.

`av.world-presentation` supplies the `dropped-loot` variant list and ordinary
billboard profiles. Installed/captured-loose overrides use existing precedence,
asset validation and media exports. A pile retains its selected stable profile;
cosmetic profile replacement cannot rewrite contents or value.

## Mod support review and repairs

The requested review followed definitions, installed package discovery, captured
loose precedence, atomic validation, publication, actual ITEM/UI/AV consumers and
cold native restore. It covered this currency/drop feature and its affected
interfaces, using the repository's `review-mod-support` skill.

| Finding / affected customization | Repair and evidence |
| --- | --- |
| Aggregating hidden stacks originally changed the request quantity passed to the destination access callback, violating its exact lease permit | `_move_plan` accepts a separate selected count while retaining the original authorized request. A real corpse deposit across two stacks, unchanged stale-source rejection and the ordinary tender caller pass |
| Currency text could be clipped by the classic bitmap font's line spacing, and one coin used the plural label | Required structured phrase signatures, literal substitution, supported font fallback, measured wrapped caption/scroll area, and quantity-sensitive singular/plural consumers. English and French names containing `Ω`, `%qua` and braces reach real prompts/hover without macro execution |
| Customized inventory layouts still embedded a balance in Gold and lacked the new hover projection | The native fallback now honors `balance`, suppresses the tooltip and displays count/weight through the same owner query. An actual loose accent override selects that layout; rendered hover and drop prompts pass |
| New primary/audio/text and pile references needed checked publication and a selected-image commitment boundary | Shared text/media validation rejects missing/wrong-kind inputs atomically; missing selected classic art rejects an ordinary Remove before custody/pile commitment. Native replacement validates retained pile visuals before teardown |
| Standalone pickup preview audio could outlive its art owner | Reused existing weak voice ownership and disposal. A real decoded cue is created and its node is released on disposal; normal session playback continues through the existing scoped interface-audio owner |

Installed test currency selects silver as primary (3 minims, installed 5 g;
captured loose weight wins at 7.5 g); gold remains distinct (7 minims with an
explicit 3-minim formula). Actual icon, pickup WAV and world billboard media
replacements reach consumers. The installed pile has a single `mod-loot` variant;
its loose size override wins at 0.6 × 0.4 m. These are fixture values, not changes
to baseline economics. A cold loose `mode: stacks` override restores ordinary
denomination rows and Gold's earlier filter behavior without changing custody.

No unresolved defect was found in these checked extension points after repairs.
This does not certify arbitrary scripts, new currency algorithms, banking,
exchange, LAW/QUEST aggregate acquisition, or unrelated mod systems. Unsupported
required integrations reject rather than report success.

## Focused verification

Godot **4.7.2 stable**, current Windows editor/runtime; disposable storage only.
Each launcher records engine, runtime/content/fixture hashes and external
TEXTURE.216/palette identities. Writer/reader stages are independent processes.
Roots below are relative to `main_project/tests/.runs/`.

| Run / focused command | Result |
| --- | --- |
| `ph-gold-stock-rendered-8d8bf005eddb468aab91052aca27b1ea`, `review_ph_gold.ps1 -Mode rendered -Focus writer` | 126 writer + 53 reader assertions; actual attacks/corpse, pickup, aggregate deposits, mixed piles, rebind and native branches |
| `ph-gold-stock-rendered-e75501a840424ad1b6bbdc5f95a3b1e2`, `-Mode rendered -Focus mod-writer` | 140 writer + 53 reader assertions; installed/loose currency, localization, actual replacement audio/icon/world art and independent native restore |
| `ph-gold-stock-headless-ca64d94cadef4c9cb66616a6402a9d8d`, `-Mode headless -Focus writer` | 126 writer + 51 reader assertions on final custody/access logic, including immediate UI retarget retirement |
| `ph-gold-stock-headless-70a54621a58349fb9a336c6f0fbabfaa`, `-Mode headless -Focus rows-reader -SourceRun <mod-writer>` | 52 assertions; all native branches plus actual restored optional rows/Gold filter |
| `ph-gold-stock-headless-9ce1c489c43b46638f9f08866a4b8772`, `-Mode headless -Focus definitions` | 25 assertions; nine invalid installed inputs publish no DATA; selected missing classic image preserves ordinary item custody and creates no pile |
| `ph-gold-stock-rendered-2c1fc2476de94531ae89fdf6269180a3` and `ph-gold-stock-rendered-f9b32ee43a6a4d1fa886ff2f9e5b0f52`, `-Mode rendered -Focus preview -SourceRun <baseline/mod writer>` | 17 assertions each; current plural/singular prompts, hover and actual four-coin drop from retained native carried state |
| `ph-gold-stock-rendered-b8b73f41182c47b2881d42dccb62ec6b`, `-Mode rendered -Focus native-preview -SourceRun <baseline writer>` | 21 assertions; actual published custom layout, Gold hover and zero/single-coin prompts |
| `ph-gold-headless-b01750b0adde46068a9efc1beeb0d724`, `verify_ph_gold.ps1 -Mode headless -Focus tender` | 38 assertions; directly affected existing collection/tender caller |
| `ph-gold-stock-headless-49d11fe0f7ea491096ea48b47672df85`, `review_ph_gold.ps1 -Mode headless -Focus entry` | 11 assertions; zero-funds prompt/cancel cannot mint/place; actual standalone pickup voice is owned and released |

The route asserts zero/cancel without mutation, keyboard/controller Confirm/Back
and focus, overflow, stale source and retired UI callbacks, blocked floor
placement, original-feet positioning, same-session mixed pile, distinct next-open
pile, partial/full recovery, active empty lease release and no outstanding
processing receipts/moves. Native branches retain actual living/carried/mixed
dropped/recovered owner state; completed actions are not replayed.

The full current composition (47 adapter domains, 17 actual possessions) was
observed in the focused headless writer:
preparation **15,246,279 µs**; 1,000 read-only currency snapshots **648,041 µs**.
These are local observations, not a performance budget or broad stress result.
Point queries use the carried collection, not a repeated catalog/graph build.

Freshness is explicit: the final native preview differs from current runtime only
by a clarified `interaction_targets.gd` comment and the separately checked
standalone audio disposal repair. Earlier full routes retain their own source
identities; subsequent changes concern singular text/native UI and fixture/runner
coverage. Their physical transfer, pile, access and native owner code is unchanged.
Independent source differences are recorded in `ph-gold-feedback-dev/independent-verification.json`.
The final entry run's complete recorded input identity matches current runtime.

Development failures remain retained: aggregate permit mismatch (repaired),
caption clipping (repaired), two fixture type/expectation errors and a reader
pause-state assumption (corrected), one fixture parse failure whose owned engine
was terminated, and the initial missing direct-compaction allowlist (corrected).
They are not counted as passing evidence.

## Reviewed captures and human route

Reviewed baseline current prompt:
`ph-gold-stock-rendered-2c1fc2476de94531ae89fdf6269180a3/{stock-gold-prompt,stock-gold-single-prompt}.png`.
Reviewed baseline hover/remote Info/mixed pile/world sprite:
`ph-gold-stock-rendered-8d8bf005eddb468aab91052aca27b1ea/{stock-gold-hover,stock-remote-info,stock-remote-dropped,stock-world-pile}.png`.
Reviewed mod literal French/Unicode prompts and custom world art:
`ph-gold-stock-rendered-e75501a840424ad1b6bbdc5f95a3b1e2/` and singular preview
`ph-gold-stock-rendered-f9b32ee43a6a4d1fa886ff2f9e5b0f52/stock-gold-single-prompt.png`.
Reviewed customized native layout:
`ph-gold-stock-rendered-b8b73f41182c47b2881d42dccb62ec6b/native-gold-hover.png`.

For human review, use ordinary Explore Privateer's Hold, defeat the opening rat,
Grab its corpse and take coins. Gold should immediately prompt with `0`, retaining
the selected category/action. Deposit into that open corpse, or close/reopen B and
drop gold to start a ground remote; Remove an unequipped weapon into that same
remote. Close, step back/look down and Grab the source-backed pile. Taking coins
plays the clink and updates the hidden carried amount/weight; Info shows the
remote count-derived worth and weight. A later B session creates a separate pile.
User appearance/feel review remains open.

## Cleanup and remaining gates

Compacted 19 exact owned roots (18 new-prefix roots including one empty failed
setup root, plus the exact tender run); launcher/final cleanup removed 366 isolated
files /16,487,793 logical bytes. Independently verified 292 recovery archive
entries, 227 retained evidence hashes and 680 current runtime hashes. Retained
263 compact evidence/input files /11,598,300 logical bytes. All owned launchers
returned and ordinary engine/decoder inventory was empty. Native PowerShell
deletion used exact descendant/no-reparse paths and verified archives/evidence.
No copied project, full build or export was created/retained. Scratch metadata and
unique inspection scripts remain in `ph-gold-feedback-dev`; earlier G1 roots were
excluded except the exact new tender run. Allocated storage was not measured.

`git diff --check` passed. The changed-document link check verified 365 existing
relative targets and all newly introduced links. Eight missing historical handoff
links already present in HEAD in IMP-017/021 remain outside this assignment;
their exact paths are in the independent verification record. No new broken link
was introduced. The final ordinary engine/decoder inventory was empty.

Comprehensive feature/project checks,
broad matrices/full PH corpus and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization**. Parent PH,
IMP-037, SAVE/M2 and milestone acceptance are not implied.
