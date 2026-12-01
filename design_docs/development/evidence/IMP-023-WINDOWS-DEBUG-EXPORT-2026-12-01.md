# IMP-023 — scoped Windows debug export

**Passed: two independent exported courses /697 assertions.** This qualifies the
delivered bounded native restore profile in a Windows debug export, including
MSR-023-01/02. It is not whole-project qualification, release qualification or
parent IMP-023/M2 acceptance.

Started **2026-12-01 16:28:53 EST (UTC−05:00)**. The user asked:

> Can we do a windows export and debug for just this particular implementation, not the entire overall project?

The request authorizes this named implementation-only Windows debug checkpoint.
The stated interpretation was one debug configuration, with focused headless and
rendered exported runs; release and broader matrices remain deferred. Initial
estimate after scope inspection was 20–40 minutes. Existing implementation,
review/repair documentation and uncommitted work are preserved.

## Scope and exporter

The Godot application is exported with its normal resources/dependencies. Its
**test execution scope** is only `native-completion-v1`, which composes the
delivered exact-generation preflight, real owner reconstruction/linking and
checked usable entry, including the maintained mod-support regressions and
bounded 501-possession continuation. No unrelated gameplay suites or broad
project regression matrix ran. No release export was built.

`tools/verify_startup_export.ps1 -NativeRestoreCheckpoint` is a new mutually
exclusive owner selection, using the existing isolated copy/import/export path.
`tools/native_restore_export_checkpoint.ps1` runs the two courses against one
immutable EXE/PCK with independent disposable mods/settings/saves. The export-only
startup fixture attestation records actual `OS` editor/debug features and the
executed process path. The wrapper verifies those facts, exact engine/version,
display, every maintained scenario, assertion values and diagnostics.

The inventory's source-course description alone does not establish export
qualification; the wrapper adds the actual exported-process checks. The only
startup runtime addition is conditional on `imp023_export`; ordinary behavior
and the test assertions are unchanged. The earlier preflight/source receipts in
the [repair ledger](IMP-023-MOD-SUPPORT-REPAIR-2026-12-01.md) retain their own input
identities; this checkpoint supplies fresh exported native-path evidence.

```powershell
& ./main_project/tools/verify_startup_export.ps1 -Configuration debug -NativeRestoreCheckpoint -ClassicSource C:/Games/Daggerfall/arena2
```

## Results and exact identities

All paths below start at `main_project/tests/.runs/`.

| Check | Exact evidence | Result |
| --- | --- | --- |
| Isolated import and Windows x86-64 debug export | `export-3bc864e43b9a4ec8be11e6a2aadf0a9f/import.log`, `export.log` and `result.json` | Passed with Godot 4.7.2 stable and installed 4.7.2 templates; no unexpected import/export errors. |
| Native restore, exported headless process | `build/tests/.runs/native-completion-headless/result.json` beneath that export root | **346 passed**; `debug=true`, `editor=false`, actual `Startup.exe`, headless display. |
| Native restore, independent exported rendered process | `build/tests/.runs/native-completion-rendered/result.json` beneath that root | **351 passed**; same EXE/PCK, `debug=true`, `editor=false`, Windows display. |
| Immutable binary/dependencies and read-only source inputs | Outer `result.json` | EXE/PCK and **15 exported DLLs** unchanged between courses; **134 classic file hashes** match before/after under read guards. |
| Runtime source/fixture identity | Outer `source_hashes` and `import_generated_sources` | **1,593** recorded source members, including **301** isolated import-generated UIDs. Every authoritative member matches the current repository; absent generated UID files are explicitly classified rather than treated as changed authoritative inputs. |

HEAD remains `b679fca433abed6ce57ad86a1c27584781e0e505` plus recorded working-tree
hashes. Exact immutable SHA-256:

```text
EXE: 51498B72B3A237F882EBD7D1787F06A4BC1EAF0572DAAB93837ADCFD3CFDC107
PCK: C12CDBC4A08FBF1630EB1D17E593BA9AB1223D1B9FF542DCC2BE2016F8286F2E
headless valid generation:   1182fe14169c4708881c5d67c883aac6fc0575b89a6a9b25a2d01d3dbaa4446c
headless invalid generation: 8db5fb4488d5a4e46965aad23260f736845e5f5b97f1c6d13a1914817137cef7
rendered valid generation:   c437388b8e020e81b1b8d922b326084b8f0d4fdcdb80cc035cdc5919d626def1
rendered invalid generation: 207d60fcd26929bb5eb8e8939495a4408764b071ad0600076fade109032ad3e6
```

Each exported process still requires exactly five intentional optional-observer
errors, their exact `failing_observer` frames and an independently asserted
five-error diagnostic observation. Other engine/script errors fail; the existing
certificate-store warning retains its separate classification. No diagnostic
exclusion or scenario assertion was weakened. No product defect was found during
this checkpoint and no gameplay/persistence repair was needed.

## Real behavior, controlled inputs and visual review

The exported course exercises actual DATA package/loose publication, selected
inventory factory, SAVE/CORE/TIME/LOC/WORLD/CHAR/ITEM/NPC/corpse/interaction/COMBAT/
MOVE consumers, required UI/art, input handoff, safe reveal and one Session
Restored per successful request. Unsupported native views and inconsistent saved
policies reject before replacement, preserving live facts. Valid retry, ordinary
equipment preparation, movement, native save/reload and 501-possession custody
continue through actual owners.

Original no-MAGIC restrictions/absence, initial damage, source equipment timing,
fault scheduling and the detached zero-fatigue source remain controlled stimuli.
The zero-fatigue case verifies an actual restored CHAR hold, not live exhaustion
or an active modal. Input is simulated. Trusted factory registration does not
qualify IMP-051 executable-package activation. Required unsupported owner data
still rejects under the delivered profile.

Inspected exported `native-completion-ready.png`,
`native-mod-preflight-rejection.png` and `native-completion-cleanup-fr.png` in the
rendered child. Ready/rejected states show the actual ground, weapon and HUD;
rejection preserves the ready session and its prior loaded notice. Cleanup
recovery keeps gameplay/new entry blocked with Retry Cleanup/Quit. The inspected
cleanup capture displays English controls despite its historical `-fr` filename;
locale assertions are independent checks, not a claim that this image qualifies
all localized presentation. No incomplete gameplay reveal was observed.

## Remaining gates

- Windows **release** export/qualification, other configurations/platforms and
  comprehensive feature/project regression, integration, stress/performance
  matrices remain **deferred, awaiting explicit user instruction and authorization
  for the specific scope**.
- IMP-024 rendering/settled-preview and the named real effect/quest/legal/action/
  MOD/AI/special-owner integrations remain unqualified. Fractional activity,
  physical controllers/IME, active modal/live exhaustion retain their limits.
- Prior Increment-1/2/3 acceptances are unchanged. Repair acceptance, parent
  IMP-023 and M2 acceptance remain open. This scoped export closes only the named
  Windows debug qualification contribution for the delivered profile.

## Cleanup and handoff

The temporary exported executable/PCK, copied project and caches were compacted
after both owned processes and the launcher returned, with ordinary process
inactivity, strict workspace containment and no-reparse checks. The installed
template junction was unlinked without deleting its target. Preserved reports,
logs, inspected captures and exact valid/invalid generation files remain at their
original child paths. A recovery-hash-verified archive preserves the copied
executed source and unique non-cache runtime inputs.

Removed **2,690 files /549,225,124 logical bytes**; archived **2,558 input/source
entries**. Zero full copied builds/exports remain. The exact receipt is
`export-3bc864e43b9a4ec8be11e6a2aadf0a9f/imp023-debug-export-compaction.json`;
the archive is `imp023-debug-export-source-inputs.zip` in the same root. This is
logical removal, not measured allocated/free-space savings. Rebuild with the
maintained command for a future explicit review need.

The compact audit is `imp023-debug-export/`. Its `final-verification.json`
independently rechecks **21 preserved evidence files**, all **2,558 archived
entries**, template-target preservation and absence of the full executable.
The final metadata-only retention sample at **16:43:04 EST** is
**19,379,002,037 logical bytes /157,630 files**, including regular root files.
`retention-final.json` identifies the eight largest older consumers, including
the grouped loose-root files; unrelated history remains protected and zero
reparse entries were traversed. This is a point-in-time metadata inventory,
not measured allocation or a historical content audit.

The task/backlog/readiness navigation, completion contract, repair follow-up
and test README link to this scope. Exporter/helper syntax, startup script parse,
new documentation links and Git whitespace checks passed. All changes remain
uncommitted for the user's GitHub Desktop workflow; no acceptance is inferred.

Completed **2026-12-01 16:44:16 EST (UTC−05:00)**; elapsed **15 m 23 s**.
