extends RefCounted
## Created character, real corpse and stock shortcut controls. The host owns
## input, TIME and motion order. Only the spacing between ticks is controlled.
const DOSE := "potion-228890"
const DT := 1.0/60.0

static func sources(t) -> Array:
	return t.core.timed_effects._states.get(t.core.player_actor,{}).values().filter(func(r): return r.model.action=="levitation")

static func mana(t) -> int:
	return t.core.actors.vital_projection(t.core.gates.session,t.core.player_actor).current.magicka

static func sample(t, label: String) -> void:
	var s: RefCounted = t.shell
	var p: Node = s.placement
	var a: RefCounted = s.action_input
	var view: Camera3D = s.view.camera
	var base: Vector3 = p._actor.position-Vector3.UP*p._shape.shape.height*0.5
	var last: Dictionary = s.ground.last
	var now: int = t.core.calendar.query().timestamp
	if not t.observations.has("flight"): t.observations.flight = {}
	t.observations.flight[label] = {
		"clock":now,"sources":sources(t).map(func(r): return [r.id,r.origin.kind,r.expires_ms-now]),
		"window":s.windows.top().get("window","play"),"focused":s._focus_hold==0,"simulation":t.core.gates.simulation(),
		"physical":a.physical_down(),"held":[a.held("forward"),a.held("jump"),a.held("crouch")],"movement":a.movement(),
		"facing":s.view.capture_facing(t.core.gates.session),"forward":-view.global_basis.z,
		"base":base,"center":p._actor.position,"posture":p.snapshot().physical.posture,"eye":view.global_position.y-base.y,
		"step":s.ground._sequence,"last_request":p._ground_last.get("request",{}).get("velocity"),
		"swept":last.get("voluntary_displacement"),"passive":last.get("passive_displacement"),
		"contacts":last.get("collisions"),"recovery":last.get("contact_recovery")}

static func tap(t, code: Key) -> void:
	t.key(code,true)
	t.key(code,false)

static func cast(t) -> bool:
	await t.close_inventory()
	var c: RefCounted = t.core
	var scope: String = c.gates.session
	var learned: Dictionary = c.magic.learn(c.provider,scope,{"spell":"starter-levitation","source":"created-course","protected":false})
	t.check("grant stock flight",true,learned.ok)
	if not learned.ok: return false
	var intent: Dictionary = c.magic.capture(scope,c.player_actor,learned.entries[0]).intent
	var quote: Dictionary = c.magic.current_quote(intent)
	var before := mana(t)
	var serial: int = c.casting._serial
	t.observations.payment = [quote,before]
	t.check("affordable stock quote",true,quote.ok and quote.cost>0 and before>=quote.cost)
	if not t.result().ok: return false
	tap(t,KEY_F)
	await t.tick(2,DT)
	var book: Control = t.shell.spellbook_view
	t.check("F opens book",true,book.active())
	if not book.active(): return false
	book.highlight(intent.entry)
	await t.frames(3)
	tap(t,KEY_ENTER)
	for i in 60:
		await t.tick(1,DT)
		if not sources(t).is_empty(): break
	t.observations.payment.append(mana(t))
	t.check("self spell delivered once",[serial+1,before-quote.cost,1],[c.casting._serial,mana(t),sources(t).size()])
	return t.result().ok

static func drink(t, ui: RefCounted, entries: Array) -> bool:
	var bottles := entries.filter(func(r): return r.profile==DOSE)
	t.check("three separate known doses",[1,1,1],bottles.map(func(r): return r.quantity))
	if bottles.size()!=3: return false
	var c: RefCounted = t.core
	var before := mana(t)
	var pack: Dictionary = ui.context.inventory
	for i in 3:
		var row: Dictionary = bottles[i]
		var key: String = "item-remote-"+row.id.category+"-"+row.id.number
		var mode: String = ["equip","remove","use"][i]
		if not await t.click_loot_control(ui,"mode-"+mode): return false
		if not ui.buttons.has(key):
			t.check("dose in pane",true,false)
			return false
		ui.buttons[key].grab_focus()
		await t.frames(3)
		if i < 2:
			if not await t.click_loot_control(ui,key): return false
			var carried: Array = c.items.collections._records(pack).filter(func(r): return r.profile==DOSE)
			t.check(mode+" only takes the bottle",true,carried.size()==1 and carried[0].quantity==i+1 and sources(t).is_empty())
			continue
		var motion := InputEventMouseMotion.new()
		motion.position = ui.buttons[key].get_global_rect().get_center()
		motion.global_position = motion.position
		t.host.get_viewport().push_input(motion,true)
		await t.frames(4)
		t.check("localized hover","Potion of Levitation",ui._name(row))
		if DisplayServer.get_name()!="headless": await t.capture(t.host,"levitation-dose")
		var stale: Dictionary = ui._capture(row,ui.context.remote)
		var sounds: int = t.shell.local_audio.submissions
		sample(t,"use")
		if not await t.click_loot_control(ui,key): return false
		var active := sources(t).duplicate(true)
		t.check("committed once, stays paused",true,active.size()==1 and ui.active() and not c.gates.simulation() and not c.items.inspect(ui.context.session,row.id).ok and t.shell.local_audio.submissions==sounds+1)
		var now: int = c.calendar.query().timestamp
		var at: Vector3 = c.placement._actor.position
		t.check("old click rejected",false,ui.activate(stale).ok)
		await t.tick(4,DT)
		t.check("no extra effect, time, motion or payment",true,sources(t)==active and mana(t)==before and now==c.calendar.query().timestamp and at==c.placement._actor.position and c.health_effects.potions.capture_ready())
		sample(t,"paused")
		if not await t.click_loot_control(ui,"exit"): return false
	sample(t,"closed")
	await t.tick(1,DT)
	sample(t,"first")
	var request: Vector3 = c.placement._ground_last.request.velocity
	t.check("only continuous W resumes",true,not t.shell.action_input.held("jump") and t.shell.action_input.movement()==Vector2.UP)
	t.check("corpse-facing request follows camera",true,request.distance_to(-t.shell.view.camera.global_basis.z*4)<0.001)
	await t.tick(2,DT)
	sample(t,"held")
	t.key(KEY_W,false)
	t.key(KEY_SPACE,false)
	await t.tick(1,DT)
	sample(t,"released")
	t.check("release stops travel",true,c.placement.air.velocity.is_zero_approx())
	return sources(t).size()==1

static func exercise(t, ui: RefCounted, entries: Array) -> void:
	var spell: bool = t.stage=="loot-cast"
	var pack: Dictionary = ui.context.inventory
	if spell:
		if not await cast(t): return
	elif not await drink(t,ui,entries): return
	var c: RefCounted = t.core
	var record: Dictionary = sources(t)[0]
	var paid := mana(t)
	t.observations.source = record.duplicate(true)
	var now: int = c.calendar.query().timestamp
	var end: int = record.expires_ms
	t.check("authored source, recipient and shared deadline",true,record.caster==c.player_actor and record.variant=="levitation.default" and record.origin.kind==("spell" if spell else "potion") and record.spell==("starter-levitation" if spell else DOSE) and end==now-now%60000+(record.origin.level+(5 if spell else 1))*60000)
	sample(t,"active")
	var p: Node = c.placement
	var at: Vector3 = p._actor.position
	await t.tick(8,DT)
	t.check("pitched neutral hover",true,at.distance_to(p._actor.position)<0.001)
	t.shell.view.place_facing(c.gates.session,{"version":1,"yaw":0,"pitch":0})
	await t.tick(8,DT)
	t.check("level neutral hover",true,at.distance_to(p._actor.position)<0.001)
	t.key(KEY_SPACE,true)
	await t.tick(6,DT)
	t.key(KEY_SPACE,false)
	await t.tick(1,DT)
	sample(t,"raised")
	t.check("world up 0.4 metres",true,absf(p._actor.position.y-at.y-0.4)<0.001)
	t.shell.view.place_facing(c.gates.session,{"version":1,"yaw":0,"pitch":30})
	await t.tick(1,DT)
	at = p._actor.position
	t.key(KEY_W,true)
	await t.tick(6,DT)
	sample(t,"down")
	t.key(KEY_W,false)
	await t.tick(2,DT)
	t.check("0.1 s along camera",true,(p._actor.position-at).distance_to(-t.shell.view.camera.global_basis.z*0.4)<0.001)
	if DisplayServer.get_name()!="headless": await t.capture(t.host,"levitation-flight")
	for i in 600:
		if sources(t).is_empty() or not c.gates.simulation(): break
		await t.tick(1,0.1)
	sample(t,"expiry")
	t.check("no repeated debit",paid,mana(t))
	t.check("last source naturally expires",true,sources(t).is_empty() and c.calendar.query().timestamp>=end and not p.air.protections.has("@effect/levitation"))
	await t.tick(40,DT)
	t.check("normal landing",false,p.air.airborne)
	if DisplayServer.get_name()!="headless": await t.capture(t.host,"levitation-ended")
	if spell: return
	var carried: Array = c.items.collections._records(pack).filter(func(r): return r.profile==DOSE)
	t.check("two unspent carried doses",true,carried.size()==1 and carried[0].quantity==2)
	if carried.size()!=1: return
	var before := mana(t)
	t.shell.view.place_facing(c.gates.session,{"version":1,"yaw":0,"pitch":0})
	tap(t,KEY_G)
	await t.tick(2,DT)
	var picker: Control = t.shell.quick_use
	t.check("G picker",true,picker.active())
	if not picker.active(): return
	tap(t,KEY_HOME)
	for row: Dictionary in picker._model.rows:
		if row.target.id==carried[0].id: break
		tap(t,KEY_DOWN)
	t.check("exact carried unit",carried[0].id,picker._model.rows[picker.selected].target.id)
	tap(t,KEY_ENTER)
	await t.tick(3,DT)
	sample(t,"picker")
	t.check("picker spends one and returns to hover",true,not picker.active() and c.gates.simulation() and mana(t)==before and c.items.inspect(c.gates.session,carried[0].id).record.quantity==1 and sources(t).size()==1 and p.snapshot().physical.mode=="levitation" and p.air.velocity.is_zero_approx())
	if sources(t).size()!=1: return
	var first: Dictionary = sources(t)[0].duplicate(true)
	tap(t,KEY_B)
	await t.tick(2,DT)
	if not await t.click_loot_control(ui,"filter-misc"): return
	if not await t.click_loot_control(ui,"mode-use"): return
	var id: Dictionary = carried[0].id
	var button: String = "item-carried-"+id.category+"-"+id.number
	if ui.buttons.has(button):
		ui.buttons[button].grab_focus()
		await t.frames(3)
	if not await t.click_loot_control(ui,button): return
	t.check("carried Use extends the same source once",true,not c.items.inspect(c.gates.session,id).ok and sources(t).size()==1 and sources(t)[0].id==first.id and sources(t)[0].expires_ms==first.expires_ms+120000 and mana(t)==before)
	await t.close_inventory()
	await t.tick(3,DT)
	t.check("carried return stays neutral",true,p.air.velocity.is_zero_approx() and p.snapshot().physical.mode=="levitation")
