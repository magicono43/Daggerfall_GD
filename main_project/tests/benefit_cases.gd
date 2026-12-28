extends RefCounted
const Overlay = preload("res://tests/guild_overlay.gd")
const Native = preload("res://scripts/fact/membership_native.gd")
const Drain = preload("res://tests/fast_travel_cases.gd")
const MAGES := "packs/dfu#faction-40"
const ORDER := "packs/dfu#faction-368"
const CLERK := "record-00227"

static func install(h,mode: String) -> bool:
	return Overlay.install(h,mode)

func write_hall(h,course) -> void:
	if course.mode=="order":
		await order_writer(h,course)
		return
	var c: RefCounted = h.core
	var m: RefCounted = course.m
	m._commit(m.qualify(course.facts.scope,MAGES),2,"demoted")
	var read: Dictionary = c.actors.rest.context(course.facts.scope,c.player_actor,{},"indoors")
	h.observations.career = read
	h.check("preset no regeneration",true,read.get("no_magicka",false))
	h.check("deficit",true,h.shell.ground.retry_activity().ok and Drain.new()._drain(c,"magicka"))
	if not h.result().ok: return
	h.expected.membership = Native.capture(m)
	h.expected.pool = c.actors.vital_projection(course.facts.scope,c.player_actor).current.magicka
	await h._save("occupied")

func read_hall(h,course) -> void:
	if course.mode!="visit":
		await order_reader(h,course)
		return
	var c: RefCounted = h.core
	var m: RefCounted = course.m
	var scope: String = c.gates.session
	var visit: RefCounted = c.placed_people.guild
	var traits := preload("res://scripts/char/rest_recovery.gd")
	h.check("custom regeneration trait",true,traits.recovery_traits({"traits":["no_spell_point_regeneration"]},{}).no_magicka and not traits.recovery_traits({"traits":[]},{"ability_spell_points":8}).no_magicka)
	var before: Dictionary = c.actors.vital_projection(scope,c.player_actor)
	h.check("restore does not recharge",h.expected.pool,before.current.magicka)
	if not h.result().ok: return
	c.diagnostic.connect(func(message): h.observations.entry_reason = message)
	if not await course.open_menu(h,"refilled","refill"): return
	var after: Dictionary = c.actors.vital_projection(scope,c.player_actor)
	h.check("only missing and released",true,after.current.magicka==before.current.magicka+3 and after.pending_outcomes==0)
	h.check("duplicate denied",false,m.benefits.enter(visit).ok)
	if not await course.press(h,KEY_ENTER,"menu"): return
	if FileAccess.file_exists(h.sandbox.path_join("talk")):
		var original: Dictionary = visit.claim.duplicate(true)
		var revision: int = m.revision
		await course.use._press(h,KEY_T)
		await h.frames(5)
		var talk: RefCounted = c.conversation
		h.observations.hall = [original,talk.speaker,h.shell.windows.top(),talk.menu]
		h.check("Talk to quest representative",true,talk.window!="" and talk.speaker.actor==original.actor and c.placed_people.live.rows["record-00230"].actor==original.actor)
		if not h.result().ok: return
		if h.rendered: await h.capture(h.host,"hall-talk")
		for k in [KEY_A,KEY_DOWN,KEY_DOWN,KEY_O]: await course.use._press(h,k)
		h.check("Where am I in hall",true,talk.count==1 and h.shell.talk_view.transcript.back().result.answer.kind=="here")
		if not await course.press(h,KEY_ESCAPE,"menu","back"): return
		h.check("same visit no second recharge review or quest",true,visit.claim==original and m.revision==revision and c.actors.vital_projection(scope,c.player_actor).current.magicka==after.current.magicka and not m.benefits.enter(visit).ok and not c.quests.capture_blocked())
		if not await load("res://tests/guild_offer_cases.gd").new().decline(h,course,true): return
		h.check("separate quest service returns to play",true,not visit.opened() and c.gates.gameplay_input())
		return
	if not await load("res://tests/guild_offer_cases.gd").new().decline(h,course,true): return
	var row: Dictionary = c.placed_people.live.rows[CLERK]
	h.observations.enchanter = [row.point,row.faction,row.service]
	h.check("enchanter",802,row.faction)
	var reached := false
	for offset: Vector3 in [Vector3(1.6,0.91,0),Vector3(0,0.91,1.6),Vector3(0,0.91,-1.6),Vector3(-1.6,0.91,0)]:
		if await h._approach(false,row.point+offset) and (await course._aim(h,row)).get("actor")==row.actor:
			h.observations.offset = offset
			reached = true
			break
	h.check("enchanter in reach",true,reached)
	if not h.result().ok or not await course.open_menu(h,"menu","enchant",CLERK): return
	var art: RefCounted = h.host.controller.providers.creation_art
	var service: Button = h.shell.dungeon_message.answers.service
	var label: Label = service.get_child(-1)
	h.observations.bounds = [service.get_global_rect(),label.get_global_rect()]
	h.check("centered service label",true,absf(service.get_global_rect().get_center().x-label.get_global_rect().get_center().x)<1)
	var clicks: int = art.click_submissions
	h.key(KEY_M,true)
	await h.frames(2)
	h.check("service cue on press",true,visit.stage=="menu" and (not h.rendered or art.click_submissions==clicks+1))
	h.key(KEY_M,false)
	if not await course.see(h,"rank","locked") or not await course.press(h,KEY_ENTER,"menu"): return
	var popup: Control = h.shell.dungeon_message
	h.check("exit focus restored",true,popup.answers.cancel.has_focus())
	await preload("res://tests/map_cases.gd").new().click(h,popup.answers.service)
	if not await course.see(h,"rank") or not await course.press(h,KEY_ESCAPE,""): return
	m._commit(m.qualify(scope,MAGES),5,"promoted")
	if not await course.open_menu(h,"menu","",CLERK): return
	h.check("rank equality passes",true,visit.route.kind=="authorized")
	if not await course.press(h,KEY_M,"technical","unavailable") or not await course.press(h,KEY_ENTER,""): return
	if not await course.open_menu(h,"menu","",CLERK): return
	if c.placed_people._consumer==null:
		h.check("single QUEST participant",true,c.placed_people.bind_participant(c.provider,scope,c.quests))
	h.check("authority revoked while open",true,c.placed_people.restrict_actor(c.quests,row.actor,"permission",true))
	if not await course.press(h,KEY_M,"stale") or not await course.press(h,KEY_ESCAPE,""): return
	h.check("authority restored",true,c.placed_people.restrict_actor(c.quests,row.actor,"permission",false))
	if not await course.open_menu(h,"menu","",CLERK): return
	c.placed_people.changed(row)
	if not await course.press(h,KEY_M,"stale") or not await course.press(h,KEY_ESCAPE,""): return
	h.check("later deficit",true,h.shell.ground.retry_activity().ok and Drain.new()._drain(c,"magicka"))
	if not h.result().ok or not await course.open_menu(h,"refilled","",CLERK): return
	if not await course.press(h,KEY_ESCAPE,""): return
	h.check("later visit once despite cancellation",after.current.magicka,c.actors.vital_projection(scope,c.player_actor).current.magicka)
	m._commit(m.qualify(scope,MAGES),-1,"resigned")
	h.check("nonmember deficit",true,h.shell.ground.retry_activity().ok and Drain.new()._drain(c,"magicka"))
	if not await course.open_menu(h,"menu","",CLERK): return
	h.check("nonmember remains short",before.current.magicka,c.actors.vital_projection(scope,c.player_actor).current.magicka)
	if not await course.press(h,KEY_M,"rank") or not await course.press(h,KEY_ESCAPE,""): return
	# An ordinary custom career remains below maximum on a member visit.
	var choices: Dictionary = c.actors._actors[c.player_actor].record.choices
	var prior: Dictionary = choices.custom_career
	choices.custom_career = {"traits":[]}
	m._commit(m.qualify(scope,MAGES),0,"joined")
	if not await course.open_menu(h,"menu","",CLERK): return
	h.check("ordinary regeneration no recharge",before.current.magicka,c.actors.vital_projection(scope,c.player_actor).current.magicka)
	choices.custom_career = prior
	await course.press(h,KEY_ESCAPE,"")

func order_writer(h,course) -> void:
	var m: RefCounted = course.m
	var scope: String = h.core.gates.session
	var v: RefCounted = h.core.placed_people.guild
	var q: Dictionary = m.qualify(scope,MAGES)
	h.check("order overlay",true,q.guild==Overlay.Guild and q.variant=="north")
	if not h.result().ok or not await course.open_menu(h): return
	h.check("undiscovered",true,v.route.kind=="hidden" and h.shell.windows.top().data.labels[2]=="" and h.shell.windows.top().data.shortcut==0)
	if not await course.press(h,KEY_R,"menu") or not await course.press(h,KEY_ESCAPE,""): return
	m._commit(m.qualify(scope,Overlay.Second),0,"joined")
	m._commit(m.qualify(scope,MAGES),1,"joined")
	var rest: Dictionary = h.core.rest.query("timed")
	h.observations.rest = rest
	h.check("safe hall",true,rest.ok and rest.kind!="blocked")
	h.core.combat._busy = true
	h.check("unsafe hall","threat",h.core.rest.query("timed").get("reason"))
	h.core.combat._busy = false
	if not h.result().ok or not await course.open_menu(h,"menu","order"): return
	h.check("rank override and shortcut",true,v.route.kind=="authorized" and v.route.caption=="Choose Armour" and v.route.shortcut==KEY_R)
	if not await course.press(h,KEY_S,"confirm") or not await course.press(h,KEY_N,"menu") or not await course.press(h,KEY_E,""): return
	if not await course.open_menu(h): return
	h.check("localized armor service","Select Armour",h.shell.windows.top().data.labels[2])
	if not await course.press(h,KEY_R,"armor","offer") or not await course.press(h,KEY_ENTER,"picker","picker"): return
	var choices: Dictionary = v.picker.choices.duplicate()
	h.check("pool",true,choices.size() in [3,4,5,6] and choices.values().all(func(key):return key in ["dfu-item-102","dfu-item-103"]))
	if not await course.press(h,KEY_ESCAPE,"menu") or not await course.press(h,KEY_E,""): return
	h.expected.choices = choices
	h.expected.membership = Native.capture(m)
	h.expected.possessions = h.core.items._possessions.size()
	await h._save("occupied")

func order_reader(h,course) -> void:
	var c: RefCounted = h.core
	var m: RefCounted = course.m
	var scope: String = c.gates.session
	var v: RefCounted = c.placed_people.guild
	var items: RefCounted = c.items
	var saved := Native.capture(m)
	if course.mode in ["claim","blocked"]:
		var first: String = saved.armor.keys()[0]
		for patch in [{"pieces":["dfu-item-999","dfu-item-102","dfu-item-102"]},{"selected":"choice-10"},{"material":"iron"},{"used":true}]:
			var forged := saved.duplicate(true)
			forged.armor[first].merge(patch,true)
			h.check("reject reward "+str(patch.keys()),false,Native.valid(c.actors.definitions,forged,m.now()))
		var invalid := saved.duplicate(true)
		invalid.houses[Overlay.Guild] = {"variant":"north","used":false,"site":"packs/classic#place-04328","home":"unknown"}
		h.check("unresolved allocation",false,Native.valid(c.actors.definitions,invalid,m.now()))
	if course.mode=="return":
		h.check("declared new standing",7,c.factions.standing(scope,Overlay.Cases.PACK+"fresh").get("value"))
		h.check("validated reactivation",true,m.inactive.is_empty() and m.qualify(scope,Overlay.Second).earned==0)
		return
	if course.mode=="retry":
		await _retry(h,course)
		return
	if course.mode=="used":
		var north: Dictionary = m.qualify(scope,MAGES)
		var south: Dictionary = m.qualify(scope,Overlay.Second)
		h.check("reordered identical labels",true,north.name==south.name and north.guild==Overlay.Guild and north.variant=="north" and south.variant=="south")
		h.check("inventory survives",true,items.inspect(scope,h.expected.delivered).ok)
		if not await course.open_menu(h) or not await course.press(h,KEY_R,"used","used"): return
		if not await course.press(h,KEY_ENTER,""): return
		await _pack(h,course)
		if not h.result().ok: return
		var original: int = m.qualify(scope,MAGES).member.instance
		m._commit(m.qualify(scope,MAGES),-1,"resigned")
		if not course._advance(h,2*86400000,"reapply"): return
		m._commit(m.qualify(scope,MAGES),1,"joined")
		h.check("new instance same exhausted rank",true,m.qualify(scope,MAGES).member.instance!=original and m.orders.armor.size()==1)
		if not await course.open_menu(h) or not await course.press(h,KEY_R,"used"): return
		if not await course.press(h,KEY_ESCAPE,""): return
		h.check("other set authority",true,m.bind([{"owner":"MAGIC","provider":course,"lifetime":"session","ready":true,"membership_set":true}]))
		course.switch_set("vampire")
		h.check("independent set starts outside",-1,m.qualify(scope,MAGES).earned)
		m._commit(m.qualify(scope,MAGES),1,"joined")
		if not await course.open_menu(h) or not await course.press(h,KEY_R,"used"): return
		if not await course.press(h,KEY_ESCAPE,""): return
		h.check("one cross-set entitlement",true,m.orders.armor==saved.armor and items._possessions.size()==int(h.expected.possessions)+1)
		course.switch_set("ordinary")
		return
	if not await course.open_menu(h): return
	h.check("localized armor service","Select Armour",h.shell.windows.top().data.labels[2])
	if not await course.press(h,KEY_R,"armor","offer") or not await course.press(h,KEY_ENTER,"picker","picker"): return
	h.check("unchanged choices",h.expected.choices,v.picker.choices)
	var capacity: Dictionary = c.actors._actors[c.player_actor].derived.formulas.capacity
	var normal: int = capacity.value
	capacity.value = 0
	if h.rendered:
		var picker: Control = h.shell.dungeon_message.picker
		h.check("picker first focus",true,picker.buttons[0].has_focus())
		await preload("res://tests/map_cases.gd").new().click(h,picker.buttons[0])
		if not await course.see(h,"blocked-armor","full"): return
	elif not await course.press(h,KEY_ENTER,"blocked-armor","full"): return
	capacity.value = normal
	var reward: Dictionary = m.orders.armor.values()[0]
	h.check("blocked keeps selection only",true,reward.selected=="choice-0" and items._possessions.size()==h.expected.possessions)
	if not await course.press(h,KEY_ENTER,""): return
	if course.mode=="blocked":
		h.expected.membership = Native.capture(m)
		await h._save("occupied")
		return
	await _retry(h,course)

func _retry(h,course) -> void:
	var c: RefCounted = h.core
	var m: RefCounted = course.m
	var scope: String = c.gates.session
	var v: RefCounted = c.placed_people.guild
	var items: RefCounted = c.items
	m._commit(m.qualify(scope,MAGES),0,"demoted")
	h.check("suspended",true,m.orders.armor.size()==1 and m.qualify(scope,MAGES).earned==0)
	m._commit(m.qualify(scope,MAGES),1,"promoted")
	if not await course.open_menu(h) or not await course.press(h,KEY_R,"armor") or not await course.press(h,KEY_ENTER,"picker","retained"): return
	h.check("one retained",{"choice-0":h.expected.choices["choice-0"]},v.picker.choices)
	var keys: Array = items._possessions.keys()
	var old: Dictionary = v.claim.duplicate(true)
	if course.mode=="retry":
		h.key(KEY_ENTER,true)
		# Drop the first synchronous result before the queued UI callback.
		var receipt: Dictionary = m.orders.deliver(v,"choice-0")
		h.check("exact lost reply",true,receipt.ok and receipt==m.orders.deliver(v,"choice-0"))
		h.key(KEY_ENTER,false)
		if not await course.see(h,""): return
		h.check("released picker receipt",true,v.delivered.is_empty())
	elif not await course.press(h,KEY_ENTER,""): return
	var added: Array = items._possessions.keys().filter(func(k):return k not in keys)
	v._choose("choice-0",old.session,old.sequence)
	h.check("repeat released callback",true,not v.opened() and items._possessions.size()==keys.size()+1)
	h.check("atomic delivery",true,added.size()==1 and m.orders.armor.values()[0].used and not m.orders.armor.values()[0].has("pieces"))
	if not h.result().ok: return
	var armor: Dictionary = items._possessions[added[0]]
	h.check("correct item",true,armor.profile==h.expected.choices["choice-0"] and armor.material=="steel" and armor.custody.has("container"))
	h.expected.delivered = armor.id
	h.expected.membership = Native.capture(m)
	await h._save("occupied")

func _pack(h,course) -> void:
	var view: RefCounted = h.shell.inventory_view
	var id: Dictionary = h.expected.delivered
	var key: String = "item-carried-"+id.category+"-"+id.number
	await course.use._press(h,KEY_B)
	await h.frames(4)
	h.check("open carried inventory",true,view.active() and view.buttons.has("mode-info"))
	if not h.result().ok: return
	var mouse := preload("res://tests/map_cases.gd").new()
	await mouse.click(h,view.buttons["mode-info"])
	await h.frames(3)
	if not view.buttons.has(key):
		view._scrollers.carried.scroll_vertical = 100000
		await h.frames(4)
	h.check("delivered item in carried grid",true,view.buttons.has(key) and view.mode=="info")
	if not h.result().ok: return
	view.buttons[key].grab_focus()
	await h.frames(3)
	await mouse.capture(h,"carried")
	await mouse.click(h,view.buttons[key])
	await mouse.capture(h,"delivered")
	h.observations.info = view.feedback
	h.check("identified reward",true,view.feedback.contains("Steel Gauntlets"))
	if not view.feedback.is_empty(): view.dismiss_feedback()
	view.close()
