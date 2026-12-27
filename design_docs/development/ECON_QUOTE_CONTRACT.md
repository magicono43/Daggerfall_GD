# ECON merchant quotes and inventory review

[IMP-037 Increment 3](tasks/IMP-037.md#approved-trade-increments) implements
[ECON-003](../design/systems/ECON/ECON-003.md) and the read-only part
of ECON-004/005 and [UI-017](../design/systems/UI/UI-017.md).
Settlement remains with Increment 4 under GAD-08.

## Current basket

WORLD owns the lifetime of the local [ECON audience](../../main_project/scripts/econ/merchant.gd).
One session, player, visit sequence, route, day, establishment and required
staff or guild entitlement bind it. A shelf can be independent of staff.
Combined service still has one direction per basket. Clear before switching.
Stock and buyback are both purchases. One typed physical ID has one slot
and one whole requested quantity. Editing replaces the quantity. Retain
each original source, generation, custody and disposition. ITEM remains
the only store of actual goods. A due replacement waits while the source
belongs to a live selection.

UI sends a current item and draft revision. Its last selection is a
compatibility projection, never authority for payment. A revision change
forces fresh reads. An unavailable or reduced stack remains visible at
its requested quantity with a warning and current availability. No
replacement, clamp or implicit subset. Lost audience, provider, reach,
permission or calendar day ends the visit. No retargeting across midnight.
Ordinary browsing holds the window pause.

## Valuation and confirmation

Read the seller's committed [regional publication](../../main_project/scripts/time/SCHEDULER.md#regional-exchange)
and establishment quality and the player's live Mercantile and Personality.
A missing mapping or unsettled day blocks pricing. No quote draws RNG.
[One evaluator](../../main_project/scripts/rule/trade_price.gd) applies
[RULE-021](../design/systems/RULE/RULE-021.md) to constructed ITEM values.
Apply the configured condition policy once before the floor, regional,
quality and unit stages. Multiply by count and sum before a single
fixed-point bargain. Integer divisions truncate toward zero and signed
shifts floor. Check products and totals. Normalize a negative result
before the independent minimum. [Stage contracts](../../main_project/scripts/rule/FORMULA_DISPATCH.md#imp-037-trade-hooks)
and [author settings](../../main_project/scripts/mod/README.md#configure-quotes)
are locked for the run. A builtin edit may reuse unchanged units in the
same basket at the same inventory revision, quality and market. Full
reviews and acceptance rebuild from source even on a cache hit.

Bind each review to an opaque single-use callback, draft and offer revision.
Only the live owner may compare it to a new full calculation including
[ITEM terms](ITEM_CAPACITY_TENDER_CONTRACT.md#merchant-preview).
No or Back keeps the draft. Editing revokes the callback. A change to
goods, eligibility, price in either direction, destination, available
funds, currency, fee, instrument, capacity or other bound fact needs a
new review. An old response cannot dismiss the current one. Consume
before rechecking and guard synchronous reentry. Only identical valid
terms reach the ECON handoff. A controlled receiver can inspect a detached
copy during this call. Return unavailable and immediately discard the
handoff. No mutation, receipt, practice, completion or success cue.
Increment 4 must recheck at the final atomic mutation boundary and own
recovery of unfinished committed work.

## Inventory controls

Use the existing inventory layer, two lists, filters, scroll, Info,
Select and quantity prompt. B or L plays the button click on press and
opens review on release. C clears. Classic cost shows the pre-bargain
basket and gold shows carried coins. Use the [shared parchment](../../main_project/scripts/ui/trade_review.gd)
for classic and replacement layouts. Show goods and counts, final amount,
funds, fee, payment or payout and destination. Keep undisclosed item
details behind existing identification rules. No has initial focus.
Details shows the inputs and stages. Next selects the numbered removal
target. Page Up and Page Down scroll independently of the fixed actions.
Back leaves review before leaving inventory. Exit and session retirement
release the draft and callbacks. Active trade blocks native capture.
[Native restore](SAVE_NATIVE_OWNER_CONTRACT.md#occupied-furniture) creates
no basket, payment reservation or callback.
