extends RefCounted
## DEV-014. Use the same publication witness, staged bytes, reopen, selection,
## lease, confirmation and replacement as ordinary loads in this private root.
const Payload = preload("res://tests/quest_payload_cases.gd")
const Job = preload("res://scripts/save/publication_job.gd")

static func _select(h,course: Dictionary) -> Dictionary:
	var c = h.core
	var catalog = c.saves.publication_catalog()
	if not h.host.fixture.get("quest_review",false) or not catalog.root.replace("\\","/").to_lower().begins_with(h.sandbox.to_lower()+"/user/"): return {}
	var m: Dictionary = course.decoded.manifest
	var target: Dictionary = catalog.target(m.identity,catalog.revision(),"0",m.metadata.slot_name)
	if not target.ok: return target
	var prepared: Dictionary = catalog.prepare(target.target,{"ok":true,"manifest":m,"bytes":course.bytes},{})
	if not prepared.ok: return prepared
	var job := Job.new()
	job.bytes = course.bytes
	job.path = prepared.path
	var wrote := job.stage()
	if not wrote.ok: return wrote
	var result: Dictionary = catalog.commit(target.target)
	if not result.ok: return result
	var clean: Dictionary = catalog.settle()
	if not clean.ok: return clean
	return c.saves.load_selection(m.identity,catalog.revision())

static func _request(h,selection: Dictionary,id: String,review: bool) -> Dictionary:
	var c = h.core
	var intent := {"id":id,"mode":"load","origin":c.snapshot().session,"selection":selection}
	if review: intent["reconstruction_course"] = "phase-only-v1"
	var started: Dictionary = c.request(intent)
	if started.kind!="pending": return started
	for i in 600:
		await h.host.get_tree().process_frame
		if not c.busy(): return c._receipts[id].result
		if c.snapshot().phase in ["confirmation","disclosure","reconstruction"]: return {"phase":c.snapshot().phase}
	return {"timeout":c.snapshot()}

static func reject_winner(h,bytes: PackedByteArray) -> void:
	var files: Dictionary = Payload.Bundle.Zip.decode(bytes).entries
	var manifest: Dictionary = Payload.Bundle.Plain.new().decode(files["manifest.json"]).value
	var selected := _select(h,{"decoded":{"manifest":manifest},"bytes":bytes})
	h.check("wrong winner still selectable",true,selected.ok)
	if not selected.ok: return
	var before := Payload.catalog(h)
	var original: String = h.core.snapshot().session
	var response := await _request(h,selected.selection,"changed-winner",true)
	h.observations.changed_winner = response
	h.check("incompatible Charter rejected before replacement",true,response.kind=="Failed" and response.reason.contains("packs/lantern.pack#charter") and before==Payload.catalog(h) and original==h.core.snapshot().session and h.core.gates.ready and h.core.saves.restore._candidate.is_empty())

static func _faults(h,selection: Dictionary,course: Dictionary,review := true) -> void:
	var c = h.core
	var tag: String = course.tag
	var before := Payload.catalog(h)
	var previous: String = c.snapshot().session
	var hold: int = c.gates.acquire("quest-review-control","",["input"])
	var staged := await _request(h,selection,tag+"-cancel",review)
	h.check("prepared for cancellation","confirmation",staged.get("phase"))
	if staged.get("phase")!="confirmation": return
	var ticket: Dictionary = c.ticket()
	var token: int = c._operation.prepared.prepared_input
	h.check("cancel preparation",true,c.cancel(ticket))
	h.check("cancelled bytes released",true,not c.saves.restore.attest(c.provider,ticket,token).ok and c.items.persistence._candidate.is_empty() and c.saves.restore._lease.is_empty() and c.gates._holds.has(hold) and previous==c.snapshot().session and c.gates.ready and Payload.catalog(h)==before)
	c.gates.release(hold,"quest-review-control")
	# A real physics obstruction is absent at preflight. It covers all local
	# pose corrections once the replacement enters its own physics space.
	var stopped := await _request(h,selection,tag+"-blocked",review)
	if stopped.get("phase")!="confirmation":
		h.check("second preparation","confirmation",stopped)
		return
	h.check("obsolete consent",false,c.confirm(ticket,true))
	var obstacle := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6,6,6)
	shape.shape = box
	obstacle.add_child(shape)
	h.host.add_child(obstacle)
	obstacle.global_position = preload("res://scripts/save/native_context.gd").unpack(course.decoded.payloads["base/movement"].player.position)
	c.confirm(c.ticket(),true)
	var stale := {}
	for i in 600:
		if not c.busy() or c.snapshot().phase=="reconstruction": break
		var pending: Dictionary = c.reconstruction._work.get("awaiting",{})
		if stale.is_empty() and pending.get("dispatched",false) and pending.request.phase=="geometry":
			stale = pending.request.duplicate(true)
			h.check("wrong provider cannot consume geometry",false,c.reconstruction.complete(c.quests.persistence,stale,{}))
		await h.host.get_tree().process_frame
	obstacle.free()
	var failure: Dictionary = c._receipts[tag+"-blocked"].result
	h.observations.late_failure = failure
	h.check("actual MOVE obstruction",true,not c.busy() and failure.get("reconstruction_failure",{}).get("phase")=="placement" and failure.reconstruction_failure.participant=="base/movement")
	if c.snapshot().phase=="reconstruction": c.end_reconstruction_review(c.ticket())
	h.check("failed replacement retired",true,not stale.is_empty() and not c.reconstruction.complete(c.world,stale,{}) and c.snapshot().session=="" and c.quests.scope=="" and c.saves.restore._candidate.is_empty() and c.items._possessions.is_empty() and c.randomness._candidate.is_empty() and before==Payload.catalog(h))
	await h.frames(4)
	if h.rendered: await h.capture(h.host,"blocked-recovery")

static func run(h,course: Dictionary) -> void:
	var c = h.core
	var frames := {"covered":0,"exposed":0,"restored":0}
	var monitor := func():
		if not c.busy() or c.snapshot().ready: return
		var cover = h.host.get_node("StartupBackdrop")
		if not cover.is_visible_in_tree() or not cover.get_global_rect().encloses(h.host.get_viewport_rect()) or h.shell.vitals_view.is_visible_in_tree() or c.gates.gameplay_input() or c.gates.simulation():
			frames.exposed += 1
		else: frames.covered += 1
	var event := func(name,_context):
		if name=="session_restored": frames.restored += 1
	c.milestone.connect(event)
	if h.rendered: RenderingServer.frame_pre_draw.connect(monitor)
	await _run(h,course)
	if h.rendered: RenderingServer.frame_pre_draw.disconnect(monitor)
	c.milestone.disconnect(event)
	h.observations[course.tag+"_cover"] = frames
	h.check(course.tag+" no reveal or success",true,frames.restored==0 and frames.exposed==0 and (not h.rendered or frames.covered>0))

static func _run(h,course: Dictionary) -> void:
	var c = h.core
	var tag: String = course.tag
	var selected := _select(h,course)
	h.observations[tag+"_selection"] = selected
	h.check(tag+" committed private selection",true,selected.get("ok",false))
	if not selected.get("ok",false): return
	var selection: Dictionary = selected.selection
	var before := Payload.catalog(h)
	var previous: String = c.snapshot().session
	h.check(tag+" no unscoped review",false,c.provider.quest_review({}))
	if tag=="blue" and (h.rendered or FileAccess.file_exists(h.sandbox.path_join("payload-negatives"))):
		await _faults(h,selection,course)
		if not h.result().ok: return
	var inactive := FileAccess.file_exists(h.sandbox.path_join("inactive-mark"))
	if inactive:
		await _request(h,selection,tag+"-disclose",true)
		var notices: Array = c.operation_details().consequences
		h.observations.inactive_notice = notices
		h.check("inactive mark disclosed",true,c.snapshot().phase in ["confirmation","disclosure"] and notices.any(func(row):return row.owner=="base/world" and row.policy=="inactive-map-v1" and row.text!=""))
		h.check("declined recovery",true,c.cancel(c.ticket()) and c.snapshot().session==previous and c.saves.restore._candidate.is_empty() and before==Payload.catalog(h))
		if not h.result().ok: return
	var sample := {"phases":{},"last":Time.get_ticks_usec(),"phase":"preflight","start_bytes":OS.get_static_memory_usage()}
	h.observations[tag+"_reconstruction"] = sample
	var progress := func(_old,state,_why):
		var phase: String = state.phase
		if phase==sample.phase: return
		var now := Time.get_ticks_usec()
		sample.phases[sample.phase] = now-sample.last
		sample.last = now
		sample.phase = phase
	c.reconstruction.measure = true
	c.state_changed.connect(progress)
	var finish: Callable = h._measure_native_cost(true)
	var result := {}
	if tag=="blue" and h.observations.has("late_failure"):
		var retry: Button = h.button("Retry")
		if h.rendered: h.check("stock retry focus",true,is_instance_valid(retry) and retry.has_focus())
		var previous_id: String = c.last_intent.id
		h.select_control("Retry")
		result = c.last_intent.duplicate(true)
		h.check("new phase-only attempt",true,c.busy() and result.id!=previous_id and result.selection==selection and result.get("reconstruction_course")=="phase-only-v1")
	else:
		result = await _request(h,selection,tag+"-review",true)
	if c.snapshot().phase=="confirmation": c.confirm(c.ticket(),true)
	if c.snapshot().phase=="disclosure": c.continue_disclosure(c.ticket())
	var logical := {}
	for i in 900:
		if not c.busy() or c.snapshot().phase=="reconstruction": break
		if tag=="tower" and logical.is_empty() and c.reconstruction._work.get("phase")==1 and c.quests._instances.has(1):
			logical = c.quests.view(1).sites.store.links.sentry.duplicate(true)
			h.check("unattached while building Castle",true,c.quests.sites.handle(1,"store","sentry").is_empty() and c.quest_members.rows.is_empty())
		await h.host.get_tree().process_frame
	c.state_changed.disconnect(progress)
	finish.call()
	sample.memory = h.observations.native_cost
	sample.validation = c.reconstruction.preflight_cost
	sample.cost = c.reconstruction._work.get("cost",{})
	c.reconstruction.measure = false
	sample.decision = result
	sample.end = c.snapshot()
	sample.terminal = c._receipts.get(c.last_intent.id,{}).get("result",{})
	var ticket: Dictionary = c.ticket()
	var gated: Dictionary = c.reconstruction.result(ticket)
	h.check(tag+" reconstructed",true,sample.end.phase=="reconstruction" and gated.get("kind")=="reconstructed_gated" and not gated.entry_ready and gated.selection==selection)
	if sample.end.phase!="reconstruction": return
	var late: Dictionary = gated.outcomes.filter(func(row):return row.phase=="placement")[0]
	h.check(tag+" duplicate completion rejected",false,c.reconstruction.complete(c.placement.persistence,late.result.request,late.result))
	h.check(tag+" released phase inputs",true,c.reconstruction._work.input.is_empty() and c.reconstruction._work.registrations.is_empty() and c.reconstruction._work.references.is_empty())
	h.check(tag+" gated",true,c.busy() and not c.gates.ready and not c.gates.simulation() and not c.gates.gameplay_input() and previous!=ticket.scope)
	if inactive:
		var key := "packs/absent.pack#haven"
		h.check("inactive mark retained and unavailable",true,c.world.discovery._inactive.get(key)=="absent.pack" and not c.world.discovery.exact(ticket.scope,key) and c.world._state.knowledge.discovery.sites[key].identity.package=="absent.pack")
	if tag=="tower":
		var handle: Dictionary = c.quests.sites.handle(1,"store","sentry")
		h.check("same assignment attached once",true,not logical.is_empty() and handle.get("slot")==logical and handle.activation==c.world._ticket.serial and c.quest_members.rows[[1,"store","sentry"]].enemy==c.quests.view(1).foes.sentinel)
	_verify(h,course)
	if tag=="blue" and FileAccess.file_exists(h.sandbox.path_join("payload-negatives")):
		preload("res://tests/quest_reference_units.gd").run(h,course)
	var activation: int = c.world._ticket.serial
	var member: Dictionary = c.quests.sites.handle(1,"keep","guide")
	var now: int = c.quests.now()
	var serial: int = c.reconstruction._serial
	await h.frames(4)
	h.check(tag+" still suspended",true,c.quests.now()==now and not c.quests.current() and c.quests._awake.is_empty() and serial==c.reconstruction._serial and c.randomness._candidate.sources.quest.continuation()==course.decoded.payloads["base/quest"].state.rng)
	if h.rendered:
		var focus = h.host.get_viewport().gui_get_focus_owner()
		sample.focus = str(focus.get_path()) if focus!=null else ""
		h.check(tag+" no gameplay focus",true,focus==null or (focus.is_visible_in_tree() and not h.shell.vitals_view.is_ancestor_of(focus)))
		await h.capture(h.host,tag+"-covered")
	var at := Time.get_ticks_usec()
	h.check(tag+" retire",true,c.end_reconstruction_review(ticket))
	sample.cleanup_us = Time.get_ticks_usec()-at
	if tag in ["gate","tower"]:
		h.check(tag+" retired activation rejected","stale",c.quest_members.supply(ticket.scope,activation,[1,"keep","guide"],member))
	sample.released_bytes = OS.get_static_memory_usage()
	h.check(tag+" cleanup",true,not c.busy() and not c.cleanup_blocked() and c.quests.scope=="" and c.quest_members.rows.is_empty() and c.items.quest.rewards.held.is_empty() and c.saves.restore._candidate.is_empty() and c.randomness._candidate.is_empty() and before==Payload.catalog(h))

static func _verify(h,course: Dictionary, playable := false) -> void:
	var c = h.core
	var p: Dictionary = course.decoded.payloads
	var s: Dictionary = p["base/quest"].state
	var tag: String = course.tag
	var r = c.quests
	if playable:
		h.check(tag+" active unchanged stream",true,c.randomness.quest_continuation(r.scope)==s.rng and r.messages.restored.is_empty())
	else: h.check(tag+" inert stream",true,c.randomness.snapshot().scope=="" and c.randomness._candidate.sources.quest.continuation()==s.rng and r._awake.is_empty() and r.casts.waiting.is_empty())
	h.check(tag+" exact interval and episode",true,r._elapsed==s.elapsed_ns and r.episodes.serial==s.episode)
	h.check(tag+" time",p["base/time"].timestamp,str(c.calendar.query().timestamp))
	h.check(tag+" discovery",true,c.world._state.knowledge.discovery==p["base/world"].knowledge.discovery)
	h.check(tag+" standing",true,c.factions._values==p["base/standing"].values)
	h.check(tag+" custody",true,c.items._possessions.size()==p["base/item"].possessions.size() and p["base/item"].possessions.all(func(row):return c.items._possessions.get(c.items._id_key(row.id))==row))
	h.check(tag+" history",true,r._outcomes.values()==s.outcomes and r._history==s.history and r._serial==s.serial)
	for v in s.active:
		var actual: Dictionary = r.view(v.instance)
		if not actual.get("transfer",{}).is_empty():
			actual.transfer.erase("ticket")
			r.persistence._transfer(actual.transfer.request)
		h.check(tag+" installed "+v.definition,true,Payload.Bundle.Plain.normalize(r.persistence.encode(actual))==v)
	var gold := 0
	var arrows := 0
	for unit in c.items._possessions.values():
		if unit.custody.owner!="m2-player": continue
		if unit.profile=="gold": gold += unit.quantity
		if unit.profile=="dfu-item-131": arrows += unit.quantity
	var held: Dictionary = c.items.quest.rewards.held
	var w = c.world
	var pose: Dictionary = w.spatial.point()
	var location: Dictionary = w.presence(r.scope)
	var detail := {"gold":gold,"arrows":arrows,"persons":c.placed_people._by_actor.keys(),"residents":c.civilians.actors.size(),"town":location.get("town",""),"point":pose,"area":location.get("area",""),"issued":r.rewards.economy.native_sequence()}
	h.observations[tag+"_bindings"] = detail
	h.check(tag+" visit",p["base/world"].visit,w._state.visit)
	h.check(tag+" weather",p["base/world"].weather,w._state.weather)
	h.check(tag+" spatial frame",true,w.spatial.current(c.placement))
	if not playable: h.check(tag+" collision",true,c.placement.persistence.placement_ready(w._ticket,r.scope))
	h.check(tag+" no fresh allocation",true,c.items.counters().identities==p["base/item"].counters and r._order==s.order and r._sequence==s.sequence and detail.issued==s.economy)
	match tag:
		"mixed":
			var row: Dictionary = c.placed_people._by_actor.get("placed-5",{})
			var v: Dictionary = r.view(2)
			var claim: Dictionary = r.rewards.post[1].values()[0]
			var item: Dictionary = held[claim.op.id].record
			h.check("occupied Copy hall",true,r.occupied("placed-5") and (playable or c.placed_people.bound(row)) and row.actor==v.giver and v.sites.hall.room==location.interior and v.guild.guild=="packs/lantern.pack#chapter" and v.faction=="packs/lantern.pack#neighbor")
			if FileAccess.file_exists(h.sandbox.path_join("payload-relabel")):
				var target := preload("res://scripts/fact/catalog.gd").read(r._registry,r._ticket,"guild",v.faction)
				var title := preload("res://scripts/quest/message_text.gd").title(r,r._outcomes[1].definition,"original")
				h.observations.mixed_replacements = [target.get("name"),title]
				h.check("replaced target and translated title",true,target.get("name")=="South Archive" and title=="Another Charter" and target.guild==v.guild.target)
			h.check("earned Burgley and due",true,w.discovery.exact(r.scope,"packs/classic#place-04329") and r.book.earliest==v.clocks.due.due and v.clocks.due.status=="running" and r.now()<r.book.earliest and (playable or (r.book.earliest==12597600779000 and r.now()==12597427982600)))
			h.check("consumed Charter and independent claim",true,gold==169 and r.taken("packs/lantern.pack#charter") and r._outcomes[1].status=="success" and r.rewards.public_lines[1][2].award.amount==19 and item.profile=="charter-arrow" and item.material=="silver" and item.quantity==3 and c.items._id_key(item.id)=="stack:60" and not c.items._possessions.has("stack:60"))
		"committed":
			var op: Dictionary = r.rewards.active[1].rows.values().back().op
			h.check("retained money reply",true,gold==30650 and c.items.quest.rewards.deliveries[op.id].result.terms.amount==12 and r.view(1).fault.kind=="uncertain" and r.rewards.public_lines.is_empty())
		"blue":
			var item: Dictionary = held.values()[0].record
			h.check("occupied closing and exact blade",true,gold==30650 and arrows==6 and r.occupied("placed-5") and r.rewards.asleep(1) and item.material=="iron" and c.items._id_key(item.id)=="item:102" and not c.items._possessions.has("item:102") and c.factions._values[r.view(1).faction]==1)
		"released":
			h.check("blade already delivered",true,gold==30250 and arrows==6 and held.is_empty() and r.rewards.post.is_empty() and not r.occupied("placed-5") and c.items._possessions["item:102"].profile=="dfu-item-113")
		"prompt":
			if playable:
				h.check("locked response restored",true,r.messages.active==2 and r.messages.pending[2].answers.policy=="locked" and not c.gates.gameplay_input() and not c.gates.simulation())
			else: h.check("choice retained without controls",true,r.messages.restored[2].answers.size()>=2 and r.messages.active==0 and r.messages.pending.is_empty())
		"signal":
			h.check("matched MAGIC release",true,pose.pixel==[207,213] and w.spatial.translation.x < -80000.0 and r.view(2).tasks.signal.claim.cast=="cast-1" and r.view(2).tasks.flash.claim.cast=="cast-1" and c.casting._serial>=1)
		"answer":
			var op: Dictionary = r.view(2).transfer.request
			var row: Dictionary = w.crossing._quest_answers[op.id]
			h.check("decision retained without crossing",true,row.request==op and row.reply.kind=="committed" and row.reply.ticket.is_empty() and r.view(2).fault.kind=="uncertain" and not w.crossing.busy())
		"road":
			var outcome: Dictionary = r._outcomes[2]
			h.check("populated Burgley",true,pose.pixel==[111,159] and location.town=="packs/classic#place-04329" and detail.residents>0 and w.discovery.exact(r.scope,location.town))
			h.check("travel settled",true,gold==453 and w._state.weather.id=="Overcast" and outcome.deadlines.due.due>outcome.timestamp and r.rewards.public_lines[2].back().award.amount==8)
		"gate":
			var v: Dictionary = r.view(1)
			var key := [1,"keep","guide"]
			h.check("logical guide reserved outside Castle",true,w.outdoors() and v.sites.keep.links.has("guide") and c.quest_members.roles.has(key) and c.quest_members.rows.is_empty() and r.sites.handle(1,"keep","guide").is_empty() and c.placed_people.generated.has(v.actors.courier) and not c.placed_people._by_actor.has(v.actors.courier))
			h.check("scheduled starts and dependency",true,r._pending.keys()==[2,3] and r._pending[2].children==[3] and r._pending[3].depends==2 and r._pending[3].input.session==r.scope and is_same(r._deliveries[3].result,r._pending[3].result) and r._instances.size()==1)
		"tower":
			var v: Dictionary = r.view(1)
			var npc = c.enemies
			var source: String = npc.quest.suppressed.keys()[0]
			var original: Dictionary = npc._residents.values().filter(func(a):return a.request.slot==source)[0]
			var guide: Dictionary = c.placed_people._by_actor[v.actors.courier]
			h.check("relocated guide",true,guide.body.is_inside_tree() and guide.request.slot.index==1 and guide.body.global_position.distance_to(Vector3(13,32.6,-42.1))<2.5)
			h.check("replacement and displaced custody",true,not npc._actors.has(original.actor) and not npc.placement._bodies.has(original.actor) and c.actors._actors.has(original.actor) and w.population.state.sources[source].reason=="quest-replacement" and npc.placement._bodies[v.foes.sentinel].node.is_inside_tree() and npc.quest.actors[v.foes.sentinel]==[1,"store","sentry"])
			h.check("corpse and books",true,r.deaths.compatible(v) and c.corpses._deaths[v.foes.defender].corpse==v.defeats.defender.corpse and c.items.quest.current(c.items._possessions["stack:111"]) and c.items.quest.current(c.items._possessions["stack:60"]))
