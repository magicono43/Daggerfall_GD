# IMP-037 Increment 4 · Merchant settlement

[Assignment](../handoffs/IMP-037-INCREMENT-4-PROMPT.md),
[task and approval sequence](../tasks/IMP-037.md#approved-trade-increments)
and [quote contract](../ECON_QUOTE_CONTRACT.md).

## User acceptance

On 2026-12-27 the user accepted Increment 4 and parent IMP-037 through
`b1376b30`, following Increments 1–3 through `e2f0fb19`. The
[acceptance map](#acceptance-map) records the delivered scope and
[open gates](#open-gates) remain with their owners. Acceptance added
no verification runs. [Guild offers](../handoffs/IMP-031-INCREMENT-1-PROMPT.md)
can proceed. M3 remains open.

## Try the store

Follow the [store approach](IMP-037-3-QUOTES-2026-12-27.md#try-the-store).
Enter First Class Supply Store in Gothway Garden from the east, 06:00–22:59
outside Sun's Rest. With **2** active click a tall shelf. Use **S**, choose
part of a stack and another light item, then release **B**. Inspect Details,
back out and edit. Confirm Yes and compare cost, carried gold, load and the
remaining shelf. Try the new item. Grab or Talk to Uthywyr Ashford, choose
Sell, select an eligible unequipped weapon and release **L**. Check proceeds.
If gold would exceed capacity, review the letter before agreeing. Inspect
the note and try a purchase worth more than the coins carried. Close the
menu, save, quit, load and revisit before restock. Selection should be empty.
Content, prices and ability to force paper depend on the actual character
and shop. The precise figures below describe isolated seeded fixtures.

## Owners and failure boundaries

- [ECON](../../../main_project/scripts/econ/merchant.gd) consumes a live
  opaque review once. The comparison includes market, practice, exact
  instruments, stock, destination, disposition and projected loads.
  A changed valid plan needs another Yes. Invalid quantities remain editable.
  A lost audience ends the visit. No settlement work runs on hover or idle.
- [ITEM](../../../main_project/scripts/item/merchant_plan.gd) uses the same
  staging logic twice on Yes, once to compare fresh terms, then under its
  write lock. A sequential debit and delivery would require compensation
  or an additional durable delivery state. The joint plan keeps only touched
  records and temporary allocator slots. A request-scoped WORLD grant
  covers the exact fixtures. Guard capacity, provider revision, audience,
  selected records and current market after callbacks and before allocation.
  Whole items retain IDs. No-stack splits leave the source ID on the remainder.
  Remove outgoing shelf/resale tags. Move a trap's soul to intrinsic provenance.
- [Collection publication](../../../main_project/scripts/item/collections.gd)
  commits money, inventory and disposition together. ITEM holds one answer
  until ECON consumes it. ECON invalidates selection and publishes one frozen
  outcome. The optional observer gets an isolated copy. CHAR accepts only
  the scoped practice call, keeps one result until acknowledged and uses
  capped advancement. Acknowledgement releases the request. Dismissing the
  recovery prompt calls CORE to continue the missing step. Capture,
  replacement and crossings cannot discard pending delivery. No processed
  receipts, completed baskets, notifications or roll histories cross SAVE.
  See [tender](../ITEM_CAPACITY_TENDER_CONTRACT.md#merchant-preview) and
  [native ownership](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-furniture).

## Acceptance map

| Criteria | Exercise and limits |
| --- | --- |
| Task 1, 6 and baseline | Reuse [two independent fresh starts and reset guards](IMP-037-1-ACCOUNTS-2026-12-26.md#user-acceptance). Initializer, account lifecycle and property publication unchanged. Compare unchanged accounts around actual trades. Full IMP-036 opening failure and IMP-045 same-ledger activity remain open. |
| Task 2–3, ECON-001–003, RULE-021/022 | Reuse [independent arithmetic, TIME and market cases](IMP-037-3-QUOTES-2026-12-27.md#acceptance-map) and [access controls](IMP-037-2-MERCHANTS-2026-12-26.md#owner-and-acceptance-map) for unchanged behavior. Live shelf and clerk checks include inspection, same-day reopen, changing access, staff, invalid quantity 5 with 3 left, price changes both ways, fee alone, poor purse, changed capacity and form. Forged, repeated, edited, declined and superseded callbacks do not settle. |
| Task 4, ECON-004 1–3 and ITEM-001/005–009/021 | Stock 2 oil plus a steel saber, base 140, price 73 from 100 coins, 27 left. Distinct split ID, intact remainder, whole weapon identity, no stack merge, exact load and revisions. Real use, further purchase and multi-source candles. Controlled fit, overweight, unavailable destination, exclusion of credit and foreign issuer. A real 64 letter pays 29 for oil. After a fresh load the same 35 remainder plus one coin pays 36 and retires the letter. |
| ECON-005 1–4 | Coin, zero and credit via actual clerk. Controlled zero value and reduced capacity force rare outcomes. Exact fit, one extra coin, both blocked, same value with changed form, split valuation, equipment and quest protection. A controlled wagon provider runs ITEM planning and access loss, including a loaded cart. Wagon sale leaves 6,997 vs 6,597 carried quanta. No live stock wagon provider. |
| FACT-014, NPC-004, UI-005/015/017 | Placed targeting, clerk Grab and Talk, combined store and occupied guild. Controlled ranks and purchasing power, real Mages supply, spellbook, enchanted item, empty and filled traps. Reopen after load, switch to the overlapping soul service, then exercise rank 2 Sell Magic with controlled service and hall assignments. Enchanted-only list, genuine sale of `dfu-item-196`. These controls establish service behavior independently of campaign recruitment. |
| Task 4–5, 7–8, ECON-004 4–5, ECON-005 4–5, RULE-004 and CHAR-011/012 | A paid buy or completed sale including zero earns one stock point, a free buy earns zero by policy. Controlled zero-value scaling and installed divisor. Force a market change at the last guard before allocation. Interrupt after ITEM commit, receipt, notification, CHAR credit and acknowledgement. Reject repeated Yes, reentry and capture. Observer sees committed custody, mutates its copy and returns failure. Resume without duplicate publication or practice, release all slots, then trade again. |
| SAVE, MOVE-020/022/023 | Separate reader processes compare actual depletion, carried goods, practice and partial credit, seller buyback, trap contents and guild inventory. Copied owner candidates reject bad origin, issuer, version, remaining face, counter and trap value. Exercise stock links, stale claims and preserve original bytes and live session. No active basket or recovery capture. Travel fare remains a separate payment path. |

## Presentation comparison

Used pinned DFU 1.1.1 `DaggerfallTradeWindow.ConfirmTrade_OnButtonClick`
(lines 1027–1094), `PlayerEntity.DeductGoldAmount` (1324–1354), item 275,
classic resources and [measured controls](IMP-037-3-QUOTES-2026-12-27.md#presentation-comparison).
The 320 × 200 grid spans 864 × 648 at x=144. In the settled stock frames
the strip at (49,13) changes to COST 0 and 27 carried coins, load changes
from 12.13 to 17.19 kg, selection clears and merchandise stays open. The
centered parchment reads “You are paid with a letter of credit.” Check
the physical icon (archive 209, record 7), issuer and remaining face
separately. Press plays the button click, release opens B/L review.
Yes triggers GoldPieces 361 or ParchmentScratching 363 followed by the
credit notice. Checks use simulated input, control focus and cue dispatch.
No physical listening test, exact audio latency measurement, live Unity
capture or exhaustive locale/DPI comparison. Deliberate differences include
safe No, explicit terms and Details, full payment, whole-plan projected
admission, renewed agreement and post-commit publication. DFU can ignore an
unpaid remainder and notify before transfer. No review-only warning remains.

## Mod support review

The replacement view originally hid the coin total when the confirmation
closed. It now shows 2,990 gold after the 2,999 − 7 − 2 test. A custom
`trade.practice` callback would have rejected the seven-field input
because its validator expected eight. Corrected the contract and exercised
the actual registry dispatch with a controlled callback. Require a
destination when a buyer enables buyback. Reject a missing live binding.
The empty-accept example stays a refusal control. Folder file order put
the first seller patch before the profile it modified. Renaming the patch
to `z-seller.json` fixes this on disk and in the instructions.

Follow [Configure settlement](../../../main_project/scripts/mod/README.md#configure-settlement)
and [MerchantExchange](../../../main_project/tests/fixtures/MerchantExchange).
The real folder contributes shop, source, market, text, seller policy and
candle. A dependent ZIP contributes pairs and intermediate price/cadence
edits. Loose data wins two-day cadence, 7 and 3 minimums, fee 2, condition
pricing, view and in the seller variant paper weight 2,500,000 nanokg.
Two real shelf candles at 7 plus 2 earn 2 by divisor 3. Switch payout in
Details, refuse the stale button, lose a practice reply and retry. Observe
“A note for your goods.” and the replacement layout. Sell another for
coins. Keep both seller-only units at record-00652. Check a foreign seller,
restore in another process, repurchase one, verify single depletion and
expire the other. Ordinary retirement creates no merchant warehouse.

Malformed shapes, incomplete split, unsupported funding, forms, rates and
weight exercise shared validators. Broken shop and item references exercise
actual private publication. Attribute both to z-missing.json despite later
unrelated edits. Repair through Retry with a new ticket and preserve valid
winners. Check locked staging, rejected signature, ZIP vs folder ordering
and record provenance. Registry callbacks use controlled host staging.
Executable mod activation and independent media pack playback remain
unverified. No change to shipped DATA domains, resources or record counts.
Reuse [75 domains, 97 resources and 41,136 records](IMP-037-3-QUOTES-2026-12-27.md#costs-and-inventory).
New runtime media targets and test packages do not add catalog records.

## Costs

Cold, isolated Windows observations in microseconds. Ready uses entry_usec,
Load uses load_usec and Save uses save_outside_us. Frame waits are included
where the fixture waits on UI. Compare the same stock shelf and seed.
Eight closed frames are elapsed time. Hover is a mean of 64 signals.

| Door writer | Prepare | Ready | First / repeat / other shelf | Hover | Eight closed | Edit | Yes | Save | Native bytes |
| --- | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 789e before | 15,361,499 | 2,819,990 | 143,430 / 72,655 / 113,512 | 410 | 132,832 | 1,843 | 2,257 | 2,129,587 | 787,484 |
| 8622 stock | 14,950,302 | 2,701,350 | 136,599 / 66,670 / 111,074 | 411 | 131,673 | 1,824 | 16,428 | 2,144,419 | 792,102 |
| bb61 stock | 15,004,681 | 2,666,344 | 138,528 / 84,163 / 109,770 | 404 | 132,845 | 1,731 | 16,486 | 2,045,946 | 792,104 |
| 441f rendered | 14,804,777 | 4,409,875 | 149,748 / 81,556 / 117,417 | 411 | 132,690 | 1,847 | 16,201 | 2,147,215 | — |

Baseline Yes stopped after review. Use commit_us for the actual two-line
trade. The new accept_us measures declining revised terms. 8622's second
trade took 11,900 through interrupted commit and 182 / 175 / 169 / 126 /
916 on successive retries including final refresh. Reader dd07 loaded
in 2,937,465 with standalone links 92,823. On bb61 the repeat shelf rose by 17,493
relative to 8622 while first and other shelf, idle and two-line commitment
were close. The copy change affects full quote planning only. Save size grew
4,620 bytes vs baseline with different live equipment, custody, stock and
letter contents. Reader dd4b loaded in 2,808,795 with links 91,001. Guild a5be loaded in 3,442,993
with links 211,849. Installed b322 prepared in 17,171,334, entered in
2,657,909 and saved in 2,268,380. The seller writer 5667 prepared in 17,221,038 and saved in 2,343,553.
Its headless reader 69f5 loaded 881,261 bytes in 2,961,692.
The rendered mod reader 2a23 loaded
811,066 bytes in 7,815,545. Different content and rendering affect these
totals. Treat individual times as local observations.

Expanded ee92 used 47 entries, a controlled 50,000 purse and increased
capacity. Ready 2,732,870, shelves 223,554 / 66,648 / 214,854, Save
2,457,344 and 895,093 bytes. At 1 / 8 / 26 lines six edits averaged
1,068 / 1,623 / 1,648 vs forced rebuild alone 541 / 1,061 / 2,490.
Full review took 2,711 / 12,336 / 22,367 and Yes 15,380 / 28,087 /
46,765. The 26-line spike exceeds a frame at 60 Hz. A deliberate exchange
rereads selected records, resolves stack and condition rules, scans the
wallet, stages affected rows and admission, checks capacity and refreshes
the audience. Stock admission can omit detached container projections.
No-stack avoids a destination merge search. Preview originally copied every
original for the writer's final guard. Retain those copies only on the
write pass. Keep both checks and the provider callbacks. The three
commits leave 46, 38 and 12 entries and no pending results. The matched
177b repeat after reducing preview copies measured 2,496 / 11,292 / 20,255
for review, 14,280 / 19,850 / 40,787 for Yes, and 975 / 957 / 951 for
edits. The additional free purchase followed those samples. It used no
tender and earned no practice. This run entered in 2,663,127, opened in
205,755 / 66,666 / 197,161 and saved 889,882 bytes in 2,470,002. Run
variation prevents attributing the full difference to the copy reduction.
Check idle cursor and released draft separately. Checked ID high-water
marks on rejection. No heap or frame-by-frame GPU profiling. Larger
authored inventories remain a risk.

## Verification ledger

Windows PowerShell 7, HEAD `e2f0fb19cc884413f2dde4c062aa019bb449c268`
plus working changes. Godot 4.7.2 stable official ed1daf0bf console SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
D3D12 Forward+ Intel UHD 630 for rendered checks. Read-only installed
`C:/Games/Daggerfall/arena2`, ph-crossing-v1, DATA opening, fixed input,
32 zero seed bytes and all registered adapters. Sandboxed certificate
store warnings had no network dependency. Small Godot headless
`--path main_project --check-only --script res://tests/merchant_cases.gd`
and owner parse checks used a dedicated absolute log in
`main_project/tests/.checks/imp037-4-parse.log`.

Run at repository root. H means headless, R rendered. Use each row's
arguments after `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus`
or `& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus`.
Replace a four-character ReadRun reference with its matching absolute
writer path. Full root names are
`main_project/tests/.checks/ph-crossing-<mode>-<id>`.
Use fresh matching writers for repeat checks or expand the retained
trade-inputs.zip in the original writer root alongside crossing.json.
Each course retains source-identity.json (file hashes), fixture, process
record, engine logs and result.json. Check inherited-input.json for readers.
Only passing rows provide positive evidence.

| Mode | Root ID | Arguments | Outcome |
| --- | --- | --- | --- |
| H | `789eeeed4e2c483d97847b0e7cd464b5` | `town-door -Commerce stock` | 291 baseline |
| H | `316222bc10af496493f13771ac64fbc9` | `town-door -Commerce stock` | 291 first commitment and positive coin sales |
| H | `76211f9e6f12463a8b1ee6718cc3bb85` | `town-placed-quest -Membership sorcerer -Commerce guild` | Failed native credit eligibility |
| H | `86847a15070d436d83ca8a8bba767ccf` | `town-placed-quest -Membership sorcerer -Commerce guild` | 211 repaired |
| H | `e4ee7f0b934f443e93871bb69b2a8355` | `town-door -Commerce stock` | 314 early recovery |
| H | `dd0714430d2b48fdb22aecf763f20afd` | `town-street -Commerce stock -ReadRun e4ee` | 204 mixed tender |
| H | `79ca3d70a5724aeea22e112a2c278982` | `town-placed-quest-read -Membership visit -Commerce guild -ReadRun 8684` | 83 |
| H | `86b0839b82a64290a0e995ffc686e5b1` | `town-placed-inputs -Commerce invalid` | 95 |
| H | `2a902ae63209427c8d6a4d23beddc700` | `town-door -Commerce seller` | Failed patch order |
| H | `92a84c28efb447e1a308ea4bfd955a26` | `town-door -Commerce mod` | Invalidated by concurrent fixture rename |
| H | `362ddb1ab4d345bb8372694fdd01efb3` | `town-door -Commerce seller` | 245 |
| H | `b322471cf40d41d38080a65f9c105566` | `town-door -Commerce mod` | 264 |
| H | `8622def0fa7c4b0b9a97ee968adc254c` | `town-door -Commerce stock` | 322 wagon and fit controls |
| H | `a5beeeb50e5a4eaa88cc53503ef93c44` | `town-placed-quest-read -Membership visit -Commerce guild -ReadRun 8684` | 90 soul and Sell Magic routes |
| H | `ee923bf40e9e4b0aa0ff034e1a8864e7` | `town-door -Commerce many` | 237 growth |
| H | `defdc6e62cff4e969df8349af5989b66` | `town-placed-inputs -Commerce invalid` | 96 including unbound buyer |
| H | `1400a59726754d4e8bd6de25d8ed2537` | `town-fast-payment` | 80 independent fare |
| R | `77a711a185664752957569ed779afec9` | `town-door -Commerce stock` | Failed repeated departure sales |
| R | `6071d8a8ee07432ca04852f91ea648b6` | `town-street -Commerce seller -ReadRun 362d` | 237 |
| R | `b96795b833914b8b98c26c8c5267c72a` | `town-street -Commerce mod -ReadRun b322` | 277 revealed missing balance |
| R | `441f6f903cb54e7e814cdac2daa13922` | `town-door -Commerce stock` | 375 |
| R | `ce5ea866eb674d66a2c8fdea866934b9` | `town-door -Commerce seller` | Failed repeated departure sales in combined service |
| R | `2a23f64815f643aba7379d81ead8341d` | `town-street -Commerce mod -ReadRun b322` | 277 balance visible |
| R | `56679c6248e34824912c1457418b9ecf` | `town-door -Commerce seller` | 281 explicit departure and custom practice |
| H | `69f5d45292ef49418e85b9af8236add7` | `town-street -Commerce seller -ReadRun 5667` | 221 real buyback |
| H | `bb61313cf67d40a5943a8166c8fa26cd` | `town-door -Commerce stock` | 325 final owner checks |
| H | `dd4bcb72833f4c3aa5a6fbc9f63c7e48` | `town-street -Commerce stock -ReadRun bb61` | 204 partial face and fresh load |
| H | `177b1272ab154c198150f7fd5404d344` | `town-door -Commerce many` | 238 growth and free buy |
| R | `3493e4c04a0449fb9fe1c0b37fe8f48f` | `town-door -Commerce stock` | 391 press, completion and retry cues |

## Reuse, repairs and retention

The first guild writer found that ordinary local capture excluded
physical paper. Admit supported money and validate the original issue
context, allocator and policy on restore. Rechecked with both guild and
shop saves. A rendered exit camera runs another clerk interaction. The
original fixture traded a second time after recording the outgoing
snapshot. The first fix recognized the stock course only. The final
fixture explicitly marks the camera visit and still checks Grab, Talk,
exit and unchanged dormant stock.

Use [the previous verification ledger](IMP-037-3-QUOTES-2026-12-27.md#verification-ledger)
for the unchanged formula-fault route, publication arithmetic and daily
recovery. Earlier passes here establish the paths they exercised.
A later provider revision check, stricter issue validation, write-only
snapshot allocation and controlled hook coverage do not change the
native shape, price baseline, stock layout or guild selection. Recheck
affected paths after changes to owners, identities, provider order,
pricing, access, save contracts or UI. No complete PH walkthrough.
No manual campaign or hardware qualification.

The 3493 rerun used the final departure label and counted the Buy press,
zero early success submissions, one payment cue, silence at each interrupted
handoff and one cue after recovery. It also checked both sale targets.
For the 29 named inactive roots, `main_project/tests/.checks/imp037-4-cleanup.ps1`
checked child exits and paths, archived user and roaming inputs and verified
every retained entry by length and SHA-256 before removing those staging
folders. Excluded only regenerable D3D12 cache files. The archives total
4,996,177 bytes. Per-root trade-compaction.json records the entries.
Reports, screenshots and hashes remain in place.

Reviewed frames relative to their roots include 3493 merchant-review.png,
merchant-settled.png and merchant-paper.png, 441f merchant-details.png, 2a23
stock-grab-reconfirm.png and stock-grab-settled.png, and 5667
seller-credit.png. To reproduce the controlled rendered seller visit with
simulated input, run from the repository root.

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_crossing.ps1' -Mode rendered -Focus town-door -Commerce seller
```

## Open gates

IMP-031 rewards, IMP-036 opening and failed initialization, IMP-038
active quest restore, IMP-043 LAW, IMP-045 banking, loans and same-ledger
activity, IMP-046 repairs and IMP-060 property retain their own gates.
No implicit bank, loan, wagon or change supply. PH-25, comprehensive
qualification, broad regression, integration, corpus, stress, performance
and platform sweeps and Windows debug/release export builds and qualification
remain **deferred, awaiting explicit user instruction and authorization**.
