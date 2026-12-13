extends RefCounted
## Bounded mod publication and independent placed-graph witnesses. Production
## PH execution remains in ph_lift_cases; controlled clones never replace it.
const Data = preload("res://scripts/data/mechanisms.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var root := ""
var stock := {}
var resolved := {}
var validation_classic: RefCounted

func contribution(value: Dictionary) -> Dictionary:
	return {"domain":Data.DOMAIN,"path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"secrets":value.secrets}}]}
func write_edits(t: RefCounted, path: String, edits: Dictionary) -> void:
	var patch := {"domain":Data.DOMAIN,"path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"secret_edits":edits}}]}
	t.write(root.path_join(path),JSON.stringify(patch))
	if not t.host.controller.mods.locked: t.host.controller.mods.rescan()

func loose_edits(t: RefCounted) -> void:
	var duration: float = motion(resolved,"00304").duration
	write_edits(t,"Overrides/lift-motion.json",{
		"placement-00001/record-00301":{"motion":{"label":"Clockwork control"}},
		"placement-00001/record-00304":{"motion":{"duration":duration}},
		"placement-00001/record-00303":{"motion":{"duration":duration}}})

func write_secrets(t: RefCounted, value: Dictionary, loose: bool) -> void:
	t.write(root.path_join("Overrides/lift-motion.json" if loose else "Mods/Lift/base-motion.json"),JSON.stringify(contribution(value)))
	if not t.host.controller.mods.locked: t.host.controller.mods.rescan()
func motion(value: Dictionary, suffix: String) -> Dictionary:
	return value.secrets.filter(func(s: Dictionary): return s.key.ends_with(suffix))[0].motion
func feature_registry() -> RefCounted:
	# Loose inputs are captured on first intake and require restart. Each invalid
	# case gets a fresh bounded registry, using real MOD discovery/publication and
	# the actual feature adapters. Full production composition runs only afterward.
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	registry.register_adapter(Data.new(validation_classic),"res://content/loc",[])
	registry.register_adapter(preload("res://scripts/data/mechanism_policy.gd").new(),"res://content/move",[])
	return registry
func prepare(t: RefCounted, fixture: Dictionary) -> bool:
	root = t.host.controller.mods.root
	# Real read-only archive provider for the bounded candidate registries. The
	# full production controller still performs its ordinary startup afterward.
	validation_classic = preload("res://scripts/data/classic_access.gd").new()
	var source: Dictionary = validation_classic.prepare(fixture.classic_source)
	t.check("mod review prepares the pinned classic archive reader",true,source.ok)
	if not source.ok: return false
	t.check("mod review activates its read-only archive reader",true,validation_classic.activate(source).ok)
	stock = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_layouts.json")).entries[0].value
	var installed: Dictionary = stock.duplicate(true)
	for id in ["00304","00303"]: motion(installed,id).duration = 6.5
	motion(installed,"00301").label = "Clockwork control"
	motion(installed,"00301").link_timing = "completion"
	motion(installed,"00301").sound = {"classic_id":42}
	motion(installed,"00304").label = "Clockwork dais"
	motion(installed,"00304").sound = {"classic_id":72}
	var package: Dictionary = t.manifest("lift.review")
	# DATA applies normalized filenames in sorted order within the package.
	package.content = ["base-motion.json","addition.json","shelf.json","lever.json"]; package.capabilities = ["data.nonmagical-mechanisms-v1"]
	t.write(root.path_join("Mods/Lift/mod.json"),JSON.stringify(package))
	write_secrets(t,installed,false)
	write_edits(t,"Mods/Lift/shelf.json",{"placement-00001/record-00231":{"label":"Library control"}})
	write_edits(t,"Mods/Lift/lever.json",{"placement-00001/record-00301":{"motion":{"label":"Package lever"}}})
	var addition: Dictionary = stock.duplicate(true); addition.layout = "packs/custom#unrelated"; addition.secrets = []; addition.overrides = {}
	t.write(root.path_join("Mods/Lift/addition.json"),JSON.stringify({"domain":Data.DOMAIN,"path":"layouts","operation":"add","entries":[{"id":"unrelated","value":addition}]}))
	t.host.controller.mods.rescan()
	if not t.host.controller.mods.rows().any(func(r: Dictionary): return r.id == "lift.review" and r.enabled): t.host.controller.mods.edit("lift.review","toggle")
	var registry := feature_registry()
	var initial: Dictionary = registry.prepare(t.host.controller.mods,false)
	t.check("installed mechanically different lift publishes a valid candidate",true,initial.ok)
	if not initial.ok: t.observations.mod_candidate = initial; return false
	var installed_read: Dictionary = registry.candidate_domains(initial.ticket,[Data.DOMAIN])
	t.check("installed timing reaches resolved DATA",6.5,motion(installed_read.resources[Data.DOMAIN+":layouts"].records["privateers-hold"].value,"00304").duration)
	var row: Dictionary = installed_read.resources[Data.DOMAIN+":layouts"].records["privateers-hold"]
	t.check("installed keyed edits compose",["Library control","Package lever"],[row.value.secrets[0].label,motion(row.value,"00301").label])
	resolved = installed.duplicate(true)
	for id in ["00304","00303"]: motion(resolved,id).duration = 2.8 if fixture.stage == "mod-speed" else 7.5
	resolved.secrets.reverse()
	write_secrets(t,resolved,true)
	for fault in ["missing-link","cycle","nonfinite","speed","axis","incoherent-travel","incoherent-dispatch","missing-policy","wrong-shape","missing-audio","missing-classic-audio","source-exclusion"]:
		var bad: Dictionary = resolved.duplicate(true)
		match fault:
			"missing-link": bad.secrets.filter(func(s: Dictionary): return s.key.ends_with("00304"))[0].link = "absent/required"
			"cycle": bad.secrets.filter(func(s: Dictionary): return s.key.ends_with("00303"))[0].link = "placement-00001/record-00301"
			"nonfinite": motion(bad,"00304").duration = INF
			"speed": motion(bad,"00304").duration = 0.05
			"axis": motion(bad,"00304").axis = [1,0,0]
			"incoherent-travel": motion(bad,"00303").amount = 4.0
			"incoherent-dispatch": motion(bad,"00304").link_timing = "completion"
			"missing-policy": motion(bad,"00304").policy = "absent-policy"
			"wrong-shape": motion(bad,"00304").policy = "carry-push"
			"missing-audio": motion(bad,"00304").sound = {"target":"absent-lift-audio"}
			"missing-classic-audio": motion(bad,"00304").sound = {"classic_id":999999999}
			"source-exclusion": bad.secrets.filter(func(s: Dictionary): return s.key.ends_with("00304"))[0].sweep_contacts = stock.secrets.filter(func(s: Dictionary): return s.key.ends_with("00230"))[0].sweep_contacts.duplicate(true)
		write_secrets(t,bad,true)
		var isolated := feature_registry()
		var candidate: Dictionary = isolated.prepare(t.host.controller.mods,false)
		t.check("invalid required lift contribution rejects "+fault,false,candidate.ok)
		t.check("invalid candidate publishes no partial active catalog "+fault,true,isolated.active(false).is_empty() and not isolated.candidate_domains(candidate.get("ticket",-1),[Data.DOMAIN]).ok)
		isolated.dispose()
	for broken in [{"missing":{"label":"Missing"}},{"placement-00001/record-00301":{"link":"absent/required"}},{"placement-00001/record-00304":{"motion":{"duration":3.0}}}]:
		write_edits(t,"Overrides/lift-motion.json",broken)
		var isolated := feature_registry()
		var rejected: Dictionary = isolated.prepare(t.host.controller.mods,false)
		t.check("atomic keyed reference rejection "+str(broken),true,not rejected.ok and isolated.active(false).is_empty() and not isolated.candidate_domains(rejected.get("ticket",-1),[Data.DOMAIN]).ok)
		isolated.dispose()
	loose_edits(t)
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/mechanisms.json")).entries.filter(func(r: Dictionary): return r.id == "source-lift")[0].value
	for replacement: Dictionary in [{"crush":true,"lethal_mode":"grounded-crouch"},{"carry":false},{"push":false}]:
		var bad: Dictionary = policy.merged(replacement,true)
		t.check("unsupported source carry/push/crush policy rejects "+str(replacement),false,preload("res://scripts/data/mechanism_policy.gd").reason(bad).is_empty())
	var final_registry := feature_registry()
	var candidate: Dictionary = final_registry.prepare(t.host.controller.mods,false)
	t.check("valid loose lift candidate recovers atomically",true,candidate.ok)
	registry.dispose(); final_registry.dispose()
	validation_classic.dispose(); validation_classic = null
	return candidate.ok

class PlacedRegistry:
	extends RefCounted
	var source: RefCounted
	var layout := {}
	func query(domain: String, path: String, id: String) -> Dictionary:
		if domain == Data.DOMAIN and path == "layouts": return {"ok":true,"record":{"value":layout,"identity":{"provider":"lift.review","key":"independent"}}}
		return source.query(domain,path,id)
class PlacedAssembly:
	extends Node3D
	var registry: RefCounted

func independent_placements(t: RefCounted) -> void:
	var a: Node = t.shell.dungeon_assembly
	var registry := PlacedRegistry.new(); registry.source = a.registry
	registry.layout = resolved.duplicate(true); registry.layout.layout = "packs/custom#independent"; registry.layout.secrets = []; registry.layout.overrides = {}
	var assembly := PlacedAssembly.new(); assembly.registry = registry
	a.add_child(assembly)
	var bindings := {}
	for placement in ["east-room","west-room"]:
		var parent := Node3D.new(); parent.position = Vector3(200 if placement == "east-room" else 220,0,0); assembly.add_child(parent)
		for pair in [["00301","drive"],["00304","dais"],["00303","seat"]]:
			var original := "placement-00001/record-"+str(pair[0]); var key: String = placement+"/"+str(pair[1])
			var b: Dictionary = a._committed.bindings[original].duplicate(true)
			b.node = a.mechanism_owner()._states[original].node; b.body = a.mechanism_owner()._states[original].body
			var node := Node3D.new(); parent.add_child(node); node.transform = b.node.transform
			var body := StaticBody3D.new(); node.add_child(body)
			var collision := CollisionShape3D.new(); collision.shape = b.body.get_child(0).shape; body.add_child(collision)
			b.node = node; b.body = body; b.record.id = str(pair[1]); b.identity.placement = placement; b.identity.record = str(pair[1])
			b.transform = node.global_transform
			b.action_target = placement+"/"+("dais" if pair[0] == "00301" else "seat") if pair[0] != "00303" else ""
			bindings[key] = b
			var spec: Dictionary = resolved.secrets.filter(func(s: Dictionary): return s.key == original)[0].duplicate(true)
			spec.key = key; spec.link = b.action_target; spec.motion.record_sha256 = Hash.digest(b.record)
			registry.layout.secrets.append(spec)
	registry.layout.secrets.reverse()
	var loc := preload("res://scripts/loc/mechanisms.gd").new(); assembly.add_child(loc); loc.set_physics_process(false)
	var prepared: Dictionary = loc.prepare(assembly,bindings,registry.layout.layout,{"request":{"layout":registry.layout.layout}})
	t.check("new stable IDs and two independent repeated placements prepare",true,prepared.ok)
	if prepared.ok:
		t.check("each placement has a control and a rigid drive",4,loc.motion_provider.groups.size())
		t.check("no shared collision group across repeated placements",true,loc.plan.membership["east-room/dais"] != loc.plan.membership["west-room/dais"])
		t.check("reordered additions preserve all bound identities",6,loc._states.size())
		t.check("first custom chain starts through shared LOC graph",true,loc._activate_chain("east-room/drive").ok)
		t.check("first placed chain cannot mutate the second",true,loc._states["west-room/drive"].motion.is_empty() and not loc._states["east-room/drive"].motion.is_empty())
		t.check("second independent chain can start",true,loc._activate_chain("west-room/drive").ok and loc.chains.size() == 2)
		# A controlled completed-prefix checkpoint isolates the scheduler's retry
		# boundary. Production physics/endpoints are qualified by the real course.
		var drive: Dictionary = loc._states["east-room/drive"]
		drive.open = true; drive.motion.clear(); drive.node.transform = loc._pose(drive,1.0)
		var missing: Dictionary = loc._states["east-room/dais"]
		loc._states.erase("east-room/dais")
		t.check("required path failure after a controlled committed prefix reports",false,loc.finish_chains().ok)
		t.check("failed path preserves completed prefix and pending link",true,drive.open and loc.chains["east-room/drive"].waiting == ["east-room/drive"])
		loc._states["east-room/dais"] = missing
		t.check("required path retry finishes outstanding dispatch",true,loc.finish_chains().ok and not missing.motion.is_empty())
		var current: Dictionary = missing.motion.duplicate(true)
		t.check("duplicate completion does not restart downstream motion",true,loc.finish_chains().ok and missing.motion == current)
	assembly.queue_free()

func exercise(t: RefCounted) -> void:
	var a: Node = t.shell.dungeon_assembly; var loc: Node = a.mechanism_owner()
	var lever: Dictionary = loc._states["placement-00001/record-00301"]
	var platform: Dictionary = loc._states["placement-00001/record-00304"]
	var duration: float = motion(resolved,"00304").duration
	t.check("loose timing reaches production LOC",duration,platform.motion_definition.duration)
	t.check("custom label reaches actual Info","Clockwork control.",loc.inspect(lever).reason)
	t.check("loose lever preserves package bookshelf","Library control.",loc.inspect(loc._states["placement-00001/record-00231"]).reason)
	t.observations.custom_info = loc.inspect(lever)
	t.check("custom sound reaches production AV selector",72,loc.audio_projection(platform.key,"open").sound.classic_id)
	await independent_placements(t)
	t.aim_at(lever.node.global_transform*lever.centre); await t.frames(2); await t.activate_door()
	t.check("authored completion edge waits while control moves",true,not lever.motion.is_empty() and platform.motion.is_empty())
	await t.frames(20)
	t.shell.pause(); await t.frames(2)
	if not t.core.saves.terminal.is_connected(t._record_save_terminal): t.core.saves.terminal.connect(t._record_save_terminal)
	var identity: Dictionary = await t.save_named("Lift pending completion link")
	t.retain_save(identity,"completion-wait")
	t.check("real pending completion link supports stock native capture",true,not identity.is_empty())
	await t.resume_play()
	await t.frames(65)
	t.check("authored completion edge starts linked translations only after endpoint",true,lever.motion.is_empty() and not platform.motion.is_empty() and platform.motion.start >= 0.9)
	t.check("resolved loose duration drives actual motion",duration,platform.motion.duration)
	var cue_keys: Array = t.shell.local_audio.voices.keys().filter(func(key: String): return key.begins_with("mechanism-"+platform.key+"-"))
	t.check("custom moving source sound reaches actual positioned playback",true,not cue_keys.is_empty())
	if not cue_keys.is_empty():
		var voice: Dictionary = t.shell.local_audio.voices[cue_keys[0]]
		var anchor: Dictionary = voice.anchor.call()
		t.check("source audio anchor follows actual translated mesh",true,not anchor.is_empty() and anchor.position.distance_to(platform.node.global_transform*platform.centre) < 0.00001)
		t.observations.moving_audio = {"played_point":voice.point,"current_anchor":anchor.get("position"),"source":platform.node.global_transform*platform.centre}
	var later: Dictionary = resolved.duplicate(true)
	for id in ["00304","00303"]: motion(later,id).duration = 10.0
	write_secrets(t,later,true); t.host.controller.mods.rescan()
	t.check("live publication remains locked after loose-file edits",duration,platform.motion_definition.duration)
	t.check("DATA retains the locked effective winner",duration,motion(a.registry.query(Data.DOMAIN,"layouts","privateers-hold").record.value,"00304").duration)
	loose_edits(t)
	await t.frames(ceili(duration*60.0)+30)
	t.check("custom timing still completes actual source travel",true,platform.open and loc.chains.is_empty())
	t.check("custom composed motion carries real rider",true,t.shell.placement.snapshot().position.y > 32.5)
	await t.labelled_capture("lift-mod-upper","Resolved package and loose overrides on actual PH lift")
