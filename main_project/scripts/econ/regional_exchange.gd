extends RefCounted
## ECON owns a single completed publication and, only during delivery,
## one partial day. FACT supplies committed political inputs.
const Clock = preload("res://scripts/time/calendar.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Market = preload("res://scripts/econ/market.gd")
var parameters := Market.DEFAULT
var provider: RefCounted
var policy := ""
var day := -1
var next_ms := Clock.MAX
var values := {}
var bands := {}
var pending := {}
var revision := 0

static func band(value: int, p := Market.DEFAULT) -> String:
	return "low" if value<p.low else "high" if value>p.high else "normal"

func publish(index: int, prices: Dictionary) -> void:
	values = prices
	bands = {}
	for area in values: bands[area] = band(values[area],parameters)
	day = index
	next_ms = (day+1)*Clock.DAY if day<Clock.MAX/Clock.DAY else Clock.MAX
	revision += 1

static func valid(data: Variant, ids: Array, factory: Script, p := Market.DEFAULT) -> bool:
	if not data is Dictionary: return false
	if factory==null: return data.is_empty()
	if not factory.get_script_constant_map().get("POLICY") is String or factory.POLICY.is_empty(): return false
	if data.size()!=3 or data.get("policy")!=factory.POLICY or not N.integer(data.get("day"),0,Clock.MAX/Clock.DAY): return false
	if not data.get("values") is Dictionary or data.values.size()!=ids.size(): return false
	for id in ids:
		if not N.integer(data.values.get(id),p.floor,p.ceiling): return false
	return true

func bind(factory: Script, scope: String, now: int, ids: Array, saved: Dictionary, restoring: bool, c = null, p := Market.DEFAULT) -> bool:
	if factory==null: return saved.is_empty()
	if ids.is_empty() or not factory.get_script_constant_map().get("POLICY") is String: return false
	policy = factory.POLICY
	provider = factory.new()
	if provider is Market:
		if c==null: return false
		parameters = p
		provider.configure(c,self,scope,p)
	for method in ["initial","assign","outcome","release","released"]:
		if not provider.has_method(method): return false
	var data := saved
	if not restoring:
		data = {"policy":policy,"day":now/Clock.DAY,"values":provider.initial(scope,now,ids.duplicate())}
	if not valid(data,ids,factory,parameters) or data.day!=now/Clock.DAY: return false
	var prices := {}
	for area in ids: prices[area] = int(data.values[area])
	publish(int(data.day),prices)
	return true

func capture() -> Dictionary:
	if provider==null: return {}
	return {"policy":policy,"day":day,"values":values.duplicate()}

func view(area: String, now: int, settled: bool) -> Dictionary:
	if provider==null: return {"kind":"not_installed","ready":false}
	return {"kind":"published","ready":settled and pending.is_empty() and day==now/Clock.DAY,
		"policy":policy,"day":day,"band":bands[area],"value":values[area]}

func current(instant: int) -> bool:
	return provider==null or pending.is_empty() and next_ms==instant

func cursor() -> int:
	return pending.get("cursor",0)

# A bounded slice. Keep each uncertain request until the owner confirms its
# outcome. The ready publication remains untouched through the last release.
func apply(packet: Dictionary, politics: RefCounted) -> bool:
	if provider==null or packet.timestamp!=next_ms: return false
	# Cadence counts whole calendar days from the epoch. Intervening
	# boundaries still close coherently after politics, with no price roll.
	if (day+1)%int(parameters.days)!=0:
		day += 1
		next_ms = (day+1)*Clock.DAY if day<Clock.MAX/Clock.DAY else Clock.MAX
		revision += 1
		return true
	if provider is Market and not provider.begin_slice(packet): return false
	var result := _slice(packet,politics)
	if provider is Market: provider.end_slice()
	return result

func _slice(packet: Dictionary, politics: RefCounted) -> bool:
	var regional: Dictionary = politics.rules.regional
	if pending.is_empty():
		var inputs := []
		for area in regional.ids:
			var id: String = regional.areas[area].province
			inputs.append({"region":area,"province":id,"power":politics.power[id],"previous":values[area]})
		pending = {"inputs":inputs,"index":0,"prices":{},"base":{"session":packet.session,"at":next_ms,
			"policy":policy,"signature":politics.rules.signature,"revision":politics.revision,
			"merchant":regional.roles.merchant,"merchant_power":politics.power[regional.roles.merchant]}}
	for i in 16:
		if not pending.has("request"):
			pending.request = pending.base.merged(pending.inputs[pending.index])
			# The formula operation contract requires String keys. Dot
			# assignment of a new field would create a StringName here.
			pending.request["index"] = pending.index
			pending.phase = "assign"
		if not _deliver(): return false
		pending.index += 1
		pending.erase("request")
		if pending.index==pending.inputs.size():
			publish(day+1,pending.prices)
			pending = {}
			return true
	pending.cursor = pending.index
	return true

func _deliver() -> bool:
	var req: Dictionary = pending.request
	if pending.phase=="uncertain":
		var known: Variant = provider.outcome(req.duplicate())
		if known=={"request":req,"kind":"unassigned"}:
			pending.phase = "assign"
		elif not _accept(known): return false
	if pending.phase=="assign":
		pending.phase = "uncertain"
		if not _accept(provider.assign(req.duplicate())): return false
	if pending.phase=="releasing":
		var known: Variant = provider.released(req.duplicate())
		if known=={"request":req,"kind":"released"}: return true
		if known!={"request":req,"kind":"held"}: return false
	pending.phase = "releasing"
	return provider.release(req.duplicate())=={"request":req,"kind":"released"}

func _accept(answer: Variant) -> bool:
	if not answer is Dictionary or answer.get("request")!=pending.request or answer.get("kind")!="assigned": return false
	if not N.integer(answer.get("value"),parameters.floor,parameters.ceiling): return false
	pending.prices[pending.request.region] = int(answer.value)
	pending.phase = "release"
	return true
