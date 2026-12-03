**Follow-up implemented later on 2026-12-02:** The user subsequently authorized the separate Stealth-practice rewrite. See [current implementation and targeted results](STEALTH_PRACTICE_STATE_CONTRACT.md). The deferred decision below records the earlier audit scope.

# State lifetime guidance and dependency audit

Date: 2026-12-02. Start: **21:20:48 EST (UTC−05:00)**.
Initial worktree was clean.
Completed: **21:44:31 EST (UTC−05:00)**, approximately 24 minutes.

## Scope and governing direction

The user requested cleanup of relevant current instructions, contracts, scripts
and consumers after the ordinary-activity and combat/impact simplifications.
Tracking must have an actual purpose and end when that purpose is fulfilled.
Completed processing journals, permanent dedup tables and checkpoint/hash-chain
compaction must not be recreated to satisfy old documentation or fixtures.

The [standing policy](STATE_LIFETIME_POLICY.md) and root `AGENTS.md` now state this
explicitly. Current gameplay facts retain their own useful lifetime. Required
unfinished work must still resolve without duplicate costs, damage or grants.
This is not permission to erase real gameplay knowledge or source provenance.

Inspection used current script/test/tool roots and directly relevant contracts,
feature specifications, planning records and the issued P3 handoff. No `.runs`
directory, contents or metadata was inspected. Generated caches/builds, classic
data, reference corpora and historical/archive/evidence trees were excluded.
Historical evidence and approvals were left intact. No commits were made.

## Guidance corrected

- Added the standing purpose/consumer/release policy to agent instructions and
  current architecture guidance, preserving original approval history.
- Replaced obsolete CHAR activity, vital-intake and death API narratives with
  current interfaces, release ordering and supported SAVE boundaries.
- Corrected relevant physical/player/enemy attack, ITEM condition/equipment,
  movement, NPC and native SAVE contracts. Updated relevant CHAR/COMBAT feature
  recovery language, current M2 entry guidance, build plan and P3 handoff.
- Removed directives to preserve populated action histories or old save formats.
  Current formats are CHAR/MOVE native v3, combat native v2 and the owner formats
  listed in the current activity/combat contracts. Fresh saves are expected.
- Explained that current fall peaks/support state and one caller-held physical
  snapshot are not accumulating action history. Corrected old landing/crush
  retention and retired-diagnostic claims in movement documentation.

## Actual old-method consumers corrected

| Consumer | Finding | Correction |
| --- | --- | --- |
| AV `movement_audio.gd` | Session-long cue-ID map stopped accepting cues at 4,096 entries | Existing scoped sequence cursor rejects obsolete delivery; omitted cues also advance it. No per-cue map. Fixed playback pool remains. Missing-resource diagnostics deduplicate by cause rather than cue. |
| WORLD `local_session.gd` | Walking-only SAVE link validation expected retired physical/player v1 disabled payloads | Requires current v2 disabled payloads, preserving no-combat/no-NPC/no-grants constraints. |
| Ground human-review readout | Accessed deleted `air.outcomes` history | Uses only the current update's `landing` delivery. |
| Current M2 entry assertion | Required removed `activity_count` | Checks current performed activity time, `activity_sim`. |

Misleading source comments about completed attack history, checkpoints, depletion
capacity and retired diagnostics were also corrected without changing mechanics.

## Superseded courses are explicitly isolated

Old fixture defaults still contain historical assertions. Their reusable setup is
also inherited by current targeted fixtures, so deleting those files or rejecting
preload would break useful current entry points. They now carry explicit historical
course notices: rebuild assertions when needed; do not restore removed history.

The physical-review launcher rejects old review/feedback/native-room modes and
requires the current `-Transient` or `-ImpactTransient` course. M2 persistence
rejects superseded compatibility/encounter selections in favor of fresh-save
`-Activity` or `-Consequences` selections. The old ground-review launcher rejects
before its historical preparation can run. These guards run before fixture/output
storage access. Ground human-review preparation needs rebuilding if reassigned;
the readout repair alone does not qualify that whole course. Stock M2 remains the
ordinary human-play route. No replacement broad qualification was undertaken.

## Explicit follow-up: sensing-practice lifetime

**User decision: document follow-up; finish this audit. No runtime rewrite here.**

NPC `sensing.gd` retains completed per-minute `_practice` reports; CHAR
`actor_state.gd` retains `record.perception_practice`. The current NPC native
payload also serializes practice reports. This is separate legacy accumulation,
not evidence that activity/combat/impact requires historical receipts.

A focused follow-up must coordinate `_recover_practice`, `practice_current`,
practice admission in sensing, CHAR `_perception_practice`, and native cross-owner
validation/restore. Preserve one practice award per applicable minute and assigned
roll/retry semantics. Keep the minimal current-minute cursor and genuinely pending
delivery, then release fulfilled reports and indexes across both owners. Verify
retries, minute transitions, retirement and fresh SAVE links. Do not preserve the
old format merely for compatibility. Source comments, NPC sensing contract,
IMP-020, backlog and readiness now identify this gap and user decision.

## Unfinished obligations and audit limits

NPC movement `retired_contacts` holds unacknowledged contact/hazard work and blocks
native capture when nonempty. It is not a completed-contact archive. Actual owner
completion/cancellation and release still need qualification when that integration
is assigned; erasing performed effects to make a save pass would be incorrect.

Current cooldowns, active effects, item condition and compact death/corpse facts
are current gameplay state. Their purposes determine removal, not an arbitrary
action-count cap. ITEM's other controlled retention paths and unrelated domain
owners were not comprehensively audited or converted. New work must follow the
standing policy rather than copying their old processing patterns. This audit
does not claim that every owner in the project already conforms.

## Targeted runtime checks

Standalone `res://tests/state_lifetime_audit_cases.gd`, Godot 4.7.2, headless,
Dummy audio: **19 checks, zero failures, exit 0**. It exercises 5,000 omitted
movement cues, playback beyond the old cap, duplicate/obsolete delivery,
scope/placement/reset/retirement, fixed playback capacity, and fresh walking
SAVE-link acceptance/rejection. It uses no fixture storage or classic data.
The final run had no object/resource leaks; the engine reported its known system
root-certificate warning. This is delivery logic evidence, not human audible QA.

## Launcher checks

**Three PowerShell parses and four early-rejection checks passed.** Checked the
physical-review, M2-persistence and ground-review scripts. Rejected old/default
and mixed historical selections before storage preparation. No valid launcher
course was executed, and no `.runs` access or output creation was needed.

## Parse and documentation checks

Godot check-only parses of the stock startup shell and ground-review consumer
passed; the stock startup parse also passed after the final comment edits.
`git diff --check` passed. All **52 local links in added text** resolve; two links
into excluded evidence were skipped. A wider changed-file link pass encountered
pre-existing historical handoff links in planning records; those were not repaired
or treated as evidence for this cleanup. Links into excluded evidence/output/archive
trees are not inspected or qualified.

## Deferred checks

Rendered/audible playback, full ground human-review preparation, complete owner
integration, old-course rebuilding and comprehensive regression qualification
were not performed. Comprehensive checks and Windows exports remain **deferred,
awaiting explicit user instruction and authorization**. No parent task or M2
acceptance/readiness is established by this audit.
