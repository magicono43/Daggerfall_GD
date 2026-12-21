extends "res://tests/magic_seven_cases.gd"
## Focused PH cases. Real population, sensing, practice and HUD. Only the
## initial poses, score adjustments and explicit lost acknowledgement are staged.
const Lane = preload("res://tests/ph_stronghold_cases.gd")
const PACKAGE := "encounter.review"
const PUBLIC := "Émissaire des anciennes forteresses du nord de la baie d’Iliaque"
const NAMED := "Langue des anciens — paix conclue avec "+PUBLIC+"."
const GENERIC := "Un adversaire a été apaisé."
const SIGNATURE := "enemy:string:plain|skill:string:plain"
var events := []
var entrants := {}

class Replacement extends "res://scripts/ui/minimal_hud_canvas.gd":
	var paints := 0
	func present(value: Dictionary) -> void:
		paints += 1
		super.present(value)

func create_view() -> Control: return Replacement.new()

func run(h: Control, input: Dictionary) -> Dictionary:
	if input.stage != "encounter-invalid": return await super.run(h,input)
	configure(h)
	install_seven()
	host.controller.select_folder(input.classic_source)
	recover_edits()
	return result()

func install_seven() -> void:
	var mods: RefCounted = host.controller.mods
	var root: String = mods.root.path_join("Mods/Encounter")
	var package := manifest(PACKAGE)
	package.content = []
	package.capabilities = ["data.npc-sensing-v1","data.npc-archetypes-v1","data.hud-profiles-v1","data.creation-career-v1","text-catalog-v1","locale-fonts-v1"]
	var sensing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	var language: Dictionary = sensing.language
	var validator := preload("res://scripts/data/sensing_policy.gd").new()
	check("existing complete policy validates","",validator.validate_record("stock",sensing))
	for invalid: Variant in [null,false,1,{},"","always"]:
		var bad := sensing.duplicate(true)
		bad.language.disclosure = invalid
		check("strict disclosure "+str(invalid),false,validator.validate_record("stock",bad).is_empty())
	language.sheathed = 200
	language.drawn = -200 if stage == "encounter-pair" else 200
	if stage in ["encounter-mod","encounter-loose"]: language["disclosure"] = "sight"
	add_content(package,root,"language","npc.sensing","policies","patch",[{"id":"stock","value":{"language":language}}])
	var notices: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/hud.json")).entries[0].value.notices
	if stage == "encounter-invalid":
		add_content(package,root,"unsupported","npc.sensing","policies","patch",[{"id":"stock","value":{"language":language.merged({"disclosure":"guess"})}}])
		notices.routes["encounter.pacified"] = "unknown"
		add_content(package,root,"route","ui.hud","profiles","patch",[{"id":"minimal","value":{"notices":notices}}])
		package.content.append("signature.csv")
		write(root.path_join("signature.csv"),csv([row("encounter.pacified","en","{enemy:string:plain}","replace","en","enemy:string:plain",false,false,false,"spellbook")]))
		write(mods.root.path_join("Overrides/keep.json"),JSON.stringify({"domain":"npc.sensing","path":"policies","operation":"patch","entries":[{"id":"stock","value":{"hearing_range":22}}]}))
	elif stage == "encounter-pair":
		# Replace is resource-wide. Use the adapter's shipped patch semantics
		# and retain every record, removing only the optional Orc label.
		var adapter := preload("res://scripts/data/enemy_archetypes.gd").new()
		adapter.include_m2 = true
		var entries := {}
		for file: Dictionary in adapter.bundled_contributions():
			var contribution: Dictionary = JSON.parse_string(file.bytes.get_string_from_utf8())
			for entry: Dictionary in contribution.entries:
				if contribution.operation == "patch":
					entry.value = adapter.patch_record(entries[entry.id].value,entry.value).value
				entries[entry.id] = entry
		entries["dungeon-orc"].value.erase("public_name")
		add_content(package,root,"unnamed","npc.archetypes","catalog","replace",entries.values())
	else:
		var quiet := sensing.duplicate(true)
		quiet.language.feedback = false
		var excluded := sensing.duplicate(true)
		excluded.language.enabled = false
		add_content(package,root,"quiet","npc.sensing","policies","add",[{"id":"quiet","value":quiet},{"id":"excluded","value":excluded}])
		add_content(package,root,"labels","npc.archetypes","catalog","patch",[{"id":"dungeon-imp","value":{"public_name":PUBLIC}},{"id":"dungeon-thief","value":{"sensing":"quiet"}},{"id":"dungeon-archer","value":{"sensing":"excluded"}}])
		notices.routes["magic.ready"] = "routine" if stage=="encounter-muted" else "off"
		if stage=="encounter-muted": notices.routes["encounter.pacified"] = "off"
		if stage=="encounter-mod": notices.routes.erase("encounter.pacified") # Older full profile.
		add_content(package,root,"hud","ui.hud","profiles","patch",[{"id":"minimal","value":{"notices":notices,"provider":PACKAGE}}])
		var skills: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/char/career.json")).entries[0].value.skills
		skills.impish.label = "Langue des anciens"
		add_content(package,root,"skills","char.career","policy","patch",[{"id":"stock","value":{"skills":skills}}])
		var french := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Encounter fixture","offer":false}
		add_content(package,root,"fonts","text.fonts","installed","add",[{"id":"encounter-fr","value":french}])
		package.content.append("text.csv")
		write(root.path_join("text.csv"),csv([
			row("encounter.pacified","fr","{skill:string:plain} — paix conclue avec {enemy:string:plain}.","add","en",SIGNATURE,false,false,false,"spellbook"),
			row("encounter.unseen","fr",GENERIC,"add","en","",false,false,false,"spellbook"),
			row("encounter.pacified","de","{enemy:string:plain}","add","en",SIGNATURE,false,false,false,"spellbook")]))
		if stage == "encounter-loose":
			var later := language.duplicate()
			later.disclosure = "all"
			write(mods.root.path_join("Overrides/disclosure.json"),JSON.stringify({"domain":"npc.sensing","path":"policies","operation":"patch","entries":[{"id":"stock","value":{"language":later}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	mods.rescan(); mods.edit(PACKAGE,"toggle")
	if stage not in ["encounter-pair","encounter-invalid"]:
		check("trusted view staged",true,host.controller.providers.stage_hud_view(PACKAGE,"1.0.0",create_view).ok)

func recover_edits() -> void:
	var ctrl: RefCounted = host.controller
	var defs: RefCounted = ctrl.providers.definitions
	var remaining := ["unsupported.json","route.json","signature.csv"]
	observations.rejected = []
	while not remaining.is_empty():
		var failed: Dictionary = ctrl.prepared_content
		var issues: Array = failed.get("issues",[])
		observations.rejected.append(issues)
		check("bad edit rejects atomically",true,not failed.ok and not issues.is_empty() and defs._active.is_empty() and defs.content_ticket()<0 and not defs.check_commit(failed.ticket,ctrl.mods).ok)
		if not result().ok: return
		var issue: Dictionary = issues[0]
		# Text catalog diagnostics encode the contributor in source.
		var contributor: Dictionary = issue.provider if issue.has("provider") else JSON.parse_string(issue.source)
		var file: String = contributor.get("file","")
		check("specific contributor "+file,true,file in remaining and contributor.provider==PACKAGE and contributor.token==issue.token and issue.omittable)
		if not result().ok: return
		check("omit only "+file,true,defs.omit(issue.token,failed.ticket,ctrl.mods).ok)
		if not result().ok: return
		remaining.erase(file)
		ctrl.check_content()
		check("obsolete omission cannot affect replacement",false,defs.omit(issue.token,failed.ticket,ctrl.mods).ok)
	var valid: Dictionary = ctrl.prepared_content
	check("repaired candidate",true,valid.ok)
	if not valid.ok: return
	var record: Dictionary = defs.candidate_domains(valid.ticket,["npc.sensing"]).resources["npc.sensing:policies"].records.stock
	check("unrelated later override survives",[22,200,"@loose"],[int(record.value.hearing_range),int(record.value.language.sheathed),record.fields.hearing_range.provider])
	ctrl.check_content()
	check("new preparation invalidates earlier valid ticket",false,defs.check_commit(valid.ticket,ctrl.mods).ok)

func observe_language(session: String, subject: String, skill: String, sequence: int) -> void:
	var reentry: Dictionary = core.sensing.advance(core._calendar_current.duplicate(true))
	events.append([session==scope,subject,skill,sequence,reentry.get("kind")])

func place(npc: String, offset: float, away := false) -> void:
	var movement: Node = shell.placement
	var sole: Vector3 = movement._actor.global_position-Vector3.UP*movement._shape.shape.height*0.5
	Lane.place(self,npc,sole,offset)
	if away:
		var placement: Node = core.enemies.placement
		placement._bodies[npc].node.rotate_y(PI)
		placement._invalidate_pose(npc)

func step_sensing() -> Dictionary:
	var clock: Dictionary = core.advance_calendar_frame(shell,0.25)
	return core.sensing.advance(core._calendar_current.duplicate(true)) if clock.ok else clock

func exercise() -> void:
	var hud: Control = shell.gameplay_hud
	var npc: RefCounted = core.sensing
	for s: Dictionary in core.world.population.state.sources.values():
		if s.has("actor"): entrants.get_or_add(s.archetype,[]).append(s.actor)
	check("two real Imps and the required neighbours",true,entrants.get("dungeon-imp",[]).size()>=2 and entrants.has_all(["dungeon-archer","dungeon-thief","dungeon-orc","dungeon-rat"]))
	check("fresh HUD and sensing",[scope,{},[]],[hud.scope,npc._language,hud.notices.rows()])
	if not result().ok: observations.roster = entrants; return
	var imps: Array = entrants["dungeon-imp"]
	core.gates.release(hold,"casting-test"); hold = 0
	npc.language_pacified.connect(observe_language)
	if stage == "encounter-pair": await pair(imps)
	else: await modded(imps)
	npc.language_pacified.disconnect(observe_language)
	observations.feedback = {"callbacks":events,"state":npc._language.duplicate(),"rows":hud.notices.rows(),"draws":draws("npc-perception")}
	hold = core.gates.acquire("casting-test",scope,["simulation"])

func pair(imps: Array) -> void:
	var npc: RefCounted = core.sensing
	var hud: Control = shell.gameplay_hud
	# PH has multiple fixed thieves. Switch weapon state between the two
	# first encounters so the policy forces both branches of the same skill.
	if core.player_combat.drawn_intent(): core.player_combat.request_ready()
	check("sheathed and two distinct thieves",true,not core.player_combat.drawn_intent() and entrants["dungeon-thief"].size()>=2)
	if not result().ok: return
	var uses := practice("impish")
	place(imps[0],0.9); place(imps[1],-0.9)
	npc.faults.practice_ack = true
	var interrupted := step_sensing()
	npc.faults.erase("practice_ack")
	check("lost practice acknowledgement before any popup",["practice_ack_pending",2,uses+3,[],[]],[interrupted.get("kind"),npc._language_pending.size(),practice("impish"),events,hud.notices.rows()])
	if not result().ok: return
	check("SAVE fenced while unfinished",false,npc.native_capture().ok)
	var packet: Dictionary = core._calendar_current.duplicate(true)
	check("exact retry settles",true,npc.advance(packet).ok)
	check("duplicate settled interval",true,npc.advance(packet).ok)
	var line := "Pacified Imp using Impish skill."
	check("distinct consecutive sightings",[[true,"Imp","impish",1,"ineligible_or_stale"],[true,"Imp","impish",2,"ineligible_or_stale"]],events)
	check("two draws, two awards, two visible rows",[2,uses+6,[line,line]],[draws("npc-perception"),practice("impish"),hud.notices.rows()])
	check("no delivery records or initial alerts",[[],{},{},{}],[npc._language_pending,npc._practice_pending,core.actors._perception_pending,npc._alerts])
	if not result().ok: return
	for i in 2: await host.get_tree().process_frame
	check("both rows draw independently",[line,line],hud.canvas.model.routine_rows)
	await shot("two-imps")
	var archer: String = entrants["dungeon-archer"][0]
	var thief: String = entrants["dungeon-thief"][0]
	var orc: String = entrants["dungeon-orc"][0]
	var rat: String = entrants["dungeon-rat"][0]
	for entry: Array in [[archer,true,"etiquette","Pacified Archer using Etiquette skill."],[thief,false,"streetwise","Pacified Thief using Streetwise skill."],[orc,false,"orcish","You have pacified an enemy."],[rat,false,"",""]]:
		var observer: String = entry[0]
		place(observer,0.75,entry[1])
		var before := draws("npc-perception")
		var skill: String = entry[2]
		var previous := practice(skill) if not skill.is_empty() else 0
		var size := events.size()
		var step := step_sensing()
		check("real interval "+skill,true,step.ok)
		if not step.ok: observations.failure = step; return
		var track: Dictionary = npc._tracks.get(observer,{}).get(actor,{})
		check("accepted sense "+skill,"accepted-stealth-clue" if entry[1] else "accepted-sight",track.get("reason"))
		if skill.is_empty():
			check("unmapped rat stays silent",["excluded",size,before],[npc._language.get(rat),events.size(),draws("npc-perception")])
		else:
			check("accepted draw and feedback "+skill,["peace",size+1,previous+3,2 if entry[1] else 1,entry[3]],[npc._language.get(observer),events.size(),practice(skill),draws("npc-perception")-before,hud.notices.rows().back()])
		if not result().ok: return
	check("unnamed success cannot reveal a skill",["",""],events.back().slice(1,3))
	check("another observer can still alert",true,not npc._alerts.is_empty())
	check("drawn for the second Thief",true,core.player_combat.request_ready().get("drawn",false))
	if not result().ok: return
	var second: String = entrants["dungeon-thief"][1]
	var before_roll := draws("npc-perception")
	var before_skill := practice("streetwise")
	var rows: Array = hud.notices.rows()
	place(second,-0.7)
	check("failed social check settles",true,step_sensing().ok)
	check("social failure costs one draw and gives no practice or feedback",["failed",before_roll+1,before_skill,5,rows],[npc._language.get(second),draws("npc-perception"),practice("streetwise"),events.size(),hud.notices.rows()])
	for i in 2: await host.get_tree().process_frame
	await shot("encounter-stack")

func modded(imps: Array) -> void:
	var hud: Control = shell.gameplay_hud
	var definitions: RefCounted = core.actors.definitions
	var policy: Dictionary = definitions.query("npc.sensing","policies","stock").record
	var all_types := stage == "encounter-loose"
	var muted := stage == "encounter-muted"
	check("winning disclosure provider","@loose" if all_types else PACKAGE,policy.fields.language.provider)
	if not muted: check("published disclosure","all" if all_types else "sight",policy.value.language.disclosure)
	check("real replacement renderer",true,hud.canvas is Replacement and hud.canvas.paints>0)
	var fallback := preload("res://scripts/data/text_catalog.gd").lookup(definitions,"spellbook","encounter.pacified","de")
	check("bad translation falls back with author attribution",true,fallback.ok and fallback.resolved_locale=="en" and fallback.diagnostics.size()==1 and fallback.diagnostics[0].source.provider==PACKAGE)
	check("actual language switch",true,host.controller.providers.presentation.switch_locale("fr"))
	if not result().ok: return
	var before := practice("impish")
	var submitted: int = hud.submitted
	var audio: int = shell.local_audio.submissions
	var focus: Control = host.get_viewport().gui_get_focus_owner()
	place(imps[0],0.9); place(imps[1],-0.9,true)
	var step := step_sensing()
	check("real sight and clue settle",true,step.ok)
	if not step.ok: observations.failure = step; return
	var npc: RefCounted = core.sensing
	check("sight and nonvisual success",[true,true,"accepted-sight","accepted-stealth-clue"],[npc.protects(imps[0],actor),npc.protects(imps[1],actor),npc._tracks[imps[0]][actor].reason,npc._tracks[imps[1]][actor].reason])
	check("disclosure is final before UI",true,events.size()==2 and events.any(func(e): return e[1]==PUBLIC and e[2]=="impish") and events.all(func(e): return e[1]==PUBLIC and e[2]=="impish") == (all_types or muted))
	if not all_types and not muted: check("no identifying value for unseen success",true,events.any(func(e): return e[1]=="" and e[2]==""))
	check("practice independent of route and locale",[before+6,3],[practice("impish"),draws("npc-perception")])
	check("no extra AV submission or focus change",[audio,focus],[shell.local_audio.submissions,host.get_viewport().gui_get_focus_owner()])
	var rows: Array = hud.notices.rows()
	check("exact translated row counts",[0,0,0] if muted else [2,2 if all_types else 1,0 if all_types else 1],[hud.submitted-submitted,rows.count(NAMED),rows.count(GENERIC)])
	if not result().ok: return
	check("independent spell route","displayed" if muted else "filtered",hud.notify(scope,{"key":"magic.ready","context":"test","text":"Prepared","aim":true}))
	core.casting.ready_cleared.emit(scope)
	check("aim cleared independently",rows,hud.notices.rows())
	core.interactions.select_mode("info")
	for i in 2: await host.get_tree().process_frame
	if not muted:
		var view: Control = hud.canvas
		check("detached HUD receives only authorized text",rows,view.model.routine_rows)
		var top: Label = view._popup_labels[0]
		var next: Label = view._popup_labels[1]
		check("full wrapped rows fit and do not overlap",true,top.get_line_count()<=4 and next.get_line_count()<=4 and maxi(top.get_line_count(),next.get_line_count())>1 and top.get_rect().end.y<=next.position.y and next.get_rect().end.y<=view._popup_clip.size.y and next.get_global_rect().end.y<view._announcement.get_global_rect().position.y)
		check("simultaneous mode line","Interaction is now in info mode.",view._announcement.text)
		await shot("translated")
		var layers: Dictionary = hud.vital_animation.projection()
		var fill: float = layers.health.fill
		check("custom view receives detached reserve layers",true,not is_same(view.model.vital_layers.health,layers.health) and not view.model.vital_layers.health.is_read_only())
		if not result().ok: return
		view.model.vital_layers.health.fill = -1.0
		check("view cannot alter a reused reserve snapshot",fill,hud.vital_animation.projection().health.fill)
		view.model.routine_rows.clear()
		view.model.profile.notices.routes["encounter.pacified"] = "off"
		check("view mutation cannot change delivery, policy or peace",[rows,false,true],[hud.notices.rows(),hud.profile.notices.routes.get("encounter.pacified")=="off",npc.protects(imps[0],actor)])
	var thief: String = entrants["dungeon-thief"][0]
	var archer: String = entrants["dungeon-archer"][0]
	var practice_before := practice("streetwise")
	var excluded_before := practice("etiquette")
	place(thief,0.7); place(archer,-0.7)
	step = step_sensing()
	check("NPC feedback switch and exclusion",["peace","excluded",practice_before+3,excluded_before,4,2,rows],[npc._language.get(thief),npc._language.get(archer),practice("streetwise"),practice("etiquette"),draws("npc-perception"),events.size(),hud.notices.rows()])
