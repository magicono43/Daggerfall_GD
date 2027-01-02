# Conversation context

[IMP-030](../../../design_docs/development/tasks/IMP-030.md) ·
[Authoring](../mod/README.md#configure-talk) ·
[Native boundary](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#ordinary-conversation) ·
[QUEST dispatch](../quest/EXECUTION.md#ordinary-conversation)

## Admission

MOVE validates the current ray, world, occlusion, distance, mode and spell
state. Info describes the settled person. Nobody holds a person on Info.
The configured Grab or Talk mapping supplies the action and service route.
A controlled civilian participant keeps its original API. Without one the
session's NPC owner can accept dialogue. The civilian owner keeps its own
lease, checks current status and releases only the matching holder and
incarnation. A placement is resolved by room, actor, incarnation and slot.
Names, portrait indices, sprites and public labels never select the actor.

NPC offers the one existing QUEST participant first refusal. A replacing
claim consumes its own operation. A successful observation can continue at
the same speaker after revalidation. The mixed menu keeps the original
provider and establishment. A hall uses its existing visit. Recast after
modal release before Talk and on Back. Never call visit, review, recharge,
Get Quest or a sale from Talk. Back requires the current provider and fresh
terms. Stock Goodbye releases the entire interaction.

For a disclosed `inn` capability on the exact provider, Conversation opens
Room, Talk, Food & Drinks and Goodbye. Explicit slots take precedence over
the merchant mapping. A patron without a service goes directly to Talk.
Room and Food & Drinks show the current ECON access reason or their own
unavailable message. Neither opens trade. Lodging belongs to IMP-060 in M4.
Food and drink purchases still need separate scope.

The stack validates responses. Conversation holds one prompt ID across
deferred dispatch. For inn child transitions it covers the intervening
input and HUD gap, pausing simulation only under the regular menu policy.
Release that hold before MOVE recasts. Recheck the original claim through
`speaking` before entry or return. OK or Back on an availability message
restores the selected row. Talk Back and configured Talk completion restore
Talk. A stale response closes only its own interaction. The view owns
shortcut edges and focus. Closing or retiring releases this transient state
without saving the menu, pending reply or selection.

Only the [authorized guild service](../quest/EXECUTION.md#guild-decisions)
requests a guild job. It shares active giver occupancy with social work.
Both paths exclude a Talk or Grab reservation. Other services keep their
own authorization. A valid return from the picker or refusal keeps the
original visit and restores Exit focus.

CORE owns the session, gates and stack. During a conversation check cheap
identity, scope, reach tolerance, presence and life, including during
unpaused simulation. Recheck the binding, route and relevant quest authority
on use. Finish performed movement before a CHAR revision. Actor retirement,
loss of authority and closure release the owned layer and hold. LAW and
MAGIC still own their future participation. A missing participant cannot
create privileges or hostile, legal or transformation facts.

## Decisions and commitments

* FACT resolves opening and greeting identities independently. It supplies
  standing, social reaction, biography and a bound live modifier. Apply the
  hard threshold to their sum. The applicable faction test uses standing,
  social reputation and the selected relationship offset. Temporary refusal
  retains its governing inputs and game deadline. FACT changes affect only
  relevant targets. QUEST can explicitly authorize a specific actor, greeting
  and exception for the life of an active binding. A different actor receives
  no authority from an establishment or caption.
* NPC owns the scoped `npc-dialogue` RULE source. Draw a threshold on first
  eligible contact, a faction check per applicable attempt, a table roll for
  a new ordinary actor/subject pair, and one skill result on first use of
  each linked tone per conversation. Retain false and zero. The answer
  compares the current score with the actor's threshold and threshold plus
  twenty. No general-purpose seed, dice or log is exposed to UI.
* Build lists from public signs, present people, affiliation, stable DATA
  subjects and explicitly displayed QUEST deadlines. No hidden task lookup.
  Geography and expiry precede special knowledge. Knowledge and willingness
  are separate. About and spoken news share an allowance. Directions, Where
  am I and unsuccessful replies leave it intact. A public sign may supply
  a local lead without discovery. Weighted news is resolved once, with
  exposure rechecked before repeating. A board has no access to that selection.
* WORLD previews named, linked entrances for one locked settlement. Its
  readonly sign cache changes on a new settlement, host or session. Regional
  service results select individual MAPS building records and report only
  the associated settlement. Resolve the destination again before a local
  grant. WORLD owns the exact assignment and map contribution. No extra
  progress for a repeat, preview, regional suggestion or failed binding.
* NPC accepts only a current session, conversation, actor, next option,
  tone and topic. It scopes CHAR practice and WORLD grant requests to the
  active commitment. CHAR holds only an unacknowledged award. NPC retains
  the exact undisplayed reply until UI acknowledges it or the layer closes.
  A retry gets that reply. A new option gets the next sequence number.
  Transcript text and scroll live only in the view. Capture blocks until
  closed. Releasing a quest discards its permission and expiring pair data.

## Increment 2 integration

Consume the settled speaker context (session, character, actor, concrete
lease or placed claim, host, region, town, building, original action, public
identity, service, affiliation, reaction, quest and conversation), topic ID
and explicit tone. The reply supplies band, score, knowledge and typed
answer fields. [Talk words](../ui/talk_words.gd) prepares mapped classic
variants once per record per conversation. The question seed uses actor,
conversation, topic, option and record. Presentation never uses the skill
or knowledge stream. The refusal carries its own small prepared message
through release of the hold.

NPC preflights both phrases before practice and discovery. The outstanding
reply remains available under the same option until the view has built
and displayed it. Retrying before acknowledgment returns the same result.
Closing retires undelivered text. The view retains one prepared pair per
visible exchange for retranslation. Staged plans recheck window, speaker,
option, selection, category and tone before swapping the layout. Exiting
unbinds the view and releases the transcript. [Scoped expansion](../data/STRUCTURED_TEXT.md#scoped-expansion)
never reveals a subject. QUEST exposes [earned clues](../quest/EXECUTION.md#ordinary-conversation)
beside public clock rows.
Keep localization, list position and focus outside identity. A refreshed
view may reformat existing replies without asking again. It must never use
a fresh roll, call a service or acknowledge an unrelated request.
## Journal return and pending presentation

[Native QUEST](../quest/EXECUTION.md#native-quest-facts) restores unresolved
terms, pending greetings and speaker grants alongside placed memory.
Link each answer roll to an earned clue, a public clock at the same due
instant or a retained post-quest topic. Check the exact grant ID on a
quest-specific refusal. A remembered roll cannot grant a topic.
End temporary knowledge with its deadline or owner and drop stale
refusals on a context change. A spent actor check stays spent. Discard
the old approach row and claim. Recontact follows the configured issuer
and visit policy with a fresh interaction. A missing required binding
refuses restore. Never allocate another actor to satisfy a reference.
Browsing is independent of Talk memory and cannot deliver a greeting,
refresh a rumor, acknowledge a clue or restore a consumed line.

## Work and visit lifetime

[WorkVisit](work_visit.gd) joins resolved interior person records from
[Talk places](../world/talk_places.gd) to the same placement, room, source
record and slot used by LOC. Sorted source records precede sorted extras.
NPC.plan and the existing origin map choose names, actor IDs and successor
service bindings. Publish logical people only after the plan succeeds.
Bodies and services still require normal room materialization. Reading a
sign grants no discovery. A changed occupant invalidates this index.

On first relevant use, remember one ordinary check per eligible placed
identity. Child means faction 514, a pinned child texture or explicit
child declaration. Ordinary named merchant, commoner and noble slots
take precedence over a castle declaration. A castle-only slot checks
at first admitted Talk. A palace name alone never authorizes that path.
J previews Work, O asks and T opens Talk from a mixed-service menu.
Apply tone, reception and practice normally. Work has its own category
outside the shared useful-answer allowance. Only positive, current,
unreserved actors with qualifying work can supply their name and public
building. Repeat submissions reuse delivery until acknowledgment.

Door traversal, local offsets and crowd replacement keep the visit.
A committed change of settlement in WORLD releases the index and
checks, including negative results, and retires ordinary unsettled work.
The optional daily policy refreshes on next use. Identity still belongs
to placed people. Quest policy controls deferred expiry across visits.
[Social decisions](../quest/EXECUTION.md#social-decisions) use fresh
claims after a move or return. Outcome greetings precede another offer
only after ordinary admission. Consume a single outcome on the visible
Talk draw or equivalent headless acknowledgment.

Increment 4 owns journal
interaction and supported pending restoration. Keep the
[later fixture](../../../design_docs/development/tasks/IMP-030.md#conversation-fixture-and-handoff)
for both successful and invalidated offers.

## Regional political news

FACT delivers one immutable public occurrence after settlement. NPC
stores it once, with subject keys, timestamp, assigned ruler facts or
war ID, variant zero and unique affected regions. Index each region in
publication order. Skip subjects without a news region. Expire at
`at + minutes × 60000` including equality. Beyond the last representable
instant there is no reachable expiry. The earliest expiry participates
in the existing TIME head. End the rows and regional references together
and release all on retirement. They are independent of a visit, current
conversation, accepted job or quest memory.

On Any news merge just local rows into the eligible pool. A subject is
not a required speaker affiliation. A flagged subject uses the common
rumor suppression roll (75% by default). Keep the existing relative
quest/ambient weights 50/1, knowledge, response threshold, allowance and
one selection per conversation. Recheck exposure on a repeat and return
the quiet answer when ineligible. Localize through the existing prepared
message and [HUD keys](../mod/README.md#political-updates). The displayed
transcript is conversation-local and keeps its assigned facts.

`conversation.notice(session, site, locale)` queries the locked geographic
settlement by key. Select the first unexpired regional posting and its
first supported board wording. Later additions append and cannot displace
it. A withdrawal or expiry exposes the next row. A different locale
changes wording only. Return an empty ID when no posting is eligible.
No time, RNG, job, discovery, work offer, sign change or conversation
memory is involved. Physical bulletin activation remains separate.

## Regional condition postings

A typed condition occurrence carries source province, area, previous and
new phase, optional named subject, boundary and stable occurrence ID.
Prepare against the same locked policy as the candidate. A public start
or return to inactive enters both channels once. Only explicit phases
can add intermediate changes. NPC owns expiry, the area index, wording,
variant, allowance and suppression. Geographic affiliation is independent
of an actor's succession audience. Old government rows and current
conditions have separate lifetimes. Rebuilding from placed v3 does not
dispatch or refresh any posting. [Localized keys and examples](../mod/README.md#regional-conditions)
use the same HUD token path as political announcements.

Only listed price_news regions receive band crossings. A completed ECON
day compares the prior and new exclusive bands, then posts once locally
on change with kind price, source province, area, boundary and both bands.
Initial values, partial days, absent pricing and hydration stay silent.
