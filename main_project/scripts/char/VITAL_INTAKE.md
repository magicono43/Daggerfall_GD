# Current vital intake and delivery lifetime

Authority: [state lifetime policy](../../../design_docs/development/STATE_LIFETIME_POLICY.md),
[combat/impact contract](../../../design_docs/development/COMBAT_IMPACT_STATE_CONTRACT.md)
and [DEATH.md](DEATH.md). CHAR owns actual pools; consumers own their ordered work.

`actors.vital_intake(consumer, request)` takes strict `vital-intake-v1`: session,
actor, caller, operation, content, revision, action, pool, unit, amount and
attribution `{source,cause,component}`. CORE binds actual trusted consumers;
labels/UI callbacks alone cannot authorize mutation. Current lifecycle, content,
revision and read-only `vital_operation_current` attestations still apply.

Health/magicka use points; fatigue uses internal-64. Spend is all-or-nothing;
damage/drain saturates at zero; recover/heal saturates at the current maximum;
fill has amount zero. Authority-specific actions and breath restrictions remain
in `vital_records.gd` and CHAR-018. This does not grant UI fill, revival or new
COMBAT healing/drain permissions. MOVE's bound landing/crush intake is health
damage only. Positive-to-zero health goes through prevention/death, not a second
health write. Performed MOVE debt settles before unrelated writes.

## Finish and release

An accepted result includes actual before/after/applied/remainder/revision,
attribution and continuation status. Keep it only while its consumer needs retry
or continuation. Exact in-flight redelivery cannot debit, heal or draw twice;
changed intent rejects. A committed insufficient spend also remains the same
rejection while outstanding, even if the pool later recovers.

After required continuation is settled, call
`acknowledge_vital(consumer, original_request)`, then
`release_vital(consumer, original_request)` when the coordinating result is accepted.
Acknowledgement alone does not erase a still-needed result. Release removes the
receipt and associated fulfilled notification/depletion work; failed release
keeps the outstanding obligation. Generic fatigue depletion must first resolve
through activity ownership. Notification-only pool transitions are not permanent
history. After release, old requests fail ordinary revision/eligibility checks;
there is no promise of historical result lookup after later actions/removal.

Lethal survival/death has the same required-consumer lifetime, with explicit source
receipt release described in DEATH.md. Confirmed death keeps a compact current
fact for CORE/NPC/corpse identity, not the source evaluation tree.

Runtime validation can describe unfinished records; this is not permission to
serialize them. Current `char-native-v3` capture rejects outstanding vital/lethal
delivery. Settled SAVE restores current pools/facts without replaying intakes.
Older journal-oriented formats/tests are not compatibility requirements.
