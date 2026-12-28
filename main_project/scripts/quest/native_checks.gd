extends RefCounted
## Ephemeral read context. Only locked DATA and one candidate. Never use the
## outgoing character, runtime, current TIME, visit or random source as proof.
const Plain = preload("res://scripts/save/bounded_json.gd")
const Execution = preload("res://scripts/quest/reconstruction.gd")
const Words = preload("res://scripts/quest/message_text.gd")
const Pass = preload("res://scripts/quest/task_pass.gd")
const Catalog = preload("res://scripts/quest/definition_catalog.gd")
const Sites = preload("res://scripts/quest/site_bindings.gd")
const Facts = preload("res://scripts/fact/catalog.gd")
const Rewards = preload("res://scripts/quest/native_rewards.gd")
const Geo = preload("res://scripts/data/quest_site_inputs.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
var _registry: RefCounted
var _ticket: int
var _now: int
var definitions := {}
var instances := {}
var once := {}
var used := {}
var queue := {}
var episodes := {}
var character := ""
var geography: RefCounted
var guild_lists := {}

var reservations := {}

func _init(registry: RefCounted, layouts: RefCounted) -> void:
	_registry = registry
	_ticket = registry.content_ticket()
	geography = Geo.new(registry,layouts)

func now() -> int: return _now

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_quest","reason":reason.left(1024)}

static func valid_rng(rng: Dictionary) -> bool:
	if rng.size()!=3 or rng.get("schema")!="pcg32-xsh-rr-v1": return false
	for field in ["state","increment"]:
		if not rng.get(field) is Array or rng[field].size()!=4: return false
		for limb in rng[field]:
			if not limb is int or limb<0 or limb>65535: return false
	return rng.increment[0]%2==1

func validate(s: Dictionary, owner: String, clock: Dictionary, contract: Callable) -> Dictionary:
	character = owner
	if not IDs.valid(clock.get("timestamp"),true) or str(int(clock.timestamp))!=clock.timestamp or int(clock.timestamp)<0: return fail("TIME timestamp.")
	_now = int(clock.timestamp)
	var fields := ["starts","flags","history","cleanup","talk","definitions","rng","rewards","social","standing","items","people","answers"]
	var lists := ["pending","active","outcomes","notices","presentations","foes"]
	var numbers := ["serial","sequence","order","elapsed_ns","episode","economy"]
	if s.size()!=fields.size()+lists.size()+numbers.size(): return fail("Incomplete quest state.")
	for key in fields:
		if not s.get(key) is Dictionary: return fail("Missing "+key)
	for key in lists:
		if not s.get(key) is Array: return fail("Missing "+key)
	for key in numbers:
		if not s.get(key) is int or s[key]<0: return fail("Invalid "+key)
	if not valid_rng(s.rng) or s.serial!=s.active.size()+s.outcomes.size() or s.order<maxi(s.sequence,s.serial) or s.elapsed_ns>=100000000: return fail("Quest allocation, cadence or random continuation.")
	for id in s.definitions:
		var read := Catalog.read(_registry,_ticket,"definition",id)
		if not read.ok: return fail("Missing definition "+id)
		var expected: Dictionary = contract.call(read.value)
		if expected.is_empty() or expected!=s.definitions[id]: return fail("Incompatible definition, command or provider "+id)
		definitions[id] = read.value
	for key in s.flags:
		if not s.flags[key] is bool or not Catalog.read(_registry,_ticket,"story",key).ok: return fail("Story flag "+key)
	if not _starts(s): return fail("Pending quest order, start receipt or dependency.")
	var last := -1
	for o in s.outcomes:
		if not _identity(o,s.serial) or not _outcome(o,last): return fail("Invalid History "+_label(o))
		last = o.timestamp
	for v in s.active:
		if not _identity(v,s.serial) or not _active(v): return fail("Invalid active quest "+_label(v))
	for start in s.starts.values():
		if start.result.kind=="committed" and instances.get(start.result.instance,{}).get("definition")!=start.input.definition: return fail("Missing started quest "+start.input.definition)
	for actor in s.talk:
		var binding: Variant = s.talk[actor]
		if not binding is Dictionary or binding.size()!=4 or not binding.get("instance") is int: return fail("Invalid Talk grant.")
		var source: Dictionary = instances.get(binding.instance,{})
		if not actor is String or actor=="" or actor not in source.get("actors",{}).values() or binding.get("id")!="quest/%d/%s"%[binding.instance,actor]: return fail("Invalid Talk actor.")
		if binding.get("except") not in ["","temporary","hard","both"] or not binding.get("greeting") is String or binding.greeting.length()>512: return fail("Invalid Talk terms.")
	if once!=s.history: return fail("One-time acceptance differs.")
	if not _continuations(s): return fail("Unresolved claim, presentation, episode or cleanup.")
	if used.size()!=definitions.size(): return fail("Orphan definition.")
	return Rewards.validate(s,instances,definitions,character,_now)

static func _label(value: Variant) -> String:
	return str(value.get("definition","?"))+" #"+str(value.get("instance","?")) if value is Dictionary else "record"

func _starts(s: Dictionary) -> bool:
	var last := 0
	for row in s.pending:
		if not row is Dictionary or row.size()!=5 or not row.get("order") is int or not row.get("input") is Dictionary or not row.get("result") is Dictionary or not row.get("origin") is Dictionary: return false
		var i: Dictionary = row.input
		if row.order<=last or row.order>s.order or row.result.get("order")!=row.order or row.result.get("kind") not in ["queued","waiting"]: return false
		if not row.get("depends") is int or (row.depends not in [-1,0] and (not queue.has(row.depends) or row.depends!=i.get("after"))): return false
		if not definitions.has(i.get("definition")) or i.get("character")!=character or i.has("session") or not i.get("origin") is String or not i.get("giver") is String: return false
		if not i.get("sequence") is int or i.sequence<0 or i.sequence>s.sequence or i.get("mode") not in definitions[i.definition].model.starts or not i.get("wait") is bool or not i.get("offer") is Dictionary: return false
		if not i.has("faction") or not i.get("guild",{}) is Dictionary or not i.get("after") is int or i.after<0 or i.after>=row.order or not i.get("prerequisites") is Array: return false
		if i.size()!=11+int(i.has("guild"))+int(i.has("settlement")) or i.origin=="" or row.result!={"ok":true,"order":row.order,"kind":row.result.kind}: return false
		var model: Dictionary = definitions[i.definition].model
		if (i.wait or row.result.kind=="waiting") and model.policy.attachment!="wait": return false
		if row.result.kind=="waiting" and not i.wait: return false
		if not _origin(row.origin,i,model): return false
		if i.sequence:
			var start: Variant = s.starts.get(str(i.sequence))
			if not start is Dictionary or start.get("result")!=row.result or not start.get("input") is Dictionary or start.input.get("definition")!=i.definition: return false
			if not same_start(i,start.input): return false
		used[i.definition] = true
		queue[row.order] = row
		last = row.order
	var orders := {}
	for seq in s.starts:
		var start: Variant = s.starts[seq]
		if not start is Dictionary or not start.get("input") is Dictionary or not start.get("result") is Dictionary: return false
		var i: Dictionary = start.input
		if not i.get("sequence") is int or str(i.sequence)!=seq or not IDs.valid(seq) or int(seq)>s.sequence or i.get("character")!=character or i.has("session"): return false
		var result: Dictionary = start.result
		if not result.get("order") is int or result.order<1 or result.order>s.order or not result.get("ok") is bool: return false
		if start.size()!=2 or orders.has(result.order) or (queue.has(result.order) and result.get("kind") not in ["queued","waiting"]): return false
		orders[result.order] = true
		if not result.get("kind") is String or not definitions.has(i.get("definition")): return false
		used[i.definition] = true
		if result.kind in ["queued","waiting"]:
			if not result.ok or queue.get(result.order,{}).get("result")!=result or queue[result.order].input.sequence!=i.sequence: return false
		elif result.kind=="committed":
			if result.size()!=4 or not result.ok or not result.get("instance") is int or result.instance<1 or result.instance>s.serial: return false
		elif result.size()!=3 or result.ok or result.has("instance"): return false
	return true

func same_start(queued: Dictionary,submitted: Dictionary) -> bool:
	if queued==submitted: return true
	# start() can canonicalize an explicit classic faction. The reply still
	# belongs to the original caller and must match every other input.
	if not submitted.get("faction") is int or submitted.faction<=0 or not queued.faction is String: return false
	var mapping := Facts.read(_registry,_ticket,"alias",submitted.faction)
	return mapping.ok and mapping.id==queued.faction and submitted.merged({"faction":mapping.id},true)==queued

func _identity(v: Variant, limit: int) -> bool:
	if not v is Dictionary or not v.get("instance") is int or v.instance<1 or v.instance>limit or instances.has(v.instance) or not definitions.has(v.get("definition")): return false
	if not v.get("activated") is int or v.activated<0 or v.activated>_now or not v.get("giver") is String: return false
	var f: Variant = v.get("faction")
	if f is String:
		if f!="" and not Facts.read(_registry,_ticket,"exists",f).ok: return false
	elif not f is int or f<0: return false
	if v.has("guild"):
		var b: Variant = v.guild
		if not b is Dictionary or b.get("actor")!=v.giver or b.get("target")!=f or not b.get("provider") is String or not b.get("member") is int or b.member<0 or b.get("set") not in ["ordinary","vampire"]: return false
		var guild := Facts.read(_registry,_ticket,"guild",b.provider)
		if not guild.ok or guild.guild!=b.get("guild") or guild.policy.group!=b.get("group") or guild.policy.variant!=b.get("variant"): return false
		if not b.get("hall") is String or not b.get("speaker") is String or not Facts.read(_registry,_ticket,"exists",b.speaker).ok: return false
		if b.group in ["temple","knightly-order"]:
			if Facts.read(_registry,_ticket,"guild",b.hall).get("guild")!=b.guild: return false
		elif b.hall!=b.guild: return false
		var policy: Dictionary = guild.policy.get("offers",{})
		if b.get("substitute")!=policy.get("variant_level",policy.get("level",b.group in ["mages","knightly-order"])): return false
		if not guild_lists.has(b.group):
			var list := Catalog.read(_registry,_ticket,"guild",b.group)
			if not list.ok: return false
			var jobs := {}
			for item in list.value:
				if not jobs.has(item.quest): jobs[item.quest] = []
				jobs[item.quest].append(item.audience)
			guild_lists[b.group] = jobs
		if not guild_lists[b.group].get(v.definition,[]).any(func(a):return preload("res://scripts/quest/list_edits.gd").audience(a,b.member!=0,b.group,b.variant)): return false
		if b.get("target")!=policy.get("target",b.get("hall")) or b.get("standing")!=policy.get("standing",b.guild): return false
	if definitions[v.definition].model.policy.once:
		if once.has(v.definition): return false
		once[v.definition] = true
	used[v.definition] = true
	instances[v.instance] = v
	return true

func _outcome(o: Dictionary, last: int) -> bool:
	var d: Dictionary = definitions[o.definition]
	if not Execution._keys(o,{"instance":0,"definition":"","status":"","timestamp":0,"message":"","title":"","entries":[],"earned":{},"final_entry":{},"summary":"","journal":[],"giver":"","faction":o.faction,"activated":0,"signature":""}.merged({"deadlines":{}} if o.has("deadlines") else {}).merged({"guild":{}} if o.has("guild") else {})): return false
	if o.timestamp<maxi(last,o.activated) or o.timestamp>_now or o.status not in ["success","failure","abandoned"] or o.signature!=Execution.fingerprint(d): return false
	if not Execution.valid_clocks(d.model,o.get("deadlines",{}),o.activated,o.timestamp): return false
	if o.message!=d.model.get("endings",{}).get(o.status,{}).get("message","") or o.entries.size()!=o.journal.size() or o.earned.size()!=o.journal.size(): return false
	var seen := {}
	var at: int = o.activated
	for i in o.journal.size():
		var msg: Variant = o.journal[i]
		if not msg is String or seen.has(msg) or not Words.valid_entry(self,d,o.earned.get(msg),msg,at,o.timestamp,true): return false
		if o.entries[i]!=o.earned[msg].fallback: return false
		seen[msg] = true
		at = o.earned[msg].timestamp
	if o.message=="": return o.final_entry.is_empty() and o.summary==o.title
	return Words.valid_entry(self,d,o.final_entry,o.message,o.timestamp,o.timestamp,true) and o.summary==o.final_entry.fallback

func _active(v: Dictionary) -> bool:
	var d: Dictionary = definitions[v.definition]
	if v.has("guild") and not v.guild is Dictionary: return false
	var q := Pass.new(d,v,v.instance,v.activated)
	if not Execution._keys(v,q.state) or not Execution._keys(v.locals,q.state.locals) or not Execution._keys(v.tasks,q.state.tasks): return false
	if v.terminal or v.resume< -1 or v.resume>=d.model.tasks.size() or not _places(v,d.model): return false
	for i in d.model.tasks.size():
		var t: Dictionary = d.model.tasks[i]
		var cursor: Dictionary = v.tasks[t.id]
		var expected: Dictionary = q.state.tasks[t.id]
		if cursor.has("retry"): expected.retry = ""
		if not Execution._keys(cursor,expected) or cursor.run<0 or cursor.next<0 or cursor.next>t.commands.size(): return false
		if cursor.next>0 and t.mode=="event" and cursor.claim.is_empty(): return false
		if cursor.dropped and (cursor.on or cursor.next!=0 or not cursor.claim.is_empty() or v.resume==i): return false
		if cursor.next>0 and (cursor.run==0 or (v.resume!=i and t.mode!="deadline")): return false
		if cursor.has("retry"):
			if cursor.run<1 or v.fault.get("ordinal")!=cursor.next or cursor.next in cursor.done or v.resume!=i or cursor.retry not in ["uncertain","rejected"] or cursor.next>=t.commands.size() or v.fault.get("kind")!=cursor.retry: return false
			if v.fault.get("command")!=t.commands[cursor.next].id or v.fault.get("operation")!=q.operation_id(t.id,cursor.run,cursor.next): return false
		var n := -1
		for done in cursor.done:
			if not done is int or done<=n or done>=t.commands.size() or t.commands[done].role!="operation" or cursor.run==0: return false
			n = done
		var required := {}
		for index in cursor.next:
			if t.commands[index].id in ["@quest:give","@quest:deliver"] and (index in cursor.done or t.mode=="closing"): required[index] = true
		for receipt in cursor.receipts:
			if not receipt is Dictionary or not receipt.get("value") is Dictionary or not required.erase(receipt.get("ordinal")) or receipt.get("ordinal") not in cursor.done or receipt.ordinal>=cursor.next or receipt.get("id")!=q.operation_id(t.id,cursor.run,receipt.ordinal): return false
		if not required.is_empty() or not _claim(v,t,cursor.claim): return false
	if not v.fault.is_empty():
		if v.fault.get("kind") not in ["rejected","uncertain","resource_unavailable","global_unavailable","inventory_unavailable","climate_unavailable","faction_unavailable","activation_failed","cancel_refused"]: return false
		if v.fault.kind in ["rejected","uncertain"] and (v.resume<0 or v.tasks[d.model.tasks[v.resume].id].get("retry")!=v.fault.kind): return false
		if not _episode(v.instance,v.fault): return false
	return Execution._timing(self,q,v,true)

func _origin(origin: Dictionary,input: Dictionary,model: Dictionary) -> bool:
	var site := false
	var needed := input.has("settlement")
	for spec in model.resources.values():
		if spec.has("destination"): needed = true
		if spec.has("site"):
			site = true
			if spec.site.tiers.any(func(t):return t.scope!="fixed"): needed = true
	if origin.is_empty(): return not needed and (not site or input.giver=="")
	if not origin.get("id") is String or not origin.get("room") is Array or not origin.get("host") is String: return false
	var original: Dictionary = geography.geography(origin.id)
	if original.is_empty() or original.merged({"room":origin.room,"host":origin.host})!=origin: return false
	if input.giver!="": return site and origin.room.size()==5 and origin.room[0]==origin.id and not input.has("settlement")
	return origin.room.is_empty() and origin.host=="" and input.get("settlement")==origin.id and Sites.valid_origin(original,input)

func _places(v: Dictionary, model: Dictionary) -> bool:
	if not v.origin.is_empty():
		if not v.origin.get("id") is String or not v.origin.get("room") is Array or v.origin.room.size() not in [0,5] or not v.origin.get("host") is String: return false
		var original: Dictionary = geography.geography(v.origin.id)
		if original.is_empty() or original.merged({"room":v.origin.room,"host":v.origin.host})!=v.origin: return false
	var count := 0
	var people := 0
	for role in model.resources:
		var spec: Dictionary = model.resources[role]
		if spec.kind=="person":
			people += 1
			if not v.actors.get(role) is String or v.actors[role].is_empty() or (not spec.has("bound") and v.actors[role]!=v.giver): return false
		if not spec.has("site"): continue
		count += 1
		var b: Variant = v.sites.get(role)
		if not b is Dictionary or not b.get("tier") is int or b.tier<0 or b.tier>=spec.site.tiers.size() or not b.get("site") is String or not b.get("links") is Dictionary: return false
		var site: Dictionary = geography.geography(b.site)
		var tier: Dictionary = spec.site.tiers[b.tier]
		if site.is_empty() or not Sites.accepts(tier,site,v.origin) or b.get("pixel")!=site.pixel or b.get("region")!=site.region or b.get("layout")!=spec.site.get("layout",site.id) or b.get("kind")!=spec.site.kind: return false
		if not b.get("room") is Array or (tier.get("issuer",false) and b.room!=v.origin.get("room")): return false
		if not tier.has("resolved") and geography.layouts==null and (spec.site.kind!="settlement" or spec.site.has("layout")): return false
		var options: Array = geography.options(definitions[v.definition],role,b.tier,site,v.origin)
		var used_slots: Array = reservations.get(b.site,[])
		# Compare both sides in the same numeric domain. Integral metre
		# coordinates normalize to JSON integers. Never round a marker.
		var binding: Dictionary = Plain.normalize(b.duplicate(true))
		if not options.any(func(row):
			var candidate: Dictionary = Plain.normalize(row.duplicate(true))
			return Sites.reserve(candidate,used_slots,binding.links).merged({"tier":b.tier})==binding
		): return false
		used_slots.append(binding)
		reservations[b.site] = used_slots
	for key in v.needed:
		if key.count("/")!=1 or v.needed[key]!=true or not v.sites.get(key.get_slice("/",0),{}).get("links",{}).has(key.get_slice("/",1)): return false
	for role in v.restrictions:
		if not v.actors.has(role) or not v.restrictions[role] is Dictionary or v.restrictions[role].is_empty(): return false
	var targets := {}
	for branch in model.get("rewards",{}).values():
		for entry in branch.values():
			if entry.target=="player" or targets.has(entry.target): continue
			var target: Variant = v.reward_targets.get(entry.target)
			if not target is String or not Facts.read(_registry,_ticket,"exists",target).ok: return false
			if entry.target=="issuer" and target!=v.faction: return false
			if entry.target!="issuer" and not entry.target.begins_with("person:") and target!=entry.target: return false
			targets[entry.target] = target
	if targets!=v.get("reward_targets",{}): return false
	return count==v.sites.size() and people==v.actors.size()

static func _claim(v: Dictionary,t: Dictionary,event: Dictionary) -> bool:
	if event.is_empty(): return true
	if t.has("cast_event"): return event.size()==1 and event.get("cast") is String and event.cast.begins_with("cast-") and IDs.valid(event.cast.substr(5))
	if t.has("crossing"): return event.size()==2 and event.get("crossing")==t.crossing and event.get("remaining") is int and event.remaining>0
	if t.has("item_event"): return event.size()==4 and event.get("location") is Array and event.location.size()==3 and event.get("layout") is String and event.get("source")==t.item_event and event.get("id")==v.objects.get(t.item_event.role)
	return t.has("interaction") and event.get("actor")==v.actors.get(t.interaction.person) and event.get("person")==t.interaction.person and event.get("action")==t.interaction.action and event.get("sequence") is int and event.sequence>0 and not event.has("incarnation") and not event.has("access") and not event.has("revision") and not event.has("activation")

func _episode(id: int,f: Dictionary) -> bool:
	if not f.get("episode") is int or f.episode<=0 or not f.get("revision") is int or f.revision<1 or not f.get("delivered") is bool or not f.get("operation") is String or not f.get("kind") is String or episodes.has(id): return false
	episodes[id] = f
	return true

static func cleanup_step(d: Dictionary,id: int,f: Dictionary) -> bool:
	var steps: Array = d.model.get("cleanup",[])
	if f.size()!=9 or f.get("phase")!="cleanup" or f.kind not in ["uncertain","rejected"]: return false
	if f.step<0 or f.step>=steps.size() or f.get("owner")!=steps[f.step] or f.operation!="cleanup-%d/%d"%[id,f.step]: return false
	return f.get("span")==d.spans["cleanup:"+f.owner]

func _continuations(s: Dictionary) -> bool:
	for key in s.cleanup:
		var f: Variant = s.cleanup[key]
		var o: Dictionary = instances.get(int(key),{})
		if str(int(key))!=key or not o.has("status") or not f is Dictionary or not _episode(o.instance,f) or not f.get("step") is int: return false
		if not cleanup_step(definitions[o.definition],o.instance,f): return false
	if not s.rewards.get("faults") is Dictionary: return false
	for id in s.rewards.faults:
		if str(int(id))!=id or not instances.has(int(id)) or not s.rewards.faults[id] is Dictionary or not _episode(int(id),s.rewards.faults[id]): return false
	var notices := []
	for id in episodes:
		if episodes[id].episode>s.episode: return false
		if not episodes[id].delivered: notices.append(id)
	notices.sort_custom(func(a,b):return episodes[a].episode<episodes[b].episode)
	if notices!=s.notices: return false
	var displayed := {}
	var opened := false
	for row in s.presentations:
		if not row is Dictionary or not instances.has(row.get("instance")) or displayed.has(row.instance): return false
		var v: Dictionary = instances[row.instance]
		if v.get("resume",-1)<0 or not v.fault.is_empty(): return false
		var d: Dictionary = definitions[v.definition]
		var task: Dictionary = d.model.tasks[v.resume]
		var cursor: Dictionary = v.tasks[task.id]
		var n: int = cursor.next-1
		if n<0 or n not in cursor.done or row.get("operation")!="quest-%d/%s/%d/%d"%[v.instance,task.id,cursor.run,n]: return false
		var cmd: Dictionary = task.commands[n]
		if cmd.id not in ["@quest:prompt","@quest:promptmulti","@quest:say"] or row.get("command")!=cmd.id or row.get("message")!=str(cmd.args[0].value): return false
		var answer: Dictionary = cmd.args[1].value if cmd.args.size()>1 else {"policy":"locked","branches":{}}
		if row.get("policy")!=answer.policy or row.get("answers")!=answer.branches.keys() or row.get("actor")!=cursor.claim.get("actor",v.giver): return false
		if row.get("status")=="open":
			if opened: return false
			opened = true
		if row.size()!=15 or not row.get("entities") is Dictionary or row.get("status") not in ["open","deferred"] or (row.status=="deferred" and answer.policy!="defer") or not row.get("values") is Dictionary or not row.get("variant") is int: return false
		for field in ["pages","seen","page"]:
			if not row.get(field) is int: return false
		if row.page<0 or row.page>row.seen or row.seen>=row.pages or row.get("completed")!=(row.seen==row.pages-1): return false
		if row.message in d.model.get("once",[]) and v.shown.has(row.message)!=row.completed: return false
		var preview := Words.preview(_registry,d,row.message,row.variant,"en",row.values)
		if not preview.ok or Words.pages(preview.tokens).size()!=row.pages: return false
		for id in answer.branches:
			if not preview.answers.get(id,{}).get("ok",false): return false
		for role in row.entities:
			var entity: Variant = row.entities[role]
			if not entity is Dictionary or not d.model.resources.has(role) or entity.get("kind")!=d.model.resources[role].kind or entity.get("name")!=row.values.get("resource."+role): return false
			if entity.kind=="person" and entity.get("id")!=v.actors.get(role): return false
			if entity.kind=="place":
				var place: Dictionary = v.sites[role]
				if entity.get("id")!=(place.room.slice(0,4) if place.kind=="building" else [place.site,place.layout]): return false
		displayed[row.instance] = true
	# A committed modal command stops at its next ordinal until the answer.
	# Removing that continuation would silently skip a required choice.
	for v in s.active:
		if v.resume<0 or not v.fault.is_empty() or displayed.has(v.instance): continue
		var task: Dictionary = definitions[v.definition].model.tasks[v.resume]
		var cursor: Dictionary = v.tasks[task.id]
		var n: int = cursor.next-1
		if n>=0 and n in cursor.done and task.commands[n].id in ["@quest:prompt","@quest:promptmulti"]: return false
	for field in ["offers","follow","retained","policies","rumors"]:
		if not s.social.get(field) is Dictionary: return false
	if s.social.size()!=6 or not s.social.get("serial") is int or s.social.serial<0: return false
	for id in s.social.policies:
		if str(int(id))!=id or not instances.has(int(id)) or instances[int(id)].has("status") or not s.social.policies[id] is Dictionary: return false
	for id in s.social.follow:
		var row: Variant = s.social.follow[id]
		var outcome: Dictionary = instances.get(int(id),{})
		if str(int(id))!=id or not outcome.has("status") or not row is Dictionary or row.get("actor")!=outcome.giver or not row.get("remaining") is int or row.remaining<1: return false
		if not row.get("until") is int or (row.until and row.until<=_now) or not _retained(outcome,row.get("message")): return false
	for row in s.social.retained.values()+s.social.rumors.values():
		if not row is Dictionary or not instances.has(row.get("instance")) or not _retained(instances[row.instance],row.get("retained")): return false
		if row.has("until") and (not row.until is int or (row.until and row.until<=_now)): return false
	for key in s.social.retained:
		var row: Dictionary = s.social.retained[key]
		var outcome: Dictionary = instances[row.instance]
		if not outcome.has("status") or row.get("id")!=key or row.get("due")!=0 or not row.get("label") is String or not row.get("answer") is String: return false
		if key=="post/"+str(row.instance): continue
		var model: Dictionary = definitions[outcome.definition].model
		var matched := false
		for msg in model.get("clues",{}):
			if row.retained.message not in [msg,Words.Templates.key(outcome.definition,msg)]: continue
			matched = key=="clue/%d/%s"%[row.instance,model.clues[msg].role]
			if matched: break
		if not matched: return false
	for o in s.social.offers.values():
		if not o is Dictionary or not o.get("input") is Dictionary or o.input.get("character")!=character or not definitions.has(o.input.get("definition")) or o.has("claim") or o.has("session"): return false
		if not o.get("id") is int or o.id>=0 or -o.id>s.social.serial or not o.get("until") is int or (o.until and o.until<=_now): return false
		if o.has("ticket") or o.has("visit") or o.has("row") or o.input.has("session") or not o.get("operation") is String or not o.input.get("giver") is String or not o.input.has("faction") or not o.input.get("guild",{}) is Dictionary: return false
		if not _retained(o.input,o.get("message")) or not _retained(o.input,o.get("refusal")): return false
		used[o.input.definition] = true
	return true

func _retained(v: Dictionary,m: Variant) -> bool:
	if not m is Dictionary or not m.get("entities") is Dictionary or m.size()!=6 or m.get("quest")!=v.definition or not m.get("message") is String or not m.get("variant") is int or not m.get("values") is Dictionary or not m.get("earned") is int or m.earned<0 or m.earned>_now: return false
	var d: Dictionary = definitions[v.definition]
	for id in d.model.templates:
		if m.message==id or m.message==Words.Templates.key(v.definition,id):
			return Words.preview(_registry,d,id,m.variant,"en",m.values).ok
	return false

static func links(c: RefCounted,p: Dictionary,s: Dictionary) -> Dictionary:
	return preload("res://scripts/quest/native_links.gd").validate(c,p,s)
