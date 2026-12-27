# Architecture and contracts

[Systems](README.md#systems) · [Tasks](TASKS.md) · [Planning and verification](DELIVERY.md)

Use the task's approved requirements and GADs alongside its contracts.
Check opening updates and linked amendments before relying on a section.

[Shared policies](#shared-policies) · [Character](#character-and-activity) · [Inventory](#inventory-and-equipment) · [Combat](#physical-combat) · [NPCs](#npcs-and-enemies) · [Magic](#magic) · [Dungeons](#dungeons-and-loot) · [Presentation](#media-and-presentation) · [SAVE](#native-save-and-restore)

## Architecture

| Approved decision | Subject |
| --- | --- |
| [GAD-01](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-01--identity-and-lifetime) | Identity and lifetime |
| [GAD-02](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-02--authoritative-state-ownership) | Authoritative state ownership |
| [GAD-03](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-03--session-operations-and-eligibility) | Session operations and eligibility |
| [GAD-04](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-04--native-save-publication-and-restore) | Native save publication and restore |
| [GAD-05](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-05--game-time-and-catch-up) | Game time and catch-up |
| [GAD-06](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-06--random-streams-and-retained-outcomes) | Random streams and retained outcomes |
| [GAD-07](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement) | World coordinates and placement |
| [GAD-08](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-08--payments-transfers-and-rewards) | Payments, transfers and rewards |
| [GAD-09](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-09--combat-ordering-and-cross-system-events) | Combat ordering and cross-system events |
| [GAD-10](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication) | Content and mod publication |
| [GAD-11](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-11--presentation-and-gameplay-timing) | Presentation and gameplay timing |
| [GAD-12](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-12--verification-architecture) | Verification architecture |

Check [approval and reconsideration](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approval-and-reconsideration).
The [proposed decisions](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#proposed-decisions),
[global review](../analysis/architecture/GLOBAL_ARCHITECTURE_REVIEW.md) and
[proposed boundaries](../analysis/architecture/PROPOSED_SYSTEM_BOUNDARIES.md) retain their recorded status.

## Shared policies

- [State lifetime](../development/STATE_LIFETIME_POLICY.md) · [Persistence and interpretation](../development/STATE_LIFETIME_POLICY.md#persistence-verification-and-interpretation) · [Guidance audit](../development/STATE_LIFETIME_GUIDANCE_AUDIT.md)
- [Data and corrections](../design/GAMEPLAY_DECISIONS.md#standing-project-data-policy) · [Package discovery and publication](../development/tasks/IMP-005.md)
- [Mod runtime selection](../development/MOD_RUNTIME_REVIEW.md#approved-selection) · [Restricted scripts](../development/MOD_RUNTIME_REVIEW.md#restricted-host-contract) · [Trusted activation](../development/MOD_RUNTIME_REVIEW.md#trusted-activation-and-lifecycle)
- [Randomness](../development/RANDOMNESS_CONTRACT.md) · [Formula dispatch](../development/tasks/IMP-006.md)
- [Input defaults](../development/INPUT_DEFAULTS.md) · [Fresh-character startup review](../development/STARTUP_CONTENT_REVIEW.md)

## Character and activity

- [Character Sheet](../development/CHARACTER_SHEET_CONTRACT.md) · [Status information](../development/STATUS_INFO_CONTRACT.md)
- [Ordinary activity state](../development/ORDINARY_ACTIVITY_STATE_CONTRACT.md) · [Submerged breath](../development/BREATH_ACTIVITY_CONTRACT.md)
- [Rest](../development/REST_ACTIVITY_CONTRACT.md) · [Threat policy](../development/REST_ACTIVITY_CONTRACT.md#current-threat-policy) · [Random encounters](../development/REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters)
- [Stealth practice](../development/STEALTH_PRACTICE_STATE_CONTRACT.md) · [Skill advancement and level rewards](../development/SKILL_ADVANCEMENT_CONTRACT.md)

## Inventory and equipment

- [Construction and identity](../development/ITEM_CONSTRUCTION_CONTRACT.md) · [Collections](../development/ITEM_COLLECTIONS_CONTRACT.md) · [Capacity and tender](../development/ITEM_CAPACITY_TENDER_CONTRACT.md)
- [Merchant quotes and inventory review](../development/ECON_QUOTE_CONTRACT.md) · [Valuation and confirmation](../development/ECON_QUOTE_CONTRACT.md#valuation-and-confirmation)
- [Equipment](../development/ITEM_EQUIPMENT_CONTRACT.md) · [Requests](../development/ITEM_EQUIPMENT_CONTRACT.md#requester-and-request-contract) · [Stock UI and customization](../development/ITEM_EQUIPMENT_CONTRACT.md#stock-ui-and-supported-customization)
- [Protection and powers](../development/ITEM_PROTECTION_POWERS_CONTRACT.md) · [Condition and breakage](../development/ITEM_CONDITION_CONTRACT.md)
- [Paper doll](../development/ITEM_PAPERDOLL_CONTRACT.md) · [Inventory persistence](../development/ITEM_PERSISTENCE_CONTRACT.md) · [Quest evidence custody](../development/ITEM_COLLECTIONS_CONTRACT.md#imp-029-evidence-custody)

## Physical combat

- [Player attack timing](../development/PLAYER_ATTACK_TIMING_CONTRACT.md) · [Reach and contact](../development/PLAYER_CONTACT_CONTRACT.md) · [Archery](../development/PHYSICAL_ARCHERY_CONTRACT.md)
- [Numeric stages](../development/PHYSICAL_NUMERIC_FOUNDATION.md) · [Ordered settlement](../development/PHYSICAL_SETTLEMENT_CONTRACT.md) · [Impact state](../development/COMBAT_IMPACT_STATE_CONTRACT.md)

## NPCs and enemies

- [Construction and placement](../development/NPC_CONSTRUCTION_CONTRACT.md) · [Relevance scheduling](../development/NPC_RELEVANCE_CONTRACT.md)
- [Sensing and intent](../development/NPC_SENSING_CONTRACT.md) · [Memory and retaliation](../development/NPC_SENSING_CONTRACT.md#memory-prediction-retaliation-and-alert)
- [Movement and positioning](../development/NPC_MOVEMENT_CONTRACT.md) · [Doors and clearance](../development/NPC_MOVEMENT_CONTRACT.md#doors-and-temporary-clearance)
- [Attack commitment](../development/ENEMY_ATTACK_COMMITMENT_CONTRACT.md) · [Enemy spellcasting](../development/ENEMY_SPELLCASTING_CONTRACT.md)

## Magic

- [Definitions and selection](../development/MAGIC_DEFINITIONS_SELECTION_CONTRACT.md) · [Casting pipeline](../development/MAGIC_CASTING_PIPELINE_CONTRACT.md) · [Input and release](../development/MAGIC_CASTING_PIPELINE_CONTRACT.md#preparation-input-and-release)
- [Immediate health](../development/MAGIC_IMMEDIATE_HEALTH_CONTRACT.md) · [Periodic health](../development/MAGIC_PERIODIC_EFFECTS_CONTRACT.md) · [Timed buffs and debuffs](../development/MAGIC_TIMED_EFFECTS_CONTRACT.md)
- [Resources and transfers](../development/MAGIC_RESOURCE_EFFECTS_CONTRACT.md) · [Depletion and exhaustion](../development/MAGIC_RESOURCE_CONSEQUENCES_CONTRACT.md) · [Attribute damage and repair](../development/MAGIC_ATTRIBUTE_DAMAGE_CONTRACT.md)
- [Poison and disease](../development/MAGIC_CONDITIONS_CONTRACT.md) · [Shield and resistance](../development/MAGIC_DEFENSE_EFFECTS_CONTRACT.md) · [Countermagic](../development/MAGIC_COUNTERMAGIC_CONTRACT.md)
- [Object utility](../development/MAGIC_OBJECT_UTILITY_CONTRACT.md) · [Utility and social effects](../development/MAGIC_UTILITY_SOCIAL_CONTRACT.md) · [Traversal and Recall](../development/MAGIC_TRAVERSAL_RECALL_CONTRACT.md)
- [Projectiles and impacts](../development/MAGIC_SPELL_PRESENTATION_CONTRACT.md)

## Dungeons and loot

- [Population](../development/DUNGEON_POPULATION_CONTRACT.md) · [Departure and return](../development/DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return) · [Treasure](../development/DUNGEON_TREASURE_CONTRACT.md)
- [Loot assignment](../development/LOOT_ASSIGNMENT_CONTRACT.md) · [Corpse preparation](../development/CORPSE_PREPARATION_CONTRACT.md) · [Targeting and retrieval](../development/WORLD_RETRIEVAL_CONTRACT.md)

## Media and presentation

- [Media formats](../development/MEDIA_FORMAT_CONTRACT.md) · [Replacement profiles](../development/MEDIA_FORMAT_CONTRACT.md#replacement-profiles) · [Playback backends](../development/MEDIA_FORMAT_CONTRACT.md#selected-playback-backends)
- [First-person feedback](../development/FIRST_PERSON_FEEDBACK_CONTRACT.md) · [Local sound and previews](../development/M2_LOCAL_PRESENTATION_CONTRACT.md)
- [Armor and outfits](../development/ARMOR_PRESENTATION_OUTFITS_CONTRACT.md) · [Weapon materials](../development/WEAPON_MATERIAL_PRESENTATION_CONTRACT.md)
- [Enemy presentation](../development/ENEMY_PRESENTATION_CONTRACT.md) · [Classic visual inventory](../development/CLASSIC_ENEMY_VISUAL_INVENTORY.md)

## Native SAVE and restore

- [Capture and generation format](../development/SAVE_CAPTURE_FORMAT_CONTRACT.md) · [Publication and recovery](../development/SAVE_PUBLICATION_RECOVERY_CONTRACT.md) · [Slots](../development/SAVE_SLOT_WORKFLOW_CONTRACT.md)
- [Exact-generation preflight](../development/SAVE_PREFLIGHT_CONTRACT.md) · [Owner records](../development/SAVE_NATIVE_OWNER_CONTRACT.md) · [Reconstruction](../development/SAVE_RECONSTRUCTION_CONTRACT.md) · [Completion](../development/SAVE_COMPLETION_CONTRACT.md)
- [Walking](../development/M2_WALKING_PERSISTENCE_CONTRACT.md) · [Encounter](../development/M2_ENCOUNTER_PERSISTENCE_CONTRACT.md) · [Loot and custody](../development/M2_CUSTODY_PERSISTENCE_CONTRACT.md)
- [Generated dungeon visits](../development/SAVE_NATIVE_OWNER_CONTRACT.md#generated-dungeon-visits) · [World continuation](../development/SAVE_NATIVE_OWNER_CONTRACT.md#world-continuation-imp-026-increment-4) · [Settled Fast Travel](../development/SAVE_NATIVE_OWNER_CONTRACT.md#settled-fast-travel) · [Placed people](../development/SAVE_NATIVE_OWNER_CONTRACT.md#placed-people)
