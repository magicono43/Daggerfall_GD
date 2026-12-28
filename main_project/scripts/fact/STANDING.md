# Session standing and qualification

FACT owns the current player standings and the next 112-day occurrence.
[DATA](../data/FACTION_QUEST_INPUTS.md#fact-gameplay-publication) owns the
published graph. Numeric translations live in the adapter. CORE binds one
owner to the active player after CHAR and calendar installation and before
play. Retirement clears callbacks, live provider handles, values, cursor,
pending deliveries and the content ticket. Derived indexes live with the
publication, never a save or a speaker.

## Creation and queries

CHAR retains the immutable [created origin](../char/CREATION_STARTING.md).
For a fresh character use defaults once, map the custom career fields by
name to commoners, merchants, scholars, nobility and underworld (0 through 4),
add the resolved social amounts, and use the last assigned reaction modifier.
Keep resolved faction sums for CHAR origin checks. Only the authenticated
fresh baseline hands off active obligations. FACT stages each complete
effect against the preceding result before starting grants, verifies
the sums and binds the values once before play. A failed baseline or
grant retires the entire attempt. Missing targets reject entry. AE and
AF stay inert. Preview and load never invoke these writes.

* `standing(scope, key)` reads committed standing. Empty key indicates
  intentional absence. A real zero is neutral. Missing definitions,
  expired sessions and stale tickets are unavailable.
* `reaction(scope, affiliation)` uses a validated speaker binding.
  Search from self through parents for Group, Province or Temple for the
  greeting. Include Individual, People and Court for opening. Use the root
  when the search exhausts the path. Sum only the opening faction, stored
  social group, biography and live group contribution. An absent optional
  group contributes zero. A declared session MAGIC provider must return a
  current signed integer total via `reaction_group(scope, group)`. Read it
  anew on each query. Expiry is the provider's responsibility. No dialogue,
  threshold roll or effect is issued here.
* `qualify(scope, provider)` resolves the provider, guild, standing target,
  group and variant. Only a ready session MAGIC service declaring
  `membership_set` supplies `membership_context(scope, actor)` with
  `set` (ordinary or vampire) and a nonnegative integer revision. No
  service means ordinary. A lost or invalid bound service fails closed.
  Signal `membership_context_changed` to wake deferred delivery.
  The bound MAGIC service reads CHAR's active vampirism even when a
  compatible beast form supplies the visible appearance. The revision
  advances on switching sets, including a return to ordinary. A worn
  Masque contributes live Personality divided by its validated divisor
  (stock five, truncated) to the addressed social group. This can change
  Talk without writing a single permanent standing or membership fact.
* Results distinguish unavailable, no provider, nonmember and member.
  `earned` is current rank, `qualified` the highest passing permanent row
  and −1 means none. `admission` and `reason` are separate. Group queries
  return detached matches sorted by stable key in the current set.
  `qualification_current` compares the entire read including CHAR revision.

## Membership and recruitment

Only a current placed representative authorizes a visit. Recheck MOVE
ray, reach, service, actor, access and activation after the prompt releases
its input gate. The approach may settle unrelated CHAR activity after the
menu opens. Confirmation reads the full permanent skill map again and
compares all other terms including FACT, policy, set revision and instance.
A changed CHAR revision invalidates a cached read but identical permanent
skills remain eligible. The prompt and claim expire together. A consuming
quest replaces a visit. An observer retains its own claim while the speaker
publishes fresh service terms. Application never sets qualification flags.

Review on a due visit before the menu. Only changes renew the rank day.
`membership.changed` publishes detached facts synchronously after commitment
with previous and current rank, instance, cause and day. Rejoining takes a
fresh serial. Departure expires on the first permitted day. No reward,
standing change, training or service entitlement follows automatically.

A session LAW service declaring `recruitment_deeds` supplies the sole ordered
feed. Until LAW lands, CORE's provider is the controlled source. Call
`membership.recruitment.deed(source,event)` with session, character, player
actor, committed true, outcome success, [deed](../data/FACTION_QUEST_INPUTS.md#membership-rules)
and the next positive sequence for this feed. Use one sequence per settled
action including multi-item theft. Only acceptance advances the cursor.

TIME takes the earliest normalization, cooldown or invitation. At equality
remove due rows from TIME even indoors. Gate release and completed crossings
wake delivery after the initiating stack unwinds. Technical failures retain
their claims until explicit `recover(provider,scope)`. The original set
and location must still qualify at activation. [QUEST](../quest/EXECUTION.md#guild-initiations)
owns its pending and active work. Receipts expire on instance removal.
Closed opportunities govern future eligibility. A failure cooldown instead
expires to fresh deeds. Retirement clears providers and transient work.

### Guild work

[Get Quest](../quest/EXECUTION.md#guild-decisions) uses the reviewed
visit's earned rank, member instance and active set. A different
organization's membership cannot supply rank. The desk reads the
resolved route again on commitment. It never promotes or recharges
on a submenu return. The optional [offers policy](../mod/README.md#configure-guild-services-and-recovery)
resolves the variant level override first, then the guild default.
Stock Mages and knightly orders allow substitution. Eligibility standing
defaults to the organization. The consequence target defaults to the
organization except at temples and knightly orders, which require the
matching hall's building faction. Keep the placed speaker separate.

## Services and earned claims

For mage-spells and spells, MAGIC lists only explicitly published offers
for that service. A missing ECON handler leaves the service unavailable.
IMP-046 owns price, available stock and money. Its guild_open response
must supply offer ID, source, version, available and funded booleans,
integer price and label. MAGIC checks the current book, duplication policy,
resolved spell and variant, support, fingerprint, revision and separate
spell-point quote. FACT retains those terms with the exact representative,
visit and membership. Changed quotes require another confirmation.

Immediately before irreversible debit the provider rechecks its own
funds, stock and exact accepted terms and consumes the one-use guard.
Return ok with settled equal to the complete accepted action. On lost
response guild_result(accepted) must read back the exact outstanding
decision, returning ok with settled or rejected equal to accepted.
While undetermined, MAGIC blocks another grant and SAVE. Only the same
owner may call reconcile_purchase to read that decision again. No
second tender. The staged entry is published only on exact settlement.
Release the decision when consumed. Current tests use a controlled tender.
No shipped price, stock or payment facility is supplied here.

The service route belongs to the current placed visit. ECON checks
staffing and independent restrictions. Only FACT authorizes a specific
action under the [resolved policy](../data/FACTION_QUEST_INPUTS.md#guild-benefits).
Its member test reads committed rank in the current transformation set.
Entering may restore the missing magicka through CHAR once, after review.
A full pool, ordinary regeneration or ineligible visit produces no intake.
Neither hall access nor another quote initiates a review.

CORE can bind a ready session provider with `guild_service`, stable ID,
owner and provider. One provider per ID. A pure `guild_open(context)`
returns a detached proposal with `ok`, localized label and integer price.
Repairs supply the owner's amount, minimum and exact work instead of the
final price. Training supplies the offered skill ID. CHAR supplies the
actual level and permanent value. The packet binds character, session,
candidate ticket, set, membership instance, guild, variant, rank, actor,
provider, establishment, service, soul access and visit sequence.
Confirmation rechecks the speaker and proposal. Changed terms require
renewed consent. `guild_commit(accepted,current)` must validate its own
inputs and call the single-use guard immediately before its synchronous
commit. Retaining a callback across visits grants no authority. Missing
handlers produce technical unavailability. QUEST offers, housing and
armor cannot be registered through this interface.

Generated gold uses the original issuer. The outstanding QUEST operation
keeps `quest/guild_payable.gd` until delivery and acknowledges the exact
frozen result. Neither the quote nor FACT credits inventory. QUEST native
work remains blocked. A controlled ECON housing provider must check current
town, ownership and availability again in `allocate_home` before allocation.
A technical refusal keeps the selected home. An authoritative loss releases
it. The used fact survives sale. Native allocation still requires IMP-060.

Armor uses the character's order and stable rank independently of set or
membership instance. Picker IDs index a retained array and may name identical
pieces. ITEM verifies the current selection, body, profile, material and
collection admission before allocating one ID. The synchronous guarded
operation replaces the pool with a used fact. It never requires continued
custody of the delivered item. Blocked selections remain pending. A departure
suspends access and a later qualifying membership can resume it.

Only current orders enter the per-set travel index. Rebuild on hydration,
update on join and departure, release on retirement. Fare previews fold
the current order thresholds over priced regions once. Begin checks again.
After payment the owner finishes that trip under its accepted terms.

## Direct consequence delivery

Only CORE's installed entry provider is admitted for direct deltas and
absolute assignment in this increment. A content provider is never that
authority. Submit `change(provider, request)` with exactly session, target,
sequence (next positive integer), revision, mode (`delta` or `set`) and
signed integer amount. Order and clamp each consequence separately.
A revision conflict before commitment is a rejection. Consume target,
previous, new and actual. Observers see the committed value once per
nonzero change. Direct edits never affect LAW, allies, descendants or
parents. No RNG or propagation occurs.

The requesting provider owns consumption. Retry the same outstanding packet
to obtain the assigned result even after a later change. Call
`acknowledge(provider, scope, sequence)` once consumed. Keep only the scalar
cursor and outstanding pairs. Reusing a released sequence is obsolete.
QUEST retains its own operation state. The [execution contract](../quest/EXECUTION.md#admission)
covers the separate immutable issuer binding.

### Ordered quest consequences

[QUEST rewards](../quest/EXECUTION.md#reward-settlement) take the next
shared FACT sequence under the active session, character and content
dispatch. Only the CORE provider writes. The target is bound before
movement or resignation. Validate the current standing and graph revision
at intake. Retain the identical request and result through reconciliation
and acknowledgement. Consume the initiating actual delta for feedback,
including zero. FACT still publishes the affected recipients. No later
listener converts a successful guild job into standing or membership.

## Propagated consequences

Add **both** `policy` and `graph_revision` to the direct packet for a
versioned route. Only direct allows absolute sets. The exact target's
[final DATA policy](../data/FACTION_QUEST_INPUTS.md#political-inputs) governs
the request. Validate both revisions for a fresh request. A matching
outstanding packet bypasses freshness and returns its original detached
result. Conflicts fail. Preserve the initiating fields even if a native
policy omits self. `results` maps each affected ID to its previous, new and
actual values, including zero. [QUEST consumption](../quest/EXECUTION.md#faction-consequences)
must finish before acknowledgment. There is no durable pending queue here.

DFU writes visit indexed ally then enemy for each pair at ±half, truncating
toward zero. Group 9 gets full self then invokes 844. Others ascend to a
root or 108. Traverse that subtree preorder with full amounts for the
initiator, actual roots and questors 63/851/804/807/240/846, half elsewhere.
A leaf selection writes full self. A deity invokes 450 afterward. Each
generic call starts at its own slots. Clamp each write, including repeats.
Native paths combine before a single clamp. Commit all final values before
invalidating NPC refusals in one memory pass. Notify once per nonzero final
change in first-visit order for DFU and stable key order for native.
Reentrant requests cannot enter during notification.

## Relationships

Use `relationship(scope,first,second)` for detached outgoing booleans,
capacity per side, graph revision, effective slots and reciprocal war.
`common` counts distinct shared outgoing allies and enemies separately.
Each slot is empty `[]` or `[target, bits]` with authored 1, simulated 2
and war 4. Definitions remain immutable. The session overrides just the
changed endpoints and releases rows when they match defaults again.

The installed CORE provider submits `transition(provider,packet)` with
exactly session, revision (graph), first, second, action and cause.
The following operations are synchronous and draw no random numbers.

| Action | Cause | Result |
| --- | --- | --- |
| ally, rival | simulation | Both directions or neither. Reuse existing slots, otherwise fill first vacancies. |
| end_alliance, end_rivalry | expiry | Remove the reciprocal simulation source only. |
| end_alliance, end_rivalry | authored_expiry | Release just the first endpoint's authored direction. |
| declare | simulation | A province's outgoing rivalry with a bordering province starts one reciprocal war with a branch-local ID and beginning phase. |
| peace | native, dfu | End the active war. Native removes bit 4. Explicit DFU removes all matching enemy slots both ways. |

Fresh satisfied operations return unchanged. Stale or foreign requests
fail. Only committed changes publish `relationship_changed`, once for the
pair. No standing, rumors, political calendar or combat effect is implicit.
At each new opening Talk resolves the current standing target and compares
the greeting organization to each active guild. Direct ally/enemy categories
check either direction. Shared and two-hop categories follow outgoing links.
The refusal context includes the resulting category. An unrelated link
change alone never clears another speaker's temporary refusal.
Increment 2 owns progression. No active war survives its peace operation.

## Time and native state

One boundary is 9,676,800,000 game milliseconds from the preceding multiple
of that interval since calendar zero. [TIME](../time/SCHEDULER.md#chronology-budgets-and-recovery)
owns the exact ordered dispatch, reconciliation and release. FACT advances
its processed multiple once and changes eligible nonzero values in stable key
order. A qualified LAW sentence consumes each multiple without an adjustment.
Its separate release duration is ordinary elapsed time.

The ordinary local profile requires `base/standing`, schema
`standing-native-v6`. Capture effective relationship overrides and active
wars alongside settled values, social inputs, biography
reaction, processed multiple and [supported membership facts](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing).
Restore never replays changes, awards or visits. Outstanding delivery and
unsupported live reaction providers block capture. Migration and native
QUEST progress remain unsupported. IMP-037 Increment 3 requires a settled
[market publication](../time/SCHEDULER.md#regional-exchange) in government.

## Political settlement

Read `political(session, faction)` for current power, assigned ruler,
immunity, title and news region. Use `relationship` for live war and
directional sources. These are detached. A committed
`political_changed` reports the occurrence, timestamp, actual weekly
deltas or diplomatic changes and public facts. It is for observation only.
No automatic reputation, price, reward, legal or combat change follows.
[Regional settlement](#regional-conditions) reads prior published bands
and finishes before the optional daily ECON delivery.

The [TIME dispatcher](../time/SCHEDULER.md) uses calendar zero and
`floor(now / interval) + 1`, checked before multiplying. Settlement
includes the end and excludes the start. No twelve opening double
passes. At a tie normalize first, expire old notices, run weekly power,
then diplomacy. A sentence skips only standing adjustment.

Use [final inputs](../data/FACTION_QUEST_INPUTS.md#political-inputs).
Each check consumes one bounded percentile even at the limits. Compare
roll 1–100 to the clamped integer threshold inclusively. All divisions
below floor nonnegative terms. Read distinct outgoing allies and enemies
independently, including directional authored edges.

1. Weekly use a single pre-pass map. Add parent power / 10 (absent zero),
   ally total / 10 and bonus. Subtract enemy total / 10. For 80, 39,
   41 and 25 this gives 50. Roll 50 succeeds and 51 fails. Add or subtract
   one, clamp 1–100, expose actual delta including zero. No child extra.
2. Diplomacy freezes the prior wars by ascending serial. Visit actors by
   order and key. Within each actor use allies before enemies and slot
   order. For expiry evaluate a simulated pair only at the lesser key.
   Preserve authored sources, war sources and bordering province rivalries.
   Score is floor((floor(power / 5) + bonus + common × (distinct shared
   allies + distinct shared enemies)) / 5). Expire allies at 30 minus
   score and rivals at score. Power 80, bonus 41 and two common links
   give 12, so 18% and 12%.
3. In a second traversal try one candidate per available side. Draw
   uniformly from all participants including self. Skip self, full
   reciprocal capacity, ancestors, descendants, existing pairs,
   conflicting two-hop paths (opposite link kinds through an intermediary)
   and shared-root alliances. Alliance chance is alliance + score,
   rivalry is rivalry − score − 10 for a shared root (otherwise omit
   the last deduction). Thus 12%, 8% and 18% respectively in the example.
   The first accepted transition changes subsequent tests and capacity.
   No resampling. Visit outgoing rival slots again. The first eligible
   direction per bordering, non-allied province pair with available
   reciprocal space checks declaration at 100%. Beginning starts here.
4. For each nonimmune actor roll replacement − floor(bonus / 3).
   At bonus 41 this gives 17%. Assign one successor with a fresh serial,
   uniform bonus and retained name, preserving both identities for the
   event. Initial fixed individuals do not rename NPCs or signs.
5. Resolve only prior wars. Beginning advances to Ongoing without a roll.
   Thereafter check 95%. On a hit snapshot each strength as power plus
   floor(allied power / 5). In declaration order draw each own loss
   uniformly from 1 through max(1, floor(opposing strength / 10)).
   Subtract each from stored power with floor one. Compare strengths
   less their own loss with floor zero. Only strictly more than twice
   the other wins. At 60/32 and 50/15 allies the strengths are 70/35.
   Losses 2/1 leave 68/34, still fighting. Losses 2/2 leave 68/33,
   victory at stored powers 58/30. No bonus. Resolve peace in the same
   batch. Later wars see earlier changes.

Stage touched endpoint rows, war records, live values, the RULE stream
and required deliveries privately. Only then adopt, advance the cursor,
publish to NPC and QUEST and notify observers. The checked facade keeps
one assigned result until TIME accepts it. A rejected plan exposes no
rolls. Save the ordinals and current facts under the
[native contract](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing).

## Regional conditions

FACT.regional(session, area) returns a detached view with scope, content
ticket, effective native milliseconds, political revision, policy digest,
powers, current conditions keyed by kind, wars keyed by reciprocal ID
and the [ECON publication](../time/SCHEDULER.md#regional-exchange).
Empty conditions mean inactive. Keep the exact subject on each active
persecution and burning and on its terminal transition only. The war
index is rebuilt on diplomatic adoption, manual declaration or peace
and restore. The projection never publishes war news. WORLD.regional
uses the current assigned site indoors, settlement when present or
coverage outdoors, and the requested settlement for a remote query.
It returns no place identity or discovery. Unassigned, invalid and
unavailable are distinct. Resolve the index once per content ticket.
Location updates do no extra political work.

In the same private diplomacy candidate, **after** all battles, use
lexically sorted stable area keys. For each area snapshot A as distinct
outgoing ally power sum / 10, then process these checks in order.
Integer division truncates toward zero. Clamp each write separately to
1–100. Later checks see earlier writes, including shared temples. Emit
the total actual regional change per actor separately from weekly deltas.

1. Famine then plague. Inactive checks 2%, then only on success fails
   a ruler bonus + A guard to begin. Beginning advances to ongoing
   directly. Ongoing ends on bonus / 5 + A + current power / 5 success.
   Ending clears next pass. Plague charges the temple and province
   one on admission and on every beginning and ongoing input, including
   the move to ending. No charge for clearing. At power 80, bonus 40
   and A = 3, famine recovery is 27%. Plague starting then continuing
   leaves 79, 78, 77, 77, with a 26% third-step recovery check.
2. Persecution checks (temple − province + 5) / 5, then requires temple
   below twice the province. Success costs the temple one even if already
   active. At 65 versus 40 this is 6%, while 80 versus 40 cannot qualify.
3. Active crime costs the province one before checking
   ((thieves + brotherhood) / 2 − province + 5) / 5. A hit costs another.
   At 60 and 45 against 40, a continuing wave checks 3% against 39,
   leaving 38 on a hit. Each newly active or continuing region gives
   both guilds +1 after the regional pass.
4. Burnings use the same two charges on the coven. Read the coven
   before either charge. At 55 against 30 check 6%, leaving 53 for
   continuing success or 54 when clearing.
5. Count each participating region once per category. Use yesterday's
   completed bands from ECON. Apply merchant changes at three or
   more in order High +1, Low −1, any current famine −1, any war +1.
   Two High give zero. Three or four give +1 once. At 100 with three
   High and three Low, the result is 99. No automatic service, legal,
   disease or quest consequence. ECON then uses the committed powers
   for the next price step.

See [configuration](../data/FACTION_QUEST_INPUTS.md#regional-policy)
and [native state](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing).
