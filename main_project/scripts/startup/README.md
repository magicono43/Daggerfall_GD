# Application settings extensions

## Entry and preparation

The ordinary scene starts with `launch_bindings.gd`. Resolve storage, logging,
settings and control bindings once, then transfer those same owners to the full
provider boundary. `launch_sequence.gd` draws before requesting the provider
and session scripts. Settings / Setup requests a stop before menu commitment.
Back withdraws that request. The picker can replace a pending selection, and
Quit works before session construction. Focus loss during loading carries into
the session's normal focus gate. No play/load action is available until the
controller has committed the checked menu transaction.

### After Continue

Both Continue and direct launch open the four-action title with **New Game**
focused. It opens race selection. Choose a class, finish the biography,
enter a name, select a face, spend your points and choose reflexes.
On Overview, make any final edits and press **OK**. The video switch there
controls the optional introduction. Skip a clip with a fresh key press.
By default you begin in the deep cave of Privateer's Hold. To begin
outside, uncheck **Start In Dungeon** in **Settings / Setup** before
New Game. You'll face away from the entrance. Turn around and activate
the door to enter, or walk away, travel or save without visiting PH.
If a required step fails, check the message. Retry uses the same character.
Restart lets you change earlier choices. Exit creation returns to the title.

**Start In Dungeon** defaults on for new and older profiles. Overview
uses the effective value at submission. Retry keeps that choice, including
after a failed save of the preference. Reload keeps your saved location.

Two other settings start off. Enable skill advancement during play to use live progression.
Leave it off for the normal checks after rest. The lighting option adds
five torches and two candles to starting gear. Applied settings survive
Cancel. Use **Retry saving preferences** if writing fails. The choices
apply to future characters. Loading an existing save preserves its settings.

Press **N** for your sheet. Choose History or press **T**. Dismiss
the class and racial abilities to read your biography, use Up or Down
to change pages and press **E** to return. Use **B** for inventory and
Pause → Save to keep your progress. Return to Title and Quit. On a later launch
choose **Load Game**, select your character and slot, then confirm. The
picker starts unselected. A saved character keeps their own progression,
equipment and spells. Both starts initialize regional standing, empty
accounts and no property. Time and previously selected weather continue
on load. The main quest opening and tutorial are pending.

Controls, device selection, language, mods, translation, NPC and FPS options
remain in Settings / Setup. Change the active content profile in pre-menu
setup on a later launch. See the [title review](../../../design_docs/development/evidence/PH-22-MAIN-MENU-2026-12-21.md)
and [created entry](../../../design_docs/development/evidence/PH-22-CREATED-ENTRY-2026-12-21.md).

### Preparation ownership

The main thread owns controls, provider registration, trusted factory calls,
companion staging, session construction and publication. One request at a time
owns unpublished classic checks, DATA preparation or input rechecking. During
DATA work its worker may [join two independent helpers](../data/DEFINITION_PUBLICATION.md#shipped-baselines).
All three stay independent of the scene tree. The shell admits only the
latest pending choice, interrupts superseded preparation, joins before reusing
the owners and discards stale results. Teardown joins before disposing adapters.
The pending route grants no readiness. Requests and worker results are released
on consumption or cancellation and do not enter SAVE. Controlled suites can
still call synchronous startup. For visible review, a `startup-review` fixture
selects only a confined disposable storage root and runs ordinary startup.

Setup Continue now reuses a successful DATA preparation only after owner-ticket,
MOD-plan and byte-fingerprint checks. Changes/failed checks rebuild cleanly;
explicit Rebuild Definitions still always rebuilds. Companion formula, view,
font/media and preference staging plus the reserved menu transaction remain.
The provider retains just one unpublished ticket/digest, released on replacement,
failure, commitment or disposal. This ticket never goes to disk. The independent
[shipped row cache](../data/DEFINITION_PUBLICATION.md#shipped-baselines) cannot
authorize publication. See the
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
