extends RefCounted
## Isolated owner boundaries, run after the real replacements. No publication.
const Reconstruction = preload("res://scripts/save/reconstruction.gd")
const Links = preload("res://scripts/quest/native_links.gd")
const Checks = preload("res://scripts/quest/native_checks.gd")
const Restore = preload("res://scripts/quest/native_restore.gd")
const Pass = preload("res://scripts/quest/task_pass.gd")

static func run(h,course: Dictionary) -> void:
	var c = h.core
	var a := {"scope":"item","kind":"stack","id":"1"}
	var b := {"scope":"item","kind":"item","id":"1"}
	for bad in [[a],[a,b,a],[b,b],[a,b.merged({"scope":"foreign"},true)],[a,b.merged({"kind":"container"},true)]]:
		var seen := {}
		var result := Reconstruction.register_batch("base/item",[a,b],bad,seen)
		h.check("atomic registration "+str(bad),true,not result.ok and seen.is_empty())
	var seen := {}
	h.check("unique even across batches",true,Reconstruction.register_batch("base/item",[a,b],[b,a],seen).ok and Reconstruction.register_batch("base/item",[b],[b],seen).kind=="duplicate_registration")
	var s: Dictionary = course.decoded.payloads["base/quest"].state
	var id: Dictionary = s.items.escrow.values()[0].record.id
	var counters: Dictionary = course.decoded.payloads["base/item"].counters
	_handin(h,c.items.persistence,id,counters)
	_child(h)
	_cleanup(h)
	_growth(h,c.quests._instances[1].definition)

static func _handin(h,owner: RefCounted,id: Dictionary,counters: Dictionary) -> void:
	# Historical selection and the actual transferred unit are separate.
	var call := {"id":"@quest:deliver","args":[{"value":"parcel"}]}
	var task := {"id":"return","interaction":{"person":"clerk"},"commands":[call]}
	var model := {"resources":{"parcel":{"bound":{"quantity":1}}}}
	var pick := {"units":[{"id":id,"quantity":1}],"picks":[{"index":0,"quantity":1}]}
	var v := {"instance":1,"actors":{"clerk":"placed-5"},"tasks":{"return":{"claim":{"selection":pick}}},"delivered":{}}
	var key := "quest-1/return/1/0"
	var op := {"command":call.id,"args":call.args,"id":key,"actor":"placed-5","resource":model.resources.parcel,"selection":pick,"instance":1}
	var receipt := {"role":"parcel","quantity":1,"instance":1,"units":pick.units.duplicate(true),"destination":op.actor}
	var items := {"handins":{key:{"op":op,"result":{"receipt":receipt,"kind":"committed","id":key}}}}
	h.check("lost answer after transfer",true,Links._handin(owner,counters,model,items,key,v,task,0,null))
	v.delivered.parcel = 1
	h.check("acknowledged transfer",true,Links._handin(owner,counters,model,items,key,v,task,0,receipt))
	receipt.units[0].id.number = "1"
	h.check("wrong transferred unit",false,Links._handin(owner,counters,model,items,key,v,task,0,receipt))

static func _child(h) -> void:
	var key := "quest-1/start/1/0"
	var args := [{"value":"child"}]
	var model := {"tasks":[{"id":"start","commands":[{"id":"@quest:link","args":args}]}]}
	var edge := {"order":2,"child":0,"mode":"@quest:link","target":"child","result":"","args":args}
	var v := {"instance":1,"tasks":{"start":{"run":1}},"links":{key:edge}}
	h.check("child qualified",true,Links._child_call(v,model,key,edge) and not Links._child_call(v,model,"quest-1/start/1/1",edge))
	var links := {}
	var parents := {}
	Restore.index_children(v,links,parents)
	h.check("pending child",true,links.get(2)=={"parent":1,"operation":key} and parents.is_empty())
	links.clear()
	edge.child = 3
	Restore.index_children(v,links,parents)
	h.check("assigned child",true,parents.get(3)=={"parent":1,"operation":key} and links.is_empty())

static func _cleanup(h) -> void:
	var definition := {"model":{"cleanup":["site","item"]},"spans":{"cleanup:item":{"line":33}}}
	var fault := {"operation":"cleanup-1/1","kind":"uncertain","owner":"item","step":1,"phase":"cleanup","episode":3,"revision":2,"delivered":false,"span":{"line":33}}
	h.check("cleanup suffix",true,Checks.cleanup_step(definition,1,fault))
	fault.owner = "site"
	h.check("wrong cleanup owner",false,Checks.cleanup_step(definition,1,fault))

static func _growth(h,definition: Dictionary) -> void:
	var rows := []
	for group in ["tasks","actors","claims"]:
		for count in [4,32,128]:
			var records := []
			var ids := []
			for i in count:
				var id := str(i+1)
				ids.append(id)
				records.append({"scope":"review","kind":group,"id":id})
			var start := Time.get_ticks_usec()
			var comparisons := 0
			for id in ids:
				for row in records:
					comparisons += 1
					if id==row.id: break
			var indexed := Time.get_ticks_usec()
			var memory := OS.get_static_memory_usage()
			var keys := {}
			var result := Reconstruction.register_batch(group,records,records,keys)
			for row in records:
				if not keys.has(Reconstruction._identity(group,row)): result.ok = false
			var sample := {"axis":group,"n":count,"scans":comparisons,"scan_us":indexed-start,"build_and_link_us":Time.get_ticks_usec()-indexed,"bytes":OS.get_static_memory_usage()-memory,"lookups":count}
			keys.clear()
			h.check(group+" scoped resolution "+str(count),true,result.ok and comparisons==count*(count+1)/2 and keys.is_empty())
			if group=="tasks":
				var model := {"resources":{},"tasks":[]}
				for id in ids: model.tasks.append({"id":id,"mode":"monitor"})
				start = Time.get_ticks_usec()
				var q := Pass.new({"id":definition.id,"model":model},{"giver":"","faction":0},1,0)
				sample.task_build_us = Time.get_ticks_usec()-start
				h.check("task cursor index "+str(count),true,q.wake.size()==count and q._index.size()==count)
			rows.append(sample)
	h.observations.resolution = rows
