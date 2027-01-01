# Status information — bounded PH delivery

User-authorized December8, 2026: implement DFU's two-message Status flow using
currently delivered facts and checked hooks for later owners. This is a scoped
CORE-018/UI-001/002/003 contribution, not full LAW/MAGIC/WORLD geography delivery
or acceptance of a parent feature/milestone. See
[execution evidence](evidence/PH-STATUS-INFO-2026-12-08.md).
The subsequent [Status/Rest mod-support review](evidence/STATUS-REST-MOD-SUPPORT-2026-12-08.md)
records focused extension-boundary repairs and their verification limits.

## Entry and current facts

The documented/default Status action is **H** in [INPUT_DEFAULTS](INPUT_DEFAULTS.md).
As of Assignment Y (2027-01-01), every admitted stock request starts with the
summary. The HUD layout, visibility, icons, overflow and active effects have
no bearing on this choice. Remappable Vitals (physical I) opens
`vitals_details` for exact pools and the full disclosed list even when empty.
Labeled retains Details and effect buttons. Minimal indicators stay passive.
Escape returns to play. Stock Pause has no vitals entry.

The first message is a parchment location/time/legal summary over gameplay. A
fresh click anywhere, ordinary key, current Status binding or mapped controller
Confirm/Back adds the health message while keeping the summary visible behind it.
The following such input closes the entire chain. Held input/echo cannot skip
both stages. Navigation and wheel input can read overflow; a wheel deliberately
bound to Status remains a proceed action. Input is consumed and held gameplay
controls are quarantined until neutral on close.
Stock Status opens, advances and dismisses silently, matching the user's DFU
correction; it does not request the shared dialog click sound.

One `status-info` window owns its normal UI input/pause token for the entire
chain. Advancing does not pop/reopen tokens or expose a gameplay frame. The
window respects no-UI-pause configuration and independent focus/device/operation
holds. Required CORE confirmations take precedence and remain visible/reachable;
cancelling one returns to the same Status page. Retirement/death/load clears the
old view and snapshot. This informational snapshot has no native SAVE payload.

`StatusInfo.query(locale)` composes narrow detached projections:

| Display | Current authority and limit |
| --- | --- |
| Location | WORLD `status_context(session)` supplies its current stable location/layout identity. The resolved DATA display map names `packs/classic#place-04310` as Privateer's Hold. No dungeon name is inferred from an arbitrary filename or hardcoded in the owner. |
| Clock/date | Actual TIME calendar timestamp and decoded weekday/date; no system/wall clock and no offline advancement. Current opening is 13:30, Middas4 Morning Star405 according to the resolved calendar policy. Stock wording follows the screenshot without printing year; templates may use `{year}`. |
| Region/legal standing | No delivered regional legal owner supplies this fact. Stock says legal standing is unknown, without inventing a jurisdiction or common-citizen reputation. |
| Disease/poison | [MAGIC conditions](MAGIC_CONDITIONS_CONTRACT.md#knowledge-and-native-save) supplies player-visible symptoms. A known empty list selects `healthy` (“You are healthy.” in stock English), including when every condition is hidden. Any disclosed symptoms remain visible. A missing or invalid read selects `unknown_health` with available CHAR pools. Full HP never decides this. |

Stock ordinary disease descriptions appear after the first progression day,
using [the named TEXT.RSC paragraphs](evidence/DISEASE-STATUS-2026-12-19.md).
Status page two and character sheet Health share this projection. MAGIC
packs short paragraphs within the existing message bounds, preserving
their authored line breaks. Waiting conditions remain undisclosed.

The two-page model is one coherent opening snapshot. It is not a continuously
running disease poll or a saved diagnostic record; reopening reads current facts.
Future live/replacement views can request another scoped read without mutation.

## Owner sections

The actual session mode includes a declaration in its existing readiness service
inventory, for example:

```gdscript
{
  "role": "legal-status", "owner": "LAW", "provider": actual_law_owner,
  "lifetime": "session", "ready": true, "required": true,
  "status_section": {"section": "legal", "version": 1}
}
```

Supported section/owner pairs are **location/WORLD**, **legal/LAW** and
**conditions/MAGIC**. One provider per section; duplicates, wrong owners, malformed
declarations or missing methods fail readiness binding. Deliberately absent
sections remain unknown. An enabled owner without this optional presentation
declaration is not treated as proof that its facts are safe, healthy or legal.

Required methods:

- `status_current(session, version) -> bool`: checks the actual current scope and
  declaration version. It is called before and after reading.
- `status_read(request) -> Dictionary`: pure detached read; request includes
  `session`, `actor`, DATA `content`, `locale`, `section`, and declaration `version`.
  Return `kind:known`, a positive integer `revision`, and fields below. A missing,
  failed, stale or malformed read becomes unknown, never a fabricated success.

| Section | Fields of a known result |
| --- | --- |
| location | `name:String`, `region:String` (empty if unknown). Names must be player-facing/current, at most300 characters. WORLD supplies geography; DATA/MOD may localize its definitions. |
| legal | `jurisdiction:String`, `standing:String`, nonblank at most300 characters each. LAW resolves applicable jurisdiction and standing from real owners, including FACT where needed; UI performs no reputation arithmetic. |
| conditions | `healthy:bool`, `messages:Array[String]`, at most16 messages /1000 characters each. `healthy:true` requires an empty list; false requires at least one message. MAGIC filters undisclosed/incubating/waiting conditions according to approved knowledge rules before publishing player-facing text. Raw effect inventories are not exposed. |

Checked callback/error monitoring, post-read provider validation, current actor/
session/content checks and one scalar binding epoch reject stale publication.
Only declared bounded section fields are detached; unrelated provider fields are
ignored rather than recursively copied into a popup query.
Reentrant rebinding is rejected. Synchronous retirement during a read produces a
stale result safely. `remove(actual_owner, session, section)` releases only that
owner's binding; the section then becomes unknown (or ordinary WORLD identity can
still supply its bounded location). No pending receipt or completed read history
waits for an owner to be installed later.

Ordinary PH binds MAGIC's conditions service. Controlled providers still exercise
LAW, malformed responses and provider removal. The [playtest checks](evidence/PH-STATUS-AND-TOOLTIPS-2026-12-15.md)
distinguish these from the ordinary empty state and actual hidden and disclosed conditions.

## DATA, text and view replacement

`ui.status:profiles/default` uses `status-profile-v1`. Validated fields are
`schema`, selected `view`, bounded stable `locations` display map, seven weekday
labels, twelve month labels, four ordinal suffixes and complete message templates.
Existing seven-field profiles remain valid. The optional eighth field
`details_first` accepts only a JSON boolean. Omission on a full record or
`false` selects messages. A patch leaves omitted fields intact. To opt into
the earlier stock shortcut, declare capability `data.status-profile-v1` and
include this file in the package content list.

```json
{
  "domain": "ui.status", "path": "profiles", "operation": "patch",
  "entries": [{"id": "default", "value": {"details_first": true}}]
}
```

A captured loose patch with `false` overrides the package. Only a nonempty
validated disclosure for the current actor can redirect stock Status to
Details. Missing or empty disclosure opens messages. A selected trusted
view takes precedence regardless of the flag. Both the explicit built-in
recovery choice and Status inside Details always open the built-in messages
for that opening. Neither changes the selected profile or character SAVE.

Interpolation names are validated against values supplied to that specific
template: location/region, clock/date, legal standing or pools respectively.
Unknown/healthy templates accept no placeholders. A placeholder known to a
different template is rejected before publication. Substitution is literal/one pass;
inserted player/mod strings cannot become new placeholders or executable markup.

`content/text/status.csv` publishes collection `status`: message template keys
plus `weekday.N`, `month.N`, `ordinal.N`. Typed catalog placeholders use normal
text-token validation. Explicit localized/catalog overrides win; shipped English
fallback does not erase a DATA profile override. Installed contributions and
captured loose overrides use ordinary atomic publication/precedence.

The existing package-attested trusted factory model exposes
`status_views.stage(provider, version, factory)`. It requires a fresh unbound
Control implementing `status-view-v1` with `summary`, `conditions`, `proceed`,
`dismiss` semantic targets and exact bind/open/active/close/back/refresh/route/
retire/capabilities signatures. Factories/capabilities are checked before menu
entry; object argument classes are validated. No arbitrary script path or new
mod language/runtime is loaded. A queued-for-deletion instance is not fresh.
Runtime creation failure has explicit built-in
fallback/Cancel controls; choosing fallback affects that opening, not configured
precedence or owner facts. The stock view uses the existing external font,
parchment, nearest sampling and 1.2 aspect correction. The chain is silent.

## Purpose, consumers and release

| Record / owner | Purpose and consumers | Release and SAVE |
| --- | --- | --- |
| Scoped Status section entries | Weak references/declaration versions consumed only by the read-only composer | Actual scoped removal, rebind or session retirement; never native SAVE |
| Resolved profile cache | UI configuration and O(1) display-name lookup; checked by actual DATA object/ticket | Rebuild on identity/ticket change; clear on rebind/retirement. It contains no past reads/gameplay outcomes |
| Current two-page view model | Detached opening text/capability snapshot for the current UI chain | Close/retirement/replacement; no persistence/history or callback replay |
| Stage1/2 and input identities | Keep one fresh input from advancing twice or reaching gameplay | Key/button release and chain close; current binding epoch is scalar, not a dedup history |

Current CHAR facts, TIME clock, WORLD visit, MAGIC conditions and future LAW facts retain their
own lifetimes and existing native schemas. Status never spends time, practice,
pools, RNG, legal standing or effect state. Settled native load rebinds current
providers and the next Status request reads restored facts; UI windows are not
resumed or replayed. Broader SAVE/owner/milestone gates remain separate.
