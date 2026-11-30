extends SceneTree
## Focused deterministic foundation checks. No claim of real hit settlement.
const R = preload("res://scripts/rule/physical_hit.gd")
const N = preload("res://scripts/combat/physical_numeric.gd")
const Data = preload("res://scripts/data/physical_combat.gd")
var checks: Array = []
var policy := {}
var parts := {}
func check(id: String, expected: Variant, actual: Variant) -> void:
	checks.append({"scenario":id,"ok":expected == actual,"expected":expected,"actual":actual})
func actor(classification := "player") -> Dictionary:
	return {"luck":50,"agility":50,"dodging":0,"critical":50,"accuracy":0,"biography":0,"health":40,"maximum":80,"adrenaline":true,"improved":false,"class":classification}
func input(route := "weapon") -> Dictionary:
	var armor := {}
	for part in R.PARTS: armor[part] = 30
	return {"route":route,"range":[1,6],"rank":0,"required_rank":0,"unarmed_bypass":true,"part_policy":"shared","parts":parts.duplicate(),"shared_part":"","gate":50,"attacker":actor("monster" if route == "monster" else "player"),"defender":actor("monster"),"armor":armor,"route_modifier":60,"supplied_damage":0,"strength":0,"material_damage":0,"enemy_damage":0,"factors":[],"backstab":0,"elapsed_ms":123,"policy":policy.duplicate()}
func run_to_end(v: Dictionary, assigned: Dictionary = {}, injected_hooks: Dictionary = {}) -> Dictionary:
	var begun := N.begin("session","attack",v)
	if not begun.ok: return begun
	var s: Dictionary = begun.state
	for index in 32:
		var result := N.advance(s,assigned,injected_hooks)
		if not result.ok or result.get("complete",false): return {"reply":result,"state":s}
		if result.pending == "draw": assigned[result.key] = assigned.get(result.key,0)
		else: injected_hooks[result.key] = {"ok":true,"value":result.value,"provider":"@builtin"}
	return {"ok":false,"kind":"test_progress_limit"}
func _initialize() -> void:
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json"))
	policy = Data.runtime(document.entries[0].value.numeric)
	parts = Data.runtime(document.entries[0].value.parts)
	var data := Data.new()
	for entry in document.entries: check("published-shape "+entry.id,"",data.validate_record(entry.id,entry.value))
	check("strict natural tie retains weapon",false,R.prefer_natural([3,6],[4,5],true).natural)
	check("first natural strictly stronger",true,R.prefer_natural([3,6],[5,7],true).natural)
	check("absent first slot offers no preference",false,R.prefer_natural([3,6],[],false).natural)
	check("malformed natural range rejects",false,R.prefer_natural([3,6],[7,5],true).ok)
	check("material equality eligible",true,R.material("weapon",2,2,false).eligible)
	check("material below requirement ineffective",false,R.material("weapon",1,2,true).eligible)
	check("natural explicit bypass",true,R.material("monster",0,9,true).eligible)
	check("natural equivalent honors requirement",false,R.material("monster",1,2,false).eligible)
	check("unknown rank is invalid",false,R.material("weapon",null,2,false).ok)
	check("signed division toward zero",0,R.trunc_ratio(-9,10))
	check("negative exact division",-1,R.trunc_ratio(-10,10))
	check("zero percentile always fails",false,R.percentile(0,0).success)
	check("guaranteed percentile succeeds",true,R.percentile(100,99).success)
	check("percentile boundary passes",true,R.percentile(35,34).success)
	check("percentile next value fails",false,R.percentile(35,35).success)
	var counts := {}
	for draw in 100:
		var selected := R.part(parts,draw)
		counts[selected.part] = counts.get(selected.part,0)+1
	check("weighted body inventory",parts,counts)
	var invalid_parts := parts.duplicate(); invalid_parts.head = -1
	check("negative body weight rejects",false,R.part(invalid_parts,0).ok)
	var a := actor(); var d := actor("monster")
	a.luck = 41; a.agility = 41; d.dodging = 7
	var hit := R.accuracy(60,30,a,d,false,policy)
	check("separate negative differences truncate",79,hit.raw)
	a.health = 10; check("adrenaline equality absent",0,R.adrenaline(a,policy))
	a.health = 9; check("adrenaline strict threshold",5,R.adrenaline(a,policy))
	a.improved = true; check("improved adrenaline",8,R.adrenaline(a,policy))
	a.adrenaline = false; check("low health does not invent adrenaline eligibility",0,R.adrenaline(a,policy))
	check("negative hand skill endpoints",[1,1],R.hand_range(-100,policy).range)
	check("normal hand skill endpoints",[6,11],R.hand_range(50,policy).range)
	check("weapon halve then double before strength",10,R.ordinary_damage("weapon",9,0,2,0,0,true,[{"numerator":1,"denominator":2},{"numerator":2,"denominator":1}]).value)
	check("humanoid enemy does not gain player strength",false,R.ordinary_damage("humanoid",5,0,2,0,0,false,[]).ok)
	check("weapon intermediate clamp before enemy bonus",2,R.ordinary_damage("weapon",1,0,-5,0,2,true,[]).value)
	check("natural penalties normalize per component",0,R.finish_damage(-8,false,false,policy).damage)
	var critical_policy := policy.duplicate(); critical_policy.critical_mode = "both"
	check("backstab and critical compose once",36,R.finish_damage(6,true,true,critical_policy).damage)
	critical_policy.critical_multiplier = 1.5
	check("fractional critical floors",7,R.finish_damage(5,false,true,critical_policy).damage)
	critical_policy.minimum = 2; critical_policy.critical_multiplier = 0
	check("successful hit minimum after zero multiplier",2,R.finish_damage(5,false,true,critical_policy).damage)
	critical_policy.critical_multiplier = INF
	check("nonfinite critical rejects",false,R.finish_damage(5,false,true,critical_policy).ok)
	var v := input(); v.required_rank = 1
	var result := run_to_end(v)
	check("ineffective resolves with no draws",["ineffective",{}],[result.reply.result.kind,result.state.draws])
	v = input(); result = run_to_end(v)
	check("weapon draw and hook order",["hook:combat.weapon-hit","draw:part","draw:critical","draw:hit","draw:damage","hook:combat.weapon-damage"],result.state.trace)
	check("positive amount retains D0 and Dp",[1,1],[result.reply.result.D0,result.reply.result.Dp])
	var retained: Dictionary = result.state.duplicate(true)
	check("completed numeric retry retains result",result.reply,N.advance(result.state,{"hit":99}))
	check("completed retry does not mutate state",retained,result.state)
	v = input(); result = run_to_end(v,{"part":0,"critical":99,"hit":99})
	check("miss stops before damage",["miss",false],[result.reply.result.kind,result.state.draws.has("damage")])
	v = input(); v.enemy_damage = -100; result = run_to_end(v)
	check("successful zero distinct from miss","zero",result.reply.result.kind)
	v = input("monster"); result = run_to_end(v,{"part":0,"gate":99})
	check("shared part precedes failed natural gate",["draw:part","draw:gate"],result.state.trace)
	check("failed gate distinct","gate-failed",result.reply.result.kind)
	v.part_policy = "component"; result = run_to_end(v,{"gate":99})
	check("component part skipped after failed gate",["draw:gate"],result.state.trace)
	result = run_to_end(v)
	check("natural component draw order",["draw:gate","draw:part","draw:critical","draw:hit","draw:damage"],result.state.trace)
	v = input(); v.backstab = 50; result = run_to_end(v)
	check("backstab follows base and damage adjustment","draw:backstab",result.state.trace.back())
	check("backstab has one separate retained draw",true,result.state.backstab and result.reply.result.D0 == 3)
	v = input(); var begun := N.begin("session","attack",v); var s: Dictionary = begun.state
	var pending := N.advance(s)
	check("hit hook gets captured eligible milliseconds",123,pending.elapsed_ms)
	var failed := N.advance(s,{}, {"combat.weapon-hit":{"ok":false,"value":60,"provider":"broken"}})
	check("failed selected hook remains technical","numeric_hook_failure",failed.kind)
	check("failed hook consumes no draws",{},s.draws)
	check("failed hook retains outstanding stage","hit-adjustment",s.stage)
	v = input(); v.attacker.luck = NAN
	check("nonfinite live input rejects before draw",false,N.begin("session","attack",v).ok)
	v = input(); v.range = [6,1]
	check("reversed damage range rejects before draw",false,N.begin("session","attack",v).ok)
	var bad: Dictionary = document.entries[0].value.duplicate(true); bad.parts.head = 0.5
	check("fractional body data rejects",false,data.validate_record("bad",bad).is_empty())
	bad = document.entries[0].value.duplicate(true); bad.numeric.hit_min = 1e100
	check("oversized data rejects before conversion",false,data.validate_record("bad",bad).is_empty())
	bad = document.entries[0].value.duplicate(true); bad.phases.reverse()
	check("unsupported phase order rejects",false,data.validate_record("bad",bad).is_empty())
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	check("ordinary DATA adapter registration",true,registry.register_adapter(data,"",[]).ok)
	document.domain = Data.DOMAIN
	var source := {"provider":"@builtin","file":"physical.json","version":Data.VERSION}
	var admitted: Dictionary = registry.apply_contribution({},JSON.stringify(document).to_utf8_buffer(),source)
	check("ordinary DATA contribution validation",true,admitted.ok)
	var before: Dictionary = admitted.resources.duplicate(true)
	var patch := {"domain":Data.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"numeric":policy.merged({"critical_mode":"damage","critical_multiplier":2.0},true)}}]}
	var replaced: Dictionary = registry.apply_contribution(before,JSON.stringify(patch).to_utf8_buffer(),source.merged({"provider":"numeric.mod"},true))
	check("mod patch changes critical policy","damage",replaced.resources[Data.DOMAIN+":profiles"].records.stock.value.numeric.critical_mode)
	check("mod patch preserves definition identity",before[Data.DOMAIN+":profiles"].records.stock.identity,replaced.resources[Data.DOMAIN+":profiles"].records.stock.identity)
	check("mod patch retains field provenance","numeric.mod",replaced.resources[Data.DOMAIN+":profiles"].records.stock.fields.numeric.provider)
	var mod_numeric: Dictionary = Data.runtime(replaced.resources[Data.DOMAIN+":profiles"].records.stock.value.numeric)
	check("resolved mod changes numeric result",12,R.finish_damage(6,false,true,mod_numeric).damage)
	patch.entries.append({"id":"stock","value":{"parts":parts.merged({"head":-1},true)}})
	check("later invalid entry rejects whole contribution",false,registry.apply_contribution(before,JSON.stringify(patch).to_utf8_buffer(),source).ok)
	check("invalid contribution preserves original candidate",before,admitted.resources)
	var resources: Dictionary = admitted.resources.duplicate(true)
	resources["item.construction:profiles"] = {"records":{}}
	var templates: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/construction.json"))
	for entry in templates.entries: resources["item.construction:profiles"].records[entry.id] = {"value":entry.value}
	check("complete supported material references",[],data.validate_references(resources))
	resources[Data.DOMAIN+":profiles"].records["dfu-item-113"].value.material_accuracy.erase("iron")
	check("missing material reference rejects",true,not data.validate_references(resources).is_empty())
	bad = document.entries[1].value.duplicate(true); bad.payload = "unqualified-poison"
	resources = admitted.resources.duplicate(true)
	resources["item.construction:profiles"] = {"records":{}}
	for entry in templates.entries: resources["item.construction:profiles"].records[entry.id] = {"value":entry.value}
	resources[Data.DOMAIN+":profiles"].records["course-humanoid"].value = bad
	check("unqualified payload cannot publish",true,not data.validate_references(resources).is_empty())
	resources[Data.DOMAIN+":profiles"].records["course-humanoid"].value = document.entries[1].value.duplicate(true)
	var alternate: Dictionary = document.entries[0].value.duplicate(true)
	for material in alternate.ranks: alternate.ranks[material] = 100
	resources[Data.DOMAIN+":profiles"].records["alternate-policy"] = {"value":alternate}
	check("alternate policy does not erase stock rank references",[],data.validate_references(resources))
	var phase := {"schema":Data.VERSION,"kind":"phase","phase":"payload","provider":"test-provider","routes":["monster"],"frequency":{"every":2,"chance":50,"cooldown_ms":1000,"policy":"positive-component/every-then-cooldown-then-chance/settled-including-resisted/session"},"provenance":{"source":"typed phase validator"}}
	check("typed creature frequency publishes","",data.validate_record("phase",phase))
	phase.frequency.every = 0
	check("zero frequency rejects",true,not data.validate_record("phase",phase).is_empty())
	phase.frequency.every = 2; phase.routes = ["invented"]
	check("unknown effect route rejects",true,not data.validate_record("phase",phase).is_empty())
	v = input(); v.range = [1000000,1000000]; v.material_damage = 1000000; v.strength = 1000000
	check("damage hook accepts bounded sum above operand limit",3000000,run_to_end(v).reply.result.D0)
	v = input(); v.part_policy = "component"; v.shared_part = "head"
	check("component policy cannot smuggle a shared part",false,N.begin("session","attack",v).ok)
	v = input(); v.policy.critical_mode = "damage"
	var replacement_branch := R.accuracy(60,30,actor(),actor("monster"),true,v.policy)
	check("replacement critical removes accuracy bonus",80,replacement_branch.raw)
	v.policy.critical_mode = "both"
	check("both critical retains accuracy bonus",85,R.accuracy(60,30,actor(),actor("monster"),true,v.policy).raw)
	v.policy.hit_min = 0; v.policy.hit_max = 0
	result = run_to_end(v)
	check("zero hit guarantee still requests critical and hit",["miss",true,true],[result.reply.result.kind,result.state.draws.has("critical"),result.state.draws.has("hit")])
	v = input("monster"); v.shared_part = "feet"
	result = run_to_end(v)
	check("shared part reused without new body draw",["feet",false],[result.reply.result.part,result.state.draws.has("part")])
	v = input(); v.range = [5,5]
	result = run_to_end(v)
	check("singleton damage range retains one assigned draw",[5,0],[result.reply.result.D0,result.state.draws.damage])
	# Stop at every numeric boundary. Re-entry before supplying the outstanding
	# response must request exactly the same work without changing retained facts.
	v = input(); v.backstab = 50
	s = N.begin("session","recovery",v).state
	var supplied_draws := {}; var supplied_hooks := {}; var boundaries := 0
	for index in 32:
		var next := N.advance(s,supplied_draws,supplied_hooks)
		if next.get("complete",false): break
		if not next.ok: check("recovery unexpected failure",true,false); break
		var saved := s.duplicate(true)
		var repeated := N.advance(s,supplied_draws,supplied_hooks)
		check("pending response stable "+str(boundaries),next,repeated)
		check("pending progress stable "+str(boundaries),saved,s)
		if next.pending == "draw": supplied_draws[next.key] = 0
		else: supplied_hooks[next.key] = {"ok":true,"value":next.value,"provider":"selected-provider"}
		boundaries += 1
	check("all seven reached draw and hook boundaries",7,boundaries)
	check("completed recovery draws only assigned once",5,s.draws.size())
	check("no hook provenance substitution",["selected-provider","selected-provider"],[s.hooks["combat.weapon-hit"].provider,s.hooks["combat.weapon-damage"].provider])
	v = input(); s = N.begin("session","damage-failure",v).state
	var before_damage := N.advance(s,{"part":0,"critical":0,"hit":0,"damage":4},{"combat.weapon-hit":{"ok":true,"value":60,"provider":"selected"}})
	check("damage hook receives ordinary stage",5,before_damage.value)
	var committed_draws: Dictionary = s.draws.duplicate(true)
	failed = N.advance(s,{}, {"combat.weapon-damage":{"ok":false,"value":5,"provider":"broken"}})
	check("damage hook failure is technical","numeric_hook_failure",failed.kind)
	check("failed damage hook preserves assigned draws",committed_draws,s.draws)
	check("failed damage hook preserves prior selection","selected",s.hooks["combat.weapon-hit"].provider)
	v = input(); v.defender.health = 0
	check("dead defender rejects numeric admission",false,N.begin("session","dead-target",v).ok)
	v = input(); v.attacker.health = 0
	check("dead attacker rejects numeric admission",false,N.begin("session","dead-attacker",v).ok)
	var passed := checks.all(func(c: Dictionary): return c.ok)
	var report := {"schema":"physical-numeric-checks-v1","ok":passed,"scope":"numeric foundation only; owner mutations, encounter and rendered qualification pending","checks":checks}
	var output := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--report="): output = argument.trim_prefix("--report=")
	if not output.is_empty():
		var file := FileAccess.open(output,FileAccess.WRITE)
		if file == null: quit(2); return
		file.store_string(JSON.stringify(report,"\t"))
	for c: Dictionary in checks:
		if not c.ok: printerr(JSON.stringify(c))
	print("Physical numeric foundation: ",checks.size()," checks; ","PASS" if passed else "FAIL")
	quit(0 if passed else 1)
