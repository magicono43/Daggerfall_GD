# Resource/stat effects and ordinary conditions — mod support review and repairs

Work in `C:\Godot\Projects\Daggerfall_GD`, Godot **4.7.2**. Read root `AGENTS.md`
and use `.agents/skills/review-mod-support/SKILL.md`. Use
`.agents/skills/implement-increment/SKILL.md` for staged repairs and verification.
Issuing this prompt authorizes the review, fixes to findings within its scope,
necessary owner integration, authoring documentation and proportionate targeted
checks. **Complete repairs as part of this assignment; a findings-only report is
insufficient.** Routine supported-behavior fixes need no separate confirmation.
Preparing this document starts no review, repair, other agent/chat or runtime
check. Leave changes uncommitted for the user's GitHub Desktop workflow.

## Assignment and baseline

Review whether the newly implemented systems deliver their promised mod support
through real publication, gameplay consumers and supported native restoration:

- Fatigue/magicka healing, damage and regeneration; resource transfers.
- Persistent attribute damage/drain, repair and matching-attribute transfers.
- Ordinary poison/drug and disease progression, susceptibility, cures and knowledge.
- Their required player exhaustion, derived-capacity, physical-contact, NPC,
  Dispel, presentation and SAVE integrations.

Prepared December10,2026 against clean committed HEAD
`443584fb6b5eaf03d618d4d5b95268ad97763ab1` (`PH Vertical Slice Work 71`). The
implementation is committed. Delivery ledgers describe their original checkpoint
against `17a8738` plus working-tree hashes; their dated "uncommitted" statements
are historical. Recheck Git status/history and current interfaces, preserving
later user work. Existing implementation-stage mod reviews and passing fixtures
are evidence to assess, not a substitute for this requested independent review.

Read [the combined delivery ledger](../evidence/MAGIC-RESOURCES-CONDITIONS-2026-12-10.md)
and its four linked family ledgers. Distinguish implemented, targeted-verified,
user-accepted and pending parent scope. Reuse relevant evidence only after checking
its source/input scope; a changed commit alone neither proves nor disproves
runtime freshness. Preserve recorded global guard failures and scoped reuse limits.

## Authority and current contracts

Start with the assigned effect-family sections in
`design_docs/development/tasks/IMP-034.md`; use `IMP-033.md`, `IMP-058.md` and
`IMP-064.md` for the affected casting, restoration and Dispel subsets only.
Required current owner contracts under `design_docs/development/`:

- [MAGIC_RESOURCE_EFFECTS_CONTRACT.md](../MAGIC_RESOURCE_EFFECTS_CONTRACT.md).
- [MAGIC_ATTRIBUTE_DAMAGE_CONTRACT.md](../MAGIC_ATTRIBUTE_DAMAGE_CONTRACT.md).
- [MAGIC_CONDITIONS_CONTRACT.md](../MAGIC_CONDITIONS_CONTRACT.md).
- [MAGIC_RESOURCE_CONSEQUENCES_CONTRACT.md](../MAGIC_RESOURCE_CONSEQUENCES_CONTRACT.md).
- [MAGIC_DEFINITIONS_SELECTION_CONTRACT.md](../MAGIC_DEFINITIONS_SELECTION_CONTRACT.md),
  [MAGIC_CASTING_PIPELINE_CONTRACT.md](../MAGIC_CASTING_PIPELINE_CONTRACT.md),
  [MAGIC_TIMED_EFFECTS_CONTRACT.md](../MAGIC_TIMED_EFFECTS_CONTRACT.md) and
  [MAGIC_PERIODIC_EFFECTS_CONTRACT.md](../MAGIC_PERIODIC_EFFECTS_CONTRACT.md).
- [STATE_LIFETIME_POLICY.md](../STATE_LIFETIME_POLICY.md) and applicable
  [SAVE_NATIVE_OWNER_CONTRACT.md](../SAVE_NATIVE_OWNER_CONTRACT.md) boundaries.

Gameplay authority is approved MAGIC-017–021 in
`design_docs/design/systems/MAGIC/`, with applicable MAGIC-006–010 source/admission
rules and MAGIC-027 Dispel behavior. Follow CHAR-011/018/021/022/023 and RULE-017
where their consumers are affected. Read the corresponding approved decisions in
`design_docs/design/GAMEPLAY_DECISIONS.md` and applicable approved GAD ownership,
publication, time/RNG, commitment and verification decisions in
`design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
Follow adjacent contracts when a concrete dependency requires them; avoid a
whole-project or historical-catalog audit.

**Durable user decision — CHAR-022-D07:** "Keep NPC fatigue-depletion delivery
unsupported, but maybe make the behavior moddable if possible." Reject an NPC
operation that would newly deplete fatigue before mutation. Smaller losses remain
supported. Review the documented extension boundary, but do not invent an NPC
collapse/death/hour behavior or enable an unimplemented adapter by policy name.

Modding is the highest priority. Apply the standing source/correction policy:
coherent documented DFU/project baselines are allowed without exact-original
parity. Keep provenance/licensing and replaceability explicit. Reference material,
`base_data_files/` and external classic data remain read-only. Main gameplay/UI
code remains GDScript; this assignment grants no new script/native privileges.

## Useful entry points

All following paths are repository-relative. Trace actual callers and owner
interfaces beyond these entry points where findings require it.

| Boundary | Entry points |
| --- | --- |
| Authoring and contributions | `main_project/content/magic/README.md`; `resource_health_models.json`, `resource_timed_models.json`, `resource_spells.json`, `resource_costs.json`, `attribute_models.json`, `attribute_spells.json`, `attribute_costs.json`, `condition_profiles.json`, `condition_models.json`, `condition_contacts.json`, `condition_spells.json`, `condition_costs.json`, all under `main_project/content/magic/`; `main_project/content/actors/resource_consequences.json` |
| Discovery/publication | `main_project/scripts/mod/package_library.gd`, `mod_configuration.gd` in the same directory; `main_project/scripts/data/definition_registry.gd`; `main_project/scripts/magic/definitions.gd`; `main_project/scripts/startup/provider_boundary.gd` |
| Schema/reference validation | `main_project/scripts/data/health_effect_rules.gd`, `timed_effect_rules.gd`, `attribute_effect_rules.gd`, `condition_rules.gd`, `condition_contact_capabilities.gd`, `resource_consequence_rules.gd`, `casting_rules.gd`, `npc_spellcasting.gd` |
| Actual MAGIC execution | `main_project/scripts/magic/health_effects.gd`, `resource_effects.gd`, `paired_transfer.gd`, `periodic_payload.gd`, `attribute_damage.gd`, `conditions.gd`, `condition_contacts.gd`, `timed_effects.gd`, `timed_calendar.gd`, `countermagic.gd` |
| Owner integration | `main_project/scripts/char/actor_state.gd`, `magic_modifiers.gd`, `resource_consequences.gd`, `vitals_view.gd`; `main_project/scripts/time/calendar_clock.gd`; `main_project/scripts/combat/physical_settlement.gd`, `enemy_attacks.gd`; affected session/NPC consumers |
| Native/presentation | `main_project/scripts/magic/timed_native.gd`, `conditions_native.gd`, `native_persistence.gd`; CHAR/native-local participants; `main_project/scripts/ui/gameplay_hud.gd`; stock Status, character sheet and Dispel handlers |

## Review obligations

Establish what the contracts promise to customize, then follow representative
content through package discovery, dependency/order resolution, add/replace/patch,
loose precedence, validation, atomic publication/content locking, detached owner
queries, actual execution, removal and native reconstruction. Include meaningful
non-default overrides and new supported identities, not only shipped records.
Inspect provenance and candidate failure/recovery as well as the successful path.

1. **Publication and identity.** Definitions, models, variants, providers and cost
   schools must agree in both required reference directions. Reordering, labels
   and supported additions must not change identity or bind to another record.
   Check package/loose precedence, nested patch semantics, reserved provider
   admission, content-ticket caches and complete candidate rejection without
   partial publication or accidental fallback. Captured loose inputs require
   restart and menu publication locks the run; this is not hot reload.
2. **Resources and transfers.** Validate the selected pool/unit and converted
   numeric bounds before payment/RNG. Fatigue display points convert once to
   canonical `internal-64`; actual loss and transfer gain use those same units.
   Verify configurable ratios, receiver policy, zero/full/overkill cases, source
   compatibility and periodic phase. Gain must use settled actual loss, recheck
   the receiver and respect player-session termination. Observe actual CHAR pools
   and stock fatigue display independently; UI/AV must not reproduce mutations.
3. **Attribute sources.** Check supported new effect IDs, permissions, repair order
   and ordinary-limit alternatives through actual mutation. Preserve the baseline
   permanent-minus-one ordinary budget, per-entry source identities, captured
   bundle/level, zero-addition limits and matching-attribute repair transfer.
   Verify positive/negative future numeric envelopes, capacity clamps, oldest/newest
   repair and coherent Dispel of mixed bundles. Repair/removal must not refill
   pools, change permanent values or recreate reconciled damage. The player-only
   permanent-producer seam and its controlled fixture are not a delivered stock
   progression or NPC permanent-assignment adapter.
4. **Conditions.** Add a nonclassic profile/model identity and trace actor/level
   eligibility, weighted candidates, ordered typed payloads, onset/cadence/count,
   clock/alignment, advance/freeze and supported matching policies. Review delayed
   versus zero-onset application, finite/until-cured life, poison residue/bonus
   cleanup, disease recovery and selective/all-family cures. Attribute repair
   leaves the cause active; cure never refunds prior pool loss. Knowledge/text
   overrides must reach stock Status without leaking hidden names/countdowns.
   Benefit-only custom profiles must preserve the approved hostility distinction.
5. **Exposure/contact and NPC consumers.** Actual spell/contact eligibility must
   consume the resolved policy once, without fresh saves on every tick. Poison
   bit4 and disease bit64 remain distinct; both use the documented compound
   `DiseaseOrPoison` elemental ward (native `poison`), independently of spell
   visuals. Physical contact requires a declared poison/disease save type and
   has no spell absorption/reflection. Trace a custom binding through a qualified
   real physical route, positive-D0 activation/frequency and actual result release.
   Review NPC selection/usefulness, assigned books/costs and execution without
   hidden-defense or RNG work in queries.
6. **Exhaustion, commitment and lifetime.** Modded threat/recovery policies and
   direct, periodic or source-capacity loss must reach actual CHAR consequences.
   Preserve one safe protected hour/recovery award, normal lethal handling and
   truthful incapacity when recovery remains insufficient. Include bonus removal
   exposing zero capacity, original spell/condition attribution, same-instant
   ordered work and physical contact handoff. Exact admitted component/packet
   continuation must finish owed damage and release, while independent pause,
   unrelated holds and new combat admission remain gated. Specify each retained
   record's owner, purpose, consumers and release; retain no completed history.
7. **SAVE and compatibility.** Review settled current pools/sources/condition
   phases, signatures and cross-owner links through actual native restoration.
   Current schemas are `magic-timed-native-v5` and required
   `ordinary-conditions-native-v1` (`base/conditions`). Changed/missing required
   definitions must reject before replacing the live session. Restore cannot
   replay admission, initial loss, repair/cure, RNG, practice or feedback. Unfinished
   transfer/pulse/contact/modifier work and unresolved collapse/incapacity block
   capture. Older formats have no implicit migration.

Repair defects against supported behavior at their responsible boundary, with
maintained regression coverage where appropriate. Keep authoring docs aligned
with executable schema and limitations. Preserve validation and required assertions;
supported configurations need their promised behavior. Internal safety limits,
typed unit constants and explicitly unsupported capabilities are not automatically
mod-support defects. Identify actual evidence before proposing broader APIs.

## Focused verification and exclusions

Use disposable mods/settings/save roots and production publication/owner interfaces.
Cover a supported custom/non-default package+loose path for each affected family,
representative invalid/reference rejection, and relevant identity/precedence,
retry/removal and restore behavior. Label controlled providers honestly. Inspect
current launcher parameters before use; these checked examples are starting
points to select or extend for relevant findings:

```powershell
& ./main_project/tools/verify_magic_resource.ps1 -Mode headless -Stage mod -TimeoutSeconds 240
& ./main_project/tools/verify_magic_attributes.ps1 -Mode headless -Stage basic -TimeoutSeconds 240
& ./main_project/tools/verify_magic_conditions.ps1 -Mode headless -Stage basic -TimeoutSeconds 240
& ./main_project/tools/verify_magic_exhaustion.ps1 -Mode headless -Stage capacity -TimeoutSeconds 240
```

The matching maintained fixtures are `main_project/tests/magic_resource_cases.gd`,
`magic_attribute_cases.gd`, `magic_conditions_cases.gd` and
`magic_exhaustion_cases.gd`. The launchers also expose focused native, invalid,
transfer, NPC, calendar, contact/ward and fault/pause stages. Use independent
rendered commands for affected presentation/frame/stock-handler behavior. Choose
checks from actual findings and source deltas; this list is not a mandatory matrix.

Reuse the linked evidence and compact retained inputs where fresh. Add focused
coverage at boundaries missed by existing tests. Preserve input-hash guards;
source drift is not a globally passing launcher. Check realistic data volumes
with complete current adapters if shared publication/startup/query paths change;
reuse the existing isolated measurements when unaffected. Do not invent budgets.
Run timing measurements without competing workloads and use bounded concurrency
for independent work under `AGENTS.md`.

Ignored `main_project/tests/.runs/` artifacts may be absent in another checkout.
Use the durable contracts/ledgers and maintained fixtures, reproduce needed focused
cases, and record unavailable evidence honestly. Do not require old disposable
builds or count an unavailable real integration as passing.

**Comprehensive feature/project checkpoints, broad regression/stress/performance/
platform/corpus sweeps and Windows debug/release exports remain deferred, awaiting
explicit user instruction and authorization. This prompt does not authorize them.**

Explicit exclusions remain: held/passive/equipped sources, consumables/crafting,
weapon coatings, dose accumulation/refresh, addiction, special transformations,
linked fortification/arbitrary cross-pool conversion, new NPC exhaustion behavior,
pending-collapse SAVE and old-format migrations. Rat/bat contacts are real;
zombie/mummy metadata does not qualify new actor bodies/attacks. Earlier utility,
movement and Recall families are dependencies only where this review affects them.
No parent IMP or milestone acceptance is authorized.

If a finding requires a material new gameplay/architecture decision or an essential
missing provider, explain the concrete gap and proposed options, stop that affected
change, and continue independent authorized repairs. Routine source choices and
contract-consistent corrections remain covered by the standing policy.

## Completion evidence

Create a dated review/repair ledger at
`design_docs/development/evidence/MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-YYYY-MM-DD.md`,
using the actual review date. Link it from the combined increment ledger and update
affected family contracts, authoring guidance and task execution notes as needed.
Record findings and their user-visible consequences, reproduction/owner boundary,
fixes, changed files, exact check results/input identities, evidence reuse and
concrete remaining limitations. Separate defects, documented limits and optional
extensions. If no defect is found, state the verified scope and evidence.

Preserve compact reports/logs, identities, necessary mod/native inputs and reviewed
captures. Clean understood inactive disposable outputs under
`design_docs/development/RUN_ARTIFACT_CLEANUP.md`; protect active roots, unique inputs
and real user storage. Report cleanup and deferred gates accurately. Leave code
and documentation uncommitted; no push, branch change or parent acceptance.
