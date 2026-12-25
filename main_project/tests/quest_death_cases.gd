extends SceneTree
## Small no-world grammar and decision checks before a Castle run.
const Parser = preload("res://scripts/quest/definition_parser.gd")
const Commands = preload("res://scripts/quest/command_registry.gd")
const Deaths = preload("res://scripts/quest/foe_deaths.gd")
const Task = preload("res://scripts/quest/task_pass.gd")
var checks := 0
var failures := []

func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok: failures.append(label)

func parse(text: String) -> Dictionary:
	return Parser.new().parse(text,{"quest":"tower","provider":{"provider":"lantern.pack"}},{"tables":{"Quests-StaticMessages":{"index":{"Message":0},"rows":[{"values":{"id":0}}]}}},Commands.new())

class Fixture:
	extends RefCounted
	var _core: WeakRef
	var scope := "session"
	var _instances := {}
	var actors: RefCounted
	var enemies := {"quest":{"actors":{"guard":[1,"keep","guard"]}}}
	var quest_members := {"roles":{[1,"keep","guard"]:"defender"}}
	var corpses: RefCounted
	var wakes := 0
	var saves: RefCounted
	var source := "player"
	var player_actor := "player"
	var _save_capture := false
	var _busy := false
	var _character := "character"
	var _ticket := 1
	var items := {"_operation":{}}
	func current_character() -> String: return _character
	func death_source(_session: String,_actor: String,_event: Dictionary) -> Dictionary:
		return {"revision":5,"attribution":{"source":source,"cause":"hit","component":"hand"}}
	func core() -> RefCounted: return self
	func current() -> bool: return true
	func _wake(_id: int) -> void: wakes += 1
	func association(_actor: String) -> Dictionary: return {}

func _injuries(q: RefCounted) -> void:
	var f := Fixture.new()
	f._core = weakref(f)
	f.actors = f
	f.corpses = f
	f._instances[1] = q
	q.state.foes.defender = "guard"
	var deaths := Deaths.new(f)
	var loss := {"session":"session","actor":"guard","before":10,"after":10,"revision":2}
	deaths.injury(f,loss)
	deaths.injury(f,loss.merged({"after":12},true))
	deaths.injury(q,loss.merged({"after":1},true))
	check("absorbed, no loss or wrong owner",q.state.injuries.is_empty() and f.wakes==0)
	loss.after = 1
	deaths.injury(f,loss)
	loss.revision += 1
	deaths.injury(f,loss)
	check("surviving loss once",q.state.injuries=={"defender":2} and q.state.locals.wounded and f.wakes==1 and q.state.defeats.is_empty())
	q.state.defeats.defender = {"actor":"guard","corpse":"missing","committed":true}
	var custody := preload("res://scripts/item/quest_custody.gd").new(f)
	check("missing remains never reroute",custody._place_evidence(q,"note",true).is_empty() and q.state.objects.is_empty() and not deaths.settled(q))
	f.actors = null
	f.corpses = null

class Handoff:
	extends RefCounted
	var _deaths := {}
	var _busy := true
	func quest_provider(r: RefCounted,scope: String) -> bool:
		return r.corpses==self and scope=="session"

# Hold the committed death while time and authored milestones advance.
func _credit(definition: Dictionary) -> void:
	for after in [false,true]:
		for source in ["player","ally"]:
			var f := Fixture.new()
			var q := Task.new(definition,{"giver":"","faction":0},1,0)
			f.actors = f
			f.saves = f
			f.corpses = Handoff.new()
			f._instances[1] = q
			f.source = source
			var provider := Deaths.new(f)
			q.state.foes.defender = "guard"
			if after: q._assign("arrived",true,{})
			var death := {"session":"session","actor":"guard","event":{"caller":"combat","operation":"contact"},"corpse":"remains","required":["killed"],"work":{},"revision":7,"ready":false}
			death.quest = provider.capture(f.corpses,death,[1,"keep","guard"])
			f.corpses._deaths.guard = death
			var packet: Dictionary = death.quest.merged({"phase":"killed","revision":7})
			q._assign("arrived",true,{})
			var stale := packet.merged({"key":[2,"keep","guard"]},true)
			check("obsolete instance",provider.submit(f.corpses,stale).status=="failed" and not q.state.defeats.defender.committed)
			var reply := provider.submit(f.corpses,packet)
			var eligible: bool = after and source=="player"
			check("reaction from capture",provider.acknowledged(f.corpses,packet,reply) and q.state.locals.fell==eligible and q.state.locals.missed!=eligible)
			check("no duplicate wake",provider.submit(f.corpses,packet)==reply and f.wakes==1)
			f._instances.clear()
			check("retired instance",not provider.acknowledged(f.corpses,packet,reply))
			f.actors = null
			f.saves = null

func _growth() -> void:
	var totals := {}
	for n in [1,2,16]:
		var group := {"members":[]}
		var defeats := {}
		for i in n:
			var role := "role"+str(i)
			group.members.append(role)
			defeats[role] = {"committed":true,"eligible":true}
		var sum := 0
		var start := Time.get_ticks_usec()
		for i in 1000: sum += Deaths.count(group,defeats)
		totals[n] = Time.get_ticks_usec()-start
		check("count "+str(n),sum==n*1000)
	print("1000 threshold reads (us) ",totals)

func _initialize() -> void:
	var text := FileAccess.get_file_as_string("res://tests/fixtures/quest/remains.txt")
	var valid := parse(text.replace('"target":1','"target":2'))
	check("valid",valid.ok)
	if not valid.ok:
		print(valid)
		quit(1)
		return
	for pair in [['"target":1','"target":0'],['"target":1','"target":1.5'],['"target":1','"target":3'],
		['"credit":"any"','"credit":"maybe"'],['"after":"arrived"','"after":"parcel"'],
		['"defender","sentinel"','"defender","defender"'],['"injured":"wounded"','"injured":"guide"'],
		['"injured":"wounded"','"injured":"arrived"'],
		['"foe":"defender"','"foe":"parcel"'],['"alternative":"missed"','"alternative":"fell"'],
		['"source":"corpse"','"source":"marker"'],['"ending":"reclaim"','"ending":"destroy"'],
		["operation @quest:give@1 note","operation @quest:give@1 note\noperation @quest:give@1 note"]]:
		var bad := parse(text.replace(pair[0],pair[1]))
		check(str(pair),not bad.ok and not bad.has("definition") and bad.issues[0].line>0 and bad.issues[0].provider.provider=="lantern.pack")
	var q := Task.new(valid.definition,{"giver":"","faction":0},1,0)
	var o: Dictionary = q.groups.defender
	check("shared",is_same(o,q.groups.sentinel))
	var early := Deaths.qualifies(o,q.state.reached,"player","player")
	q._assign("arrived",true,{})
	q._assign("arrived",false,{})
	check("strict order",not early and Deaths.qualifies(o,q.state.reached,"ally","player"))
	var player := o.merged({"credit":"player"},true)
	check("other",not Deaths.qualifies(player,q.state.reached,"hazard","player"))
	check("player",Deaths.qualifies(player,q.state.reached,"player","player"))
	for order in [["defender","sentinel"],["sentinel","defender"]]:
		var facts := {}
		for role in order:
			facts[role] = {"committed":false,"eligible":true}
			check("pending",Deaths.count(o,facts)==facts.size()-1)
			facts[role].committed = true
			check("member",Deaths.count(o,facts)==facts.size())
		check("threshold",Deaths.count(o,facts)==o.target)
		facts.defender.eligible = false
		check("excluded",Deaths.count(o,facts)<o.target)
	var reversed := parse(text.replace('"defender","sentinel"','"sentinel","defender"'))
	check("role order accepted",reversed.ok)
	if reversed.ok:
		var rev := Task.new(reversed.definition,{"giver":"","faction":0},1,0)
		check("reorder keeps identities and drop",rev.drops==q.drops and rev.groups.has("sentinel") and rev.groups.has("defender") and Deaths.count(rev.groups.defender,{"defender":{"eligible":true,"committed":true}})==1)
	var broken := parse(text.replace('"original":"retire"','"original":"retire","injured":7'))
	check("malformed sibling refused atomically",not broken.ok and not broken.has("definition"))
	_injuries(q)
	var credit := parse(text.replace('"credit":"any"','"credit":"player"'))
	if credit.ok: _credit(credit.definition)
	else: check("player-credit definition",false)
	_growth()
	print(JSON.stringify({"checks":checks,"failures":failures}))
	quit(int(not failures.is_empty()))
