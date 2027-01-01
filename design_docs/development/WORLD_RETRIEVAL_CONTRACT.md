**Current P4 extension, 2026-12-02:** See the [ordinary custody contract](M2_CUSTODY_PERSISTENCE_CONTRACT.md) and [execution/deferred ledger](evidence/M2-PLAYABLE-P4-2026-12-02.md). The issued assignment extends the actual encounter through ordinary possessions, corpse retrieval and settled native custody. Fulfilled assignment/transfer/interaction delivery is released; current source/death/items/custody remain. Current registrations are ITEM `item-state-v2`, NPC `npc-native-v2`, corpse `corpse-native-v2`, interaction `interaction-native-v2`; CHAR v4/MOVE v3/combat v2 and equipment component `item-native-v1` remain. No old-save migration, required-owner substitute, P4/M2 acceptance or comprehensive/export permission is implied. Older unsupported/history/version statements describe their recorded scopes.

**Current lifetime / P4 implementation rule, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [P4 assignment](handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). Existing loot/corpse/retrieval implementations contain legacy completed processing records; they are not templates to preserve. P4 must release fulfilled assignment/cleanup/transfer/follow-up work and corresponding indexes in the paths it activates, retaining only actual current death/custody/items, minimal once-assigned source facts (including empty loot), and genuinely unfinished work. Schema breaks are allowed; old-save/history-course compatibility is not required. This documentation change implements none of that runtime cleanup by itself.

# World targeting and retrieval — IMP-021 Increment 3

## PH-14 readable items and discovery, 2026-12-20

An authorized world pane now permits deliberate Use of an ordinary book
or recipe without taking it. ITEM validates the actor, exact inventory,
item identity and revision. MOVE checks the original remote lease ID and
context, then revalidates reach and access through `lease_current`. The
reading window remains scoped to that inventory. Losing access invalidates
the window and denies new bookmark changes. Closing returns to the valid
originating pane. [Report 10](evidence/M3-PLAYTEST-01-K-2026-12-30.md) applies the same live checks to each scroll or page step. A placed bookcase rechecks the physical target, current property authority and membership without opening a container. Denied movement leaves the previous character passage intact. No transfer, pickup side effect or item delivery occurs.

Discovery maps require carried custody. Use resolves the declared map rule
and current region against the [geographic index](../../main_project/content/geography/PROVENANCE.md).
WORLD filters current exact marks and keeps its one selected site through
a pending technical retry. The final ITEM consumption and publication of a
single exact WORLD mark with its notebook text are synchronous. Exhaustion
or refusal leaves the unit in place. Closing Inventory abandons uncommitted
selection. Native capture requires settled map work and stores current
bookmarks and exact marks. Return, visit reset and load must preserve them.
See [the reading contract and evidence](evidence/PH-SPECIAL-READING-2026-12-20.md)
and [discovery randomness](RANDOMNESS_CONTRACT.md). These rules grant no
implicit fast travel, map-cell exploration, quest credit or recipe learning.

## Dungeon corpse targeting and visible loot, 2026-12-20

The [PH follow-up](evidence/PH-LOOT-2026-12-20.md) separates a corpse's
nonblocking query shape from its support check. The stock dungeon policies
declare a 0.6 m radius sphere at the authored billboard centre. MOVE creates
the Area once per binding, including native reattachment. Hit distance still
governs reach. A solid between the eye and either the contact or the bound
centre blocks access, even if part of the sphere protrudes through it.
Placement, readiness and actor identity remain mandatory. No frame polling
of art or new save component is required.

The first pane opens in Remove. Backpack category tabs and the carried
balance display never filter an authorized world collection. Eligible
equipment can be worn directly. Local equip requests while the pane
is open carry only the original actor equipment context. Closing the pane
releases the lease and invalidates its controls. A full ordinary take uses
`feedback.taken`. A complete arrow shortcut uses `feedback.arrows` when
present, otherwise the existing `taken` text. Partial, full-capacity,
recovery and stale feedback keep their own paths.

### Direct equipment from loot, 2026-12-20

**2026-12-31 · [Playtest U](evidence/M3-PLAYTEST-02-U-2026-12-31.md).**
The original policy's optional `take_in_equip` selects ordinary pickup
before gear admission. Check the current coin denomination or declared
item kind and require explicit slotless intent for unmapped accessories.
Keep the original binding through access and the final ITEM fence.
Report the delivered stack quantity and destination even when a merge
retires its source ID. Release the exact transfer receipt after handoff.
The pickup cue follows commitment once, including pending acknowledgement.
Pause retries delivery alone. This adds no SAVE data or drinking rights.

The [equipment follow-up](evidence/PH-LOOT-EQUIP-2026-12-20.md) supersedes
the earlier Take first rule for listed gear. The original lease's
`move.interactions` policy supplies optional `equip_from_loot` and
`loot_right_click`. See [mod examples](../../main_project/content/items/LOOT_PROVENANCE.md#equipping-directly-from-loot).
MOVE checks the issuing player, session, lease, exact remote, inventory,
actor and layout. It checks the current item's revision, custody and kind.
The scoped permit is valid only during this request. The final guard also
requires the original lease ID. A lost lease cannot become unguarded access.

For a successful Equip, ITEM commits one incoming unit and the full
equipment change together. On a broken or class-prohibited item the
[refusal pickup rule](evidence/PH-LOOT-REFUSALS-2026-12-20.md) permits
one ordinary Take under the same lease, original record and final guard.
Only the reasons listed in `take_on_equip_refusal` qualify. A successful
Take returns its normal custody result plus `equip_refusal` for Inventory.
A failed Take returns its own error. A committed move awaiting delivery
keeps the recovery route. MOVE matches retries to the original click and
releases the exact collection request after required acquisition work.

After commitment only the player context is needed for equipment delivery.
MOVE updates corpse emptiness and completes any required acquisition
phases with the moved unit's changes, excluding displaced gear. Retry
finishes outstanding equipment delivery, then remaining acquisition phases,
then releases the matching ITEM delivery. The request is discarded after
release. Existing SAVE gates still require a closed pane and settled work.

## Current stock dropped-inventory follow-up

**2026-12-06 loot presentation:** [Focused evidence](evidence/PH-14-LOOT-MODE-DETAILS-2026-12-06.md)
records Remove as the stock mode on WORLD loot entry, with its classic button
selected. Transfer status no longer replaces extra-info hover details for gold,
ordinary items or deposits. Policy-based notice/error and required recovery
feedback retain their existing routes; access, custody and native state are unchanged.

The [stock Gold follow-up](evidence/PH-14-G1-STOCK-GOLD-FOLLOWUP-2026-12-05.md)
extends G1 drops to supported ordinary possessions and changes the placement from
0.65 m forward to directly below the player, with the existing support/clearance/
LOS checks. The first confirmed drop creates a new pile and adopts its actual
registered target/access lease as the visible remote while inventory stays open.
Further drops are explicit checked deposits to that same remote. A new inventory
session has no inherited remote; proximity alone does not group piles. Closure
releases the lease and never serves as deferred drop confirmation.

WORLD retains the selected billboard profile alongside current pile identity,
placement/support and ITEM container. `av.world-presentation:dropped-loot` provides
the validated variant list (default DFU's 20 TEXTURE.216 selectors); existing AV
billboard/media paths render it. Cosmetic selection uses independent entropy once,
not gameplay RNG; rebind/load retain the selected profile. Old G1 records without
that field use stable `dropped-loot-216-0`. Required images validate before transfer
commit/native replacement. Empty cleanup still waits for leases/delivery; nonempty
UI/scene closure preserves current facts. Multi-stack currency does not claim
unsupported LAW/QUEST multi-item follow-up: required such consumers reject.

**Parent acceptance, 2026-11-30:** The user considers Increment 3, parent IMP-021
and its mod review complete, including the delivered repairs/export checkpoint;
see [acceptance](evidence/IMP-021-ACCEPTANCE-2026-11-30.md). Named real-provider,
native reconstruction and M2 gates remain separate.

**Mod-review repairs, 2026-11-30 (historical, updated below):** `npc-visible` was descriptive Info only;
an authored Grab-inspect mapping rejects publication, and MOVE independently
blocks NPC entry into container opening. Stock world-inventory feedback now comes
from the original checked lease's interaction policy, sharing `taken`, `partial`,
`full`, `stale` and `unavailable` with the arrow shortcut. `{quantity}` is the
actual moved quantity and `{remainder}` is the original selected quantity left.
This covers take/deposit presentation without altering ITEM admission or custody.
Required committed follow-up retains its explicit recovery notice. Feedback
projection neither reacquires access nor runs owner callbacks. The [authorized repair/verification pass](evidence/IMP-021-MOD-REPAIR-VERIFICATION-2026-11-30.md) passed all 986 selected assertions; the separately authorized [Windows debug/release checkpoint](evidence/IMP-021-WINDOWS-EXPORT-2026-11-30.md) subsequently passed 986 assertions and two fresh preference readers per build. Enabling providers retain their gates.

Implementation scope is recorded here; see the [execution ledger](evidence/IMP-021-INCREMENT-3-2026-11-30.md)
for versioned targeted verification. Increment 3 is
[user-accepted](evidence/IMP-021-INCREMENT-3-ACCEPTANCE-2026-11-30.md) in that
delivered scope; parent IMP-021 is now accepted under the record above. M2 and
later comprehensive checkpoints remain separate gates. The recorded Windows
debug/release checkpoint passed.

## PH-14 G1 ordinary ground piles

See the [G1 ledger](evidence/PH-14-G1-2026-12-05.md) for current work and evidence.
WORLD's `ground_piles` collaborator owns current visit/layout, stable pile/container
identity, position and original static LOC support. ITEM owns all contents. MOVE
prepares reachable, clear bounded support and rechecks the exact source revision,
pose, geometry and actual unclaimed WORLD context at commitment. Between ITEM's
callback-free quantity/custody commit and WORLD publication there is no observer
callback. A blocked placement or cancelled prompt leaves the original funds intact.

The stock Gold action selects physical denominations and an explicit quantity.
Every ordinary drop creates a new pile. Deposit into an existing target remains
the separately checked remote transfer. Query colliders and visible geometry are
disposable bindings; nonempty pile facts and ITEM contents survive their teardown,
rebind and native restoration. No proximity merge, UI-close drop confirmation,
physics throw or invented area-reset policy is supplied.

Empty disposable piles release only after their lease and required delivery end.
Native WORLD/ITEM validators reconcile each retained pile/context/container and
reject missing/conflicting links. Restore preserves placement, validates original
static support and creates fresh target incarnations without replaying transfers
or source grants. Unsupported property/quest providers still reject through the
actual WORLD access owner. Full PH reset/exit remains a separate integration.

## Boundaries

CORE composes MOVE's `interactions` coordinator. The normal shell sends existing
logical input edges to it. Activate needs a matching eligible started/released
hold; context invalidation cancels it. Target and mode are resolved at release.
Direct modes and next/previous mode actions use the existing version-1 compatible
configuration upgrade and conflict handling. Fresh sessions start Grab; ordinary
menus preserve the selected mode. Native reconstruction of mode is an IMP-023
obligation, alongside retained world identities and committed handoff receipts.

MOVE owns query-only corpse Areas on layer 21 (mask 0, no monitoring), separately
from AV and movement/projectile bodies. Nearest collision wins, including an
unregistered solid obstruction. Dead capsules remain nonblocking. Geometry ticket,
placement generation, session, original owner identity and hit context accompany
the target. A composed LOC participant may register an already-created container;
registration neither creates loot nor grants access.

Solid-body and target-Area rays are separate; unrelated detector Areas cannot
become walls. The closer hit wins, with solids winning ties. Area incarnations
and weak collider bindings invalidate a replacement at the same position. MOVE's
same-frame NPC occupancy checks also ignore confirmed-dead nonblocking capsules;
retaining a death association must not reserve invisible blocking space.

`move.interactions:profiles`, `world-interaction-v1`, uses the normal DATA adapter,
package add/replace/patch, captured loose precedence, attribution and run locking.
Corpse policies explicitly reference interaction profiles; old complete policies
without that additive reference remain untargetable for retrieval.

[MOVE-019-D10](../design/GAMEPLAY_DECISIONS.md#move-019-interview-decisions)
updates the supported dungeon routes on December 16. Ordinary treasure and
ground drops open in all four modes at 3.2 m. The Info mapping `use_pile`
requires a current WORLD pile and respects both action and inspection reach.
Info bypasses activation routes and observers. `describe` retains descriptive
behavior. Talk/Steal inspection also requires WORLD. These shortcuts require
ordinary, quest-free access without outstanding participants. Controlled,
private and shop routes retain their own authorization.

Corpse retrieval uses 3.75 m for Grab, Talk and Steal. Corpse Info and
`npc-visible` descriptions (Grab, Talk, Info) use 76.8 m, DFU's
3072 classic units at 0.025 m each. All require the first unobstructed
current hit. The point of contact determines distance, independent of the
target's centre.

**PH-22, 2026-12-21.** A current living WORLD NPC without a Steal route
still returns `blocked` with reason `mode_unavailable` to the caller. Leave
its feedback empty. Suppress no other target, too-far warning or supported
route. Preserve corpse Steal and actual mode announcements. See the
[focused interaction checks](evidence/PH-22-ENCOUNTER-FEEDBACK-2026-12-21.md).

For `move.interactions:profiles`, patch the complete `info_reach` group on
`npc-visible` for living subjects (`npc`) and `ordinary` for stock remains
(`corpse`). Additional corpse profiles supply their own `info_reach.corpse`.
Each of these sight fields accepts a finite 0.05–1024 m. The upper bound
limits physics queries for authored content. Physical `reach` fields and
other inspection fields retain 0.05–32 m. An Info action that moves a door,
uses a control or opens a public pile must pass both applicable distances.

DATA derives the maximum sight distance across the final winning profiles
once per candidate, with a 32 m floor for existing action targeting and
distance warnings. Only the matching published content ticket exposes it.
Rejection or discard clears the candidate value. MOVE uses that length for
both the solid and area rays, then checks the selected profile and mode
again at the hit. This value is derived content and has no SAVE record.

For example, an installed package declaring `data.world-interaction-v1` can
set enemy descriptions to 84 m and corpse Info to 41 m with this contribution.
A later loose file can replace just the `npc-visible` entry's `info_reach`
group. Omit `reach` to preserve physical ranges.

```json
{
  "domain": "move.interactions",
  "path": "profiles",
  "operation": "patch",
  "entries": [
    {"id": "npc-visible", "value": {
      "info_reach": {"ordinary": 3.2, "corpse": 3.75, "npc": 84, "door": 3.2}
    }},
    {"id": "ordinary", "value": {
      "info_reach": {"ordinary": 3.2, "corpse": 41, "npc": 12.8, "door": 3.2}
    }}
  ]
}
```

NPC supplies only the archetype's public type and class flag. The optional `sight`
templates format the enemy or body text. Missing names or templates fall back
to the generic description, filtered by the stock HUD. No inventory, hidden
name, quest disclosure, theft or dialogue follows from a description.

An empty loot attempt sets `presentation.empty_dismissed` on that ready
death and submits the policy's empty message once. The corpse owner retains
the flag for MOVE and native restore only while the body remains empty.
An actual content change clears it. Taking the last item or arrow alone
leaves Info available. The target, visibility and custody remain intact.
Absent means false. Native validation rejects a flag on occupied remains
or any value other than true. No click history or pending receipt is saved.
See the [comparison and evidence](evidence/PH-CONTEXT-INTERACTIONS-2026-12-16.md).
Mode labels are replaceable policy text.
Stock cycle keys are `]` and `[`; controller cycle slots start unbound and remain
rebindable. A missing newly added binding uses existing compatible upgrade/conflict
handling, preserving unrelated custom assignments.

## Access and ITEM

**[Playtest T](evidence/M3-PLAYTEST-02-T-2026-12-31.md), 2026-12-31.** Inventory potion Use needs the original requester, actor, session, binding, live lease, reach, incarnation, matching access revision, container and explicit `drink_from` permission. Recheck after receiver preparation. No outstanding inspection, LAW or QUEST obligations, private stock or unpaid goods qualify. Owned storage requires the player's current fixture authority. After commitment MAGIC retains only dose work and the source cleanup address. Pause can finish after Back without a new transfer permit. Refresh corpse emptiness and release the ground claim once. Collect empty disposable piles after lease release. Preserve fixtures, treasure and the original outdoor deadline.

A session service explicitly declares the interaction contract, spell facts and
whether it is controlled. Absence supplies no permission. An ordinary non-spell
context may declare `spell:none`; a participant declares none/non-touch/touch
with explicit routing outcomes. Unavailable casting and property/quest providers
remain gates. Private and shop/quest participants are labelled controlled; this
does not implement LAW, QUEST, purchases, theft, stock or rewards.

Spell state is a pure query, separate from execution. Non-touch owns input even
in empty space; touch gets eligible first refusal after reach/target checks.
Only an explicitly effect-free refusal permits ordinary routing. Trusted,
labelled controlled routes run attempt observations, quest overrides, the single
selected mod replacement, then built-in. Order within each role is declared
integer order then stable ID. A replacement conflict records its winner; a
Not-applicable winner permits built-in, never another replacement. Successful
result observations run after commitment/opening. Their failures are diagnostic;
required gameplay work uses retained checked phases, not optional observers.

Access facts explicitly echo original target, actor and session, revision,
allowed status, inspection-consequence policy, property and quest
scope plus required LAW/QUEST follow-up. Owned warning bypass requires matching
actor identity. Private prompts retain original target, action, mode and facts;
No/Cancel do not open or move. Confirmation revalidates before opening.
Controlled private contexts explicitly declare no inspection consequence. A
required LAW inspection-consequence provider remains unavailable and gates opening;
it is never silently treated as harmless. Controlled shop access routes to the
labelled trade seam, never free inventory. Changed shop authorization blocks it.

The stock inventory uses its existing player requester and canonical ITEM store.
A checked lease exposes only the exact ready remote collection. Every take or
deposit routes through the coordinator and ITEM's existing full-plan stack,
state, capacity and identity validation. ITEM context authorization checks the
world lease again after callbacks and before allocation/commit. The NPC's
construction and death-time permits remain unchanged. There is no player grant
pool for corpse custody. Direct Equip uses the same coordinator and
[checked acquisition](#direct-equipment-from-loot-2026-12-20).

The final ITEM fence checks original complete item revision/state, geometry,
corpse readiness and the participant's pure access revision after every capacity
callback. It performs no access/admission callback after capacity comparison.
`interaction_revision()` must advance for every changed access fact, like the
existing pure `collection_revision()` contract. A failed lease stays invalid until
a fresh activation. Inventory closure releases its lease and remote pane without
moving anything; only still-required committed follow-up remains. Fulfilled
transfer/ITEM receipts and `_moves` entries must be released.

Exact requests reject unchanged or move the entire requested quantity. Explicit
Fit uses canonical maximum-fitting admission. Arrow-only corpse shortcut uses
existing ordinary arrow items; mixed loot opens stock inventory. This is not
projectile recovery. Temporary transfer receipts retain actual quantity, original state,
custody, lineage changes and outstanding required follow-up. Retry reconciles
follow-up only, even when original target access has since ended. A partial-stack
move is an acquisition regardless of unchanged collection entry count.
The stock inventory closes normally after commitment. The shell holds at most
one reminder for this opening and checks MOVE again when the HUD returns.
While work remains, Pause offers **Retry item handoff** even after the notice
expires or a HUD policy hides it. SAVE stays ineligible until required consumers
and final ITEM release finish. Retry resumes only outstanding delivery and
release. It requires no surviving lease and cannot reissue the transfer.
See the [live recovery checks](evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md).

## Presentation and later gates

Reuse stock inventory art, quantities, carry text, keyboard/controller navigation,
focus, scroll and parchment entry/prompts. Ordinary live targets have no proactive
labels/highlights. Diagnostic review labels remain diagnostic. Selected mode obeys
HUD visibility. Existing menu/equip media retains its volume/preferences/mod paths.
Preparation/retry/Info do not introduce another lethal cue or loot draw.
Inventory and its quantity window acquire scoped HUD holds; private prompts opt
in to the same hold. Closing restores the user's existing HUD preference. Stock
shell notices cannot push the fixed inventory frame outside the viewport. Menu
clicks and existing equip cues retain their licensed AV/media paths. Pickup and
mode changes intentionally add no new sound: no appropriate retained pickup/mode
cue contract exists, and silence avoids replaying death/equip audio as pickup.
The scrollbar adapter can decode the same bundled MIT PNG slices before editor
import; exported imported resources retain their existing path.

Stock DFU-derived arrow no-encumbrance is explicit validated content and remains
unchanged. The focused course declares a DATA/MOD weight override (0.25 kg per
arrow, no exemption) to qualify genuinely partial fitting through real CHAR
capacity. This is labelled modded input, not a new stock carrying exception or
projectile recovery claim.

Committed corpse/NPC/equipment state keeps the existing explicit safe-save
rejection. Raw holds/rays/prompts are transient; no pending UI is native restore.
Real IMP-029/043 acquisition/death/property integrations, original/late quest
intake, MAGIC/protected removal, projectile recovery, unsupported placement,
population and IMP-023 room reconstruction remain with their named owners.
The recorded Windows debug/release checkpoint is complete. Later comprehensive
verification and exports require new explicit user instruction and authorization.
**PH-14 G2, 2026-12-06:** The same real target/lease/ITEM transfer path now serves
layout-declared ordinary dungeon sources. Empty dungeon sources keep their visit
facts and open the remote pane for inspection/deposit; disposable dropped piles
and corpses retain their existing cleanup/empty policies. Source-owner retirement
also invalidates Info targets. See the
[source/lifetime/native contract](DUNGEON_TREASURE_CONTRACT.md) and
[G2 evidence](evidence/PH-14-G2-2026-12-06.md). No private/shop/quest access provider
or visit-reset operation is supplied.

## Bound remains in IMP-029

[Current death work](CORPSE_PREPARATION_CONTRACT.md#imp-029-bound-handoff)
precedes disclosure, opening, direct transfers and arrow shortcuts. The
player can take a linked book only through the active body lease and
usual ITEM checks. Retirement invalidates that lease. A later grant
changes collection and body revisions, clears the prior empty observation
and refreshes a matching open inventory. Visibility and access resume
only after [reattachment](M2_CUSTODY_PERSISTENCE_CONTRACT.md#imp-029-detached-remains).
Cleanup checks active use and pending acquisition before reclaiming
linked units. Unrelated contents keep their ordinary visit lifetime.
The broader property and native quest gates still apply.
