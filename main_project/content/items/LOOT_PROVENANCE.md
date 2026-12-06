# Loot baseline

`loot.json` contains the complete `DefaultLootTables` matrix inventory, dungeon
type mapping and J–O supplemental chance metadata extracted from the pinned local
Daggerfall Unity 1.1.1 snapshot. Each record includes its source path, SHA-256,
copyright and license. The adjacent `DFU_LICENSE.txt` preserves the MIT notice.

Recreate with the bundled Python runtime and `tools/extract_loot_baseline.py` from
the repository root. Input is read-only. The extraction is deterministic; tests
verify the inventory and source identity. IDs are `dfu-none`, `dfu-a`..`dfu-u`,
`dungeon-0`..`dungeon-18`, and `supplement-j`..`supplement-o`.

These are definitions, not an enabled world population/drop policy. Profiles and
finite pools must be declared by an authorized source. The maintained loot course
adds project-authored pools/profiles through ordinary MOD publication. It does not
promote its equipment-only NPC drop choice into a canonical enemy policy.

Native ITEM-020 semantics deliberately differ from unverified original behavior:
zero never succeeds, 100 always succeeds, tested chance truncates/caps while raw
chance survives halving, and owned randomness never reseeds per request. The
implementation adopts no DFU global-player lookup, default-matrix fallback,
clear/import replacement or mutable post-spawn grant callback.

Equipment/clothing/ammo and physical coins use existing checked ITEM constructors.
The complete extracted MI, ingredient, book and religious chances are preserved;
real constructors for those categories, maps, potions and recipes are not claimed.
Declared pending providers preserve selected content and fail with recovery.
No blank special item or substituted category is generated. Supplemental metadata
must be bound to explicit stages and eligible pools before use. QUEST additions,
restock/shop policy, corpse preparation and player retrieval remain later owners.
# PH-14 G2 ordinary dungeon baseline (2026-12-06)

`ph-ordinary-table` / `ph-ordinary-treasure` are explicitly named project
compositions derived from DFU 1.1.1 Human Stronghold → N. They preserve N's
inclusive 1..80 gold and 5% WP / 5% AM chances, using the existing native
independent halving and baseline-level scaling. A separately declared 5%
ammunition stage uses the qualified ordinary arrow constructor. Finite pools
contain the currently shipped ordinary weapon, armor and ammunition templates;
the source captures player level and an explicitly authored male-human body
context. None of these choices modify the extracted N matrix, mappings or
J–O supplements. C/P/M/MI/CL/BK/RL and map/potion/recipe supplementation remain
pending for full-table use. Unsupported selected providers block the whole
assignment; there is no post-selection filtering or substitution.

Source: read-only `LootTables.cs`, SHA-256
`7cccef934cc5b7802ceebc71c8f1dcdfa7745bb01da22f4a72e6477569f32904`.
DFU data is MIT licensed, see `DFU_LICENSE.txt`. Project composition and native
placement/lifetime policies are intentional differences under PROJECT-DATA-D01.
See `design_docs/development/DUNGEON_TREASURE_CONTRACT.md` and the G2 evidence for
the reusable declaration, required consumers, native compatibility and reset limit.
