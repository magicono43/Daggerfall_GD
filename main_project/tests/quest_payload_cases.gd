extends RefCounted
## Keep player publications separate from passive schema and phase checks.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Job = preload("res://scripts/save/publication_job.gd")
const Native = preload("res://scripts/quest/native.gd")

static func playing(h) -> bool:
	return FileAccess.file_exists(h.sandbox.path_join("play-quest"))

static func enabled(h) -> bool:
	return (playing(h) and not FileAccess.file_exists(h.sandbox.path_join("resume-quest.json"))) or FileAccess.file_exists(h.sandbox.path_join("quest-payload"))

static func collect(c,request: Dictionary) -> Dictionary:
	var saves = c.saves
	var t: Dictionary = request.target
	if saves.pending() or saves._busy or c.busy(): return {"ok":false,"kind":"busy"}
	var reserved: Dictionary = saves.reserve(t.identity,t.catalog_revision,t.expected_generation,t.slot_name)
	if not reserved.ok or reserved.target!=t: return {"ok":false,"kind":"stale_target"}
	var adapter = saves.storage.adapter
	if not adapter.begin_save_work(saves): return {"ok":false,"kind":"busy"}
	saves._publication_target = t.duplicate(true)
	var result: Dictionary = saves._prepare_collection(c,c.snapshot(),c.provider,request)
	if not saves._held_capture.is_empty(): saves._finish_capture(result)
	saves._publication_target = {}
	adapter.end_save_work(saves)
	return result

static func catalog(h) -> Dictionary:
	var storage = h.core.saves.publication_catalog()
	var files := {}
	for reference in storage.catalog.slots.values():
		files[reference.file] = FileAccess.get_sha256(storage.root.path_join(reference.file))
	return {"catalog":storage.catalog,"digests":files,"authority":FileAccess.get_sha256(storage.root.path_join("catalog.json"))}

static func refuse(h,tag: String,identity := {}) -> void:
	var c = h.core
	var before := catalog(h)
	var probe := InvalidatePreview.new()
	probe.journal = c.quests.journal
	var previous = c.saves.preview_view
	c.saves.preview_view = weakref(probe)
	var scope: String = c.gates.session
	h.shell.pause()
	h.shell.render()
	h.select_control("Save")
	h.shell.render()
	var picker = h.shell.save_picker
	picker.choose(h.expected.occupied.identity if identity.is_empty() else identity)
	picker.begin("overwrite")
	h.terminals.clear()
	await picker.submit()
	await h.frames(4)
	var blocked: Dictionary = h.terminals.back() if not h.terminals.is_empty() else {}
	h.check(tag+" manual refusal",true,probe.entered and blocked.get("kind")=="stale_context" and picker.feedback!="")
	var focus: Control = h.host.get_viewport().gui_get_focus_owner()
	h.check(tag+" overwrite returns to selected slot",true,not picker.selection.is_empty() and picker.focus_id.begins_with("slot-") and is_instance_valid(focus) and focus.name==picker.focus_id.validate_node_name())
	if h.rendered: await h.capture(h.host,tag+"-overwrite")
	picker.back()
	h.shell.render()
	h.select_control("Resume")
	await h.frames(3)
	await h.shell.quicksave()
	await h.frames(4)
	var quick: Dictionary = h.terminals.back() if not h.terminals.is_empty() else {}
	h.check(tag+" quick refusal",true,h.terminals.size()==2 and quick.get("kind")=="stale_context")
	c.saves.preview_view = previous
	h.shell.render()
	if h.shell.windows.top().get("window")=="message":
		var labels: Array = h.host.panel.get_children().filter(func(v): return v is Label and v.text==h.shell.message)
		h.check(tag+" one failure message",1,labels.size())
		if h.rendered: await h.capture(h.host,tag+"-quick-failed")
		h.select_control("OK")
		await h.frames(3)
	h.check(tag+" slot, quick number and bytes untouched",true,before==catalog(h))
	if h.rendered:
		await h.capture(h.host,tag+"-quick")
		h.shell.pause()
		h.shell.render()
		await h.frames(4)
		await h.capture(h.host,tag+"-pause")
		h.select_control("Resume")
		await h.frames(5)
	h.check(tag+" returns to play",true,c.gates.session==scope and c.gates.gameplay_input())

static func stage(h,tag: String,request := {}) -> void:
	if not enabled(h) or not h.result().ok: return
	if playing(h):
		await load("res://tests/quest_entry_cases.gd").write(h,tag,request)
		return
	var c = h.core
	var saves = c.saves
	var r = c.quests
	var before := catalog(h)
	if request.is_empty():
		var target: Dictionary = saves.new_target("Payload "+tag)
		h.check(tag+" reserved",true,target.ok)
		if not target.ok: return
		request = saves.save_request(target.target)
	var rng: Dictionary = c.randomness.snapshot()
	var now: int = r.now()
	var revision: String = r.persistence.save_revision(request.session)
	var memory := OS.get_static_memory_usage()
	var at := Time.get_ticks_usec()
	var result := collect(c,request)
	var sample := {"hold_us":Time.get_ticks_usec()-at,"delta_bytes":OS.get_static_memory_usage()-memory}
	h.observations[tag+"_payload"] = sample
	h.check(tag+" fenced",true,result.ok)
	if not result.ok:
		sample.failure = result
		return
	h.check(tag+" passive",true,not c._save_capture and now==r.now() and rng==c.randomness.snapshot() and revision==r.persistence.save_revision(request.session))
	var job := Job.new()
	job.snapshot = result.snapshot
	var s: Dictionary = job.snapshot.records[Native.RECORD].payload.state
	var live := []
	for q in r._instances.values(): live.append(Native.encode(q.state))
	for row in live:
		if not row.get("transfer",{}).is_empty():
			row.transfer.erase("ticket")
			Native._transfer(row.transfer.request)
	h.check(tag+" live progress",true,s.active==live and s.outcomes==Native.encode(r._outcomes.values()) and s.history==r._history)
	h.check(tag+" live balances and knowledge",true,job.snapshot.records["base/standing"].payload.values==c.factions._values and job.snapshot.records["base/world"].payload.knowledge.discovery==c.world._state.knowledge.discovery)
	for key in c.items.quest.rewards.held:
		h.check("protected "+tag,true,s.items.escrow[key].record==c.items.quest.rewards.held[key].record)
	sample.rows = [s.active.size(),s.outcomes.size(),s.items.escrow.size()]
	sample.clock = job.snapshot.records["base/time"].payload
	h.check(tag+" same clock",str(now),sample.clock.timestamp)
	sample.rewards = s.rewards
	sample.units = s.items.escrow
	sample.location = job.snapshot.records["base/world"].payload.location
	at = Time.get_ticks_usec()
	var encoded: Dictionary = await saves._run_worker(job,"encode")
	sample.encode_us = Time.get_ticks_usec()-at
	h.check(tag+" encoded",true,encoded.ok)
	if not encoded.ok:
		sample.failure = encoded
		return
	job.bytes = encoded.bytes
	sample.bytes = job.bytes.size()
	sample.sha256 = Bundle.digest(job.bytes)
	var id: Dictionary = request.target.identity
	var path: String = h.sandbox.path_join("payloads")
	DirAccess.make_dir_recursive_absolute(path)
	job.path = path.path_join("-".join([tag,id.character,id.slot,id.generation,sample.sha256])+".zip")
	var wrote: Dictionary = await saves._run_worker(job,"stage")
	h.check(tag+" private exact readback",true,wrote.ok and before==catalog(h))

class InvalidatePreview extends RefCounted:
	var journal: RefCounted
	var entered := false
	func capture_world(_context: Dictionary,guard: Callable) -> Dictionary:
		entered = guard.call()
		journal.revision += 1
		return {"ok":false,"kind":"placeholder"}

static func pre_job(h,live: Dictionary) -> void:
	var c = h.core
	var saves = c.saves
	var before := catalog(h)
	var storage = saves.publication_catalog()
	var selected: Dictionary = storage.selected(h.expected.occupied.identity,storage.catalog.revision)
	h.check("pre-job still selected",true,selected.ok)
	if not selected.ok: return
	var path: String = storage.root.path_join(selected.reference.file)
	var bytes := FileAccess.get_file_as_bytes(path)
	h.check("matching catalog digest",selected.reference.sha256,Bundle.digest(bytes))
	var files: Dictionary = Bundle.Zip.decode(bytes).entries
	var p: Dictionary = Bundle.Plain.new().decode(files["base/item.json"]).value
	var standing: Dictionary = Bundle.Plain.new().decode(files["base/standing.json"]).value
	var before_units := {}
	for unit in p.possessions:
		if unit.custody.owner=="m2-player": before_units[c.items._id_key(unit.id)] = unit
	var after_units := {}
	for key in c.items._possessions:
		var unit: Dictionary = c.items._possessions[key]
		if unit.custody.owner=="m2-player": after_units[key] = unit
	h.observations.pre_job = [live.gold,live.standing,after_units.size(),Bundle.digest(bytes),files.has("base/quest.json")]
	h.check("playable original inventory and facts",true,not c.quests.capture_blocked() and c.gates.gameplay_input() and c.factions._values==standing.values and not before_units.is_empty() and before_units==after_units)
	var target: Dictionary = saves.new_target("Guard")
	if not target.ok:
		h.check("guard target",true,false)
		return
	var request: Dictionary = saves.save_request(target.target)
	var stale := request.duplicate(true)
	stale.session += "-retired"
	h.check("retired input","stale_session",saves.capture(stale).kind)
	var conflict := request.duplicate(true)
	conflict.target.catalog_revision = "999999"
	h.check("target changed",false,(await saves.publish(conflict)).ok)
	var probe := InvalidatePreview.new()
	probe.journal = c.quests.journal
	var previous = saves.preview_view
	saves.preview_view = weakref(probe)
	var refused: Dictionary = await saves.publish(request)
	saves.preview_view = previous
	h.check("preview revision change cancels write",true,probe.entered and refused.get("kind")=="stale_context" and not refused.get("committed",false))
	h.check("own hold released, catalog intact",true,not c._save_capture and not saves.pending() and before==catalog(h) and c.gates.gameplay_input())

static func read(h) -> void:
	var c = h.core
	var saves = c.saves
	var owner = c.provider
	var profile: Dictionary = owner.save_restore_profile({})
	if FileAccess.file_exists(h.sandbox.path_join("inactive-mark")):
		profile["base/world"].consequence = owner.inactive_map_consequence()
	var preflight = saves.restore
	var declared: Dictionary = preflight._contracts(c,profile)
	h.check("actual reader owners",true,declared.ok and profile[Native.RECORD].owner==c.quests.persistence)
	if not declared.ok: return
	var registry = c.actors.definitions
	h.check("locked publication","locked",registry.prepare(h.host.controller.mods,false).get("kind"))
	var dir: String = h.sandbox.path_join("payloads")
	var files := DirAccess.get_files_at(dir)
	h.check("private generations supplied",true,not files.is_empty())
	if FileAccess.file_exists(h.sandbox.path_join("payload-negatives")):
		h.check("negative source",true,Array(files).any(func(n):return n.begins_with("blue-")))
	var before := catalog(h)
	var rng: Dictionary = c.randomness.snapshot()
	var original: Dictionary = c.snapshot()
	var ticket: int = c.actors.definitions.content_ticket()
	var current := func():return c.provider==owner and c.snapshot()==original and c.actors.definitions.content_ticket()==ticket
	var courses := []
	for name in files:
		var parts := name.get_basename().split("-")
		var tag := parts[0]
		var identity := {"character":parts[1],"slot":parts[2],"generation":parts[3]}
		var bytes := FileAccess.get_file_as_bytes(dir.path_join(name))
		h.check(tag+" exact writer bytes",parts[4],Bundle.digest(bytes))
		if FileAccess.file_exists(h.sandbox.path_join("inactive-mark")):
			var entries: Dictionary = Bundle.Zip.decode(bytes).entries
			var manifest: Dictionary = Bundle.Plain.new().decode(entries["manifest.json"]).value
			var world: Dictionary = Bundle.Plain.new().decode(entries["base/world.json"]).value
			var missing := "packs/absent.pack#haven"
			world.knowledge.discovery.sites[missing] = {"identity":{"domain":"geography.inputs","package":"absent.pack","local":missing,"record":"haven"},"grants":{"quest/earned":{"precision":"exact"}}}
			preload("res://tests/quest_payload_negatives.gd").replace(entries,manifest,"base/world",world)
			entries["manifest.json"] = Bundle.json_bytes(manifest)
			bytes = Bundle.Zip.encode(entries).bytes
		var at := Time.get_ticks_usec()
		var decoded: Dictionary = preflight._read_payloads(bytes,identity,profile,declared,current)
		var sample := {"read_us":Time.get_ticks_usec()-at,"bytes":bytes.size(),"sha256":Bundle.digest(bytes)}
		var label := tag+"_reader"
		if h.observations.has(label): label += "_"+parts[4].left(12)
		h.observations[label] = sample
		if tag=="mixed" and not h.payload_layers.is_empty():
			sample.expected_rejection = decoded.get("reason","")
			h.check("unchanged title cannot bind ZIP terms to loose entitlement",true,not decoded.ok and sample.expected_rejection.contains("packs/lantern.pack#charter") and before==catalog(h) and current.call() and rng==c.randomness.snapshot())
			if h.host.fixture.get("quest_review",false):
				await load("res://tests/quest_reference_cases.gd").reject_winner(h,bytes)
			continue
		h.check(tag+" independently validated",true,decoded.ok)
		if not decoded.ok:
			sample.failure = decoded
			continue
		var p: Dictionary = decoded.payloads
		var s: Dictionary = p[Native.RECORD].state
		sample.rows = [s.active.size(),s.outcomes.size(),s.items.escrow.size()]
		sample.awards = s.rewards.lines
		sample.held = s.items.escrow
		sample.clock = p["base/time"]
		sample.location = p["base/world"].location
		sample.weather = p["base/world"].weather
		sample.active = s.active
		sample.outcomes = s.outcomes
		sample.gold = p["base/item"].possessions.filter(func(r):return r.profile=="gold" and r.custody.owner=="m2-player").map(func(r):return r.quantity)
		sample.factions = p["base/standing"].values
		sample.geography = p["base/world"].geography
		sample.claims = s.rewards.work
		sample.answers = [s.answers,s.items.answers]
		sample.definitions = s.definitions
		sample.presentations = s.presentations
		h.check(tag+" unscoped nonempty decode grants no entry","unsupported_reconstruction",preflight._read_playable(bytes,identity,profile,declared,current).get("kind"))
		h.check(tag+" no authority",true,not JSON.stringify(s).contains('"session":') and not JSON.stringify(s).contains('"ticket":'))
		if tag=="blue":
			if not h.observations.has("rejected") and FileAccess.file_exists(h.sandbox.path_join("payload-negatives")):
				preload("res://tests/quest_payload_negatives.gd").run(h,bytes,identity,profile,declared,current)
			var lines: Array = s.rewards.lines["1"]
			h.check("earned and occupied",true,lines.size()==3 and lines[0].award.amount==12 and lines[1].award.delta==1 and lines[1].award.target==s.active[0].faction and lines[2].award.quantity==6 and s.active[0].giver!="" and s.active[0].closing.status=="success")
			var unit: Dictionary = s.items.escrow.values()[0].record
			h.check("one blade still owed",true,s.items.escrow.size()==1 and unit.profile=="dfu-item-113" and unit.quantity==1 and unit.material=="iron" and s.rewards.work.size()==1 and not s.rewards.work[0].post)
		elif tag=="gate":
			var invalid: Dictionary = p[Native.RECORD].duplicate(true)
			invalid.state.starts["3"].input.after = 0
			h.check("foreign start result",false,c.quests.persistence.save_validate(invalid).ok)
		elif tag=="tower":
			preload("res://tests/quest_payload_negatives.gd").tower(h,bytes,identity,profile,declared,current)
			var q: Dictionary = s.active[0]
			var fallen: String = q.foes.defender
			h.check("corpse, proof and replacement",true,s.foes.size()==2 and s.foes.any(func(row):return row.source!="" and row.actor==q.foes.sentinel) and q.defeats.defender.corpse==p["base/corpse"].deaths[fallen].corpse and p["base/item"].possessions.any(func(item):return item.id==q.objects.proof))
		elif tag=="signal":
			var tasks: Dictionary = s.active.back().tasks
			h.check("two matched conditions",true,tasks.signal.claim.has("cast") and tasks.flash.claim==tasks.signal.claim)
		elif tag=="prompt":
			h.check("pending choice",true,s.presentations.size()==1 and s.presentations[0].answers.size()>=2)
		elif tag=="committed":
			preload("res://tests/quest_payload_negatives.gd").posted(h,bytes,identity,profile,declared,current)
			var answer: Dictionary = s.items.answers.values()[0]
			h.check("already credited, awaiting acknowledgement",true,s.active[0].fault.kind=="uncertain" and answer.result.committed and answer.result.terms.amount==12 and answer.input.entry.verb=="gold" and s.rewards.lines.is_empty())
		elif tag=="released":
			h.check("claim consumed",true,s.active.is_empty() and s.outcomes.size()==1 and s.rewards.work.is_empty() and s.items.escrow.is_empty())
		elif tag=="mixed":
			var unit: Dictionary = s.items.escrow.values()[0].record
			var v: Dictionary = s.active[0]
			var site: String = v.sites.road.site
			h.check("one combined generation",true,s.outcomes[0].status=="success" and s.history.has(s.outcomes[0].definition) and s.rewards.lines["1"][2].award.amount==19 and s.rewards.work[0].post and unit.profile=="charter-arrow" and unit.quantity==3 and unit.material=="silver" and v.definition=="packs/lantern.pack#copy" and v.clocks.due.status=="running" and p["base/world"].knowledge.discovery.sites[site].grants.has("quest/earned"))
		elif tag=="road":
			h.check("settled report",true,sample.geography.pixel==[111,159] and p["base/world"].knowledge.discovery.sites["packs/classic#place-04329"].grants.has("quest/earned") and sample.weather.id=="Overcast" and s.outcomes.back().status=="success" and s.outcomes.back().deadlines.due.due>s.outcomes.back().timestamp and s.outcomes.back().journal.size()==3 and s.rewards.lines["2"].back().award.amount==8)
		elif tag=="answer":
			h.check("suspended after arrival",true,s.answers.size()==1 and s.answers.values()[0].result=="committed" and s.active[0].fault.kind=="uncertain")
		if h.host.fixture.get("quest_review",false): courses.append({"tag":tag,"bytes":bytes,"decoded":decoded})
		var repeat: Dictionary = preflight._read_payloads(bytes,identity,profile,declared,current)
		h.check(tag+" repeat passive",true,repeat.ok and repeat.payloads==p and before==catalog(h) and current.call() and rng==c.randomness.snapshot() and not c.quests.capture_blocked())
	for course in courses:
		if not h.result().ok: return
		await load("res://tests/quest_reference_cases.gd").run(h,course)
