extends RefCounted
## Runtime-only CHAR authority. Providers validate detached candidates; no live actor
## or reward interface is available here. Navigation belongs to the UI consumer.
const SCHEMA = "creation-draft-v1"
const Values = preload("res://scripts/char/creation_values.gd")
const SECTIONS = Values.SECTIONS
const SUMMARY_EDITORS = ["name","face","attributes","skills","reflexes"]
var _serial := 0
var _submission_serial := 0
var _draft: Dictionary = {}
var _bindings: Dictionary = {}
var _content := -1
var _busy := false
var _captures: Dictionary = {}
var _capture_ids: Dictionary = {}
var _admitted: Dictionary = {}
var _requests: Dictionary = {}
var _retry_serial := 0
var _route: WeakRef
var _options := {}
var _attire := {} # Assigned once per draft/gender, through edits and cancellation.
var _failed := ""

var _preferences: WeakRef

func configure_entry(settings: Dictionary, navigation: RefCounted, preferences: RefCounted = null) -> void:
	_preferences = weakref(preferences) if preferences != null else null
	_route = weakref(navigation)
	_options = {"mode":"live-ranked-v1" if settings.get("creation/live_advancement",false) else "vanilla-ranked-v1",
		"item_lights":settings.get("creation/item_lights",false)}

# Cached Overview previews are revocable until admission. Retry keeps the seal.
func _start_choice() -> Variant:
	if _preferences == null: return true
	var owner: RefCounted = _preferences.get_ref()
	return owner.effective.get("creation/start_in_dungeon",true) if owner != null else null

func _release_submission() -> void:
	_captures.clear()
	_capture_ids.clear()
	_admitted.clear()
	_requests.clear()
	_failed = ""

## CORE consumes only the active owner's exact request, including the route,
## revision and all final proofs. A detached dictionary alone confers no authority.
func authentic(intent: Dictionary, definitions: RefCounted) -> bool:
	if not _failed.is_empty() or _route == null or _route.get_ref() == null or _draft.is_empty() or definitions == null or definitions.content_ticket() != _content: return false
	var navigation: RefCounted = _route.get_ref()
	if navigation.owner != self: return false
	var id: String = _admitted.get(_draft.id,"")
	if id.is_empty() or not same_value(_requests.get(id),intent): return false
	var capture_value: Dictionary = intent.selection.creation
	if not same_value(capture_value,_captures.get(_capture_ids.get(id,""))) or capture_value.draft.revision != _draft.revision: return false
	if not same_value(capture_value.draft.selections,_draft.selections) or not same_value(capture_value.draft.retained,_draft.retained): return false
	var flow: Dictionary = definitions.query("char.creation","flows","stock")
	if not flow.ok or not same_value(external_value(flow.record),capture_value.route.source): return false
	var active_route := false
	for path in flow.record.value.routes:
		if path.class_method == _draft.selections.class_method and path.biography_method == _draft.selections.biography_method and path.steps == capture_value.route.steps: active_route = true
	if not active_route or not navigation.completed(capture_value.route.steps,capture_value.required) or not capture_value.has("start"): return false
	var inputs: Object = _bindings.name.validate.get_object()
	if inputs == null or inputs.get_script() != preload("res://scripts/char/creation_identity_inputs.gd") or inputs.definitions != definitions: return false
	var providers: Dictionary = inputs.bindings()
	for section in capture_value.required:
		if _bindings[section] != providers.get(section) or capture_value.draft.validated[section].provider != providers[section].id: return false
	return true

func settle(attempt: String, kind: String) -> void:
	var id: String = _admitted.get(_draft.get("id",""),"")
	if _requests.get(id,{}).get("id") != attempt: return
	if kind == "Failed": _failed = attempt
	else: _release_submission()

var _assigned_questions: Array = []
var _question_generation: Dictionary = {}
var questionnaire_material: Callable # Trusted deterministic fixture seam; OS entropy normally.
var _preview_operation: Dictionary = {}

func formula_operation_current(operation: Dictionary) -> bool:
	return not _preview_operation.is_empty() and same_value(operation,_preview_operation) and current(operation.get("token",{}))

func attribute_preview(core: SessionLifecycle, expected: Dictionary, values: Dictionary, multiplier: Dictionary, reward: Dictionary = {}) -> Dictionary:
	if not current(expected) or not _preview_operation.is_empty() or core.formulas == null: return failure("preview","Current published formula context required.")
	var formula = preload("res://scripts/rule/actor_formulas.gd")
	if values.size() != 8 or multiplier.size() != 2 or not formula.integer(multiplier.get("numerator"),0,1000000) or not formula.integer(multiplier.get("denominator"),1,1000000): return failure("preview","Complete attribute and class magery context required.")
	for id in preload("res://scripts/data/actor_baseline.gd").ATTRIBUTES:
		if not formula.integer(values.get(id),0,1000000): return failure("preview","Exact supported attributes required.")
	if not reward.is_empty() and (not formula.integer(reward.get("hp_offset"),-10000,10000) or not formula.integer(reward.get("endurance_divisor"),1,10000)): return failure("preview","Invalid growth parameters.")
	_preview_operation = {"token":expected.duplicate(true),"kind":"creation-derived-preview-v1"}
	var result := {}
	for pair in [["damage","strength"],["capacity","strength"],["magicka","intelligence"],["resistance","willpower"],["agility","agility"],["growth","endurance"],["healing","endurance"]]:
		var checked: Dictionary = core.formulas.invoke("char."+pair[0],{"value":values[pair[1]],"numerator":1 if pair[0] == "growth" else multiplier.numerator,"denominator":1 if pair[0] == "growth" else multiplier.denominator},core,self,"",_preview_operation)
		if not checked.ok: _preview_operation.clear(); return checked
		if pair[0] == "growth" and not reward.is_empty():
			checked.value = preload("res://scripts/rule/progression.gd").growth_modifier(values.endurance,reward,checked)
		result[pair[0]] = checked.value
	_preview_operation.clear()
	return {"ok":true,"values":result,"scope":"Attribute-derived preview with class magery; excludes later racial, biography and runtime effects."}

func bind(content: int, bindings: Dictionary) -> Dictionary:
	if not _draft.is_empty() or _busy or content < 0: return failure("binding", "Bind providers before opening a draft.")
	var checked := {}
	for section in bindings:
		var binding: Variant = bindings[section]
		if section not in SECTIONS or not binding is Dictionary or binding.size() != 2 or not binding.get("id") is String or binding.id.is_empty() or not binding.get("validate") is Callable or not binding.validate.is_valid(): return failure("binding", "A section requires its actual named validation provider.")
		checked[section] = binding.duplicate()
	_bindings = checked
	_content = content
	return {"ok":true}

func start() -> Dictionary:
	if _busy or _content < 0: return failure("busy", "Creation providers are not bound.")
	discard()
	_serial += 1
	_draft = {"schema":SCHEMA,"id":"creation-%d" % _serial,"revision":1,"content":_content,"selections":{},"validated":{},"retained":{},"invalidated":[]}
	return projection()

func discard() -> void:
	# May run reentrantly from a provider. Its returned work is rejected afterward.
	_draft.clear()
	_assigned_questions.clear()
	_question_generation.clear()
	_attire.clear()
	_release_submission()

func _forget_unsubmitted() -> void:
	for key: String in _captures.keys():
		if _admitted.get(_captures[key].draft.id) != _captures[key].id:
			_capture_ids.erase(_captures[key].id)
			_captures.erase(key)

func projection() -> Dictionary:
	return _draft.duplicate(true)

func token() -> Dictionary:
	return {} if _draft.is_empty() else {"id":_draft.id,"revision":_draft.revision,"content":_content}

func current(expected: Dictionary) -> bool:
	return not expected.is_empty() and same_value(expected,token())

static func failure(kind: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

static func plain(value: Variant, depth := 0) -> bool:
	return Values.plain(value,depth)

static func external_value(value: Variant) -> Variant:
	# CORE raw intents use String keys. Canonicalize GDScript's StringName dot
	# keys without a lossy JSON roundtrip that would turn integer facts to floats.
	if value is Dictionary:
		var result := {}
		for key in value: result[str(key)] = external_value(value[key])
		return result
	if value is Array:
		var result: Array = []
		for child in value: result.append(external_value(child))
		return result
	return value

static func same_value(left: Variant, right: Variant) -> bool:
	if typeof(left) != typeof(right): return false
	if left is Dictionary:
		if left.size() != right.size(): return false
		for key in left:
			if not right.has(key) or not same_value(left[key],right[key]): return false
		return true
	if left is Array:
		if left.size() != right.size(): return false
		for index in left.size():
			if not same_value(left[index],right[index]): return false
		return true
	return left == right

func validate(section: String, expected: Dictionary, value: Variant) -> Dictionary:
	if not current(expected): return failure("stale", "This creation view has retired.")
	if _busy: return failure("busy", "A creation provider is resolving this draft.")
	if not _bindings.has(section): return failure("unavailable", "Required creation validation is unavailable for " + section + ".")
	if not plain(value): return failure("invalid", "Creation input requires bounded exact value data.")
	_busy = true
	var candidate := projection()
	candidate.selections[section] = value.duplicate(true) if value is Dictionary or value is Array else value
	var checked: Variant = _bindings[section].validate.call({"schema":"creation-validation-v1","section":section,"draft":candidate,"retained":candidate.retained.duplicate(true),"assigned_questions":_assigned_questions.duplicate(),"question_generation":_question_generation.duplicate(true)})
	_busy = false
	if not current(expected): return failure("stale", "Creation changed during provider validation.")
	if not checked is Dictionary or not plain(checked) or typeof(checked.get("ok")) != TYPE_BOOL: return failure("provider", "Creation provider returned an invalid result.")
	if not checked.ok: return checked.duplicate(true)
	# Provider must explicitly return final facts, retained outcomes and dependent
	# invalidation. No generic UI flag can confer semantic readiness.
	if checked.size() != 7 or not checked.has("value") or not checked.get("retained") is Dictionary or not checked.get("invalidate") is Array or not checked.get("provenance") is Dictionary or checked.provenance.is_empty() or typeof(checked.get("semantic_ready")) != TYPE_BOOL or not checked.get("errors") is Array: return failure("provider", "Incomplete creation provider receipt.")
	for dependent in checked.invalidate:
		if dependent not in SECTIONS or dependent == section: return failure("provider", "Unsupported dependent invalidation.")
	return checked.duplicate(true)

func generate_questionnaire(expected: Dictionary) -> Dictionary:
	if not current(expected) or _busy: return failure("stale","Creation generation context retired.")
	if _draft.selections.get("class_method") != "questionnaire": return failure("route","Choose the questionnaire route first.")
	if _assigned_questions.is_empty():
		# Operation-local progression source; never acquire/reseed a gameplay session
		# source during pre-session creation. Same reviewed PCG/derivation/mapping.
		var seeds = preload("res://scripts/rule/seed_derivation.gd")
		_busy = true
		var supplied: Variant = seeds.material_from_os() if questionnaire_material.is_null() else questionnaire_material.call()
		_busy = false
		if not current(expected): return failure("stale","Creation retired during entropy acquisition.")
		if not supplied is Dictionary or not supplied.get("ok",false) or not seeds.validate_material(supplied.get("material")).ok: return failure("random","Questionnaire initialization material unavailable. Choose direct selection.")
		var derived: Dictionary = seeds.derive(supplied.material,"progression")
		if not derived.ok: return failure("random","Questionnaire random source unavailable. Choose direct selection.")
		var source: RefCounted = derived.source
		var questions: Array = []
		for index in 10:
			var draw: Dictionary = source.bounded(40)
			if not draw.ok: return failure("random","Questionnaire draw failed. Choose direct selection.")
			var number: int = draw.value
			while ("question-%02d" % number) in questions: number = (number+1)%40
			questions.append("question-%02d" % number)
		_assigned_questions = questions
		_question_generation = {"algorithm":"pcg32-xsh-rr-v1","derivation":"rpg-rng-v1/progression/independent-creation-operation","sampling":"dfu-collision-advance-v1/user-approved-2026-11-26","logical_draws":source.logical_count,"raw_draws":source.raw_count,"material_sha256":preload("res://scripts/data/actor_input_formats.gd").sha256(supplied.material)}
	var previous: Dictionary = _draft.retained.get("questionnaire",{})
	return edit("questionnaire",expected,{"questions":_assigned_questions.duplicate(),"answers":previous.get("answers",{}).duplicate(true)})

func edit(section: String, expected: Dictionary, value: Variant, record_name_outcome := false) -> Dictionary:
	if not current(expected): return failure("stale", "This creation view has retired.")
	if _admitted.has(_draft.id): return failure("submitted","The submitted character cannot change during entry. Restart to make changes.")
	if section not in SECTIONS: return failure("invalid", "Unknown creation section.")
	if record_name_outcome and section != "name": return failure("invalid","Only a deliberate name suggestion can record an equal-text outcome.")
	if not plain(value): return failure("invalid","Creation input requires bounded exact value data.")
	if not record_name_outcome and _draft.selections.has(section) and same_value(_draft.selections[section],value): return {"ok":true,"kind":"unchanged","token":token()}
	var checked := validate(section,expected,value)
	if not checked.ok: return checked
	if _draft.revision >= 1000000000: return failure("overflow", "Creation revision exhausted; restart required.")
	var candidate := projection()
	for dependent in checked.invalidate:
		candidate.selections.erase(dependent)
		candidate.validated.erase(dependent)
	# Retained outcomes are keyed and owned by the bound section. Excluding an
	# answer does not erase its generated result; only discard clears this cache.
	candidate.retained[section] = checked.retained.duplicate(true)
	candidate.selections[section] = checked.value
	candidate.validated[section] = {"provider":_bindings[section].id,"semantic_ready":checked.semantic_ready,"provenance":checked.provenance,"errors":checked.errors}
	candidate.invalidated = checked.invalidate.duplicate()
	candidate.revision += 1
	_forget_unsubmitted()
	_draft = candidate
	return {"ok":true,"kind":"changed","token":token(),"invalidated":checked.invalidate.duplicate()}

func section_status(section: String) -> Dictionary:
	if _draft.is_empty(): return failure("stale", "Creation draft unavailable.")
	if not _draft.selections.has(section): return failure("incomplete", "Complete " + section + ".")
	var checked := validate(section,token(),_draft.selections[section])
	if not checked.ok: return checked
	if checked.value != _draft.selections[section] or checked.retained != _draft.retained.get(section,{}): return failure("provider", "Validation attempted to change retained creation facts.")
	if not checked.errors.is_empty(): return failure("incomplete", str(checked.errors))
	return {"ok":true,"semantic_ready":checked.semantic_ready,"validation":{"provider":_bindings[section].id,"semantic_ready":checked.semantic_ready,"provenance":checked.provenance,"errors":checked.errors}}

func capture(expected: Dictionary, required: Array, route_receipt: Dictionary) -> Dictionary:
	if not current(expected): return failure("stale", "Creation draft changed before confirmation.")
	if _busy: return failure("busy", "Creation provider is resolving this draft.")
	if not plain(route_receipt) or route_receipt.get("schema") != "creation-route-receipt-v1": return failure("route", "Validated UI route receipt required.")
	# UI proves traversal; it cannot choose which CHAR facts count as complete.
	# Derive the required sections independently from the admitted branch facts.
	var class_method: Variant = _draft.selections.get("class_method")
	var biography_method: Variant = _draft.selections.get("biography_method")
	if class_method not in ["list","questionnaire","custom"] or biography_method not in ["manual","automatic"]: return failure("incomplete","Choose valid creation branches before confirmation.")
	var complete: Array = ["race","gender","class_method","biography_method","biography","name","face","attributes","skills","reflexes"]
	complete.append("custom" if class_method == "custom" else "class")
	if class_method == "questionnaire": complete.append("questionnaire")
	if required.size() != complete.size(): return failure("route","UI route omits required CHAR facts.")
	var seen := {}
	for section in required:
		if not section is String or section not in complete or seen.has(section): return failure("route","UI route duplicates or bypasses a required CHAR section.")
		seen[section] = true
	var errors := {}
	var current_validations := {}
	for section in required:
		if section not in SECTIONS: return failure("invalid", "Unsupported required creation section.")
		var checked := section_status(section)
		if checked.ok: current_validations[section] = checked.validation.duplicate(true)
		if not checked.ok or not checked.get("semantic_ready",false): errors[section] = checked.get("reason","Required real creation semantics are unavailable.")
		if not current(expected): return failure("stale", "Creation changed during final validation.")
	if not errors.is_empty(): return {"ok":false,"kind":"incomplete","reason":"Creation is incomplete.","sections":errors}
	var key := "%s/%d" % [_draft.id,_draft.revision]
	var inside: Variant = true
	if not _admitted.has(_draft.id):
		inside = _start_choice()
		if not inside is bool: return failure("settings","Check the starting location in Settings / Setup.")
		if _captures.has(key) and _captures[key].get("start",{}).get("in_dungeon",inside) != inside:
			_release_submission()
	if not _captures.has(key):
		_submission_serial += 1
		var captured_draft := projection()
		captured_draft.validated = current_validations
		_captures[key] = external_value({"schema":"creation-submission-v1","id":"creation-submit-%d" % _submission_serial,"draft":captured_draft,"required":required.duplicate(),"route":route_receipt.duplicate(true)})
		if _route != null and _bindings.name.validate.get_object().get_script() == preload("res://scripts/char/creation_identity_inputs.gd"):
			var inputs: RefCounted = _bindings.name.validate.get_object()
			var gender: String = _draft.selections.gender
			if not _attire.has(gender):
				var attire: Dictionary = preload("res://scripts/item/starting_inventory.gd").attire(inputs,gender)
				if not attire.ok:
					_captures.erase(key)
					return attire
				_attire[gender] = attire.selection
			_captures[key]["start"] = external_value(_options.merged(_attire[gender]).merged({"in_dungeon":inside}))
		_capture_ids[_captures[key].id] = key
	elif not same_value(_captures[key].draft.validated,external_value(current_validations)):
		return failure("identity","The validated character has changed. Recheck the overview.")
	elif not same_value(_captures[key].required,required) or not same_value(_captures[key].route,route_receipt):
		return failure("identity", "Changed route under an existing submission identity.")
	return {"ok":true,"capture":_captures[key].duplicate(true)}

func submit(core: RefCounted, capture_value: Dictionary) -> Dictionary:
	if not plain(capture_value) or not capture_value.get("id") is String or not _capture_ids.has(capture_value.id) or not same_value(_captures[_capture_ids[capture_value.id]],capture_value): return failure("identity", "Unknown or modified immutable creation submission.")
	if _draft.is_empty() or capture_value.draft.revision != _draft.revision: return failure("stale","The creation revision has retired.")
	if not _failed.is_empty(): return failure("retry","Use Retry Begin Game to submit the same character.")
	var draft_id: String = capture_value.draft.id
	if _admitted.has(draft_id) and _admitted[draft_id] != capture_value.id: return failure("submitted","This draft already has an immutable submitted intent.")
	if not _admitted.has(draft_id) and (_draft.is_empty() or _draft.id != draft_id): return failure("stale","The creation draft has retired.")
	# CORE retains this exact request and owns busy, consent, cancellation, failure
	# and once-only admission. No actor/grant initialization is done by this owner.
	if not _admitted.has(draft_id) and capture_value.has("start") and not same_value(capture_value.start.get("in_dungeon"),_start_choice()):
		return failure("settings","Starting location changed. Recheck the overview.")
	if not _requests.has(capture_value.id): _requests[capture_value.id] = {"id":capture_value.id,"mode":"new","origin":core.snapshot().session,"selection":{"creation":capture_value.duplicate(true)}}
	# Seal before invoking CORE: reentrant requests cannot switch the capture.
	_admitted[draft_id] = capture_value.id
	return _request(core,_requests[capture_value.id])

func _request(core: RefCounted, request: Dictionary) -> Dictionary:
	var result: Dictionary = core.request(request.duplicate(true))
	# Immediate refusal never reached an operation. Synchronous delivery may
	# already have released everything through settle().
	if result.get("kind") == "Failed": settle(request.id,"Failed")
	elif result.get("kind") not in ["pending","Succeeded","Cancelled"]:
		_requests.clear()
		_admitted.clear()
	return result

func retry(core: RefCounted, capture_value: Dictionary) -> Dictionary:
	if _admitted.get(capture_value.get("draft",{}).get("id","")) != capture_value.get("id") or not _requests.has(capture_value.id): return failure("identity","Retained submitted creation required for retry.")
	var original: Dictionary = _requests[capture_value.id]
	if not plain(capture_value) or not same_value(original.selection.creation,capture_value): return failure("identity","Captured retry input changed.")
	if core.busy(): return failure("busy","Another CORE operation is active.")
	if original.id != _failed: return failure("retry","Only a failed entry can be retried.")
	if _route != null:
		var nav: RefCounted = _route.get_ref()
		if nav == null: return failure("stale","Creation has ended.")
		var checked: Dictionary = nav.capture(nav.context())
		if not checked.ok or not same_value(checked.capture,capture_value): return failure("stale","Recheck the submitted character or restart.")
	if core.snapshot().session != original.origin: return failure("stale","Original replacement scope retired.")
	_retry_serial += 1
	var request := original.duplicate(true)
	request.id = capture_value.id+"/retry-%d" % _retry_serial
	_requests[capture_value.id] = request
	_failed = ""
	var result := _request(core,request)
	if result.get("kind") not in ["Failed","pending","Succeeded","Cancelled"] and not _draft.is_empty():
		# A refusal before admission leaves the prior failed attempt retryable.
		_admitted[capture_value.draft.id] = capture_value.id
		_requests[capture_value.id] = original
		_failed = original.id
	return result

func dispose() -> void:
	discard()
	_bindings.clear()
	_route = null
	_preferences = null
	_options.clear()
	_content = -1
