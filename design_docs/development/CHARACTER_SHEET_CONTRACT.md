# Character Sheet — bounded playable PH contribution

User authorized December8, 2026: implement the screenshot/DFU Character Sheet,
reuse Inventory paper-doll rendering, and use the documented binding. This is a
bounded UI-012/CHAR-007/UI-001/002/003 contribution. Full IMP-039 progression and
other undelivered owners are not supplied or accepted by this screen. See
[execution evidence](evidence/PH-CHARACTER-SHEET-2026-12-08.md).
The subsequent [mod-support review](evidence/CHARACTER-SHEET-MOD-SUPPORT-2026-12-08.md)
records replacement-Inventory compatibility and geometry repairs.
The [dialog refinement](evidence/CHARACTER-SHEET-DIALOGS-2026-12-08.md) traces the
additional user screenshots and supplies grouped tables and attribute descriptions.

## Entry, ownership and presentation

**N** is the approved Character Sheet binding in [INPUT_DEFAULTS](INPUT_DEFAULTS.md).
The existing logical `character` action and current remapping control opening and
toggle-close. Esc/Back closes the current detail/input first, then the sheet. The
visible Exit button closes the sheet. Held/echo input cannot activate twice, and
closing quarantines held gameplay controls until neutral.

One `character-sheet` window owns input/HUD and requests the usual simulation
pause. No-UI-pause omits only this UI's simulation hold; independent focus/device/
operation holds remain. Required CORE prompts cover the sheet and retain recovery
priority. Closing Inventory returns to the covered sheet with a fresh owner read.
Retirement/load/death discard old scope, model, input and controls. UI state is not
native SAVE and does not replay after restore.

The stock view displays external `INFO00I0.IMG` through media target
`character.frame`, native320×200 coordinates,1.2 vertical correction and nearest
sampling. Higher-resolution replacement images still occupy that logical frame.
No original pixels are bundled. Current race/gender/head/equipment use the exact
existing Inventory art/compositor and `inventory.doll.*` media replacement targets;
the same actor appearance, layout, equipment and [geographic context](ITEM_PAPERDOLL_CONTRACT.md#ownership-and-definitions)
select the same pose. Under UI-013-D03, opening the sheet or returning from
Inventory uses the current background with active form art taking priority. The
sheet omits Inventory's armor-value overlays and equipment hit actions.
The default `doll` rectangle is [200, 8, 110, 184] in native pixels.
This displays the shared texture at its native aspect ratio. A package
or loose `ui.character` patch may supply another bounded rectangle.
See the [equipped image comparison](evidence/PH-EQUIPPED-IMAGES-2026-12-20.md).

CHAR `sheet_projection(session, actor)` returns bounded current identity,
permanent/live attributes and skills, current pools/limits, career/group labels,
actual level and pending reward count. It excludes raw practice, retained rolls,
processing records and undisclosed effect identities. Quarter-second live refresh
reads only vitals and, when revision changes, bounded CHAR sheet facts; it does
not rebuild possessions, paper-doll layers or the whole DATA catalog each frame.
The bounded projection also supplies six already-resolved formula results:
damage, capacity (kg), resistance, agility, growth and healing. These are detached
integers from CHAR's current derived state, including formula overrides; the UI
does not recompute a vanilla formula. Growth uses the owner's permanent Endurance
input, while the overview/rating uses the effective attribute. Current/maximum
magicka come from the same vital projection.
Inventory return re-reads ITEM currency/capacity and the cached compositor.
The source is `world_interaction.player_inventory_context(session, actor)`, a
detached projection of the existing admitted player binding with a weak requestor.
ITEM still validates that requestor/context for each equipment, currency and load
query. The Character Sheet never reads private fields from the selected Inventory
view. Replacement Inventory implementations need only their published view methods;
they need not expose the stock `context`/`requester` properties. Binding reads reject
foreign/retired sessions and actors, and the original interaction binding is cleared
on rebind/retirement. No second inventory registration or mutable possession store
is introduced.

Fatigue display divides by CHAR's resolved fatigue scale. ITEM supplies physical
primary coins and capacity/load accounting; internal nanokg/quantum values become
whole display kilograms only in UI, following DFU's truncated overview. The sheet
does not create a separate gold balance or infer unavailable bank accounts.

## Controls and current limits

| Clickable target | Behavior and authority |
| --- | --- |
| Name | Shared Unicode name field and CHAR-007 validator. Trimmed, nonblank,31-grapheme limit, no control/bidi formatting; invalid input is retained and explained. Native paste preserves raw validation rather than silently dropping line breaks; composition owns its keys. CHAR commits against expected session/actor/content/revision. Name changes no durable identity, portrait, history, skills, progression or item custody. Cancel changes nothing. |
| Level | [PH-29 progression](SKILL_ADVANCEMENT_CONTRACT.md) shows the whole percentage toward the next unearned level. The detailed profile adds contributors and requirements. Automatic entry prepares one pending reward on a qualifying Rest dismissal, including interruption, or on safe deliberate opening. Only CHAR confirms. |
| Gold | Actual ITEM physical coin count in the overview. On activation read [ECON status](SAVE_NATIVE_OWNER_CONTRACT.md#regional-accounts) for the current session and durable character. Region / Account / Loan / Loan Due Date use stock 60px stops. Known empty shows None. Positive deposits show the localized shortened region, amount, 0 and a blank date. Missing or stale state uses message.bank. |
| Health | The same checked conditions/unknown projection as Status, including current pools when conditions are unknown. Full HP does not assert freedom from disease/poison. |
| Affiliations | Explicitly unavailable until a qualified FACT/guild projection exists; unknown is not an assertion of no memberships. |
| Primary / Major / Minor | Current career's stable skill groups; custom careers use their captured tiers. Rows show effective percentage and a DATA-governed display attribute abbreviation. An ordinary row dismisses the popup; a modified row retains access to permanent/current detail under UI-012-D02. |
| Miscellaneous | Current skills excluded from all three named groups, by stable identity, in two columns with the same row fields. Use the HUD's classic index order across New Game and Load, followed by any additional IDs in sorted order. Raw practice is never shown. |
| Eight attributes | Centered title, left-aligned flavor description, effective-value rating and actual CHAR modifiers/pools. A difference also shows permanent/current values. Overview drained/increased color remains. Individual effect disclosure is not invented from arithmetic differences. |
| Inventory | Opens the actual admitted Inventory context above the sheet. Equipment editing stays with ITEM/Inventory; close returns to the sheet. |
| Spellbook / Log | Spellbook opens the [ordinary selector](MAGIC_DEFINITIONS_SELECTION_CONTRACT.md). Log remains explicitly unavailable pending its owner. |
| History | [Created characters](evidence/PH-22-CREATED-ENTRY-2026-12-21.md) open History by click or **T**. After a parchment listing class specials and nonduplicate racial tolerances, they read frozen CHAR biography text in a temporary notebook under the sheet. Display overrides use `character/trait.<category>.<target>` or `character/trait.<category>` for single traits. FONT0003 starts at (20,25) with up to 21 stock lines per page. Arrow buttons, wheel and navigation keys change pages. Exit or **E** returns to the sheet. No bookmark, map knowledge, draft evaluation, fresh grant or persisted page. The authored PH identity `m2-authored` still has no completed backstory. |
| Exit | Closes the ordinary sheet through the window owner. |

Main button clicks use the shared interface click sound, as observed in DFU.
Mouse input hides main navigation borders; keyboard/controller navigation enables
them. Native focus remains available. Grouped skill controls support pointer and
keyboard/controller Confirm; detail text and long lists scroll. Informational
details close on a fresh ordinary key or click anywhere. On skill lists, Level
and Skill requirements, this includes text, empty space and the whole parchment
margin. Only visible rows, buttons and the scrollbar within the scroll clip
need native left-click handling. Dismissal consumes the click before it reaches
the sheet beneath. Name entry keeps explicit editing and Enter/Back behavior.
Active reward allocation still requires confirmation or authorized deferral.
The input label and name editor share one inline row. Informational parchment
fits its content up to the resolved width/height limits, then scrolls; no fixed
100px-tall empty panel is required for a single sentence. Long labels retain a
bounded inline editor. Ordinary skill-row clicks dismiss without an extra sound.
If a group contains Hand-to-Hand, its footer uses COMBAT's read-only
`hand_damage_projection(session, actor)` and the same resolved RULE `hand_range`
used by humanoid settlement. This is the base skill range before Strength, swing,
target, critical and other per-attack adjustments, not promised final damage.
Foreign scope/actor or unavailable current combat state rejects the read.

## DATA and mod interfaces

`ui.character:profiles/default`, `character-sheet-profile-v1`, publishes through
the ordinary ordered package/captured-loose DATA path. Schema validates the complete
supported field set, selected view, required controls/labels/messages, eight unique
attribute identities, finite in-bounds geometry and the full attribute column.
Native controls require at least3×8 logical pixels, value fields1×8, and the
attribute column at least3×19; smaller rectangles cannot honor native font/focus
minimums. Value surfaces clip their glyphs to the declared field, including font
fallback. Caption width is restricted by the value position only when that value
actually intersects the caption's control; separate values cannot hide the label
or enlarge its backing outside the control.
Top-level patches replace complete members. Unsupported/out-of-bounds candidates
fail before publication; correction uses ordinary atomic candidate preparation.

The optional boolean `detailed_progression` defaults to false for existing
profiles. To enable the detailed pages, use a package with capability
`data.character-sheet-profile-v1` or place this JSON in `Overrides/sheet.json`.

```json
{"domain":"ui.character","path":"profiles","operation":"patch",
 "entries":[{"id":"default","value":{"detailed_progression":true}}]}
```

The classic view uses `character` text keys `level.progress`
(`percent:string:plain`), `reward.spend` and `reward.refund`
(`name:string:plain`), and `reward.unspent`. Add these keys to a text catalog
to replace the built-in wording. The 15×20 `creation.stat-spinner` follows
the selected attribute by ID. Missing artwork, insufficient space, a pool over
99, conflicts or enabled deferral use the full editor. Both editors use the
same ticketed CHAR requests and independently configured automatic trigger.

The optional `level_up_sound` boolean on the same record defaults to true.
Set it to false to silence the level cue. A media package can replace the
`character.level-up` audio target with a supported export using `data.media-v1`.
The baseline is DAGGER.SND ordinal 96. Play it once on a successful
`rewards.begin` with `newly_prepared` true, using the interface profile and
presentation clock. A deferred resume, edit, refresh or unsuccessful claim
does not start another voice. Missing audio never blocks the allocation.

The profile exposes stable controls, value fields, paper-doll rectangle, attribute
order/column and labels/messages. Reordering attributes redraws headings by identity
so a value cannot inherit another attribute's baked heading. Custom button captions
cover their old baked label. Text collection `character` provides `label.*` and
`message.*`, including attribute abbreviations. Explicit locale/package catalog
entries win; shipped English fallback leaves profile overrides intact. Text is
literal, without executable interpolation. Classic CSV catalogs have Godot's
`keep` import metadata; the project text-token adapter reads their raw bytes.

In `ui.character:profiles#default`, optional `recent_skill_color` takes a
`#RRGGBB` string. Its default is DFU's `#b2cfff`. All three cells in a
recently improved skill row use the same color across all four skill groups.
Trusted replacements read the detached `recent_skills` set from
`sheet_projection` and call CHAR's `acknowledge_skill_gains(scope,actor,content)`
on a successful ordinary sheet exit. Leave marks intact on level confirmation,
popup dismissal, cover and retirement. See [skill advancement](SKILL_ADVANCEMENT_CONTRACT.md).

Main controls use the resolved caption as their accessible name. The stock
sheet omits caption echoes, expands abbreviated attributes with their resolved
detail titles and exposes clipped row text on hover. A mod can add a literal
`hint.<control>` key to collection `character` independently of `label.<control>`.
The optional `templates.empty` in `ui.character/profiles#details` accepts
plain words without placeholders. Older complete template sets remain
valid. The [catalog example](../../main_project/scripts/mod/README.md#regional-accounts)
shows `detail.empty` and heading replacements. Only Gold activation reads
status. Popup labels expire on dismissal or sheet retirement. Account
facts never enter Inventory or the sheet model.

For example, `hint.gold` can describe the banking dialog without renaming Gold.
See the [playtest comparison and focused checks](evidence/PH-STATUS-AND-TOOLTIPS-2026-12-15.md).

Geometry edits are coordinates within the logical320×200 image. Substantial
relocation should be paired with a matching `character.frame` asset or whole-view
replacement; editing hit coordinates does not reconstruct the stone artwork's
baked frames. The supported attribute reorder explicitly redraws its headings.

`ui.character:profiles/details`, `character-sheet-details-v1`, is a separate
required presentation record under the existing profile adapter/capability. The
original default profile remains compatible. It contains all35 stable skill to
display-attribute mappings, eight titles/descriptions with ten rating words each,
bounded padding/line-height/maximum dialog dimensions,13 literal templates and
source/license provenance. Patches replace complete top-level members. Validation
rejects unknown skills/attributes, incomplete rating arrays, unsupported template
placeholders, nonfinite/unsupported geometry and a dialog width too narrow for the
name editor. These mappings/descriptions do not change gameplay skill mechanics.
[Playtest J, December 30](evidence/M3-PLAYTEST-01-J-2026-12-30.md) supersedes
the December 17 six-pixel pitch. Skill rows use the greater of the measured
cell heights and `layout.line_height` minus one. Stock FONT0003 advances
seven logical pixels including the percent shadow. Stock tab stops are
0, 85 and 112 with the second column starting at 136. Translated names and
attributes can shift the shared tabs and wrap inside the row's hit target.
The minimum skill margin is `max(8, padding - 4)` on each side. Center the
table and optional COMBAT footer within 22-pixel parchment tiles, capped
by the configured maxima. Allow space for the scrollbar on overflow.
Other dialogs retain their own sizing. Existing profiles need no new keys.
Rating bands are presentation-only deciles, clamped safely at the ends rather than
DFU's upper sentinel overflow. Catalog `detail.<attribute>.title/description`,
`detail.<attribute>.rating.<0..9>` and `detail.<template>` override the resolved
record through the same explicit locale/package precedence. Templates use checked
typed string placeholders in the catalog and one-pass literal substitution in the
DATA fallback; inserted names/text never become additional macros or code.

`character_views.stage(provider, version, factory)` uses the existing trusted
package-attested replacement model. `character-sheet-view-v1` requires a fresh
detached Control, exact bind/open/active/close/back/refresh/route/retire/capabilities
signatures, all 22 main targets and the eight PH-29 Level capabilities in
`character_sheet_views.gd`. These cover progress, requirements, claim, allocation,
confirmation, capped discard, optional deferral and conflict reconciliation.
Existing view authors must support these interactions before declaring the new
targets. Registration checks object argument classes, callback
errors and freshness before/after capabilities. A runtime creation failure offers
explicit built-in fallback for that opening or Cancel; no silent provider switch,
arbitrary script path, new mod language or native dependency is introduced.

## Purpose, release and SAVE

| Record | Purpose / consumers | Release and SAVE boundary |
| --- | --- | --- |
| Current sheet model / UI | Detached bounded owner facts, profile and current pose for inspection | Close/replacement/retirement; never SAVE or a read history |
| Current child detail or name draft / UI | One current interaction, expected actor revision for rename | Dismiss/cancel/success/retirement; no processing receipt or native payload |
| Rename / CHAR | Validated display-name mutation of current actor identity | One synchronous `_begin`/`_end`; unchanged value creates no revision; stale expected revision rejects. No retained rename receipt or history |
| View registrations / startup UI | Trusted active-composition factories and semantic capability contract | Existing publication seal/content lock and provider disposal; no session SAVE |
| Resolved art/compositor / AV | Same existing replacement source identity and current appearance cache as Inventory | Existing AV disposal/invalidation; no proprietary embedded assets or duplicated equipment authority |
| Existing admitted player context / interaction coordinator | Read-only binding projection consumed by Character Sheet; ITEM authorizes actual reads | Existing `bind_player` replaces it and retirement clears context/weak requestor. No extra stored projection, receipt or SAVE payload |

CHAR captures the display name as save metadata. [PH-29](SKILL_ADVANCEMENT_CONTRACT.md)
adds settled backlog and mod-deferred edits. An active allocation owns its own
CORE hold and blocks capture, even with UI pause disabled. ECON, guild, quest
and completed character-entry records belong to their respective owners.
