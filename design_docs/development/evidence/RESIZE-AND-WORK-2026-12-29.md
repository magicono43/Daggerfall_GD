# Civilian resize and Work course repairs · 2026-12-29

Windows, Godot 4.7.2, starting at `4b9769c5`. Follow-up to the [adjacent failures observed during F](M3-PLAYTEST-01-F-2026-12-29.md#failures-and-reuse-limits). The original reports and their dispositions stand.

## Civilian lifetime

At Gothway Garden, open V beside First Class Supply Store, resize the window to 1100×650 and restore it. With the map holding simulation, the population should keep the same actors, visuals and collision targets. Resume, approach a civilian and enter the shop. The street population should retire on the committed door transition.

The old [civilian visuals](../../../main_project/scripts/av/civilian_visuals.gd) attached each Area3D and its Sprite3D to the camera's current parent. [View composition](../../../main_project/scripts/av/view_composition.gd) replaces the world target on a source-size change, transfers the camera and audio, then frees the old viewport. That freed the civilian nodes while NPC still held active actors. Earlier rendered F run `aa20a4ddf0104a989aea1226a0db7dd7` recorded freed instances during movement, rendering and release. Parenting dates to `a91d8be2` and predates F.

Admission now attaches the area to the session host. The render targets use that host's World3D. NPC retains ownership of admission, reuse and release. No scan, reparent, reallocation, image reload or extra simulation pass is needed on resize. No change to the pool, identity, disclosure, schedule, mods or SAVE.

[Map checks](../../../main_project/tests/map_cases.gd) now compare the area and sprite instance IDs, position and current interaction binding, check the sprite texture, visibility, collision layer, shared world and physics space, and check retirement on entering the building. The rendered sample used one live civilian. Before the fix valid visuals per actor fell from 1/1 to 0/1 on the first target replacement and stayed at 0/1 on return. Afterward three distinct camera viewports retained the same 1/1 with zero spare instances. Headless held 1/1 with one viewport. These checks measure node reuse and identity. Frame time was outside the check. The separate rendered street walk exercised a 24-person pool, pause, motion, contact, rebase, night retirement, refill and guard conversion. Reviewed `resume.png` from that run.

## Work setup and replay

The [older Work evidence](IMP-030-4-JOURNAL-2026-12-26.md) precedes native quest continuation and campaign initialization. The full course still creates Mirielle, performs standing normalization and uses two clerks, the real Work offers, settings, dialogue, journal and occupied save. The shorter issuer course has a separate arrival with no campaign quests.

* [Standing writer](../../../main_project/tests/quest_fact_cases.gd) now allocates a real manual slot and awaits publication. The old bare capture failed target validation before exercising the owner. Pending standing answers require matching quest claims. This direct change must get the precise unclaimed-result rejection with no commit. The test acknowledges the change and checks the subsequent normal save. The [occupied fixture](../../../main_project/tests/placed_cases.gd) waits for this boundary.
* [Work checks](../../../main_project/tests/quest_play_cases.gd) handle the invitation due during the roughly 21-day advance. Only Brisienna's message 1026 is acknowledged. The course verifies its single delivery and reminder, completed tutorial and retained story. The rejection and cold load must preserve the existing campaign facts with no outstanding social work. This comparison lives in the test fixture only. No new gameplay record or save field.
* The accepted instance comes from the start notification. The reader navigates to that job's title with real journal keys in Active and History. The Work policy case uses the current allocation cursor for new job, rumor and topic identities. Player-facing quests, rewards, calendar and SAVE rules are unchanged.

The cold reader restored the native save, completed Street Watch as instance 3 and reached History. A later [same-session reconstruction](../../../main_project/scripts/quest/reconstruction.gd) rejected the live campaign's origin. The [opening](../../../main_project/scripts/quest/opening.gd) starts registered quests at Privateer's Hold with sequence zero. Rechecking only the settlement lost that distinction and treated the Hold as an ordinary town. After equality with the current live projection, the recheck now derives the startup identity from the locked plan only for a giverless Hold origin. The temporary lookup is built once per such reconstruction and discarded. It includes registered additions and does not call startup, change ordinary origin admission, bypass geography, or persist any additional state. The Work setup checks that an ordinary request there still fails.

## Reproduction and retained evidence

Use PowerShell 7 from the repository root with `& ./main_project/tools/verify_ph_crossing.ps1 -Mode <mode> -Focus <arguments>`. H means headless and R means rendered. Reports are under `main_project/tests/.checks/ph-crossing-<mode>-<ID>`. A dollar name denotes that earlier writer's full directory. Run writers first and use their fresh saves for readers.

| Run | Mode | Arguments | ID | Result |
| --- | --- | --- | --- | --- |
| resizeBefore | R | `town-map` | `fc16101039be4cb2abf8a8be55bd4195` | Lost the live binding on resize and return |
| resize | R | `town-map` | `bb3ae49ceb5c4b66920bc94ebd64f128` | Resize passed, process aborted during label Escape (progress only) |
| town | H | `town-map` | `997122471b7446ce8290aa4b87027c43` | 175 passed |
| resize2 | R | `town-map` | `24bc6af94aea4b778685e38ed9181c11` | 215 passed, two viewport replacements |
| walk | R | `town-crowd-walk` | `feb3f94a49de482d8e8e6719becc1225` | Background focus hold at the arch |
| long | H | `town-placed-quest -Work` | `97a117493f6e495ea09a49d701c5af25` | 216 passed, full occupied save |
| walk2 | R | `town-crowd-walk` | `46c37a025f2e42e6bbc3a597261c032c` | 102 passed, pool of 24 |
| cold | H | `town-placed-quest-read -Work -ReadRun $long` | `685da9a049b8427fa6bbba19b6ffec49` | History passed, greeting rebuild rejected |
| policy | H | `town-placed-quest -WorkCase policy` | `e807eb06b2a94ffd92855f6cf2606eb9` | Already bound campaign participant |
| trace | H | `town-placed-quest-read -Work -ReadRun $long` | `7b325108645649b08a3b64a32271dc2d` | Temporary branch diagnostic located the origin rejection, then removed |
| cold2 | H | `town-placed-quest-read -Work -ReadRun $long` | `7b991f1e779144eda662aeb5f6a850a5` | 104 passed, completed greeting and recontact |
| policy2 | H | `town-placed-quest -WorkCase policy` | `8da07b738963460c8fca7bf8f7adf3c2` | Reached job completion, campaign topics still present |
| liveWriter | R | `town-placed-quest -Work` | `e614be46c1894d40997bde7dee22ee84` | 224 passed, includes ordinary origin refusal |
| live | R | `town-placed-quest-read -Work -ReadRun $liveWriter` | `e99c3230d3b545fd9ae5a01fa92d61ef` | 127 passed, fresh-process load and recontact |
| policy3 | H | `town-placed-quest -WorkCase policy` | `d56d231032bd43ad97155ea9da36c396` | 275 passed, campaign topics plus only the earned post topic |
| issuer | H | `town-placed-quest -WorkCase issuer` | `171bc10411d74a099930ddefcbdc3f0a` | 95 passed, empty arrival and occupied save |
| issuerRead | H | `town-placed-quest-read -Work -ReadRun $issuer` | `4038cd298d5b47faad7597bbf6c94644` | 104 passed, job 1 through recontact |

The rendered `live` frames `work-accepted.png`, `journal-shop.png` and `journal-history.png` show the acceptance, Gothway Garden / First Class Supply Store and A Watchful Eye #3 with Success. The policy route checks eligibility, refusal, deferral, speaker substitution, abandonment, clue retirement, retained topics and expiry with the campaign's existing topic set.

The [test harness](../../../main_project/tests/ph_crossing_cases.gd) now includes the street walk and Work in its simulated initial focus return when launched unfocused. It fired for both rendered Work processes. Gameplay focus handling is unchanged. The first post-fix map process passed the resize and later aborted at Godot `rb_map.h:710` while [map label input](../../../main_project/scripts/ui/place_map_input.gd#L54) queried IME text on Escape. A fresh run passed with the same map and civilian code. That separate engine failure remains unexplained. The headless launcher tolerates the Windows root certificate store diagnostic.

All 17 processes exited. Removed 34 reproducible runtime directories under those exact roots after checking paths and inactivity. Retained results or crash progress, source identities, fixtures, logs and captures. The aborted process also has a verified copy of its player log in `label-crash.log`. No builds retained.

Only targeted checks were run. Comprehensive verification and Windows debug/release export work remain deferred, awaiting explicit user instruction and authorization. No acceptance or milestone change.
