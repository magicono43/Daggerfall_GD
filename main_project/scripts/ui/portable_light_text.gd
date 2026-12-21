extends RefCounted
## DFU's %it is a single typed plain-text insertion. Names stay literal.
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Literal = preload("res://scripts/save/presentation.gd")

static func phrase(definitions: RefCounted, locale: String, key: String, values := {}) -> String:
	var read := Catalog.lookup(definitions,"portable-lights",key,locale)
	return Literal.literal(read.tokens,values) if read.ok else ""

static func depletion(definitions: RefCounted, locale: String, notice: Dictionary) -> String:
	if notice.depleted != "Your %it flickers and dies.":
		return notice.depleted.replace("%it",notice.name)
	return phrase(definitions,locale,"lightDies",{"item":notice.name})

static func describe(definitions: RefCounted, locale: String, bottle: bool, current: int, maximum: int, low: bool) -> String:
	var line := phrase(definitions,locale,"oil" if bottle else "fuel",{"current":str(current),"maximum":str(maximum)})
	if low: line += "  "+phrase(definitions,locale,"warning")
	return line

static func feedback(shell: RefCounted, result: Dictionary, label := "") -> String:
	var values := {}
	var key: String = result.get("kind","")
	match key:
		"lit","doused","empty_light","full":
			key = {"lit":"lightLight","doused":"lightDouse","empty_light":"lightEmpty","full":"lightFull"}[key]
			values.item = result.get("name",label)
		"refuelled":
			values.item = result.name
			if result.remaining > 0:
				key = "partial"
				values.amount = str(result.amount)
				values.remaining = str(result.remaining)
			elif result.retained:
				key = "retained"
				values.amount = str(result.amount)
			elif result.amount < result.capacity:
				key = "amount"
				values.amount = str(result.amount)
			else: key = "lightRefuel"
		"empty_bottle","no_lantern","incompatible_oil","submerged","retrieve_before_use": pass
		"unauthorized","inaccessible","invalid_membership": key = "inaccessible"
		"stale_item","missing_or_retired","stale_ui","stale_session","stale_admission": key = "changed"
		_: key = "unavailable"
	return phrase(shell.core.items.definitions,shell.host.controller.providers.presentation.locale,key,values)
