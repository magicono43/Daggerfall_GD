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
* `qualify(scope, provider, set)` consumes a resolved provider key and
  explicit ordinary or vampire context. The default player uses ordinary.
  A hall maps to one exact guild. Select the top two distinct permanent
  skills and pass consecutive rows until the first failure. −1 means no
  row passed. This is a nonmember projection, with no authority over
  services, rank, membership or transformations. `qualification_current`
  compares against a fresh read including session, CHAR and FACT revisions.
  Increment 2 still needs active set ownership and revalidation at commitment.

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
`standing-native-v1`. Capture only settled values, social inputs, biography
reaction and processed multiple. The required stable key set must match.
Preflight verifies bounds, CHAR origin targets and social consistency and
the committed TIME endpoint. Restore in publication order, deriving exemption
and deadline again. Never issue changes or rerun grants. Direct delivery
and unqualified live reaction sources block capture. No old-save migration,
membership restore, native QUEST progress or propagation is supplied.
