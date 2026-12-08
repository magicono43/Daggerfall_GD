extends "res://tests/ph_rest_cases.gd"
## Scoped installed-package/loose-override review for Rest and Status only.
var fixture_profile := {}
var status_profile := {}
var review_factory := Views.new()
var status_path := ""
var art_path := ""
class Views:
	extends RefCounted
	func rest() -> Control: return preload("res://scripts/ui/rest_view.gd").new()
	func status() -> Control: return preload("res://scripts/ui/status_view.gd").new()
	func queued_rest() -> Control:
		var v := rest(); v.queue_free(); return v
	func queued_status() -> Control:
		var v := status(); v.queue_free(); return v
	func wrong() -> Control: return WrongBind.new()
	func dying_rest() -> Control: return DyingRest.new()
	func dying_status() -> Control: return DyingStatus.new()
class DyingRest:
	extends "res://scripts/ui/rest_view.gd"
	func capabilities() -> Dictionary:
		queue_free(); return super.capabilities()
class DyingStatus:
	extends "res://scripts/ui/status_view.gd"
	func capabilities() -> Dictionary:
		queue_free(); return super.capabilities()
class WrongBind:
	extends Control
	func bind(_shell: Node) -> void: pass
	func capabilities() -> Dictionary: return {"contract":"rest-view-v1","targets":preload("res://scripts/ui/rest_view.gd").TARGETS}
	func open() -> Dictionary: return {}
	func active() -> bool: return false
	func close() -> void: pass
	func back() -> void: pass
	func refresh() -> void: pass
	func route(_event: InputEvent) -> bool: return false
	func retire(_scope: String) -> void: pass
func result() -> Dictionary:
	var r := super.result(); r.fixture = "popup-mod-review-v1"; return r
func install_review() -> void:
	var root: String = host.controller.mods.root
	var package := manifest("popup.fixture")
	package.content = ["rest.json","status.json","media.json","text.csv"]
	package.capabilities = ["data.rest-policy-v1","data.status-profile-v1","data.media-v1","text-catalog-v1"]
	write(root.path_join("Mods/Popup/mod.json"),JSON.stringify(package))
	fixture_profile = JSON.parse_string(FileAccess.get_file_as_string("res://content/time/rest.json")).entries[0].value
	fixture_profile.view = "popup.fixture"; fixture_profile.labels.timed = "Dream"; fixture_profile.labels.hours = "Choose your sleep span :"
	fixture_profile.shortcuts.timed = "B"; fixture_profile.modes.timed.limit = 5; fixture_profile.segment_ms = 300000
	fixture_profile.reasons.threat.message = "Moonlit foes are nearby."
	write(root.path_join("Mods/Popup/rest.json"),JSON.stringify({"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":fixture_profile}]}))
	status_profile = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/status.json")).entries[0].value
	status_profile.view = "popup.fixture"; status_profile.templates.time = "Clock {hour}:{minute}, year {year}."
	status_profile.locations["packs/classic#place-04310"].name = "Package Hold"
	var candidate := status_profile.duplicate(true)
	if stage == "invalid-status": candidate.templates.time = "Unavailable {health}"
	status_path = root.path_join("Mods/Popup/status.json")
	write(status_path,JSON.stringify({"domain":"ui.status","path":"profiles","operation":"patch","entries":[{"id":"default","value":candidate}]}))
	var modes: Dictionary = fixture_profile.modes.duplicate(true); modes.timed.limit = 2
	write(root.path_join("Overrides/rest-review.json"),JSON.stringify({"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":{"modes":modes}}]}))
	write(root.path_join("Overrides/status-review.json"),JSON.stringify({"domain":"ui.status","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"locations":{"packs/classic#place-04310":{"name":"Loose Hold","region":""}}}}]}))
	var art := Image.create(308,82,false,Image.FORMAT_RGBA8); art.fill(Color("31465e"))
	art_path = root.path_join("Mods/Popup/rest.png"); art.save_png(art_path)
	if stage == "invalid-media": write(art_path,"not a png")
	var media_fixture := preload("res://tests/replacement_fixture.gd")
	var entries := [media_fixture.export_entry("rest-art","rest.png"),media_fixture.target("rest.selection","popup.fixture","rest-art")]
	# Exports and targets have distinct resource paths and normal provenance.
	write(root.path_join("Mods/Popup/media.json"),JSON.stringify(media_fixture.envelope("exports","add",[entries[0]])))
	write(root.path_join("Overrides/rest-media.json"),JSON.stringify(media_fixture.envelope("targets","replace",[entries[1]])))
	write(root.path_join("Mods/Popup/text.csv"),csv([row("result.timed","en","Moonrise.","replace","en","",false,false,false,"rest")]))
	host.controller.mods.rescan(); host.controller.mods.edit("popup.fixture","toggle")
	check("real Rest factory staged",true,host.controller.providers.rest_views.stage("popup.fixture","1.0.0",review_factory.rest).ok)
	check("real Status factory staged",true,host.controller.providers.status_views.stage("popup.fixture","1.0.0",review_factory.status).ok)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	install_review(); host.controller.select_folder(fixture.classic_source)
	if stage in ["invalid-status","invalid-media"]:
		check("unsupported candidate fails before publication",false,host.controller.prepared_content.ok)
		check("unsupported candidate has no DATA ticket",true,host.controller.providers.definitions.content_ticket() < 0)
		if stage == "invalid-status": write(status_path,JSON.stringify({"domain":"ui.status","path":"profiles","operation":"patch","entries":[{"id":"default","value":status_profile}]}))
		else:
			var fixed := Image.create(308,82,false,Image.FORMAT_RGBA8); fixed.fill(Color("31465e")); fixed.save_png(art_path)
		host.controller.mods.rescan(); host.controller.check_content()
		check("corrected candidate publishes atomically",true,host.controller.prepared_content.ok)
		return result()
	check("installed combined review package publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
	check("normal production PH ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var scope: String = core.snapshot().session
	var hold: int = core.gates.acquire("popup-review-observation",scope,["simulation"])
	await press(KEY_H)
	check("loose location reaches actual Status",true,shell.status_view.model.summary.contains("Loose Hold"))
	check("year template reaches actual clock",true,shell.status_view.model.summary.contains("Clock 13:30, year 405."))
	await press(KEY_H); await press(KEY_H)
	await press(KEY_R)
	var view: Control = shell.rest_view
	check("package media reaches real texture",Vector2i(308,82),Vector2i(view._textures.selection.get_size()))
	check("HD replacement preserves native timed hit position",Vector2(87,63),view.buttons.timed.position)
	var panel: TextureRect
	for child in view._canvas.get_children():
		if child is TextureRect and child.texture == view._textures.selection: panel = child
	check("HD replacement preserves logical art frame",Vector2(154,41),panel.size if panel != null else Vector2.ZERO)
	var backing: TextureRect = view.buttons.timed.get_child(0)
	check("HD button backing stays inside hit region",Vector2(46,22),backing.size)
	check("loose limit reaches actual owner",2,int(core.rest.policy.modes.timed.limit))
	check("segment override reaches owner",300000,int(core.rest.policy.segment_ms))
	await press(KEY_B)
	check("mod shortcut opens real prompt",true,view.prompt)
	var label_seen := false
	for child in view._popup.get_children():
		if child is Label and child.text.contains("Choose your sleep span"): label_seen = true
	check("hours label override reaches visible prompt",true,label_seen)
	check("mode-specific catalog beats unrelated policy reason override","Moonrise.",view.result_text({"mode":"timed","reason":"complete"}))
	if DisplayServer.get_name() != "headless": await capture(host,"review-rest-mod-prompt")
	view.popup("A very long localized rest question with many words. ".repeat(12),true,"2")
	check("long question leaves numeric field inside parchment",true,view._edit.position.x+view._edit.size.x <= view._popup.size.x-14 and view._edit.position.y+view._edit.size.y <= view._popup.size.y-10)
	check("long question provides bounded scrolling",true,view._popup.get_children().any(func(c): return c is ScrollContainer) and view._popup.size.y <= 90)
	if DisplayServer.get_name() != "headless": await capture(host,"review-rest-long-prompt")
	view.rebuild()
	view._edit.text = "3"; view.submit()
	check("owner rejects above loose limit",true,view.prompt and not core.rest.active())
	view.back(); view.choose("timed"); view._edit.text = "1"
	core.gates.release(hold,"popup-review-observation"); view.submit()
	hold = core.gates.acquire("popup-review-observation",scope,["simulation"])
	check("accepted mod prompt submits real timed sleep",true,core.rest.active())
	# No simulation instants may pass the independent hold.
	check("independent hold still prevents segment",false,core.rest._can_advance())
	var before: int = core.calendar.query().timestamp
	core.gates.release(hold,"popup-review-observation")
	core.rest.advance(0.05,true)
	core.rest.advance(0.05,true)
	hold = core.gates.acquire("popup-review-observation",scope,["simulation"])
	check("modified segment commits through actual TIME",300000,core.calendar.query().timestamp-before)
	if core.rest.active(): core.rest.stop(core.rest.projection().activity); drive(); view.refresh()
	check("catalog reaches settled outcome","Moonrise.",view.result_text(core.rest.projection()))
	view.close()
	await hook_cases()
	await registry_cases()
	core.gates.release(hold,"popup-review-observation")
	await return_title()
	return result()
class Guard:
	extends RefCounted
	var scope := ""
	var current := true
	var expire_in_read := false
	var participant: RefCounted
	var rebind_result := {}
	var rebind := false
	var retire_in_read := false
	func rest_current(s: String, version: int) -> bool: return s == scope and version == 1 and current
	func rest_query(_p: Dictionary) -> Dictionary:
		if expire_in_read: current = false
		if rebind: rebind_result = participant.bind(scope,[])
		if retire_in_read: participant.retire(scope)
		return {"kind":"allowed","reason":"complete","revision":1,"cutoff":-1}
	func service() -> Dictionary:
		return {"role":"review-guard","owner":"MAGIC","provider":self,"lifetime":"session","ready":true,"required":true,"rest_participant":{"id":"review-guard","version":1,"roles":["guard"],"required":true,"fallback":"block"}}
func hook_cases() -> void:
	var scope: String = core.snapshot().session
	var guard := Guard.new(); guard.scope = scope; guard.expire_in_read = true
	core.rest.participants.bind(scope,[guard.service()])
	check("expired provider result cannot authorize Rest","failed",core.rest.query("timed").kind)
	guard.current = true; guard.expire_in_read = false; guard.rebind = true; guard.participant = core.rest.participants
	core.rest.participants.bind(scope,[guard.service()]); core.rest.query("timed")
	check("callback cannot replace registrations reentrantly",false,guard.rebind_result.get("ok",false))
	check("rejected rebind preserves current participant",true,core.rest.participants.entries.has("review-guard"))
	guard.rebind = false; guard.retire_in_read = true
	var optional := guard.service(); optional.required = false; optional.rest_participant.required = false; optional.rest_participant.fallback = "allow"
	core.rest.participants.bind(scope,[optional])
	check("retirement cannot turn stale optional read into allow","failed",core.rest.query("timed").kind)
	core.rest.participants.bind(scope,[])
	var section := preload("res://tests/ph_status_cases.gd").Section.new(); section.scope = scope
	section.value = {"kind":"known","revision":1,"jurisdiction":"Review Court","standing":"traveler","extra":[{"owner_state":"not a popup field"}]}
	core.status_info.bind(scope,[section.service("legal","LAW")])
	var read: Dictionary = core.status_info._section("legal",{"session":scope,"actor":core.player_actor,"content":core.actors.definitions.content_ticket(),"locale":"en"})
	check("Status section projects only bounded consumer fields",false,read.has("extra"))
	check("Status section preserves declared values","traveler",read.get("standing"))
	core.status_info.bind(scope,[])
func registry_cases() -> void:
	# Isolated contract-negative probes; package attestation uses the real valid
	# factories above. These do not claim script discovery or sandbox coverage.
	var rest := preload("res://scripts/ui/rest_views.gd").new()
	rest._factories["review"] = review_factory.wrong
	check("Rest rejects wrong object argument class",false,rest.create("review").ok)
	rest._factories["review"] = review_factory.queued_rest
	check("Rest rejects dying view",false,rest.create("review").ok)
	rest._factories["review"] = review_factory.dying_rest
	check("Rest rejects deletion during capabilities",false,rest.create("review").ok)
	var status := preload("res://scripts/ui/status_views.gd").new()
	status._factories["review"] = review_factory.queued_status
	check("Status rejects dying view",false,status.create("review").ok)
	status._factories["review"] = review_factory.dying_status
	check("Status rejects deletion during capabilities",false,status.create("review").ok)
	rest.dispose(); status.dispose(); await frames(2)
