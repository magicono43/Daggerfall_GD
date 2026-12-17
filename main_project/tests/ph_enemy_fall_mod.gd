extends RefCounted
## Managed profile, later loose winners and an explicitly staged trusted test
## callback. This does not grant executable code to a DATA package.
const Hook = preload("res://scripts/rule/air_formulas.gd")
const PROFILE := "rim-motion"
const PACKAGE := "falls.review"
var _test: WeakRef
var calls := 0
var input := {}
var root := ""
var loose := ""
var policy := {}

func damage(value: Dictionary) -> float:
	calls += 1
	input = value.duplicate(true)
	# Test-only fault at the formula/CHAR boundary. Retry must use the
	# already assigned amount and must not advance a second interval.
	if calls == 1: _test.get_ref().core.actors._vital_busy = true
	return Hook.new().damage(value)+3.0

func file(path: String, domain: String, resource: String, id: String, value: Dictionary, operation := "patch") -> void:
	_test.get_ref().write(path,JSON.stringify({"domain":domain,"path":resource,"operation":operation,"entries":[{"id":id,"value":value}]}))

func install(t: RefCounted) -> void:
	_test = weakref(t)
	var mods: RefCounted = t.host.controller.mods
	root = mods.root.path_join("Mods/FallsReview")
	loose = mods.root.path_join("Overrides")
	var package: Dictionary = t.manifest(PACKAGE)
	package.capabilities = ["data.npc-archetypes-v1","data.npc-movement-v1","data.air-motion-v1"]
	package.content = ["motion.json","actor.json","air.json"]
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries
	var profile: Dictionary = catalog.filter(func(r): return r.id == "door-capable")[0].value
	profile.knockback.strength_factor = 22
	profile.knockback.resistance = 0.1
	file(root+"/motion.json","npc.movement","profiles",PROFILE,profile,"add")
	file(root+"/actor.json","npc.archetypes","catalog","dungeon-skeleton",{"movement":PROFILE})
	file(root+"/air.json","move.air","policy","player",{"safe_distance":2.0,"damage_per_unit":7.0})
	t.write(root+"/mod.json",JSON.stringify(package))
	policy = profile.knockback.duplicate()
	# Leave room on the lower floor for a pursuit step after landing.
	policy.strength_factor = 37
	policy.resistance = 0.25
	file(loose+"/motion.json","npc.movement","profiles",PROFILE,{"knockback":policy})
	file(loose+"/height.json","move.air","policy","player",{"safe_distance":4.0})
	mods.rescan(); mods.edit(PACKAGE,"toggle")
	var registry: RefCounted = t.host.controller.providers.formulas
	t.check("trusted callback staged",true,registry.stage(PACKAGE,"1.0.0",[{"hook":"move.landing-damage","contract":Hook.CONTRACT,"callback":damage}]).ok)

func invalid(classic: String) -> void:
	var t: RefCounted = _test.get_ref()
	var host: Control = t.host
	var defs: RefCounted = host.controller.providers.definitions
	file(root+"/actor.json","npc.archetypes","catalog","dungeon-skeleton",{"movement":"absent-rim"})
	file(loose+"/weight.json","npc.archetypes","catalog","dungeon-orc-body",{"base_weight_classic":0})
	file(loose+"/z-unrelated.json","npc.archetypes","catalog","dungeon-orc-body",{"height":2.0})
	# Managed contributions are rescanned. Loose files are immutable for a
	# process, so demonstrate explicit omission on the bad loose mass.
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root+"/mod.json"))
	var original := JSON.stringify(package)
	package.content.append_array(["bad-height.json","z-bad-motion.json","water.json"])
	t.write(root+"/mod.json",JSON.stringify(package))
	file(root+"/water.json","npc.archetypes","catalog","dungeon-bat-body",{"water":"required"})
	file(root+"/bad-height.json","move.air","policy","player",{"safe_distance":-1.0})
	file(root+"/z-bad-motion.json","npc.movement","profiles",PROFILE,{"knockback":policy.merged({"resistance":1.1},true)})
	host.controller.mods.rescan()
	host.controller.select_folder(classic)
	var failed: Dictionary = host.controller.prepared_content
	var issues: Array = failed.get("issues",[])
	t.observations.rejections = issues
	t.check("invalid candidate unpublished",true,not failed.ok and defs._active.is_empty() and t.core.enemies._actors.is_empty())
	for name: String in ["actor.json","weight.json","bad-height.json","z-bad-motion.json","water.json"]:
		var found := issues.filter(func(issue): return issue.get("provider",{}).get("file") == name and issue.omittable)
		t.check("blame offending field even under later patch "+name,true,not found.is_empty())
	if failed.ok: return
	var bad: Array = issues.filter(func(issue): return issue.get("provider",{}).get("file") == "weight.json")
	if bad.is_empty(): return
	file(root+"/actor.json","npc.archetypes","catalog","dungeon-skeleton",{"movement":PROFILE})
	t.write(root+"/mod.json",original)
	host.controller.mods.rescan()
	host.controller.check_content()
	var latest: Dictionary = host.controller.prepared_content
	var rows: Array = latest.get("issues",[]).filter(func(issue): return issue.get("provider",{}).get("file") == "weight.json")
	if rows.is_empty():
		t.check("zero-weight reference still blocks",true,false)
		return
	t.check("explicitly omit only invalid mass",true,defs.omit(rows[0].token,latest.ticket,host.controller.mods).ok)
	host.controller.check_content()
	t.observations.repaired = host.controller.prepared_content.get("issues",[])
	t.check("repaired closure",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return
	host.controller.continue_to_menu("run"); host.render(); t.shell.synchronize_startup()
	var body: Dictionary = defs.query("npc.archetypes","catalog","dungeon-orc-body")
	t.check("valid later body patch survives",true,body.ok and body.record.value.height == 2.0 and body.record.value.base_weight_classic > 0)
	published()

func published() -> void:
	var t: RefCounted = _test.get_ref()
	var defs: RefCounted = t.host.controller.providers.definitions
	var profile: Dictionary = defs.query("npc.movement","profiles",PROFILE).record
	var air: Dictionary = defs.query("move.air","policy","player").record
	t.check("addition identity survives loose winner",true,profile.identity.package == PACKAGE and profile.fields.knockback.provider == "@loose")
	t.check("winning force and resistance",true,profile.value.knockback.strength_factor == 37 and profile.value.knockback.resistance == 0.25)
	t.check("managed rate plus loose threshold",true,air.fields.damage_per_unit.provider == PACKAGE and air.value.damage_per_unit == 7 and air.fields.safe_distance.provider == "@loose" and air.value.safe_distance == 4)
	t.check("trusted landing callback selected",PACKAGE,t.core.formulas.active().winners["move.landing-damage"])
	t.check("runtime replacement locked",false,t.core.formulas.stage(PACKAGE,"1.0.0",[]).ok)

func retry(after_hit: int) -> void:
	var t: RefCounted = _test.get_ref()
	t.core.actors._vital_busy = false
	var movement: RefCounted = t.core.movement
	var retained: Dictionary = movement.falls.pending
	t.check("unfinished landing blocks SAVE","unfinished_native_npc_fall",movement.native_capture().get("kind"))
	t.check("assigned damage retained before CHAR",true,retained.has("damage") and retained.has("request") and t.hp() == after_hit and t.landings.is_empty())
	var elapsed: int = movement._elapsed
	t.shell.retry_interval()
	t.check("retry finishes same interval",true,t.shell._interval_recovery.is_empty() and movement._elapsed == elapsed and movement.falls.pending.is_empty())

func verify(force: Dictionary, landing: Dictionary) -> void:
	var t: RefCounted = _test.get_ref()
	var expected := 37.0*16*16/((80+10*16)*3.95)*0.75
	t.check("accepted modded force matches actor mass and resistance",true,absf(force.strength-expected)<0.00001)
	t.check("landing callback invoked once",1,calls)
	t.check("actual metres reach selected replacement",true,absf(input.get("distance",-1.0)-landing.distance)<0.001)
	t.check("published safe distance, rate and callback reach CHAR",int(7*(landing.distance-4))+3,landing.loss)
