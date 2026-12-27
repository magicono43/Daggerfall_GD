# Randomness contract

## M3 outdoor weather

TIME registers `weather` on the session climate provider. Resolve only
a required missing group for the current date, in the fixed sky order
with a bounded draw over validated season weights. WORLD retains the
result through travel, doors and load for that date. A current group
read, quote, skipped day without a consumer or AV update makes no draw.
The normal session RNG owner retains the stream cursor. See
[climate](../../main_project/scripts/time/exterior_climate.gd) and
[settled state](SAVE_NATIVE_OWNER_CONTRACT.md#settled-fast-travel).

## IMP-026 placed signs, 2026-12-23

[RULE-027](../design/systems/RULE/RULE-027.md) uses a private
[dfu-dfrandom-v1](../../main_project/scripts/rule/classic_random.gd)
source for one [LOC assignment](../../main_project/scripts/loc/building_names.gd).
Interpret a signed 32-bit seed as unsigned. Each shop and tavern picks B
before A. A proprietor consumes one intermediate raw draw and two Breton
parts, or three Redguard parts and the 75% fourth-part check. Fixed and
unnamed cases consume zero. Retain the accepted name and its components,
context, version and draw count. Discard the private generator immediately.
Never allocate a session stream, roll for uniqueness or replay draws on
publication, inspection of an existing mark, translation, expiry, editing,
map use or restore. See the [vectors and scope](evidence/IMP-026-2-MAPS-2026-12-23.md).

## IMP-057 provisional terrain — 2026-12-22

[WORLD terrain](../../main_project/scripts/world/TERRAIN.md) uses a
versioned stateless integer mixer on the signed sample address and
published seed. Stable plant IDs distinguish density, weighted selection
and variant trials. Resolve in ID order. Eligibility may depend on the
committed TIME season. Rebuilding, reordering definitions, rebasing or
reading samples consumes no gameplay stream and creates no SAVE cursor.

## PH-14 discovery maps — 2026-12-20

The local WORLD owner alone leases `world-discovery`. A valid random map
uses one bounded draw over sorted eligible location identities, including
a singleton. Inspection, fixed sites, known sites and an empty pool do not
draw. WORLD retains the selected location through an outstanding technical
retry and releases it on commit or abandonment. The session RNG retains
no discovery history. Other purpose derivations are unchanged.

IMP-026 Increment 1 filters the committed source region by map permission,
rule restrictions and current effective exact grants. Partial marks remain
eligible. Optional positive integer [weights](../../main_project/content/geography/DISCOVERY.md#inventory-maps)
use one bounded draw over the surviving sum and walk the same stable
order, with a default weight of one. A failed ITEM commit holds that choice
only for the same pending use. Loss of the selected target, publication,
session or window ends it without a new draw. A changed default is never
an implicit roll or grant. Loading starts no selection.

For 32 zero bytes, the independent Python `rpg-rng-v1` calculation yields
initstate `59f86488b9861892`, initseq `1a68dd4b14e99918` and raw decimal
outputs `4044494757 2067890663 4011839275 2382998222 362652345 238723910`.
[`readable_cases.gd`](../../main_project/tests/readable_cases.gd) checks
the engine vector, draw count, exact retry and release.

## IMP-020 tactics extension — 2026-11-29

`npc-tactics` uses unchanged `rpg-rng-v1` derivation and is leased only to CORE's
composed NPC movement owner. Existing purpose keys/vectors are unchanged. NPC
retains partial tactical draws, choices and decision windows; a route query or
technical retry cannot reroll them. See [movement](NPC_MOVEMENT_CONTRACT.md) for
clocks and provider boundaries. This does not deliver attack cadence or SAVE.
Independent Python hashlib/PCG calculation with 32 zero bytes yields initstate
`4a844a43264bef8c`, initseq `24b0d672e4f9a0e7` and first six raw values
`d0657120 687a400c a1e8d901 6067ae73 629c2246 40a2656d`.

## IMP-020 perception extension — 2026-11-29

`npc-perception` is derived by unchanged `rpg-rng-v1` and bound to the composed
NPC sensing owner only. Existing combat/progression/loot/quest/npc-generation
keys and derivations are unchanged. NPC retains illusion/Stealth check identities
and results; CHAR retains accepted practice receipts. No query-driven draws or
global actor stream is introduced. With 32 zero bytes the independent Python
hashlib/PCG calculation gives initstate `038e3b7282817983`, initseq
`3ca4048bbc0ea6bc`, then `6c882f59 e99271e4 6310963d a8c6d68c 40cbc7e4 85e8b5b8`.
See the [sensing contract](NPC_SENSING_CONTRACT.md) for eligibility and clocks and
the [execution ledger](evidence/IMP-020-INCREMENT-2-2026-11-29.md) for exact versions.

## IMP-027 placed names

NPC settles a name when a room assignment first commits. An authored
display name takes priority, followed by the published individual faction
name (type 4). For a generated name, `rmb-person-v1` uses gender bit 0x20,
the record's classic source address XOR (building key + MAPS location
ordinal), and the resolved regional or explicit bank. The building key
packs grid X, grid Y and building index at shifts 16, 8 and 0 with DFU's
zero-key sentinel. The seed selects parts using an isolated
`classic_random.gd` instance. No session, street, enemy or sign stream is
advanced. Distinct identities may have equal names.

For the [Gothway clerk](evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md),
flags 13, address 35475, key 196622 and ordinal 197 give male Breton
seed 232000 and **Uthywyr Ashford**. Burgley's merchant uses seed 29583
and **Edwyctor Woodhouse**. Stock banks come from the published character
policy. Explicit multipart banks require each selected part, allow zero
surname parts and preserve case, spacing, punctuation and Unicode.
On an aborted activation release the uncommitted names and cursor.
Read settled names on redisplay, retry, revisit and load. A compatible
bank change only affects future draws. See [the SAVE boundary](SAVE_NATIVE_OWNER_CONTRACT.md#placed-people).

## IMP-062 political updates

Append `fact-politics` under the unchanged v1 derivation. Only the
session FACT owner can branch this stream while busy, with the exact
suspended new-entry operation at revision zero or the checked TIME
dispatch. Generic handles and direct draws reject it. Publish a successful
branch once. Discard it on rejection. Unwind failed entry with its
candidate. Startup assigns one ruler per active key in final order.
Draw a uniform bonus first unless explicitly supplied. Use fixed initial
individuals where available. Otherwise compose through the shared name
bank with purpose `ruler`, gender (title + 1) modulo two and bounded draws
in biography part order. No reuse of placed-name classic modulo draws.

The [settlement order](../../main_project/scripts/fact/STANDING.md#political-settlement)
fixes candidate, percentile, replacement and bilateral loss draws.
No political draw for inspection, notice rendering, suppressed input,
ineligible opportunities or load. After load the fresh stream starts at
zero for future decisions. Capture persists current assignments only.
NPC dialogue uses its own existing purpose for response and selection.

### Regional draws

Continue on the same checked candidate after existing wars. For each
participating area in lexical order use famine, plague, persecution,
crime, burnings. Inactive long conditions check start then, on success
and when enabled, guard. Ongoing checks recovery. Other long phases
consume no draw. Enabled binary families with required subjects check
once each before the persecution ratio veto. Consume even a 0 or 100.
No draw for an unused DFU flag byte, deterministic publication variant,
feedback, read or hydration. [Examples](../../main_project/scripts/fact/STANDING.md#regional-conditions)
include shared power changes. IMP-037 supplies separate economy decisions.

## IMP-027 shared name inputs

[DATA-017 consumers](evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md) share
`data/name_banks.gd`. DATA publishes values and has no generation cursor.
A read of `char.biography` with `op=banks` selects only the requested IDs.
For placed generation pass the selected parts, bank ID, source seed and
gender to `Names.preview`. The private classic source is discarded with
the result. An absent mapping fails unless the caller has specified a
fallback. Resolve the subject's region, never the player's current region.

* Creation selects the exact race/gender mapping and a positive weighted
  pattern, then draws once per referenced set. Only Random requests new
  entropy. Explicit acceptance and manual entry belong to the draft.
  Absent optional mappings disable the roll. Broken supplied references
  and blank required sets fail publication.
* Biography uses the declared draft race bank, then `bn`, `mn`, `fn`
  and the separate Imperial list. Keep the assigned substitutions with
  the biography. Street ancestry and the navigation stream stay separate.
* Placed slots choose their own bank before the regional mapping. An
  explicit display override may hide an existing assignment without
  overwriting it. Optional Redguard tails use the 75 percent male rule,
  always included for women. Street rolls before components, biography
  and placed names after. Nord surnames use the male parts and `sen`.
* A sign keeps its recipe, regional culture and personal token. `%ef`
  takes its existing discarded draw then the given name on the sign's
  isolated source. An inspected sign never consults the current merchant.
* Future QUEST assignments must declare subject, purpose, bank or
  explicit context and a QUEST-owned generation input. Retain the result
  with the quest actor until its last consumer releases it. Text
  substitution uses that prepared value without generation authority.

## IMP-027 outdoor civilians

CORE binds two additional `rpg-rng-v1` purposes solely to
[the outdoor NPC owner](../../main_project/scripts/npc/civilian_population.gd).
Enemy construction keeps `npc-generation`. PCG32, bounded rejection and
existing purpose keys are unchanged. With 32 zero bytes, an independent
little-endian SHA-256 initialization and unsigned 64-bit PCG32 calculation gives

| Purpose | Initial state | Sequence | First six 32-bit outputs |
| --- | --- | --- | --- |
| `civilian-generation` | `6148cf543ebeaa10` | `23cd028664f1dbd2` | `6b6e83e6 bfa8bb45 7dedd3c1 eb77b037 bd2847f5 fcf47fde` |
| `civilian-navigation` | `ef82dfbbf0571249` | `3946ae3e134bbf9a` | `fe1ac8f3 1de7d2e3 097b5bc2 218d77f3 ef677bcf e73efe9f` |

- Navigation samples a direction and distance per candidate and a facing
  for a viable placement. Planning takes a turn/forward roll, rotation of
  the four directions and a street preference. Each eligible retry is a
  new planning decision. A held or paused step spends no planning draw.
- Generation starts only after a valid initial placement. Draw role, gender
  for that role, ancestry by sorted key, ordinary outfit if applicable,
  face and regional name components in order. Weighted selectors include
  singletons. A watch member uses outfit zero. A Redguard male first rolls
  for the optional final component. Empty required sets fail validation.
- One pending person may wait for frame decoding. Keep the assigned facts
  across ticks and recheck light, suppression, capacity, placement and
  visibility before granting an ID. On cancellation or capture discard the
  unfinished choice. Never refund spent draws or retain completed choices.
  A later admission gets a new decision. Capture current people and the
  actor allocator. Native session initialization uses the usual fresh
  material for future decisions. Loading the assigned people draws nothing.
- Art, visibility tests, display, detached reads, previews, stale callbacks
  and repeated outcomes consume neither stream. Lease incarnation is a
  session discriminator independent of gameplay random choices.

See [targeted observations](evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md).

## IMP-020 NPC generation extension — 2026-11-28

The additional purpose key is `npc-generation`, derived by the unchanged
`rpg-rng-v1` algorithm. CORE binds it only to the composed NPC construction owner;
it is separate from ITEM's `loot` stream. The original four derivations and vectors
are unchanged. NPC retains assigned level/health and partial construction facts;
RNG remains a revocable source, not an operation-result owner.

For 32 zero initialization bytes, an independent Python hashlib/int-mask
calculation yields initstate `da8451f57ae3c78d`, initseq `2c3d0d22f2c17769`, and
first six outputs `c960cd29 597a2d93 beb1e07e 61cb27f9 bbfbd07f de8311a7`.
The named NPC fixture verifies these values, owned-purpose binding and RULE-019
singleton/partial health draws. Exact execution status belongs to its ledger.

Selected for IMP-006 on 2026-11-18 under approved GAD-06 and the user's instruction to select the remaining algorithm. Windows is the initial verification target. These numeric contracts apply to future platform adapters.

## Selection and alternatives

Use **PCG32 XSH-RR 64/32**, identified in project records as pcg32-xsh-rr-v1. Its reference defines a 64-bit state, stream selection, initialization and rejection-based bounded output. A scratch calculation reproduced the published fixed-seed sequence. Preserve upstream attribution and license obligations when adapting implementation. [Reference implementation](https://github.com/imneme/pcg-c-basic/blob/master/pcg_basic.c), [published sample output](https://www.pcg-random.org/using-pcg-c-basic.html)

xoshiro256++ is a documented alternative with a larger state and jump facilities. The initial four purpose streams require reproducible integer draws and a small independently initialized state. PCG32 meets that need with direct reference vectors. No performance superiority is claimed. [Author's generator comparison](https://prng.di.unimi.it/)

## Numeric rules

Match the reference initialization and output functions with explicitly unsigned arithmetic, 64-bit wraparound and 32-bit output truncation and rotation. A language with signed integers must emulate those operations and pass the same vectors.

The bounded primitive accepts an integer bound b in 1 through 2^32−1. Compute t = 2^32 modulo b. Draw unsigned 32-bit values until r ≥ t, then return r modulo b. The raw primitive covers the full unsigned 32-bit range. Invalid bounds fail without a draw. RULE-001 obtains its percentile with bound 100 and adds 1. Larger ranges require a separately specified consumer adapter.

Rejecting an internal raw value is part of one logical bounded draw. A bound of 1 still consumes one raw value. Retained outcomes preserve the logical resolution rather than re-running it.

## Seed derivation

Seed contract rpg-rng-v1 takes exactly 32 bytes of session initialization material M. Normal new-session and successful-load initialization obtain fresh material from the platform's operating-system entropy service. Report initialization failure explicitly if it is unavailable. Fixtures supply M directly.

For each purpose p, compute SHA-256 over the concatenation of ASCII rpg-rng-v1, one zero byte, M, one zero byte, and the lowercase ASCII purpose. Initial purposes are combat, progression, loot and quest. Interpret digest bytes 0–7 as little-endian initstate. Interpret bytes 8–15 as little-endian and clear the highest bit to obtain initseq. Use the reference PCG initialization. Derivation consumes zero gameplay draws. Additional purposes require a distinct recorded key and the same independent derivation.

SHA-256 domain separation is the selected project seed policy. It does not guarantee that different streams have disjoint outputs or that fresh loads produce different rolls. Keep initialization material available to local test reproduction as required by DEV-014. Ordinary save data retains owner-required results and reconstruction inputs under RULE-002/003.

## Verification vectors

Reference seed initstate = 42 and initseq = 54 produces these first six hexadecimal unsigned outputs.

| Draw | Output |
| --- | --- |
| 1 | a15c02b7 |
| 2 | 7b47f409 |
| 3 | ba1d3330 |
| 4 | 83d2f293 |
| 5 | bfa4784b |
| 6 | cbed606e |

Restarting from that seed and making six bound-100 draws plus 1 produces 84, 98, 25, 56, 56, 67. Each raw output in this fixture exceeds the threshold of 96.

Project derivation fixtures use M = 32 zero bytes. Values below were calculated with Python integer masking and hashlib on 2026-11-18 after reproducing the upstream sequence. They verify the project derivation, with actual engine verification pending implementation.

| Purpose | initstate hexadecimal | initseq hexadecimal | First six raw outputs hexadecimal |
| --- | --- | --- | --- |
| combat | 2039abc61c3ee2dd | 01c2283509471122 | 863b652e 78d434fe 4231b50f 9bde62af 1404fe92 56575055 |
| progression | be16b5af20eec12f | 46fe8ea4d1103224 | ff0b25f6 8e983a84 62fc69c9 0e66c3a5 dbd3a6dd 92396db2 |
| loot | 2a2fbaee860b4fab | 6825f3e0b47b0bf3 | 75503fb1 6e1b6c39 32e421f2 c05d3b04 e8e299bf 596e4412 |
| quest | c200bbe304e500f1 | 17bd7651824d7846 | ed178ad9 b2f009c0 2c2b9c5f 610284ca 018b5f81 9709605b |

Use a controlled raw source containing 0, 95, 96, 199 for bound 100. The first bounded result is 96 after three raw requests, and the next is 99 after one. Verify invalid bounds leave source state intact and guaranteed percentile checks still consume one logical draw. Interleave any number of combat draws and compare the other three streams against their untouched vectors.

Classic compatibility retains RULE-002's separate generator, seed and mapping. Domain owners retain assigned results, attempt identity, eligibility and draw ordering. The selected algorithm alone provides no guarantee of identical outcomes after gameplay order or content changes.

## Implementation status — 2026-11-20

IMP-006 increment 1 implements the numeric contract in
[the RULE interface](../../main_project/scripts/rule/README.md), with actual
Godot 4.7.2 vectors under scenario `randomness` / fixture `randomness-v1`.
Unsigned state is represented by four little-endian 16-bit limbs. PCG raw outputs
use signed-64 host integers for the complete unsigned-32 domain. Classic ranges
support signed-32 endpoints with positive signed-32 widths, preserve remainder
mapping and reject overflow before drawing. The low-32 recurrence is equivalent
for every observable classic raw output; no original DOS parity is claimed.
The factory supplies explicit fixture material or checked OS entropy;
there is no automatic session lifecycle integration in this increment.

The three-increment acceptance sequence remains binding. Numeric delivery does
not establish CORE successful-load initialization, owner retention, formula-hook
publication or executable provider readiness. See
[increment evidence](evidence/IMP-006-increment-1-2026-11-20.md).

## Session integration — IMP-006 increment 2, 2026-11-20

The user accepted increment 1 and authorized increment 2 on 2026-11-20. CORE now
prepares ticketed candidate sources independently during new/load preflight and
activates them only after successful readiness/binding validation. Outgoing sources
are retained through rejected/cancelled preflight, preserved through pause/menu/
preference and ordinary scene work, and revoked when their session retires.
Per-draw consumer/scope/epoch/readiness checks reject obsolete handles. See
[the concrete lifecycle interface](../../main_project/scripts/rule/README.md#session-lifetime--imp-006-increment-2).

The fixed `randomness-session-v1` fixture verifies declared-purpose interleaving,
load candidate isolation, repeated fresh initialization (including identical
fixture material), stale completion rejection and controlled owner result retention.
A second process restores fixture facts and resumes outstanding delivery without
reroll or duplicate application. These are controlled owner/restore interface
checks, not production CHAR/ITEM/QUEST/WORLD or native SAVE compatibility.
No universal attempt history or automatic rollback is introduced. Formula dispatch
remains increment 3, requiring separate user acceptance/authorization.

## Formula dispatch completion scope — IMP-006 increment 3, 2026-11-20

The user accepted increment 2 and authorized the remaining bounded dispatch
increment. [FORMULA_DISPATCH.md](../../main_project/scripts/rule/FORMULA_DISPATCH.md)
records integer-formula-v1, the fixture-only hook, MOD identity/order eligibility,
clean candidate validation/omission, actual menu publication lock and checked
single invocation. No production gameplay formula inventory or executable package
activation is introduced. RNG algorithms, material derivation and source/owner
retention policies from the accepted increments are unchanged.

Pure hook callbacks receive no random source or session Objects and consume no
live gameplay draws. CORE validates current consumer/application/session bindings;
the invoker captures plain owner operation context and rechecks it after execution.
Errors stop the operation and gate recovery without fallback or diagnostic reruns.
Actual engine-aborted callbacks are verified in debug, always-observable engine
execution errors in release, and out-of-domain results separately. Release VM
checks can compile out; silent within-domain semantic errors are not detectable
and are not claimed caught. Expected fault diagnostics are tightly qualified;
additional/unmatched errors remain incomplete. See
[increment-3 evidence](evidence/IMP-006-increment-3-2026-11-20.md).
