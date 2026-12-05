# Application settings extensions

Setup Continue now reuses a successful DATA preparation only after owner-ticket,
MOD-plan and byte-fingerprint checks. Changes/failed checks rebuild cleanly;
explicit Rebuild Definitions still always rebuilds. Companion formula, view,
font/media and preference staging plus the reserved menu transaction remain.
The provider retains just one unpublished ticket/digest, released on replacement,
failure, commitment or disposal; there is no persisted startup cache. See the
[publication contract](../data/DEFINITION_PUBLICATION.md#candidate-entry-and-lock-boundaries).

Ordinary `prepared_content`, route details and `published` now hold compact
metadata. They do not retain record catalogs. Full inspection remains available
through DATA's detached `projection()`/`active()` and Content Diagnostics; startup
stages only the needed font/text/preference domains. Public DATA/provider callers
retain full return defaults unless they explicitly request compact metadata.

IMP-020 Increment 2 declares live `npc/infighting` and `npc/enhanced_combat_ai`
booleans through the ordinary settings owner. Increment 3 corrects Enhanced Combat
AI to default on under NPC-015; explicit saved Off is preserved and infighting
still defaults off. Stock controls
invoke `apply_npc_setting`; sensing applies accepted values independently of
saving. Initial persisted application happens once. Rejection, failed save,
retry and fresh-process behavior are qualified by the named sensing fixture.

IMP-011 increment 3 extends controls response with compatible smoothing-time
defaults and validated live view/cursor edits. The stock staged handlers publish
input and view coherently; failed disk saves retain effective response with UNSAVED
and Retry. Recreated view consumers receive effective values. The
[view contract](../input/VIEW_CURSOR.md) documents bounds, recovery and ownership.

`StartupSettingsOwner` owns versioned settings.ini recovery, accepted/effective/
persisted values, staging verification, backups and publication. Declare settings,
groups and extension hooks before `initialize`. Unknown entries are preserved
without application. Live consumers return true only after applying a complete
unit; false must retain the previous working unit. `apply().application` and
`rejected` describe consumer acceptance; `ok`/`unsaved` describe disk publication.
A successful save alone does not establish that an edit became effective.

IMP-011 increment 2 adds two owner extension contracts:

- `declare_format_guard(id, guard)`: false for a recognized unsupported owner
  version makes the file incompatible before mutation, reusing explicit reset
  and recovery-copy behavior. Missing/invalid ordinary values still use declared
  validation/recovery. The controls guard rejects integer versions other than 1.
- `declare_upgrade(id, upgrade)`: for supported files, returns
  `{value: compatible_value, resets: Array[String]}` before ordinary validation.
  The owner preserves unknown entries and explicitly empty values. Reset IDs enter
  the existing recovery summary. Quiet additions return no reset IDs. This hook
  does not authorize guessing unsupported format migrations or mutating defaults.

`StartupController.controls` declares the complete binding setting, initializes
the effective controls, and presents conflict notices from compatible new action
defaults. Its staged editor never writes directly to storage. Runtime apply uses
the existing live-consumer callback, then independently saves accepted values.
Disk failure retains applied controls and permits `save_accepted` retry. Required
startup publication/preservation failures still block startup with Retry/Quit.

See [the input contract](../input/README.md) for binding schema, compatible action
group repair, conflicts, recovery routes and consumer freshness. The owner is
application-wide and never participates in character SAVE restoration.
