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
