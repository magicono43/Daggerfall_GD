**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** Identify
operates on carried unknown potions and supported enchanted bases via the
same paid batch. Pending dose consumption and reserved Identify rows block
one another. Unknown identity hides powers, labels and distinguishing
prices. The regular Used action requires prior identification. Unknown
bottles can still be drunk. Held effects follow the equipped unit.

**Physical archery extension, 2026-12-10:** Created arrows can now be selected and consumed by the real finite ITEM ammunition owner, with summoned-first/shortest-expiry ordering. Once released, their captured projectile lifetime is independent of former inventory expiry and they remain nonrecoverable. The ordinary unused units still expire through this existing owner. See [physical archery](PHYSICAL_ARCHERY_CONTRACT.md).

# Object utility spell owner contract

**2026-12-17.** The [PH feedback follow-up](evidence/PH-SPELL-EFFECTS-DFU-FOLLOWUP-2026-12-17.md)
reports the first accepted visible mark and the final player claim separately.
Only unfinished lethal work can carry the latter through recovery. On terminal
CHAR release MAGIC erases that work before notifying the HUD. A skipped claim
gets no result. ITEM insertion and expiry determine Create Item confirmation.
Identify shows the current batch limit and one result per accepted batch.

**2026-12-16 amendment.** The stock Open and Lock spells are standalone Magic projectiles. An author can choose On Touch instead. A finished spell has one target. Explicit self variants keep prepared activation and charges. This supersedes older stock preparation wording. Practice follows MAGIC-004-D08 as amended. Direct doors earn it on a valid attempt, prepared doors at first valid use and Identify on the first paid valid batch. Other components retain release awards, including repeated schools under per-effect rules. LOC owns stationary lock state and noncrushing motion. A future static LOC-003 entrance needs a stable doorway identity and MOVE-020 persistence. A successful spell changes its lock only. Static art stays still. Separate activation, entry, ownership, permission and LAW checks remain required. The magic-objects-native-v2 snapshot retains current prepared powers, any still outstanding practice terms and current soul marks. Settle performed MOVE work before prepared practice writes. CHAR refuses to invalidate motion custody. Reject earlier object shapes. Open choices and unfinished settlement block capture. See the [PH magic follow-up](evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md).

Implementation assignment: the user's 2026-12-10 request to implement the remaining
utility spells, then review their mod support and fix issues found in that scope.
Authority: [MAGIC-027](../design/systems/MAGIC/MAGIC-027.md), its approved interview
decisions, [IMP-064](tasks/IMP-064.md), the delivered IMP-042 door subset and current
casting, ITEM, CHAR, TIME, native SAVE and state-lifetime contracts.

The [execution ledger](evidence/MAGIC-OBJECTS-2026-12-10.md)
distinguishes implementation, focused evidence and outstanding integrations. This
contract does not accept IMP-064 or a milestone.

## Definitions and publication

`magic.objects:profiles` / `magic-objects-v1` defines object-effect models, stable
creation choices and explicit soul/body definitions. First-party providers are
`magic.open`, `magic.lock`, `magic.identify`, `magic.create-item`, `magic.soul-trap`
and `magic.banish`. Matching definition components, cost schools, item profiles,
styles/materials/body mappings and soul references validate in the same candidate.
The two banishment models select different explicit NPC groups.

Normal shipped → ordered enabled package → captured loose override precedence
applies. Patches replace complete top-level values, including nested lists/maps.
Unsupported fields/capabilities reject publication; provider names cannot invent
new item/death/quest execution. Script privileges are unchanged.

Baseline tuning is project-authored and replaceable. Classic effect identities and
the Create Item choice inventory use read-only DFU 1.1.1 MIT behavioral evidence.
The 29 choices cover seven armor slots in leather/chain/steel, steel buckler,
dagger/longsword/staff/battle axe, short bow, arrows and body-fitted robes. Defaults
use existing ITEM appearance/material definitions. No original/reference files
are rewritten and no whole-classic-catalog qualification is implied.

## Door preparation and commitment

Paid self-casts prepare Open or Lock. Preparation captures effective caster level;
the shipped policy has one charge, replace-on-recast and no ordinary expiration.
Declared alternatives support finite charge counts, strongest-on-recast and live
activation-time level. Recasts never add charges to an incumbent implicitly.

MOVE supplies the actual current door target and validates its reach/access.
Only a Grab or Talk mapping resolved by LOC as a toggle may offer the prepared
operation. Info, unavailable modes and explicit picking cannot spend a charge.
See the [PH interaction checks](evidence/PH-INTERACTION-MODES-AND-LOCKS-2026-12-15.md).
MAGIC submits an exact prepared request; LOC owns lock mutation and motion. A
moving, stale or unsupported target preserves preparation. A genuine eligible
attempt consumes one charge even if Open lacks sufficient power or Lock finds an
existing lock. Open succeeds at difficulty ≤ captured level; Lock assigns that
level only to an unlocked door. Open requests opening and Lock closing without
changing the other operation or granting legal/quest access. Logical lock commits
survive blocked/delayed motion. Existing noncrushing closure remains authoritative.

When both powers are prepared, the stock exclusive modal requires one operation;
cancel retains both. Stable target/source identity prevents stale callbacks from
operating another door. Every reopened dialog advances the existing scoped
identity cursor, even if its target and preparations are unchanged; no completed
request receipt is retained. Prepared powers appear in the normal effects projection;
the stock Abort Spell action cancels them when there is no readied/active spell.
Item-origin/Skeleton Key, exterior entrance and claimed
quest/legal adapters require their own real providers; a texture/name is no bypass.

## Identify accounting and knowledge

**[Playtest T](evidence/M3-PLAYTEST-02-T-2026-12-31.md), 2026-12-31.** Public stock bottles never enter Identify choices or billing, including after compatible native load. Resolve disclosure before naming, pricing or choosing art. A mod can keep a dose masked and usable or require identification. Use alone grants no knowledge. Unknown Cast When Used equipment retains its separate base-name rule.

Identify is a self-target player interaction with direct deferred batch debit.
The casting quote partitions its entry from the other entries. Each nonempty
partition receives ordinary RULE-018 truncation and minimum; their sum is the
displayed combined quote. The other-entry partition pays at ordinary release.
Only the Identify partition pays once per genuine nonempty selected batch. A pure
Identify release pays zero and may open even when the later batch is unaffordable.
There is no minimum refund or generated magicka. Item/free-source Identify is not
enabled by this learned-spell adapter.

The stock picker presents eligible currently carried unknown items. ITEM rechecks
stable identity/revision, custody, unknown declared knowledge and funds before
payment/draws. Each item receives its own assigned chance; failed items still pay.
Queries, opening, cancellation and empty/stale selections grant no knowledge or
extra practice. Casting retains its existing release/practice policy; batches add
no practice event. A batch token's sequence changes after delivery, so a stale
callback cannot buy another attempt. Technical recovery retains only the exact
unfinished debit, assigned item decisions and remaining mutations.

## Created possessions and expiry

The paid cancelable stock picker allocates nothing until confirmation. ITEM uses
the current actor's declared race/gender body mapping and the exact DATA choice,
normal property formulas and inventory admission/capacity. It inserts one selected
result without equipping it. A lost acknowledgement reuses that result.
Choices without a mapping for the actor's actual body are omitted. A creation
spell with no supported choice rejects before payment; an invalid body/profile
reference rejects DATA publication. Initial arrow quantities do not become native
upper bounds after legitimate same-lifetime merges.

The item owns `summoned` and absolute calendar-millisecond `expiry` state, plus
required definition/choice provenance. Lifetime begins at insertion; picker time
does not age it. Supported custody transfer/drop/split/merge and native restore
retain that state, never restarting its clock. Only homogeneous compatible arrows
can combine; nonarrow equipment keeps individual identity. Released arrows retain
their existing COMBAT payload and nonrecoverable actor-impact contract.

The existing MAGIC TIME facade orders ordinary timed work, conditions, then
object/item expiry at a common instant. ITEM removes only the expired possession
units and exact equipment references, then completes real CHAR protection and
COMBAT source-change consumers. Released independent payloads are not recreated or
deleted. Unfinished expiry blocks capture and retains only required handoffs.
Each TIME dispatch handles at most one soul recipient and one expired possession;
revisioned deadline indexes and later dispatches preserve remaining same-instant
work rather than dropping it or processing an unbounded list in one callback.
IMP-034 makes the deadline exclusive. Query and commitment reject at
equality, including while retirement owes a consumer. The creation choice
defaults to no voluntary transfer. Explicit `allow_drop` permits the player
inventory and actual WORLD pile pair. Protection, sale and service custody
remain closed. Known remaining time follows the individual record.
Only completed carried retirement emits the transient player notice.
An optional regular `enchantment` on an individual created weapon
requires both the original creation choice and the current power binding.
Do not renew a held effect at or past the weapon deadline. Retire ready
use and exact continuous contributions with the equipped source. Retain
the pending projection only through CHAR acknowledgement. Neither
Unequipped nor Breaks fires on expiry. Independent boons, released
spells and launched ammunition retain their own clocks.
Unavailable commerce/unloaded external custody adapters are not certified here.

## Soul claims and death ordering

Soul Trap marks supported living monsters through the real paid delivery and
applicable entry defenses. Classes/civilians/player recipients are ineligible.
Soul-body mappings and properties are explicit DATA, not display-name or image
tests. Multiple named soul definitions may describe one body; each effect selects
its intended soul explicitly. Compatible same-source/caster marks extend their incumbent duration and
retain captured power; distinct caster/component sources remain independent in
stable application order. Capture chance is retained power, not an on-mark roll.
The declared `maximum_marks` applies per effect ID, with an overall supported
bound of 128 current claims per recipient. Pure AI selection checks the caster's
actual eligible containers and same-source remaining lifetime against
`ai_refresh_units`; it performs no capture roll or hidden-defense query.

CHAR first settles its ordinary prevention sources. If none prevents the lethal
attempt, MAGIC tries eligible unexpired soul claims in order. Dead/genuinely
unavailable casters are skipped; actual ITEM custody distinguishes unavailable,
valid empty and technical failure. No claim falls back to the player's inventory.
One successful claim fills one eligible empty individual carried container, ordered
by declared priority then stable ITEM identity. The confirmed death then proceeds.
A successful roll without a container leaves health exactly one and stops that
lethal attempt under the baseline policy; the declared alternative permits ordinary
death without capture. Later genuine lethal attempts may try again. Lost responses
reuse assigned rolls/insertion; completed lethal consumers release those records.

`utility-supply` ITEM profiles provide individual soul containers with explicit
capacity, priority, knowledge keys and label. Stored souls are current ITEM facts,
not an award history. The currently qualified representation is individual:
generic soul-container stacking overrides reject until an actual soul-aware
allocation provider exists. Stock inventory/Info/Identify use knowledge-safe
identity and soul disclosure. IMP-034 adds empty carried Stars ahead of
ordinary containers for a mark's own caster. For an eligible death attributed
to the player, an empty equipped Star can make a final automatic claim
after the marks. This uses the same lethal cursor, requires that exact
Star and cannot capture a second soul. Summoned allies are ineligible.
Using a filled Star clears that one current ITEM fact. Ordinary generated
traps use the existing contained-soul identity and point catalog. They
cannot simultaneously retain a second live capture.

On a Wabbajack hit, the same encounter keeps its unexpired marks. Check
each model's group and soul mapping for the chosen body before committing
the new shape. Rebind the soul and its content signature together with
the actor. Keep caster, source, order, expiry and chance unchanged.
An incompatible mark prevents that transformation without a new draw.
Native validation requires the current body and excludes summoned allies.

## Banishment

Dispel Undead/Daedra request a fresh [WORLD observation](../../main_project/scripts/world/ARRIVALS.md#nearby-subjects)
at initial assignment. Shipped profiles use strict 3D distance below 14
metres in the loaded location, matching NPC groups, through walls.
Range, group and line-of-sight policy are resolved DATA. They do not borrow detection
buffs or automatically add ordinary per-target spell defenses. Each eligible actor
receives one independent retained roll in stable identity order. No recipient cap
silently drops actors.

An `options` replacement inside a complete `magic.objects` profile value
can use `{"groups":["undead"],"scope":"interior","radius":8,"line_of_sight":true}`.
Radius is 0.001–8192 m. Use a nonempty unique selection of `humanoid`,
`animals`, `undead`, `daedra` and `none`. Only NPC-supplied groups match.
The optional [scope](MAGIC_UTILITY_SOCIAL_CONTRACT.md#detection-and-illumination-consumers)
has the same loaded default as detection. NPC protection and admission
still apply. Ignore passive lists even when sampled on this tick. Discard
the observation after assigning the stable list. Each delivered decision
and recipient is cleared as the cursor advances. A retry finishes the
pending roll and remaining assignments without widening or paying again.
Active banishment work remains outside supported SAVE boundaries.

The actual unclaimed PH provider proves the supported absence of quest claims.
Claimed actors require a real QUEST banishment outcome and stay protected when it
is unavailable. NPC retires only its own current intent/threat, live character,
physical representation and still-carried possessions through those owners.
Transferred/dropped property survives. There is no damage, death confirmation,
corpse, ordinary loot/kill credit or soul capture. Independent released payloads
retain their casting lifetime. A minimal NPC actor/source absence fact prevents
the same source regenerating after supported native reconstruction.

## Lifetime and SAVE boundaries

| Record | Owner / required consumers | Release condition |
| --- | --- | --- |
| Prepared source and remaining charges | MAGIC → MOVE/LOC, stock choice, native SAVE | Consumption, explicit cancel/replacement, actor/session retirement |
| Object choice, batch cursor and exact terms | MAGIC/ITEM → stock UI, CHAR payment, item mutation | Cancel before commitment or actual batch/result delivery; unfinished work blocks SAVE |
| Created possession, expiry and provenance | ITEM → custody/equipment, TIME, COMBAT, native SAVE | Exact units expire or genuinely retire; transfers preserve lifetime |
| Soul mark, captured chance and application order | MAGIC → CHAR lethal intake, source removal, TIME/native readers | Expiry, eligible removal, recipient/caster retirement |
| Assigned lethal rolls/container result | MAGIC/ITEM → current CHAR lethal consumer | Actual lethal result release; no completed-attempt journal |
| Stored soul | ITEM → declared knowledge/presentation and later supported consumption | Container or contained soul genuinely retires/changes |
| Banishment handoffs | NPC → CHAR/ITEM/MOVE/MAGIC and current consumer | All required owner retirement finishes |
| Banished source absence | NPC/WORLD → source admission, current-location native SAVE | Its persistent source/location facts genuinely retire; never cleared to regenerate on load |

Required native participants are `base/object-spells` / `magic-objects-native-v1`
and `base/item-utility` / `item-utility-native-v1`. NPC native v4 adds minimal
banished-source facts. Older NPC formats are explicitly incompatible; no migration
is added. Preflight validates required definitions, sources and cross-owner links
before outgoing-session replacement. Current deadlines must exceed native TIME;
the selected soul definition and captured spell/model fingerprints must remain
compatible. Soul source entry/component attribution recomputes the stable source
identity and captured chance; it does not retain a past casting receipt.
Hydration does not prepare/cast, pay/refund,
reroll, identify, create another item/soul, replay banishment or restart lifetime.

Comprehensive feature/project checkpoints, broad regression/stress/platform/corpus
sweeps and Windows debug/release exports remain **deferred, awaiting explicit user
instruction and authorization**. Focused implementation and mod-review checks do
not constitute parent-task or milestone acceptance.

## Authoring a supported override

Declare `data.magic-objects-v1` and list the contribution file in the package's
ordinary content manifest. For example, the following complete nested model
selects three charges and current activation power for the existing Open effect:

```json
{
  "domain": "magic.objects",
  "path": "profiles",
  "operation": "patch",
  "entries": [{
    "id": "open",
    "value": {"value": {
      "action": "open",
      "school": "mysticism",
      "recipients": "living-self",
      "save_modifier": 0,
      "options": {"charges": 3, "power": "current", "recast": "strongest"}
    }}
  }]
}
```

Patches replace nested values as a whole. Adding another effect ID requires its
matching `magic.definitions` effect/variant and `magic.casting` cost model, plus an
authored spell or other qualified source. Creation choices reference existing
supported ITEM profiles by body; soul effects map body IDs to explicitly selected
soul IDs. Names and list positions confer no authority. Later loose overrides use
the same schema and normal precedence. Required-definition changes can make an
older native snapshot incompatible; there is no silent substitute or migration.

The delivered door adapter covers current eligible LOC ordinary doors. Existing
source locks that LOC classifies as requiring a separate magical/protected lock
owner, exterior entry, artifacts and quest ownership remain explicit integration
limits. General item Use, commerce, future scripts and arbitrary new executable
providers are not enabled merely by adding rows to these tables.
