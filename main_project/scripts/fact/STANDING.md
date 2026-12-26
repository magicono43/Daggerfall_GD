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
Keep the resolved faction additions on the original CHAR record. Those are
propagated consequences. IMP-062 must settle the entire effect including
its initiating node. Applying even the first leg directly now would change
the semantics. Missing biography targets reject entry. AE and AF stay inert.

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

## Services and earned claims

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

## Time and native state

One boundary is 9,676,800,000 game milliseconds from the preceding multiple
of that interval since calendar zero. [TIME](../time/SCHEDULER.md#chronology-budgets-and-recovery)
owns the exact ordered dispatch, reconciliation and release. FACT advances
its processed multiple once and changes eligible nonzero values in stable key
order. A qualified LAW sentence consumes each multiple without an adjustment.
Its separate release duration is ordinary elapsed time.

The ordinary local profile requires `base/standing`, schema
`standing-native-v3`. Capture settled values, social inputs, biography
reaction, processed multiple and [supported membership facts](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing).
Restore never replays changes, awards or visits. Outstanding delivery and
unsupported live reaction providers block capture. No migration, native
QUEST progress, full FACT restore or propagation is supplied.
