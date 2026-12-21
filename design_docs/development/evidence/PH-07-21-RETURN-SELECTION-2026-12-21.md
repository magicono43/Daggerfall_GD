# PH-07 / PH-21 · Higher-level enemies on return

[Assignment](../handoffs/PH-07-PH-21-HIGHER-LEVEL-RETURN-ENEMY-SELECTION-PROMPT.md)
on `72a906914824639eb7bc8c3a723e26f46069eb9d`, 2026-12-21.
Work began at 04:52:43 EST. Only the supplied prompt was untracked.
Windows, PowerShell 7.6.9, Godot 4.7.2 stable ed1daf0bf. Changes are
uncommitted for review. No readiness, milestone or acceptance change.

See the [return performance follow-up](#return-performance-follow-up)
for the later investigation on `9bdc46f` and pre-change save comparison.

The five-block visit keeps its 25 fixed types. A successful walk back
through the entrance assigns 17 new random enemies at the earned level.
At level 16, stock classic produced six Spellswords, ten Archers and one
Vampire at the random markers. Alternate also produced Wraiths in the
controlled run. Leveling preserves existing enemies and corpses. Changing
the checkbox also preserves them and spends no draws.

## Short human route

1. In **Explore Privateer's Hold**, use a current-content character at
   earned level 16. Follow the [route to the exit arch](PH-21-CROSSING.md#short-human-route).
   Save inside. In pause → **Settings** leave **Alternate Random Enemy
   Selection** unchecked, then return to play.
2. Select Grab with **2**, approach within 3.2 m and release the left
   button on the opening. Walk onto the grass. Save outside. Turn back
   and use the timber door in the mound the same way. Explore the border
   rooms. The flag 3 Vampire is in placement 3, record 54.
3. Reload the exterior save with the option enabled and cross again.
   Look for varied occupants including the possible Wraith, Warrior,
   Barbarian and Orc Warlord. Repeats are possible. A save made after
   entering keeps its occupants even with the other option at load.
   Leaving and returning again creates fresh actors. Take wanted loot
   before leaving. Ordinary abandoned dungeon drops reset on return.

## Source and decisions

The pinned [DFU 1.1.1 scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/)
and derived mappings use the [Daggerfall Workshop MIT notice](../../../main_project/content/npc/DFU_LICENSE.txt).
The selected Bethesda files in `C:/Games/Daggerfall/arena2` stayed
external and read-only. No new assets, third-party code dependency or
original executable comparison. PROJECT-DATA-D01 permits the documented
DFU mapping and native stream policy.

* `Internal/DaggerfallDungeon.cs` 41, 301–315 supplies variance 4,
  clamped real L / 20 and a time-based block seed. `Utility/RDBLayout.cs`
  480–542, 1290–1462 reseeds classic with the dungeon header, fills
  256 dry slots before water, indexes by flat Flags and passes SoundIndex
  separately as spawn distance. Flag zero uses a fresh index 1–6.
  `API/DFRandom.cs` 34–77 and `Utility/RandomEncounters.cs` 91–114
  establish inclusive ranges, recurrence and HumanStronghold type 2.
  [RULE](../../../main_project/scripts/rule/dungeon_marker.gd) reuses
  `classic_random.gd` locally. An independent 31-bit calculation used
  bits 16–30 for both draws and compared all columns including 0 and 255.
* [MAPS decoding](../../../main_project/scripts/data/layout_placements.gd)
  and a separate raw little-endian read agreed. MAPS.BSA ordinal 69,
  MAPDITEM.017 directory row 30, key 50049 points to offset 10578.
  Two door records put the header at 10594. Its uint16 at +33 is
  **50050**. BLOCKS.BSA ordinals 1094, 917, 914, 911 and 920 are
  S0000999, B0000009, B0000006, B0000003 and B0000012 RDB respectively.
  The five placements contain 25, 3, 5, 5 and 4 markers. For all 42
  the independent read checked XYZ at object +8, type 3 at +20, pointer
  at +21 and all 11 resource bytes against the actual assembled binding.
  See R1 `raw-sources.json` and the [position register](PH-LEVEL-ONE-POPULATION-2026-12-19.md#how-the-42-positions-were-checked).
  R1 and R20 `effective-sources.json` have identical SHA-256
  `7e5a95c54c31043130540fe8e74898197aec0fc888379659cfed52abeed1e395`.
  Each fixed 199/16 uses the same low-byte type. The 199/15 flag counts
  for 1 through 6 are 3, 3, 1, 5, 3, 2.
* [Marker DATA](../../../main_project/content/npc/caster_population.json)
  uses the existing profile with a replaceable unsigned header ID and
  one ordered array. Publishing bands would duplicate overlapping columns,
  encode random thresholds as content and require synchronized edits to
  several rows. A 20-ID array preserves repeats and positions across
  both policies. There is no per-level copy of an actor. The separately
  published [rest table](../../../main_project/content/time/rest.json)
  agrees at every stock index. It remains independent. At L6 and 96
  the marker range is 0–7 and rest uses all 20 positions.

| Positions | Types in order |
| --- | --- |
| 0–4 | Warrior, Rogue, Rat, Grizzly Bear, Archer |
| 5–9 | Nightblade, Giant Bat, Spellsword, Centaur, Knight |
| 10–14 | Warrior, Rogue, Barbarian, Orc Warlord, Archer |
| 15–19 | Wraith, Spellsword, Orc Shaman, Warrior, Vampire |

[Window rules and v1 precedence](../DUNGEON_POPULATION_CONTRACT.md#new-dry-visits-2026-12-21)
cover inclusive bounds. The independent [oracle](../../../main_project/tests/ph_stronghold_cases.gd)
checked 80/81/95/96, L18 upper 19, L19 overflow and saturation at 20.
R20 additionally passed the actual WORLD selection path with isolated
bounded draws for synthetic flags 0 and 255 and an identical pending retry.
No such synthetic flags were added to PH.

| L | Local column at flags 1–6 | Alternate columns |
| --- | --- | --- |
| 1 | 1, 2, 1, 4, 2, 3 | 0–5 |
| 2 | 1, 2, 1, 4, 2, 3 | 0–6 |
| 5 | 5, 5, 8, 3, 5, 3 | 1–9 |
| 6 | 6, 6, 9, 4, 6, 4 | 2–10 |
| 16 | 16, 14, 19, 14, 16, 14 | 12–19 |
| 17 | 15, 11, 15, 18, 16, 17 | 13–19 |
| 19 | 15, 16, 15, 18, 16, 17 | 15–19 |
| 20 and 4096 | 15, 16, 15, 18, 16, 17 | 16–19 |

Classic shares one deterministic 256-slot result for each profile and
captured level within the call. The independent choice truncates
20 × clamp(L / 20.0, 0, 1), including B = 20. It uses the current
`npc-population` stream in placement/record order under RULE-003.
This deliberately differs from Unity's ticks and random sequence.
No session stream is reseeded for an entry.

## Integration and release

* DATA checks the entire distinct pool, including high columns, body,
  flight, equipment, art and capability joins. LOC checks each enabled
  binding, flag coverage and original identity, pose and payload guards.
  It resolves each profile once per declaration pass. Each slot retains
  its full reachable set. Prepared declarations belong to the layout
  ticket. Native point reads use the existing layout/content index.
* WORLD captures CHAR once under covered preparation for the returning
  visit. AV and population construction use that level. The pending copy
  ends on cancellation or announcement. New Explore preflights against
  the level-one scenario. The accepted setting cannot change during
  population delivery. Local profile lookups, guards, columns and active
  windows die at the end of initialization or validation.
* A selected marker is held through NPC delivery. MOVE may try only that
  slot's authored poses. In R20, with the other 41 residents, player and
  doors present, 254 of 255 combinations used the first pose. Only
  `placement-00002/record-00017` with an Orc Shaman needed the first
  alternative after unsupported ground. All Centaur capsules fit and
  Bat/Wraith centers matched their flight offsets. Incumbents blocked
  17 probes. All 30,600 cross-marker capsule pairs passed the conservative
  overlap check. No selection draw came from geometry review.
* The [construction contract](../NPC_CONSTRUCTION_CONTRACT.md) and
  [loot contract](../LOOT_ASSIGNMENT_CONTRACT.md) keep class level,
  monster level, HP, quality, issued equipment and keyed loot with
  NPC/CHAR/ITEM. `Game/Entities/EnemyEntity.cs` 67–76, 380–385 assigns
  class spells by min(6, floor(assigned level / 3)). Nightblade now
  shares [Spellsword's seven lists](PH-08-16-AMBIENT-ROSTER-2026-12-20.md#spells).
  L1 still grants 015/019. L16 grants 007/009/013/032/057. The oracle
  checked levels 1–22, including last-tier saturation. R3 verifies
  shorter override clamping explicitly. Monster books remain separate.
* A restored or just-returned caster can be saved before any AI tick.
  NPC prepares the actual MAGIC book and zero-phase cadence before
  delivering a new resident. Rollback withdraws both. These facts live
  with the actor until owner release. Existing active and dormant records
  retain original level, slot (flag or −1), type, status, source and
  profile guard for WORLD, NPC, ITEM and SAVE. The guard covers the durable
  resolved definition including the seed, original level and effective
  correlation. Validate seeded types locally and independent membership
  against the original window. Check NPC source, definition, levels and
  custody without inferring yesterday's setting from today's preference.
* Departure retires live residents including ambient encounters. Dormant
  status, claims, corpse and item obligations last until successful reset.
  The [exclusive retry reservation](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return)
  holds selected types, presence, empty results and appearances while
  delivery is outstanding. Capture and competing draws are blocked.
  Reconstruct on isolated stream branches, compare before publishing and
  advance live streams only on success. Changed level or setting,
  retirement and successful delivery release the reservation. Allocation
  identities remain monotonic. No persistent column list, RNG snapshot,
  replay, SAVE migration or extra history.

## Real crossings and continuation

R5–R11 used the stock Explore entry and five-block layout. Accelerated
practice used the sheet, real conversion, reward draws and confirmation
(36 conversions to L16 in R7). The short course uses the established
controlled Recall approach, then aims at the real arch, exits, walks
about 1.55 m outside and re-enters. It does not traverse the whole dungeon.
Writers started with the opposite setting, changed it through the pause
control, and took one controlled chance check on the real ambient
consumer's lease. Rest interruption is covered separately. A detached
oracle advanced over prior raw draws, then checked every fixed and random
assignment, corresponding actor, level, HP, MOVE, visual profile, bow
stock where applicable, caster grants and treasure level.

* R7 started the classic return after 17 independent opening draws and
  one ambient draw. Its population count remained 18. R8 started at 1
  and finished at 18. Its random columns in canonical order were
  `18 16 19 18 15 13 18 19 13 15 12 13 12 16 18 16 14`. Flag 2 alone
  hit 18, 13 and 12. No duplicate weighting was discarded.
* R4 preserved the active visit after refused departure and checked
  disposition, claims, notes, drops and repeated reset with a controlled
  L2 input. R9 used short support and no alternatives at two sources.
  Required Spellsword exhaustion held the choice and an optional Archer
  absence. Earning level 17 superseded the reservation. A Wraith then
  occupied the required slot, a Warrior remained explicitly absent and
  41 residents were current. R10 cancelled before assignment, interrupted
  after physics at the first random source, then refused a fully assigned
  return. It compared 25 completed sources and the partial selection,
  then all 50 decisions and eight appearances. A checkbox change released
  old work. An exact alternate retry delivered each actor once. Failures
  left the exterior usable, reset due, prior items and books intact and
  all three streams unchanged.
* R7 and R8 each produced three generations. Each loaded in a separate
  process after a title-panel preference change. At ready, pre-exit and
  outside retained original level 1 despite current CHAR level 16.
  Returned residents kept the L16 choices, assignments, inventories,
  grants, learned IDs and cadence. The exterior kept its disposition
  without simulating residents. Counts for `npc-generation`,
  `npc-population` and `loot` were zero at load. Only walking back in
  selected again. Tests on detached captures rejected stale profile,
  wrong level, wrong actor link, mismatched archetype, invalid window
  member, forged flag, mixed valid branches, required absence and a
  mismatched departed slot. The live state and streams stayed intact.
* R7 and R11 returned readers fought the restored Spellsword in a
  controlled clear lane. The spell cost 22. Controlled lethal damage
  exercised normal death and retrieval. Item 272 survived the next reset
  in player custody. The corpse persisted across a preference change,
  then retired at reset. Repeated classic inputs gave the same types and
  flags with fresh actors.
* R11 used Forward+ D3D12 on Intel UHD Graphics 630 at 1152 × 648.
  Reviewed `returned.png` in the stock room. A held inspection camera
  with temporary light showed the actual grounded Spellsword at 3/14
  and Vampire at 3/54 in `marker-dungeon-spellsword.png` and
  `marker-dungeon-vampire.png`. The reader's `ambient-spellsword-cast.png`
  comes from the reused combat fixture. The marker actor showed
  TEXTURE.476 record 20 frames 0–3 at ticks 192, 196, 200, 204.
  Spell 013 released at 204 and impacted at 221. The headless pair
  was 211 and 228. R8 `restored-exterior.png` shows the clearing during
  the existing scrolling load notice. R20 also shows the L1 border
  occupant in `population-border-placement-00003.png`.
* No player-facing UI or strings changed. Startup still loads
  `npc/alternate_random_enemy_selection`. The actual Settings checkbox,
  owner acceptance, stale-control rejection and return to play were
  exercised. R11 `population-default.png` shows the enabled opening
  choice just before the switch off. The [DFU setting trace](PH-ENEMY-SELECTION-SETTING-2026-12-19.md#stock-behavior)
  still applies, including the scrollable panel and immediate saving
  versus DFU's on-close commit. No new DFU screenshot match or subjective
  audio, full traversal or human play approval is claimed.

## Mod review and repairs

1. A correlation-only edit after a legacy weighted, switchable replacement
   could retain the previous six bindings and reject the valid new policy.
   The NPC adapter now clears inherited bindings on that edit too.
   R16 exercises both prior branches and the subsequent patch. On ordered
   inputs a correlation-only patch selects weights from the first six positions
   at every level. Replacing only the ordered array retains a seed but clears
   an inherited flag map. Explicit empty bindings disable switching.
2. R12 reported a Wraith air/ground mismatch twice. The extra population
   report could blame locomotion for an actor movement edit. The direct
   actor join now owns that diagnostic. R16 deliberately broke Wraith
   locomotion, Spellsword movement and column 19 despite later loose
   provenance on each. Exactly three failures identified the installed
   `marker.review/markers.json` fields. An earlier 19-position file
   also failed atomically. Omitting only the broken file rebuilt a valid
   candidate, retaining annotations and a separate rest-only Rat edit.
   Changing source revision invalidated the prepared ticket and omission.
   Adapter probes reject extra, missing or mixed positions, conflicting
   policies, malformed or out-of-range seeds and ambiguous bindings.
3. R13 installed the [README table](../../../main_project/content/npc/README.md#ordered-level-table)
   through `data.npc-archetypes-v1`. Thief at 10, Vampire at 18 and
   Nightblade at 19 expand the eligible set to 16. The actual L16 flag 3
   actor was a Nightblade. It used the stock bow first. After cold load,
   switching to independent selection on the next visit produced three
   Nightblades from position 19. R14 added `Overrides/markers.json`
   changing 19 to Knight. Two Knights replaced the corresponding R8
   Vampires on the alternate visit. After restoring, the next classic
   flag 3 was a Knight. Both paths exercised real discovery, a later
   unrelated annotation, locked detached reads, refusal after assignment,
   exact retry, actual saved grants and the other branch on a fresh entry.
   Both left the stock rest table unchanged. The README JSON was compared
   with the installed R13 file.
4. Removing the expansion from a copied R14 save changed NPC's stored
   source closure. R15 expected a later WORLD or content refusal. Source
   inspection confirmed `npc/native_persistence.gd` first checks exact
   slot definitions. R17 required the specific `invalid_npc_native`
   failure and independently checked WORLD's profile rejection with the
   original visit ID. The live paused world, pose and RNG survived.
5. R18 used the existing reverse-order StrongholdNightblade array and
   inferred correlation. Flag 3 still won at L16 with alternate enabled.
   A loose spell-first override released 013 at tick 16 for 22 points.
   R19 used 3:1 Nightblade to Rogue weights with shared flags. Six draws
   moved the stream from 7 to 13. Flags 2, 3, 5 and 6 selected Nightblade.
   Flags 1 and 4 selected Rogue. R22 checked the updated disposable Orc
   flag fixture on its three historical approaches.

## Measured cost

R0 preceded all edits. R21 repeated exactly
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus room`
with the same Godot binary, import cache, stock Explore, 32 zero bytes,
DATA opening clock, cap 60, normal observer, new disposable storage and no
competing work or extra capture. See each root's `source-identity.json`,
`room-fixture.json` and `room-result.json`. Identity file SHA-256 is
`f9311e5b08e8bda1eee62befb043be464065da510210816518a0ec9dfa70afab`
for R0 and `8b111f2a1a77eef25421c13f5336a63d90a844b8aaef66a7d1b94812408ea874`
for R21. Each retained all five blocks, 365 models, 42 actors, eight
piles, the exit-room walk and the arch round trip. The R21 additions
compare all 42 live assignments to the original objects and check zero
draws after timing ends. Geometry, automap segments, items and treasure
digests agree. The source digest changes with the new profile guard.

All values below are milliseconds, one observation per course.
Population is `treasure − population` in the return sample. Worst is
`worst_frame`. Playable and first playable are the separate observer
marks from acceptance. Entry is the initial provider measurement.

| Headless visit | Types per random source | Entry | Population | Worst | Playable | First playable |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| R0 classic L1 | 6 | 2943.587 | 712.292 | 839.567 | 2247.889 | 2282.347 |
| R21 classic L1 | 15 | 3002.651 | 705.055 | 829.934 | 2227.358 | 2261.170 |
| R7 classic L16 | 15 | 3671.959 | 1399.333 | 1664.951 | 3472.234 | 3508.876 |
| R8 alternate L16 | 15 | 3003.098 | 1017.035 | 1260.212 | 3208.722 | 3244.084 |
| R13 installed classic L16 retry | 16 | 3289.884 | 1309.277 | 1508.556 | 3254.569 | 3289.397 |
| R14 loose alternate L16 retry | 16 | 3028.230 | 924.546 | 1164.221 | 3098.132 | 3133.207 |

* Six to fifteen types increased LOC's random source memberships from
  102 to 255. The union including fixed types grew from 11 to 19.
  Initially preparing every texture at L1 raised the possible image count
  from 760 to 1140. R4's first successful L2 return reused 580 and decoded
  560. Catalog counting traced the extra 380 to Centaur 55, Warlord 60,
  Spellsword 80, Wraith 45, Vampire 60 and Shaman 80. Knight and Barbarian
  share Warrior art. The final preparation still checks all bodies but
  qualifies images for the union of both settings and all percentile
  ranges at the captured level. R0 and R21 both reused 580 and decoded
  180. Qualification from `owners` to `qualified` was 295.042 and
  294.176 ms. Initial entry was 59.064 ms higher, about 2%. These single
  observations do not establish a repeatable speed change.
* The elevated returns still have a substantial covered-frame cost.
  R7 and R13 open with alternate and reuse 760 images, decoding 380.
  R8 and R14 open with classic and reuse 580, decoding 560. No current
  texture exists after loading outside. R7's exterior reader decoded all
  1140 at the next entrance. HP alone changes from 42 draws at L1 to
  342 for R7's 20 classes or 252 for R8's 14. These counts follow from
  actual rosters and RULE-019. The level-16 Warlord uses monster HP.
  Equipment, loot and immediate books also vary. R19's two-type pool
  produced 21 classes and 1288.331 ms of population despite zero new art
  decodes. R13/R14 first attempts measured 1268.783/948.158 ms before
  the deliberate refusal. These are workload comparisons, with different
  occupants and retry state. No isolated causal timing for HP or ITEM.
* Full `select_folder` preparation with fresh storage took 13.971 s
  in R21, 14.661/14.171 s in R7/R8 and 16.176/16.226 s in R13/R14.
  The installed five-type flag fixture also took 16.190 s, the loose
  two-type fixture 13.920 s. The package runs include discovery and
  validation, so the extra time cannot be attributed to one added type.
  R13/R14 published 91 resources and 40,593 records. Only existing
  shipped values changed. No added DATA domain, resource or record and
  no reviewed-inventory change. The R0 launcher had no separate setup
  timer. Its fixture-to-process-end span was about 37 seconds versus
  38 in R21. Cold process compatible returned loads including the picker
  took 6.507/6.861 s in R7/R8 and 6.743/6.511 s in R13/R14. The
  reader setup reused its writer's storage. No selection work is
  scheduled while idle. No platform budget or broader profile claimed.

## Verification ledger

R numbers index exact directories relative to `main_project/tests/`.
The directory mode applies unless marked otherwise. From the repository
root use `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus <selector>`.
For rendered stages use `-Mode rendered`. Each `reader`, `outside` or
`returned` is a new invocation with `-ReadRun main_project/tests/<writer directory>`.
For `high-changed` use the indicated separate source writer. Population
rows use `verify_ph_population.ps1` with the same mode/focus syntax.
R3 uses `& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-writer -Nightblade`
and its independent reader. Counts denote passing assertions unless
marked failed. Each selector has a fixture, result and logs. Crossing
readers preserve separate source identities. The engine's known Windows
root certificate store message was allowed by the existing launchers.

| Run | Exact directory | Selector and outcome |
| --- | --- | --- |
| R0 | `.checks/ph-crossing-headless-3812e5a1c5464125a134c78e1ec0fd32` | room 828 before edits |
| R1 | `.runs/ph-population-headless-07a43e934f2b4bbbb443d7025a435323` | population inventory 912 and raw byte audit |
| R2 | `.runs/ph-population-headless-25b7b80f69284be3b2dff8694de1b06f` | population stronghold 586, alternate seed 01 then 31 zero bytes |
| R3 | `.runs/ph-rest-headless-ef08c80507eb483883e0f1997729aede` | rest encounter-writer 75, encounter-reader 33, seed 46 then 31 zero bytes in hex |
| R4 | `.checks/ph-crossing-headless-af62f32726dd4f4a9f68bda29541a5d8` | disposition 208 |
| R5 | `.checks/ph-crossing-headless-7bd9ea22df10474faeaba1cc7f398771` | high-setup 77 |
| R6 | `.checks/ph-crossing-headless-eae3dd69c5e840b6b0ac800d43a9a042` | high-classic failed, Archer fixture expected short bow |
| R7 | `.checks/ph-crossing-headless-9b86753d0c154f20982c1a0186d5eb80` | high-classic 358, returned 301, reader 54, outside 250 |
| R8 | `.checks/ph-crossing-headless-03aec7bc563143e0a72a83735f8f3031` | high-alternate 354, reader 54, **rendered** outside 250, headless returned 46 |
| R9 | `.checks/ph-crossing-headless-bdfe4a871e6f4cb09b3e67e20e8a9899` | high-blocked 148 |
| R10 | `.checks/ph-crossing-headless-adc7705643a640febeeffecc443ea0b2` | high-retry 430 |
| R11 | `.checks/ph-crossing-rendered-1a1299465dab4dad8e2619282dbb99bc` | high-classic 364, returned 305, both rendered |
| R12 | `.checks/ph-crossing-headless-630df630bd0e44c7a73c66a8441c6117` | high-validation 25, duplicate diagnostic identified |
| R13 | `.checks/ph-crossing-headless-a0aa86516224437ea1c8ad98a562e072` | high-installed 338, returned 281 |
| R14 | `.checks/ph-crossing-headless-58eca8ce947645bd9413afa981c5ef91` | high-loose 334, returned 269 |
| R15 | `.checks/ph-crossing-headless-a404824c1abe4184afea7a5477992480` | high-changed from R14 failed, refusal owner expectation |
| R16 | `.checks/ph-crossing-headless-c5481de78c7441feb54f3fb3edd0764a` | high-validation 32 after repairs |
| R17 | `.checks/ph-crossing-headless-9377c404aa88477cb1b732171f28c6dc` | high-changed from R14 18 after correcting owner check |
| R18 | `.checks/ph-crossing-headless-c95ef37542b14f5294a9f9294256b9e0` | high-mapped 303 |
| R19 | `.checks/ph-crossing-headless-c5a5b8ecfad844f29e9edba0de40d98d` | high-weighted 330 |
| R20 | `.runs/ph-population-rendered-44c89e34a82546238411429633ac8ba6` | population inventory 942 rendered, isolated flag probes, detailed clearance |
| R21 | `.checks/ph-crossing-headless-0bdc8cb6655b4fa7bd5d515e78b71c9a` | room 871 after integration |
| R22 | `.runs/ph-population-headless-e749c6b0d9644b108c8ace4d38d8a9e9` | population orc-doors 323 |

## Evidence boundaries and retention

The Godot console SHA-256 was
`c8f0a6bc45a19b33541501e57f6f7cd972ab18453743266339d495cbbe846643`.
Selected external SHA-256 identities follow.

| File | SHA-256 |
| --- | --- |
| MAPS.BSA | `8b5550bfcac03b6f605842568fdbfb7cc6bbed7ace5999c33c900ad286fc24be` |
| BLOCKS.BSA | `6f5a4c8d9401c1b00ef83eaac9b0c6c32f53cef6eaa4c7d7027deb739bde4795` |
| MONSTER.BSA | `fcb88bf1bea9845675255c19f838deb414b63fb2df7c6977ab10f21155b6e90f` |
| SPELLS.STD | `d8b34e983a9c646c7e145f862f3c410a046ea889b429f84740c9ff3d3ec3dd47` |

R1–R4 preceded the narrower AV preparation. Their source, rest, opening
and disposition checks stand. R20/R21 and the elevated courses measure
or exercise the final AV policy. R6 failed the equipment comparison
because the test assumed all archers use the class short bow.
Corrected it to require the stock Archer long bow 130 with 12 arrows
and other enabled classes' short bow 129 with eight. R7 supersedes it.
R15's failed expectation was replaced by R17. Neither failed attempt
counts as passing. The R16 fixes affect invalid joins and legacy patch
composition. They leave the shipped ordered inputs, column replacements,
positive slot selection, guard and restore mechanics in R7–R14 unchanged.
R16–R19 check the repaired paths. R20 and R21 add fixture-only probes.
The later Orc fixture consumes the same opening oracle. No old job
is represented as execution of a later build.

Final checks matched all 22 changed product, fixture and launcher files
to recorded source hashes across R3, R21 and R22. The two shipped JSON
files retained their domains, paths, IDs and counts (1 and 33). Both
launcher parsers, changed links, exact run references, new-file whitespace
and `git diff --check` passed.

The [ambient roster ledger](PH-08-16-AMBIENT-ROSTER-2026-12-20.md#verification-ledger)
on `c6edee6d078d2c801329cacb7d846d0e715e2018` supplies unchanged actor,
visual, spell, equipment and ambient behavior. In particular its R50
`ph-rest-rendered-3f58047142a045108cb44934daffcb97` and R51
`ph-rest-rendered-472944f840c0433d9a5efd4ab5ac3a6c` cover the equipped
Spellsword and airborne Wraith cold checks. Those results concern ambient
actors only. The old single-tier Nightblade assumption is superseded.

### Files for review

* Under `main_project/content/npc`, `caster_population.json`,
  `stronghold.json` and `README.md` supply the profile, tiers and examples.
* Under `main_project/scripts`, `rule/dungeon_marker.gd`,
  `data/enemy_archetypes.gd`, `data/dungeon_population.gd`,
  `loc/dungeon_population.gd`, `world/dungeon_population.gd`,
  `world/dungeon_visit.gd`, `session/m2_entry_provider.gd`,
  `npc/enemy_construction.gd` and `npc/spellcasting.gd` implement the
  change. See also `world/ARRIVALS.md`.
* Under `main_project/tests`, `ph_stronghold_cases.gd`,
  `ph_marker_placement.gd`, `ph_population_setting_cases.gd`,
  `ph_orc_door_cases.gd`, `ph_ambient_roster_cases.gd`, `ph_rest_cases.gd`,
  `ph_crossing_cases.gd`, `ph_return_cases.gd` and `ph_return_mods.gd`
  support the focused courses. The two updated tools are
  `verify_ph_crossing.ps1` and `verify_ph_population.ps1`.
* Development records include the dungeon population and NPC construction
  contracts, PH review, PH dependencies, PH-21 crossing evidence, this
  record and tasks IMP-020/023/025/039/041/061.

### Cleanup and open gates

All owned launchers exited. Four population runs used their direct
compaction reports and `disposable-inputs.zip` archives. For the other
19 exact roots, containment, child status, no-reparse, process and
exclusive-file checks preceded cleanup. Verified 154 retained entries in
19 `retained-inputs.zip` archives by reopening and comparing hashes.
Removed 197 files in 38 inactive user and runtime directories. Rechecked
the retained reports and archives. Across these 23 roots, 331 files
remain (25,218,651 logical bytes, 22 captures). For a crossing reader
reuse, restore the archived `user/` contents into the same inactive writer
directory before invoking `-ReadRun`. No copied build, export, user data
outside these fixtures or global storage audit.

Human acceptance is open. Water, other locations, new species, coatings,
[deferred Vampire exposure](PH-08-16-AMBIENT-ROSTER-2026-12-20.md#open-boundaries),
real QUEST protections, teleport, general streaming and combined PH-20
continuation remain outside this delivery. PH-25, comprehensive feature
or project qualification, broad regression, performance or platform sweeps
and Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**.

## Return performance follow-up

Requested on 2026-12-21, starting at 05:46:41 EST on clean
`9bdc46f02b13525c5ce594b61aaea11aeac3ce90`. Keep the existing visit
transaction. The largest measured savings came from reducing repeated
CORE and ITEM work during population and temporary allocations during
appearance preparation. No split across simulation frames, change to the
eligible roster, new asset, altered definition, persistent cache or SAVE
format change.

### Matched measurements

Run `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus high-classic`.
P0 preceded edits. P3 has the owner changes. P7 also has the decoder
change. These used Godot 4.7.2 stable ed1daf0bf on Windows, normal crossing
observer, 60 FPS cap, stock Explore, new disposable storage, 32 zero seed
bytes, DATA opening clock, same installation and no competing job. Each
opened L1 alternate, earned L16, changed to classic, took one prior ambient
gate, used the controlled arch approach, exited and returned through the
normal doorway. All retained 25 fixed and 17 random sources, 15 eligible
types per random source and eight piles. Preparation resolved both settings
at this level, reused 760 textures and decoded 380. No art was postponed.

Milliseconds from `high-classic-result.json`. Qualification is
`qualified − owners`, population is `treasure − population`, worst is the
observer's longest frame interval and first playable is measured from
acceptance. The observer samples staged counts just after the population
timestamp interval ends. P11 is independent rendered evidence.

| Run | Initial entry | Qualification | Population | Worst | Playable | First playable |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| P0 | 3219.794 | 586.888 | 1261.757 | 1473.916 | 3164.896 | 3198.876 |
| P3 | 3224.405 | 590.181 | 1056.243 | 1259.917 | 2952.628 | 2987.851 |
| P7 | 2877.212 | 412.114 | 1081.415 | 1273.313 | 2780.665 | 2816.886 |
| P11 rendered | 4950.557 | 512.219 | 1069.392 | 1303.340 | 3190.193 | 3226.813 |

P0 to P7 saved 180.342 ms in population (14.3%), 174.774 ms in
qualification (29.8%), 200.603 ms on the longest interval (13.6%) and
381.990 ms to the first playable frame (11.9%). These are individual
observations. Folder preparation took 13.917, 13.835 and 14.243 s in P0,
P3 and P7. There is no new startup preparation or idle work. The staged
inputs are empty before reset and gone by publication or rollback. Startup
variance, other hardware and peak memory remain unquantified.

### Work inside population

P1 and P4 used temporary nested main-thread timers around
`WORLD.population.initialize` only. Their `VisitDiagnostic` lines in
`high-classic-stdout.log` give calls, inclusive, exclusive and maximum
microseconds per method. P4 times the common context validator, including
decision-only checks. The probes add overhead and were removed. Inclusive
times overlap. These runs establish work counts separately from P0/P3/P7.

| Operation | Calls before | Calls after | Inclusive ms before | Inclusive ms after |
| --- | ---: | ---: | ---: | ---: |
| CORE formula owner | 9528 | 9528 | 174.407 | 31.594 |
| CORE visit entry | 10765 | 2497 | 124.156 | 28.413 |
| DATA query | 3360 | 1341 | 134.800 | 54.814 |
| ITEM context | 4674 | 4674 | 336.031 | 244.355 |
| ITEM profile | 666 | 666 | 60.913 | 20.999 |
| Collection entries | 570 | 570 | 93.617 | 75.769 |
| Formula invocation | 2077 | 2077 | 183.686 | 122.710 |
| Health step | 342 | 342 | 19.162 | 18.820 |
| Marker selection | 42 | 42 | 1.769 | 1.756 |

* [CORE](../../../main_project/scripts/session/session_lifecycle.gd) tests
  the ordinary live binding first. The same two grants still suffice.
  Initialization checks fell from 9941 to 1673. Every one of the 1437
  initialization draws kept its own authorization. Callback and lease
  checks remain live. The 42 NPC requests, 143 construction calls, 114
  equips, 28 loot assignments and 285 collection commits were identical.
* [ITEM construction](../ITEM_CONSTRUCTION_CONTRACT.md#covered-visit-replacement)
  retains only positive kind proofs for the authorized pools and resolves
  full inputs on use. The staged P7 branch held 284 proofs, 76 profile/base
  pairs and nine policy/material inputs at the end of population. Memory
  follows distinct requested definitions within a single attempt. The
  [collection contract](../ITEM_COLLECTIONS_CONTRACT.md#readiness-access-and-identity)
  still requires separate complete, detached admission lists. Reuse of
  the ordered index removes repeated sorting on updates and removals.
  The guarded read still runs when a caller only needs a current decision.
* [Classic image](../../../main_project/scripts/data/classic_image.gd)
  checks each run header once, checks the row and literal extent and
  copies directly into the preallocated output. P5/P6 isolated TEXTURE.263,
  276, 278, 279, 283 and 476. Decode time fell from 335.921 to 156.457 ms
  excluding file reads, RGBA conversion and hashing. The 380 frames had
  identical indices, RGBA including spectral Wraith conversion, extents,
  unused tails and metadata. The combined SHA-256 is
  `f3ba8ef950d6faf79413259eaa098de3de47a2928085ae00178724a960283abb`.
  The new short selector reuses the layout vectors and adds truncated
  headers and literals at the next frame boundary.

The remaining pause is substantial. P4 still spent 1256.829 ms including
probe overhead in the 42 actor requests. Full per-item admission, custody,
provider callbacks, equipment delivery and placement are synchronous.
Splitting that operation would require separate work on unpublished
state, cancellation and the held RNG streams. No validation or draw was
removed to meet a timing target. The subsequent
[actor batching investigation](PH-21-RETURN-BATCHES-2026-12-21.md) addresses this
specific pause and records its effect on total time to play.

### Compatibility and targeted coverage

* Compared the catalog-verified generation 6 archives for P0, P3 and P7.
  Eighteen of 19 base entries matched byte for byte. P0 and P7 differed
  only in the eight WORLD treasure appearance IDs, drawn from separate
  cosmetic OS entropy. The complete expected returned state matched,
  including actor IDs, type and flag, levels, HP, books and cadence.
  The ITEM payload, including 372 possessions and 37 containers, hashed
  to `0505e720dcb1b6f16fa0bdd664bf6a8875166cad90c6947b260c8deb164cbf88`.
  Classic marker stream counts stayed at 18 logical and 18 raw.
* The final build read P0's pre-change return in a separate process using
  `-Focus returned -ReadRun` on P0. It restored the visit with the other
  preference, fought the marker Spellsword, recovered its weapon and
  carried it through another reset. The corpse retired and the new actor
  identities differed. No migration or additional save state.
* P6 covers detached inputs and projections, changed tickets, replacement
  registries, derived provider dispatch, stale permissions, malformed
  requests, pending numeric order and separate snapshots. P8 covers
  cancellation, partial and complete failure, preference supersession,
  alternate assignment and exact retry. Both success and rollback release
  the stage. P9 adds a sixteenth eligible type and verifies Nightblade
  placement, grants and bow use. P10 combines installed loot and later
  loose overrides including a construction profile. P11 passed under
  Forward+ D3D12 on Intel UHD 630. Reviewed `returned.png`,
  `marker-dungeon-spellsword.png` and `marker-dungeon-vampire.png` at
  1152 × 648. Sprites and transparency looked intact. The inspection
  camera and light are fixture-only. A scrolling notice is partly above
  the top edge in the captures. UI and timing of that notice were unchanged.

### Performance run ledger

All listed checks passed. Use `main_project/tools/verify_ph_crossing.ps1`
with `-Mode headless` except P11 (`rendered`) and the listed `-Focus`.
Append the suffix directly to `main_project/tests/.checks/ph-crossing-headless-`
or `main_project/tests/.checks/ph-crossing-rendered-` for P11. Each
stage has its own fixture, result, process and log files. P0 retains
the original writer identity and a separate reader identity. The
`source-identity.json` SHA-256 is
`cfbc103d3bce3d36c60088ec7189dd59759a0aaaa8ce751171bd330c44ef0e0e`
for P0 and
`3d453f736c9cac43b6387b88673532b2c300880805258d5c596311005b481b6e`
for P7 and P11. Shipped content and engine hashes agree.

| ID | Scope | Focus | Checks | Directory suffix |
| --- | --- | --- | ---: | --- |
| P0 | Stock before | `high-classic` and cold `returned` | 358 + 302 | `f85baf3782904116a607379853639c39` |
| P1 | Probe before | `high-classic` | 358 | `310d02cb528144d58fc1e4be3f50d85e` |
| P2 | ITEM fixture | `high-inputs` | 17 | `b17f41589ae245ec94f82bd1e90f2810` |
| P3 | CORE and ITEM | `high-classic` | 359 | `19601f5ce0d2426db159a4187e05df21` |
| P4 | Probe after | `high-classic` | 359 | `d8709dec034e4282970b14bcaffa90e4` |
| P5 | Decoder before | `high-inputs` | 61 | `941199abc62848a0b2d996be7847e9a4` |
| P6 | Decoder after | `high-inputs` | 62 | `26df947647fd48ac96b29532266c2b4b` |
| P7 | Combined | `high-classic` | 359 | `66e7ee82cfd54aaea0fa7ca153fa11ca` |
| P8 | Rollback and alternate | `high-retry` | 435 | `dd14c2180aed4ba58749746a84809b41` |
| P9 | Installed Nightblade | `high-installed` | 340 | `40744522d2124c75bafafb1b24b45537` |
| P10 | Special loot and loose edits | `special-mod` | 413 | `ae2065d89279468f8eaceeb4aaf6991e` |
| P11 | Rendered stock | `high-classic` | 365 | `892365978075459a9b326f32fb4617d7` |

Only these 12 inactive roots were cleaned. Verified child exits,
containment, reparse points, process inactivity and exclusive file access.
Reopened and verified 108 entries in 12 `retained-inputs.zip` files.
Removed 131 files in 24 disposable directories. Rechecked the retained
archives and evidence, 137 files totaling 7,299,540 logical bytes. The
reader reuse instructions above still apply.

This follow-up changes no readiness status. PH-25, comprehensive feature
and project checks, broad regression, performance or platform sweeps
and Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization**.
