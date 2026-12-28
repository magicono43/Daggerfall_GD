**Classic ambient bindings, 2026-12-20.** [Crosswalk and delivery](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md).
1/1 is periodic fatigue damage, 4/2 is magicka damage and 11/9 is
fatigue transfer. Sleep uses a projectile. Wizard Rend delivers magicka
damage before paralysis. Energy Leech credits actual loss up to capacity.
Convert display fatigue to internal units once. Keep the existing
CHAR-022-D07 rejection before newly depleting NPC fatigue. No new player
exhaustion or NPC collapse policy is implied.

# Resource damage, recovery and paired transfer

Implemented December 10, 2026 as a bounded MAGIC-017/018/019 contribution to
IMP-034/058. The existing [immediate receiver](MAGIC_IMMEDIATE_HEALTH_CONTRACT.md),
[periodic owner](MAGIC_PERIODIC_EFFECTS_CONTRACT.md) and
[casting pipeline](MAGIC_CASTING_PIPELINE_CONTRACT.md) remain authoritative.
This contract describes current supported behavior, not parent-task completion.
Focused results and deferred gates are recorded in
[the resource ledger](evidence/MAGIC-RESOURCES-2026-12-10.md).
The [independent mod review](evidence/MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-2026-12-10.md)
adds current custom package/loose unit and ratio evidence, with explicit scoped
reuse for unchanged transfer, periodic and native branches.

## Definitions and units

`magic.health:profiles` now supports explicit `pool` and `unit` together on
immediate `damage`, `heal` and `transfer` models. Their first-party providers are
`magic.resource-damage`, `magic.resource-heal` and `magic.resource-transfer`, all
version 1.0.0. Magnitude is required; optional ordinary on-cast chance is supported.
Immediate duration is unsupported. Existing health models without these two fields
remain implicit health/points; no old snapshot migration is introduced.

Supported pools are `health`, `fatigue` and `magicka`. Health and magicka input use
`points`. Fatigue input explicitly selects `display-points` or `internal-64`.
`resource_effects.gd` validates this combination and converts display fatigue by 64
once after retained numeric admission, before CHAR intake. CHAR always receives
fatigue in `internal-64`; transfer recovery uses the actual loss in those same
units and never converts that loss again. Converted maximum magnitude is checked
against CHAR's 1,000,000,000 domain before payment or RNG. Values outside the
supported pool/unit domain reject the complete publication candidate.

The delivered periodic providers also accept these fields. `regeneration` and
`damage-over-time` retain their existing duration, source compatibility, initial
payload, cadence, captured power and retained-defense rules. Fresh periodic
magnitude remains in its declared input unit until that particular pulse reaches
typed intake. Compatible extension preserves the next phase and adds no initial
payload. Strongest periodic selection compares converted accepted power within
the same action and pool; different pools do not suppress each other.

Damage changes current pools through CHAR, never their maxima. Healing caps at
current available capacity and discards excess, including full-pool zero gain.
Zero magicka is neither death nor permission to damage health. Existing
health prevention/death remains CHAR-owned. Fatigue zero routes through the real
CHAR exhaustion service; it is not classified using caster presence or a rest
veto. The user-selected NPC policy rejects depleting NPC fatigue before mutation
with `unsupported-npc-fatigue-depletion`; ordinary supported non-depleting effects
remain available. The exhaustion policy is separately published DATA.

## Paired resource transfer

An immediate transfer model additionally requires:

```json
"transfer": {"numerator": 1, "denominator": 1, "missing_receiver": "reject"}
```

The supported declared conversion is same-pool recovery, floored in authoritative
integer pool units: `floor(actual_loss * numerator / denominator)`, then capped
by receiver capacity. Numerator is 0..1000; denominator is 1..1000. Their bounded
product uses the engine's integer domain. Baseline 1/1 conserves actual loss;
declared mod ratios can intentionally change it. `missing_receiver` accepts
`reject` or the explicit mod alternative `damage-only`. No implicit fallback or
arbitrary cross-pool callback is supported.

`paired_transfer.gd` first resolves a valid living caster/receiver and required
boundary context before mutating the target. A known represented actor lacking
its required CHAR provider is a technical error. A confirmed absent/dead receiver
is a normal rejection under baseline policy. The target boundary settles before
its typed damage. CHAR's truthful `applied` amount, after saturation/prevention,
supplies the gain budget. Full receiver does not reduce the target attack. Zero
loss, overkill and discarded excess cannot become additional baseline recovery.

Target consequences settle before target receipt acknowledgement/release. The
pair then rechecks its receiver and settles its boundary before recovery. A
receiver removed after target settlement produces explicit `receiver-retired`
with no gain; the target is not damaged again. A required callback failure keeps
only the current phase and assigned results. Exact retry resumes target settlement
or gain acknowledgement without new loss, gain, magnitude or save rolls.

If the target's confirmed player death makes CORE terminal, the receiver's new
gain lifetime ends even if an NPC record remains represented. Finish the target
receipt, retain its actual loss/death, report `session-terminal` with zero gain
and release the pair. CHAR allows assigned receipt completion at that boundary,
not a new heal/attribute mutation in a dead session. This neither rolls back target
death nor invents receiver recovery. Ordinary NPC target death in a live session
still uses the settled actual loss for its living receiver's permitted recovery.

Attribute transfer reuses this ordered pair but delegates the target's actual new
drain and receiver's eligible same-attribute repair to MAGIC's attribute companion.
Its helper receipts are explicitly released by the health owner. Resource transfer
does not manufacture fortification or ownership of permanent attributes.

## Ownership, records and release

| Record | Owner and purpose | Required consumers | Release |
| --- | --- | --- | --- |
| Admitted delivery/current component | MAGIC health receiver; current source/power, save and assigned execution | Casting, typed CHAR, attributed reaction | Fulfilled delivery finishes; prepared flight may cancel |
| Current pair dictionary | MAGIC delivery; retained actual target result and unfinished receiver gain | CHAR settlement/recovery and attributed outcome | Component completes; no completed transfer history |
| Current pulse | MAGIC periodic helper; one genuine assigned payload | Timed calendar, CHAR, reaction | Timed owner explicitly releases fulfilled payload |
| Current resource pool/practice | CHAR; current gameplay facts | UI, MAGIC, SAVE, gameplay consumers | Actor/session retirement or later owner mutation |
| Fatigue collapse episode | CHAR exhaustion service; actual current consequence after handoff | TIME interruption, safe-hour/death owner | Actual episode completion/retirement |
| Active periodic contribution | MAGIC timed owner; source, remaining duration and next phase | CHAR pulses, HUD, Dispel, SAVE | Expiry, selected removal or actor/session retirement |

`health.resource_request_current(request)` proves the exact current direct,
periodic or paired target request to the exhaustion service. The provider exposes
`magic_resource_admit(request)` and `magic_resource_settle(request,result)`.
Settlement returns `terminal` and `interrupted`. A nonterminal collapse is handed
to the current CHAR episode, permitting the original intake receipt to release.
Remaining authored same-instant components and recipients still finish. Its
`interrupted` flag cuts off further TIME advancement; it is not permission to
discard paid bundle work. Actual terminal player death stops further execution.
The protected hour begins only after the outer delivery/TIME pass is released.

Committed outcomes carry canonical `pool`, `unit`, requested/modified/actual
amounts and settlement flags. Transfer adds receiver, actual gain and explicit
receiver result. UI/AV and hostile-source consumers observe those facts; they
cannot call a second damage/heal operation to reproduce feedback.

CHAR's read-only presentation projection also exposes its authoritative
`fatigue_scale`. Vitals labels/details divide fatigue by that scale without
changing current/max values or bar ratios. Six fractional decimals preserve the
smallest current internal64 unit (`0.015625` displayed points); full 6400 internal
fatigue displays 100. This is presentation conversion, not a second effect-intake
conversion or rounding of owned gameplay state.

Native SAVE captures current pools and active periodic sources/phases. A prepared
paid projectile remains governed by the existing flight boundary. An admitted
unfinished transfer or pulse blocks capture until its assigned work and required
consumers settle. It is not serialized as a completed receipt tree and no restore
replays an initial pulse, damage, gain, payment or practice award.
The joint timed/attribute current-state format is `magic-timed-native-v5`;
unsupported older formats reject with an explicit compatibility explanation.
Restore validates converted periodic magnitude bounds as well as raw captured
power, pool/model signature and source phase before readiness.

## Publication, content and AI

Resource models, effect definitions, cost school and first-party provider must
match through DATA reference validation. Models are detached, cached per current
content ticket, included in casting compatibility and used by the actual owner.
Package and loose overrides follow existing deterministic precedence/content lock.
Renaming labels or adding a new supported resource effect does not alter identity.

Shipped content contains immediate fatigue/magicka damage/healing, both pool
regenerations and ongoing damage, and health/fatigue transfer training spells.
`transfer-magicka` is an executable effect/cost/model extension without an invented
vanilla/starter spell. The fixture explicitly authors one to qualify that boundary.
Baseline training amounts and costs are project-authored, replaceable choices;
DFU MIT source is behavioral evidence, with no new claim of classic variant parity.

AI utility uses the selected pool's current deficit for healing, respects current
source/refresh/cap rules for periodic effects, and does not select empty-pool
immediate damage/transfer. It performs no save, magnitude or hidden-defense roll.
Assigned NPC non-health healing/regeneration uses `buff-self`; health recovery
retains `heal-self` and its health thresholds. NPC coordinator purpose/knowledge
remains separately validated by its owner. The focused fixture runs the actual
NPC selector at full health with fatigue/magicka deficits and checks both costs,
real pool recovery and early/full-source recast rejection.

IMP-034 adds a distinct [temporary attribute pair](MAGIC_ATTRIBUTE_DAMAGE_CONTRACT.md)
and Mace of Molag Bal. The latter measures actual magicka loss or, on an
empty victim pool, Strength loss. Only the wielder's accumulated benefit
expires after the last success. Victim loss follows normal recovery rules.
These use their own admitted models. Generic linked pool fortification,
cross-pool conversion/formulas, recurring transfers,
classic import, additional actor adapters and broad platform qualification remain
outside this delivered resource increment. They are not accepted via arbitrary
profile fields or silently treated as baseline resource effects.
