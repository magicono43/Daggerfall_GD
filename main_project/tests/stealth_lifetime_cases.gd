extends SceneTree
## Focused real NPC/CHAR delivery and native sensing tests. CORE readiness, DATA
## lookup, TIME endpoints and geometry are controlled; no fixture storage/.runs.
const Links = preload("res://scripts/combat/npc_native_links.gd")
const Context = preload("res://scripts/save/native_context.gd")
var checks := 0
var failures: Array[String] = []
var core: SessionLifecycle
var sensing: RefCounted
var provider: RefCounted
var serial := 0
var saved := {}
class Definitions extends RefCounted:
	var sense: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	func content_ticket() -> int: return 1
	func query(domain: String, path: String, id: String) -> Dictionary:
		if domain == "npc.sensing" and path == "policies" and id == "stock": return {"ok":true,"record":{"value":sense.duplicate(true)}}
		if domain == "actor.baseline" and id == "player":
			var file := "res://content/actors/"+("baseline" if path == "policy" else path)+".json"
			if FileAccess.file_exists(file): return {"ok":true,"record":{"value":JSON.parse_string(FileAccess.get_file_as_string(file)).entries[0].value}}
		return {"ok":false}
class Formulas extends RefCounted:
	func invoke(_hook: String, args: Dictionary, _core: RefCounted, _owner: Object, _scope: String, _op: Dictionary) -> Dictionary:
		return {"ok":true,"value":preload("res://scripts/rule/stealth_formula.gd").new().calculate(args)}
class Clock extends RefCounted:
	var minute := 0
	func ordinary_interval_settled(_packet: Dictionary) -> bool: return true
	func query() -> Dictionary: return {"ok":true,"timestamp":minute*60000}
class Roster extends RefCounted:
	var enabled := true
	var ambient := {"summons":{"living":{}}}
	var _actors := {} # Empty on visit departure.
	var observers := ["watch-a","watch-b"]
	func encounter_language(_scope: String, _actor: String) -> Dictionary:
		return {"ok":true,"eligible":false,"skill":"none"}
	func sensory_roster(_scope: String) -> Array: return observers if enabled else []
	func sensory_actor(_scope: String, actor: String, _readonly_ticket := false) -> Dictionary:
		return {"ok":true,"activated":true,"actor":actor,"sensing":"stock","team":"enemy","reaction":"hostile","layout_ticket":{}}
class Facts extends RefCounted:
	var speed := 0.1
	var invisible := false
	var shadow := false
	var batch_calls := 0
	var pair_calls := 0
	var prepare_fails := false
	var on_prepare := Callable()
	func perception_context(_r: Dictionary) -> Dictionary:
		return {"ok":true,"active":true,"speed_fraction":speed,"invisibility":invisible,"chameleon":false,"shadow":shadow,"counter":false,"alternate":"none","noise":false,"dungeon":"test-dungeon","provenance":"controlled geometry and capabilities"}
	func perception_relation(_r: Dictionary) -> Dictionary:
		return {"ok":true,"allowed":true,"hostile":true,"ally":false,"suppressed_observer":false,"suppressed_target":false,"protection":false,"quest_allowed":true,"provenance":"controlled relationship"}
	func perception_outcome(_r: Dictionary) -> Dictionary: return {"ok":false}
	func perception_pair(r: Dictionary) -> Dictionary:
		pair_calls += 1
		return {"ok":true,"relation":perception_relation(r),"context":perception_context(r)}
	func perception_pairs(r: Dictionary) -> Dictionary:
		batch_calls += 1
		var pairs := {}
		for actor: String in r.observers: pairs[actor] = {"ok":true,"relation":perception_relation(r),"context":perception_context(r)}
		return {"ok":true,"pairs":pairs}
	func perception_prepare_practice(_r: Dictionary) -> Dictionary:
		if on_prepare.is_valid():
			var callback := on_prepare; on_prepare = Callable(); callback.call()
		return {"ok":not prepare_fails}
class Senses extends "res://scripts/npc/sensing.gd":
	var geometry_fails := false
	var clear_path := true
	var distance := 5.0
	var audible := false
	var point := Vector3.ZERO
	func _geometry(_observer: String, _target: String, _observation_only := false, _read: Variant = null) -> Dictionary:
		if geometry_fails: return {"ok":false,"kind":"geometry_unavailable"}
		return {"ok":true,"distance":distance,"visible":false,"acoustic":audible,"clue_clear":clear_path,"position":point,"ticket":{"request":{"layout":"test-layout","content_ticket":1,"core_ticket":{}}}}
class Reconstruction extends RefCounted:
	func participant_current(_owner: Object, _packet: Dictionary) -> bool: return true
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append(label+": expected "+str(expected)+", got "+str(actual))
func _init() -> void: call_deferred("run")
func material(_ticket: Dictionary, _mode: String) -> Dictionary:
	var bytes := PackedByteArray(); bytes.resize(32)
	return preload("res://scripts/rule/seed_derivation.gd").validate_material(bytes)
func setup(scope: String) -> void:
	core = SessionLifecycle.new(material)
	core._state.session = scope; core._state.ready = true
	core.gates.session = scope; core.gates.ready = true
	core.player_actor = "player"
	core.actors.definitions = Definitions.new()
	core.formulas = Formulas.new()
	core.enemies = Roster.new(); core.calendar = Clock.new()
	core.reconstruction = Reconstruction.new()
	sensing = Senses.new(core); core.sensing = sensing
	provider = Facts.new(); core.provider = provider
	core._formula_bindings[core.actors.get_instance_id()] = {"owner":weakref(core.actors),"hooks":["char.damage"]}
	for actor in ["player","watch-a","watch-b"]:
		core.actors._actors[actor] = {"record":{"actor":actor,"session":scope,"content":1,"revision":1,"current":{"health":10,"fatigue":10,"magicka":10},"progression":{"policy":{"mode":"vanilla-ranked-v1"},"practice":{"stealth":0}}},"derived":{"limits":{"health":10,"fatigue":10,"magicka":10},"units":{},"skills":{"stealth":{"live":50}}}}
	check("bind perception provider",true,sensing.bind(scope,[{"npc_perception":true,"owner":"NPC","lifetime":"session","ready":true,"provider":provider}]).ok)
	var ticket := {"seed":"controlled"}
	check("prepare real seeded RNG",true,core.randomness.prepare(ticket,"new").ok)
	check("activate actual NPC random stream",true,core.randomness.activate(ticket,scope,[sensing.service_binding()]).ok)
func step(minute: int) -> Dictionary:
	serial += 1; core.calendar.minute = minute
	core._calendar_current = {"session":core.snapshot().session,"interval":serial,"elapsed_ns":62500000,"eligibility":core._calendar_eligibility,"provider":0}
	return sensing.advance(core._calendar_current)
func practice() -> int: return core.actors._actors.player.record.progression.practice.stealth
func draws() -> int: return core.randomness.snapshot().sources["npc-perception"].logical_count
func pending_empty() -> bool: return sensing._practice_pending.is_empty() and core.actors._perception_pending.is_empty()
func drop() -> void:
	# The controlled replacements have no session-owned resources. Dispose actual
	# owners and disconnect CORE subscriptions rather than call unrelated fixtures.
	core.actors.dispose(); core.items.dispose(); core.randomness.dispose()
	for event: Signal in [core.retiring,core.gates.changed]:
		for connection: Dictionary in event.get_connections(): event.disconnect(connection.callable)
	core.formulas = null; core.provider = null; core = null; sensing = null; provider = null
func covered_checks() -> void:
	setup("stealth-covered")
	sensing.clear_path = false
	sensing.distance = 25.6
	sensing.point = Vector3(0,0,-25.6)
	core.actors._actors.player.derived.skills.stealth.live = 0
	check("slow odd minute under cover settles",true,step(1).ok)
	check("slow odd minute skips unalerted target",[0,0],[draws(),practice()])
	provider.speed = 0.5
	check("inclusive range and half speed admit an unseen target",true,step(1).ok)
	check("two covered observers roll, one award",[2,1],[draws(),practice()])
	var t: Dictionary = sensing._tracks["watch-a"].player
	check("failed Stealth supplies a location without sight",["stealth-clue",sensing.point,{},false],[t.observation.get("sense"),t.destination.get("position"),t.visual,t.visual_sequence])
	check("same window stays assigned",true,step(1).ok and draws() == 2)
	check("prior fast encounter outside roll window needs no roll",true,step(2).ok and draws() == 2)
	sensing.audible = true; sensing.distance = 10.0; sensing.point = Vector3(1,0,-10)
	check("hearing takes over through the door",true,step(2).ok and t.observation.get("sense") == "hearing")
	var heard: Dictionary = t.observation.duplicate(true)
	sensing.audible = false; sensing.point = Vector3(2,0,-10)
	check("recent contact keeps its original point and time",true,step(2).ok and t.observation == heard)
	for i in 198: step(2)
	check("contact still protected on the penultimate tick",true,t.observation == heard)
	check("expired sound yields to the current point",true,step(2).ok and t.observation.sense == "stealth-clue" and t.destination.position == sensing.point)
	var clue: Dictionary = t.observation.duplicate(true)
	sensing.distance = 25.61
	check("outside range cannot bypass or draw",true,step(4).ok and t.observation == clue and draws() == 2)
	drop()
	setup("stealth-profile")
	var policy: Dictionary = core.actors.definitions.sense
	var adapter := preload("res://scripts/data/sensing_policy.gd").new()
	policy.erase("stealth_requires_clear_path")
	check("legacy profile remains valid","",adapter.validate_record("stock",policy))
	policy.stealth_requires_clear_path = "yes"
	check("invalid cover flag rejected",false,adapter.validate_record("stock",policy).is_empty())
	policy.stealth_requires_clear_path = true
	policy.stealth_range = 4.0; policy.stealth_minutes = 4
	sensing.clear_path = false; sensing.distance = 3.0
	check("authored clear-path requirement blocks discovery",true,step(0).ok and draws() == 0)
	sensing.clear_path = true; sensing.distance = 4.1
	check("authored shorter range",true,step(0).ok and draws() == 0)
	sensing.distance = 4.0; provider.invisible = true
	check("concealed target does not draw or train",true,step(0).ok and draws() == 0 and practice() == 0)
	provider.invisible = false
	check("custom window admits first roll",true,step(0).ok and draws() == 2)
	provider.invisible = true
	check("concealment loses detection",true,step(0).ok and not sensing._tracks["watch-a"].player.detected)
	provider.invisible = false; provider.speed = 1.0
	check("window reuses loss before prior fast bypass",true,step(2).ok and draws() == 2 and not sensing._tracks["watch-a"].player.detected)
	provider.speed = 0.1
	check("next custom window rerolls",true,step(4).ok and draws() == 4 and practice() == 2)
	drop()
	setup("stealth-hidden")
	sensing.clear_path = false
	sensing.distance = 25.6
	core.actors._actors.player.derived.skills.stealth.live = 50
	check("successful Stealth can keep both observers unaware",true,step(2).ok and draws() == 2 and not sensing._tracks["watch-a"].player.prior and not sensing._tracks["watch-b"].player.prior)
	check("successful hiding still trains once",1,practice())
	drop()

func staggered_checks() -> void:
	setup("staggered")
	core.enemies.observers = ["watch-a"]
	provider.shadow = true
	check("blocked Shadow has its own draw",true,step(2).ok and draws() == 1 and practice() == 0)
	provider.shadow = false
	provider.speed = 1.0
	check("first observer rolls after concealment ends",true,step(2).ok and draws() == 2 and practice() == 1)
	core.enemies.observers.append("watch-b")
	check("second arrival rolls without duplicating credit",true,step(2).ok and draws() == 3 and practice() == 1)
	core.enemies.enabled = false
	sensing.depart_visit(core.enemies,"staggered")
	check("visit releases tracks but retains player minute",[{},3,3],[sensing._tracks,sensing._practice_cursor,core.actors._actors.player.record.stealth_practice_cursor])
	core.enemies.enabled = true
	core.enemies.observers = ["watch-b"]
	check("new visit can roll but cannot double credit",true,step(2).ok and draws() == 4 and practice() == 1)
	core.enemies.observers.append("watch-a")
	check("new fast arrival can earn the adjacent odd minute",true,step(3).ok and draws() == 5 and practice() == 2 and pending_empty())
	drop()

func run() -> void:
	covered_checks()
	staggered_checks()
	setup("stealth-a")
	check("first genuine roll settles",true,step(0).ok)
	check("two observers award only once",1,practice())
	check("fulfilled work immediately released",true,pending_empty())
	var count := draws()
	check("same minute repeats settle",true,step(0).ok)
	check("same minute neither redraws nor awards",[count,1],[draws(),practice()])
	check("slow odd minute reuses",true,step(1).ok)
	check("slow odd minute adds no practice",1,practice())
	sensing.faults.practice_ack = true
	check("lost acknowledgement holds delivery","practice_ack_pending",step(2).get("kind"))
	var request: Dictionary = sensing._practice_pending.request.duplicate(true)
	var award: Dictionary = core.actors.perception_practice(sensing,request)
	check("lost acknowledgement already awarded once",2,practice())
	check("CHAR retry returns assigned award",award,core.actors.perception_practice(sensing,request))
	check("pending sensing capture rejects",false,sensing.native_capture().ok)
	check("pending CHAR capture rejects",false,core.actors.persistence.capture_records(provider,"stealth-a").ok)
	count = draws(); var elapsed: int = sensing._elapsed
	check("new interval cannot bypass pending report","practice_ack_pending",step(4).get("kind"))
	check("blocked interval does not advance or reroll",[elapsed,count,2],[sensing._elapsed,draws(),practice()])
	sensing.faults.clear()
	check("new interval first recovers then proceeds",true,sensing.advance(core._calendar_current).ok)
	check("two distinct minutes award once each",3,practice())
	check("recovery removed both temporary copies",true,pending_empty())
	check("closed request cannot be reissued",false,core.actors.perception_practice(sensing,request).ok)
	check("foreign owner rejected",false,core.actors.perception_practice(provider,request).ok)
	provider.prepare_fails = true
	check("provider failure holds report","practice_ack_pending",step(6).get("kind"))
	check("failed preparation changes no practice",3,practice())
	provider.prepare_fails = false; count = draws()
	check("same packet recovers assigned roll",true,sensing.advance(core._calendar_current).ok)
	check("retry does not redraw",count,draws())
	check("prepared report awards once",4,practice())
	sensing.faults.practice_release = true
	check("release failure retains delivery","practice_ack_pending",step(8).get("kind"))
	sensing.faults.clear(); count = draws()
	check("release retry succeeds",true,sensing.advance(core._calendar_current).ok)
	check("release retry does not duplicate",[count,5],[draws(),practice()])
	check("release ends all work",true,pending_empty())
	provider.speed = 0.75; count = draws()
	check("prior fast clue bypass settles",true,step(10).ok)
	check("fast bypass generates no practice",[count,5],[draws(),practice()])
	provider.speed = 0.1
	var reentered := [{}]
	provider.on_prepare = func(): reentered[0] = sensing._recover_practice()
	check("provider callback delivery settles",true,step(10).ok)
	check("provider cannot recursively deliver","practice_ack_pending",reentered[0].get("kind"))
	check("reentrant attempt still awards once",6,practice())
	var loop_ok := true
	for i in range(6,5006):
		if not step(i*2).ok or not pending_empty(): loop_ok = false; break
	check("5000 later practice minutes settle beyond old cap",true,loop_ok)
	check("all distinct eligible minutes awarded",5006,practice())
	check("CHAR record has no per-minute report table",false,core.actors._actors.player.record.has("perception_practice"))
	check("bounded current pair memory",2,sensing._tracks.size())
	var captured: Dictionary = sensing.native_capture()
	check("current sensing capture validates",true,captured.ok)
	if captured.ok:
		saved = JSON.parse_string(JSON.stringify(captured.payload))
		check("new sensing schema","sensing-native-live-v2",saved.schema)
		check("saved payload has no completed practice table",false,saved.has("practice"))
		check("native state contains only scalar minute",10011,int(saved.practice_cursor))
		var bad := saved.duplicate(true)
		bad.tracks["watch-a"].player.detected = 1
		check("invalid current detection rejects",false,sensing.native_validate(bad).ok)
		bad = saved.duplicate(true); bad.practice = {}
		check("old history field rejects",false,sensing.native_validate(bad).ok)
		bad = saved.duplicate(true); bad.schema = "sensing-native-live-v1"
		check("old sensing format rejects",false,sensing.native_validate(bad).ok)
		bad = saved.duplicate(true); bad.practice_cursor = -1
		check("invalid cursor rejects",false,sensing.native_validate(bad).ok)
		var chars := {"player":"player","records":{"player":{"record":{"stealth_practice_cursor":10011}}}}
		var payloads := {"base/character":chars,"base/rules":{"owners":{"sensing":saved}}}
		check("cross-owner current cursor agrees",true,Links.practice_links(payloads).ok)
		chars.records.player.record.stealth_practice_cursor -= 1
		check("cross-owner mismatch rejects",false,Links.practice_links(payloads).ok)
		var record: Dictionary = core.actors._actors.player.record.duplicate(true)
		drop(); setup("stealth-loaded")
		record.session = "stealth-loaded"; core.actors._actors.player.record = record
		var packet := {"phase":"hydrate","ticket":{"scope":"stealth-loaded"},"content":1}
		check("actual sensing hydration accepts current payload",true,sensing.native_hydrate(core.physical.persistence,packet,saved,{"test-layout":{"request":{"layout":"test-layout","content_ticket":1,"core_ticket":{}}}}).ok)
		check("restore contains no pending practice",true,pending_empty())
		check("same minute after restore settles",true,step(10010).ok)
		check("restore does not repeat award",5006,practice())
		check("next eligible minute after restore settles",true,step(10012).ok)
		check("next eligible minute awards",5007,practice())
	provider.on_prepare = func():
		sensing.retire_scope("stealth-loaded"); core.actors.retire_scope("stealth-loaded")
	check("retirement during provider cannot finish stale award",false,step(10014).ok)
	check("retirement releases both scoped work copies",true,pending_empty())
	check("retirement resets NPC cursor",0,sensing._practice_cursor)
	drop()
	setup("stealth-cap")
	core.actors.definitions.sense.practice_amount = 7
	core.actors.activity._policy = {"activity":{"practice_cap":10}}
	core.actors.activity._content = 1
	core.actors._actors.player.record.progression.practice.stealth = 8
	check("replacement DATA practice amount settles",true,step(0).ok)
	check("CHAR still applies published cap",10,practice())
	check("capped report also releases",true,pending_empty())
	sensing.faults.practice_ack = true
	check("capped lost acknowledgement remains recoverable","practice_ack_pending",step(2).get("kind"))
	core.actors._actors.player.record.current.health = 0
	sensing.faults.clear()
	check("committed receipt can release after later death",true,sensing.advance(core._calendar_current).ok)
	check("death cannot duplicate or strand the committed award",[10,true],[practice(),pending_empty()])
	core.actors._actors.player.record.current.health = 10
	core.actors.definitions.sense.practice_amount = 0; sensing._content = -1
	check("zero-use DATA policy settles",true,step(4).ok)
	check("zero-use report has no residue",[10,true,5],[practice(),pending_empty(),sensing._practice_cursor])
	drop()
	setup("stealth-batch")
	var binding := {"npc_perception":true,"npc_perception_pair":true,"npc_perception_batch":true,"npc_perception_targets":["player"],"owner":"NPC","lifetime":"session","ready":true,"provider":provider}
	check("explicit pure batch provider binds",true,sensing.bind("stealth-batch",[binding]).ok)
	check("real Stealth formula settles with a prepared crowd",true,step(0).ok)
	check("real formula handoff invalidates later prepared pairs",[1,1],[provider.batch_calls,provider.pair_calls])
	check("batched real roll keeps once-only practice and release",[1,true],[practice(),pending_empty()])
	binding.npc_perception_batch = 1
	check("batch capability requires an explicit boolean",false,sensing.bind("stealth-batch",[binding]).ok)
	binding.npc_perception_batch = true; binding.npc_perception_pair = false
	check("batch capability requires ordinary pair fallback",false,sensing.bind("stealth-batch",[binding]).ok)
	drop()
	await process_frame
	print(JSON.stringify({"suite":"stealth-lifetime","checks":checks,"failures":failures,"ok":failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)
