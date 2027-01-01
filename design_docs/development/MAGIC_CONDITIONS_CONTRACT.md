**2026-12-23 · [Dungeon follow-up](evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).**
A monster strike may choose an exposure model, one touch paralysis
spell or fatigue per positive damage point. COMBAT owns frequency,
the exact current request and physical damage. MAGIC uses existing
defenses and timed effects for touch, or CHAR intake and resource
settlement for fatigue. Retain a prepared cast ticket or vital request
only until that strike finishes. An interrupted acknowledgement returns
the assigned result to COMBAT without reapplying the effect. Pending
contacts block capture. Settled current effects and pools save normally.

**Mobile 28, 2026-12-20.** The [ambient Vampire](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md)
uses melee and Sleep. DFU's `FormulaHelper.OnMonsterHit` tests the same
roll for vampirism and then Plague. That branch remains deferred to
IMP-048 / MAGIC-028 with infection, transformation, cure, immunity and
persistence owners. No independent Plague roll or inert disease record
is installed. Balyna's Antidote uses the ordinary poison owner.

# Ordinary poison and disease owner contract

Implementation increment, 2026-12-10. Authority: approved MAGIC-020/021 and the current state lifetime, calendar, native reconstruction and source modifier contracts. This implements ordinary illnesses; it does not implement coatings, addiction or transformation infection windows.

The [independent mod review and repairs](evidence/MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-2026-12-10.md)
qualify additional package/loose, selective remedy, knowledge, native preflight and
terminal replacement cases. Parent and comprehensive/export gates remain open.

MAGIC's `conditions.gd` owns current condition identity, waiting/active/residual phase, remaining applications, next clock phase, source attribution and disclosed knowledge. DATA's `magic.conditions:profiles` owns replaceable lifecycle, exposure, remedy and creature contact records. CHAR owns actual pools. `timed_effects.attribute_damage` owns actual remaining negative and positive attribute sources. Conditions reference their stable condition IDs rather than duplicating repair arithmetic.

## Admission and delivery

Native effect providers are `magic.condition-poison`, `magic.condition-disease`, `magic.condition-cure-poison` and `magic.condition-cure-disease`, version `1.0.0`. Exposures have no magnitude/duration/extra chance component. Cures have the ordinary Chance component. The health delivery owner checks susceptibility before defenses. For ordinary disease, [career immunity](evidence/PH-22-CAREER-TRAITS-2026-12-21.md) blocks both contact and spell exposure. Racial disease immunity also blocks exposure unless the class has a matching low tolerance or critical weakness. Eligible exposures with a declared condition save use one RULE-017 save with poison bit 4 or disease bit 64 and admit the full profile on any positive retained percentage. Initial or subsequent payloads never repeat that exposure save.

Baseline poison accepts living players and NPCs, including level one. Baseline ordinary disease accepts players at level two or higher. A published profile may declare another supported actor/level policy. Native spellmaking effects and starter exposure spells are data records; no cast inference from labels or classic enum limits exists.

The default matching policy is redundant across waiting, active and residual same-profile instances. Redundant exposure consumes neither new onset nor count randomness. Published `replace` and `independent` policies are also supported. `refresh` and `accumulate` accept fixed finite courses only. Refresh restores the remaining count to one course. Accumulation appends one complete course. Neither restarts a phase, rolls another onset, changes the original source, nor revives residue. Verify total count, remaining bound or dose divisibility, a million-tick lifetime limit and calendar capacity. An Inventory drug selects the mapped poison by stable name and retains the definition and admission policy through condition removal. ITEM retires the consumed unit independently. Remedy selectors may name supported profiles; an empty selector cures every cure-eligible current condition in its ordinary family, including incubation and residue. Resource loss is never refunded by cure.

An accepted profile is hostile only when it has positive potential pool damage or a negative attribute payload. Mixed drug profiles retain their harmful classification; a benefit-only custom profile does not break concealment or matching peace merely because its ordinary family is poison/disease. This classification comes from the selected resolved profile, not labels or the outcome of a later random tick. Physical positive-D0 attack hostility remains COMBAT's separate fact.

`apply(payload,entry,target,operation)` requires the health owner's exact admitted utility phase. Its one `_application` retains only unresolved selection/onset/count/admission or a result still owed to health delivery. `release(operation)` ends it after the real consumer accepts the result. With relative alignment, zero onset executes the initial application immediately. With next-boundary alignment, zero onset means the next shared boundary. The finite count includes the first application. Every initial/tick event retains resolved draws and its current CHAR/source request until consequence, acknowledgement and release finish. Retry cannot advance the phase/count twice. There is no completed exposure or tick journal.

## Calendar and source lifecycle

The existing qualified timed owner remains TIME's sole calendar due service. Its `timed_calendar.gd` facade forwards original packets to conditions, orders timed expiry/pulses before conditions at the same timestamp, and retains the current route until TIME release. Conditions require the facade's exact dispatch/release proof. Actor ID then condition creation order breaks condition ties. A condition event finishes its ordered nonterminal payloads before reporting interruption; terminal death prevents later payloads.

Profiles declare calendar or gameplay time, unit milliseconds, cadence, relative or next shared boundary alignment, and simulated advance/freeze behavior. Baseline poison uses calendar minutes and relative delay. Baseline disease uses the next shared calendar-day boundary, then one application per day. Frozen sources shift their unconsumed phase during explicit elapsed activities. Deadline indexes store per-actor and global advance/freeze minima; ordinary next-due queries do not scan the content catalog or every illness.

[Stomach Rot](evidence/M3-PLAYTEST-02-AA-2027-01-01.md) persists under
`until_cured` regardless of the finite `ticks` field. Its sole stock payload
requests 1–5 points of ordinary current health damage per midnight. Shield
can absorb damage. Actual player HP loss interrupts Loiter at that instant.
Maximum health stays unchanged and ordinary recovery remains available.

Fatigue payload descriptors name `internal-sixty-fourths`; the CHAR request maps this label to canonical `internal-64` without further numeric conversion. The declared payload scale has already converted the resolved draw. Pool descriptors must remain healable ordinary resource state; protected repairability is an attribute-source permission.

Poison completion removes only its positive bonuses and retains nonzero repairable penalties as residue. Fully repaired residue has no remaining purpose and is released. Ordinary disease completion/cure removes all its remaining sources. Attribute repair changes actual source amounts and does not cure an active cause; later progression may apply new damage. Signed raw penalties may cross zero while CHAR's live attribute projection floors at zero. Attribute zero is not inferred to be automatic death. Derived resource collapse uses the composed CHAR consequence owner. NPC fatigue depletion remains explicitly unsupported without a real adapter; required failure is reported rather than silently treated as immunity.

## Creature contacts

`magic.condition-contact-v1` is a checked physical phase provider. COMBAT owns positive-D0 qualification, activation frequency/chance, route and phase order. `condition_contacts.gd` requires COMBAT's exact synchronous dispatch proof; it resolves one binary save and uses the ordinary lifecycle owner without creating a synthetic spell or running spell interception. Each completed contact result remains only while its live COMBAT target still owes phase release. Multiple active hit components have separate pending results. No previous target/attack receipt remains afterward.

Declared poison/disease contact save types first use the common DiseaseOrPoison elemental ward (native `poison`), once per actual exposure, before their binary save. Spell-only resistance classification cannot be bound to a physical contact because it has no spell element. Visual spell element does not replace the explicit ordinary condition classification. A fatigue consequence may retain an exact current physical parent so the already committed component can finish; its protected hour waits for real COMBAT release.

The baseline rat and giant bat phases use verified DFU ordinary disease candidate lists and activation chances. Zombie/mummy candidate metadata is present for future archetypes; no new body/attack adapter is implied. Vampire's branch mixes ordinary disease with unsupported transformation infection and is intentionally excluded. Contact-source native state is explicitly physical and retains original actor, attack, component and mapping signature even if the attacker later leaves.

## Weapon exposures

PH-08 / PH-14, 2026-12-21. See the [weapon poison evidence](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).
A weapon uses the contact service through a separate positive-D0 melee
payload. Require both physical dispatch and the ITEM reservation. DATA
allows a specific single-candidate poison model, poison save and living
opponents. Susceptibility and early immunity precede compound ward and one
applicable binary save. Positive retention admits the full profile.
Redundancy uses ordinary matching before any onset or lifetime rolls.
Capacity or technical failure remains unresolved. Once MAGIC admits a
weapon poison, CHAR-022-D07 may refuse a particular NPC fatigue change
before intake. Surface `unsupported-npc-fatigue-depletion` as a diagnostic,
complete that payload with no loss and advance the condition normally.
This also applies to later ticks. It grants no NPC exhaustion behavior.
The dose follows the exposure decision. Physical damage and any other
valid changes keep their own ordering.

MAGIC holds the decision until COMBAT releases that component's target.
Native `weapon` attribution binds the original actor, attack, component,
item number, effect and model signature. Validate this independently
of current possession and caster presence. Recipient, source damage,
clock, disclosure and cure keep the ordinary rules below.

## Knowledge and native SAVE

**Assignment Z, 2027-01-01.** After the knowledge check, MAGIC marks
disclosed diseases and poisons detail-only unless the matching
[Vitals boolean](../../main_project/content/magic/README.md#compact-effect-icons)
is enabled. Waiting remains ineligible even with an opt-in. Weapon and other
sources share this rule. These presentation flags never enter condition
models or native signatures. Status and Vitals use the full permitted list.

Profiles declare initial hidden, symptomatic or identified knowledge, symptom text
and whether a real tick identifies the illness. Baseline waiting illnesses reveal
no name or countdown. [Status](STATUS_INFO_CONTRACT.md) says “You are healthy.”
when a known read has no disclosed symptoms, including silent incubation.
Opening it consumes no RNG and never diagnoses or changes a condition.
Hidden UI never pauses progression.

The [2026-12-19 disease comparison](evidence/DISEASE-STATUS-2026-12-19.md)
qualifies the first daily tick as identification for all 17 stock ordinary
diseases. The shared daily HUD notice remains generic. Status and character
sheet Health resolve each active diagnosis at read time, in creation order.
An identified profile with `knowledge.status_record` uses the selected locale's
`status/condition.<profile-id>` catalog entry, then that classic TEXT.RSC
record. An unavailable description falls back to the disclosed label, authored
symptoms and treatment text. Symptomatic profiles keep the generic family
caption. Residue keeps its repair message. The ordinary profile signature still
guards active and waiting native records, including knowledge policy.

Each stock disease rolls its inclusive `tick_roll` once per due day, shared
across its nonzero attribute and resource channels. A separate illness rolls
independently. Optional varying payload rolls remain available to mods.
Weighted NPC usefulness filters each candidate
through its own actor/level eligibility; an ineligible alternative cannot make an
eligible redundant profile useful.

Required participant `base/conditions`, schema `ordinary-conditions-native-v1`, captures only settled current state, condition/creation cursors and rate compatibility. It preserves exact future phase, remaining count, current knowledge, source and profile signature. Unfinished application, tick, contact delivery, modifier mutation or retirement blocks capture. Restore never rerolls or replays admission, initial loss or symptoms. Source penalties are captured by timed native v5; cross-owner validation rejects orphan condition sources and empty residue. Missing/changed required profiles, contact mappings or gameplay timer rate reject restore before mutation. Original absent casters/creatures are attribution, not required living recipient references. Earlier formats are not migrated.

Cross-owner validation also checks each condition contribution's declared attribute,
damage/bonus kind and healability, unique merged-source identity, legal lifecycle
phase and feasible remaining amount. The existing completed-phase cursor bounds
that amount safely without reconstructing random draws or keeping a tick journal.
Waiting conditions cannot carry applied sources, and residue cannot carry bonuses.

Removal that confirms player death retires MAGIC's recipient facts after the
actual CHAR publication/result releases, preserving CHAR's terminal snapshot.
A replacement then finishes as `session-terminal` before a new onset/count draw
or lifecycle allocation. No new completed receipt or history is introduced.
If natural completion's bonus cleanup confirms death, its already prepared
residual candidate and symptom are discarded before publication; CHAR's final
snapshot and terminal source retirement remain authoritative.

## Baseline evidence and limits

Read-only source: pinned DFU 1.1.1 `PoisonEffect.cs`, `DiseaseEffect.cs`, `FormulaHelper.OnMonsterHit/InflictDisease`, and `DaggerfallEntity.DecreaseFatigue`. Content provenance records MIT attribution and source hashes. Twelve poison/drug profiles and seventeen ordinary diseases are normalized into replaceable native records. Exclusive random upper bounds are converted to inclusive ranges. Poison fatigue calls convert display points to 64 internal units; disease fatigue coefficients use the source's default internal units. Finite disease progression stops at its declared final application before later elapsed work. Poison has no blanket level-one immunity. Transformation diseases are excluded.

Focused courses live in `tests/magic_conditions_cases.gd` and `tools/verify_magic_conditions.ps1`. Package publication, actual paid casts, calendar progression, source repair/cure, native save/load and real COMBAT contacts are distinct assertions. Comprehensive feature/project qualification and Windows exports remain deferred pending explicit user authorization. The [IMP-034 follow-up](evidence/IMP-034-WORK-2026-12-28.md) covers fixed-course extensions and lethal midnight interruption. TIME-004 still completes the matching FACT market slice at that committed instant. Only a validated due dispatch can draw from its dedicated stream after death. Transformation acquisition and unsupported NPC exhaustion remain outside this contract.
