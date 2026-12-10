# Remaining utility spells — mod support review

Requested with the implementation on 2026-12-10. Scope is MAGIC-027's delivered
Open/Lock, Identify, Create Item, Soul Trap and Undead/Daedra banishment subset,
its real owner consumers, stock choices and required native records. This is a
focused review and repair assignment; no comprehensive checkpoint/export scope
was authorized. All ten findings below are repaired, with focused headless and
rendered evidence. Broader adapters and acceptance limits remain explicit.

## Extension points traced

`magic.definitions` and `magic.casting` bind a stable effect ID to a qualified
provider, settings and school/cost model. `magic.objects` supplies operation
policy, body/soul mappings and stable creation-choice IDs. `item.construction`
supplies individual soul-container capacity/priority/knowledge/labels. NPC body
groups classify banishment recipients. Normal ordered packages and later loose
overrides feed one validated atomic candidate, then the locked DATA generation.
Stock callbacks submit identities and scoped tokens; owners validate access and
commitment. Native participants validate compatible required models and facts.

Adding an effect using one of these qualified providers differs from introducing
a new executable provider. The latter still requires its actual owner and script
trust/capability qualification. Data cannot declare a new quest/artifact/item-use
adapter into existence.

## Findings and repairs

1. The soul-reference validator incorrectly demands globally unique body entries,
   even though each effect already selects its soul explicitly by stable ID.
   This prevented a mod from supplying an alternate soul for an existing monster.
   The maintained review fixture adds `mod-rat-soul`, maps it explicitly and uses
   real projectile/lethal delivery. Original failure:
   `magic-objects-headless-bdf407bb6f75449ba488046b5638ce28` rejects
   `mod-rat-soul` with “Unique resolved soul body required.” Removing that false
   uniqueness requirement preserves the actual explicit body/reference checks.
2. Soul contents have an individual ITEM owner. Collection overrides must not
   enable generic homogeneous stacking that omits those externally owned contents
   from its compatibility key. Reject unsupported stacking policies until an
   actual per-unit soul allocation adapter is qualified.
3. Temporary ammo's initial creation quantity is not a valid upper bound after
   legal compatible merges. Native/expiry validation must preserve ordinary
   per-unit arithmetic while still validating the selected body/profile/material
   and individual equipment quantity.
4. Soul utility currently reports any eligible monster useful, ignoring current
   same-source marks and the caster's actual available capture containers. Add
   source-aware, pure utility and an explicit configurable refresh threshold;
   do not draw capture RNG or inspect hidden defenses during AI selection.
5. Validate current claim/item deadlines against native TIME before replacement.
   Active claims also need the selected soul definition's compatibility guard,
   rather than accepting changed properties behind the same ID after a restart.
6. The Identify picker should use the same knowledge-safe disclosure as inventory
   and Info. Its generic kind label can reveal a soul container while its identity
   is still unknown. Preserve the offered revision and reject stale callbacks
   before payment; test partial batch recovery without another roll/debit.
7. Release completed per-target/per-item decisions as their cursors advance.
   Retain only waiting targets, current assigned work and the aggregate result
   needed by the outstanding consumer, consistent with the lifetime policy.
   Provisional native link guards also clear on scope retirement, including an
   obsolete reconstruction ticket. This last cleanup is source-inspected and
   exercised on ordinary native teardown; no injected post-hydration abort
   qualification is claimed.
8. Native source coherence needs the exact containing spell, authored component,
   source entry identity and captured chance. Claims now retain only those useful
   attribution facts; preflight recomputes their stable source and chance from the
   compatible spell/level. A different valid spell or merely bounded forged chance
   cannot pass as the original source.
9. Result-release ports must authenticate their actual consumer and current
   phase. Object delivery now requires the current MAGIC release; soul decisions
   require the completed CHAR lethal event; expiry requires fulfilled TIME
   dispatch. Rejected wrong/early releases preserve assigned results. Normal
   exact retries still release them promptly after fulfillment.
10. A canceled two-power door dialog reused a token derived only from preparation
    serial and door revision. Both can remain unchanged on reactivation or repeat
    on another door. Each dialog now advances the existing scoped cursor; old
    owner tokens cannot choose or cancel a later dialog even without the stock
    UI's independent layer check. This is one sequence cursor, not a receipt set.

All ten findings have focused repairs. Additional UI/body fixes omit unsupported
creation choices, reject a body with no applicable choice before payment, and
preserve Identify checkbox selection through a stock repaint. Soul deadline
queries cache only the current revision; TIME processes one recipient/possession
per dispatch and retains later same-instant work.

Implementation testing already repaired custody/expiry integration, the missing
`magic.conditions`/`item.loot` reference projections, qualified ground-drop/native
completion admission and actual source-removal/hostile/detection consumers. See
[the implementation ledger](MAGIC-OBJECTS-2026-12-10.md) for exact earlier reports.

## Evidence and limits

Headless review passed **128 assertions** at
`magic-objects-headless-4b28eedf522442d08421486ab0523311`; the final rendered
review passed **129** at `magic-objects-rendered-868e3b08cbdd4d0fa81793a2995d607a`.
These exercise actual added/reordered choices and stock checkbox/confirmation
callbacks, package/loose mechanical precedence, alternate soul properties,
mixed Open/Identify payment, unaffordable/empty batches, partial paid recovery,
pure utility, source removal, competing caster claims and lifecycle release.
The NPC competition fixture explicitly publishes a supported monster self-target
alias and actual carried-loot context. Its successful 100% claim without a
container stops death at one health and does not consume the player's later
container. After eligible source removal, its 0% claim precedes the player's 100%
claim, proving failed-first/next-caster arbitration without replacing any owner.
Lost capture acknowledgement retains only unfinished work; retry fills one
container without another draw. Wrong/early result release rejects and preserves
that assigned work. The separate real-door course passes **52 headless**
assertions, including old owner tokens after cancel/reopen without a revision
change; the stock layer check is not substituted for owner authentication.
It does not claim an autonomous NPC selection or the ordinary baseline self-target
policy. Final headless native writer/cold-reader checks pass **114 / 46** with
all recorded runtime inputs matching the delivered version. The final rendered
review also matches every recorded input; source-identity and scoped reuse details
are recorded in the delivery ledger.

Invalid publication passed three assertions at
`magic-objects-headless-f3359137f5f74540b1d47da8ec4784f6`, with the bad creation
reference diagnosed and no partial MAGIC catalog published. Individual-container
stacking, bounded but inconsistent native inputs and expired deadlines have
maintained boundary rejection checks. The original failures and exact inputs
remain available; they are not relabeled as passing.

No parent IMP, milestone, full feature readiness or comprehensive
verification claim is made. Item-origin artifact/Star mechanics, claimed quest
banishment, commerce and unloaded external custody remain separate qualified
adapter obligations rather than fallback implementations.
