extends SceneTree
## Focused CSV transaction/ownership checks; uses the maintained CSV fixture codec.
const Text = preload("res://tests/text_cases.gd")
const Catalog = preload("res://scripts/data/text_catalog.gd")
var t := Text.new()
class LegacyCsv:
	extends RefCounted
	var delegate := Catalog.new()
	var calls := 0
	func declaration() -> Dictionary: return delegate.declaration()
	func validate_record(id: String, value: Dictionary) -> String: return delegate.validate_record(id,value)
	func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return delegate.patch_record(previous,fields)
	func validate_references(resources: Dictionary) -> Array: return delegate.validate_references(resources)
	func apply_csv(base: Dictionary, bytes: PackedByteArray, source: Dictionary) -> Dictionary:
		calls += 1
		return delegate.apply_csv(base,bytes,source)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var output := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--result="): output = arg.trim_prefix("--result=")
	if output.is_empty(): quit(2); return
	t.sandbox = output.get_base_dir()
	var adapter := Catalog.new()
	var original: Dictionary = t.apply(adapter,{},[t.row("first","en","Base"),t.row("first","zz-Test","Translation"),t.row("untouched","en","Retained")]).resources
	original["other.domain:large"] = {"records":{"kept":{"value":{"nested":[1,2,{"marker":"unchanged"}]}}}}
	var saved: Dictionary = original.duplicate(true)
	var rows := [t.row("first","en","Replacement","replace"),t.row("second","en","New"),t.row("second","zz-Test","Other locale"),t.row("third","en","Other collection","add","en","",false,false,false,"second")]
	var public: Dictionary = t.apply(adapter,original,rows,"mod.csv")
	var owned: Dictionary = adapter._apply_owned_csv(original,t.csv(rows).to_utf8_buffer(),t.source("mod.csv"))
	t.check("both intake paths accept multi-collection/multi-locale file",true,public.ok and owned.ok)
	t.check("owned output equals detached public output including provenance",public,owned)
	t.check("successful intake leaves source unchanged",saved,original)
	t.check("owned untouched domain retains registry ownership",true,is_same(original["other.domain:large"],owned.resources["other.domain:large"]))
	t.check("public untouched domain remains detached",false,is_same(original["other.domain:large"],public.resources["other.domain:large"]))
	owned.resources["text.catalogs:sample"].records.first.value.entries.en.text = "Changed output"
	owned.resources["text.catalogs:sample"].records.untouched.value.entries.en.text = "Changed untouched record in touched collection"
	owned.resources["text.catalogs:sample"].contributors.append({"test":"changed array"})
	public.resources["other.domain:large"].records.kept.value.nested[2].marker = "Changed detached output"
	t.check("nested touched records/provenance and public unrelated result cannot mutate input",saved,original)
	var failures := [
		rows+[t.row("bad","en","Unsupported","delete")],
		rows+[t.row("first","en","Duplicate","replace")],
		rows+[t.row("absent","en","Missing","replace")],
		rows+[t.row("first","fr","Changed classification","add","en","",true)],
		rows+[["malformed"]]]
	for i in failures.size():
		var bytes: PackedByteArray = t.csv(failures[i]).to_utf8_buffer()
		var a: Dictionary = adapter.apply_csv(original,bytes,t.source("bad.csv"))
		var b: Dictionary = adapter._apply_owned_csv(original,bytes,t.source("bad.csv"))
		t.check("late failure rejects whole owned file "+str(i),false,b.ok)
		t.check("failure diagnostics match public path "+str(i),a,b)
		t.check("late failure preserves every input collection "+str(i),saved,original)
	# Public registry authoring entry must also keep its detached-return contract.
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	t.check("text adapter registers",true,registry.register_adapter(adapter,"",[]).ok)
	var applied: Dictionary = registry.apply_contribution(original,t.csv(rows).to_utf8_buffer(),t.source("mod.csv"))
	t.check("public registry uses same complete contribution result",public.resources["text.catalogs:sample"],applied.resources["text.catalogs:sample"])
	applied.resources["other.domain:large"].records.kept.value.nested.clear()
	t.check("public registry return does not share unrelated mutable input",saved,original)
	registry.dispose()
	var legacy := LegacyCsv.new()
	registry = preload("res://scripts/data/definition_registry.gd").new()
	t.check("legacy three-argument CSV adapter registers",true,registry.register_adapter(legacy,"",[]).ok)
	var legacy_result: Dictionary = registry.apply_contribution(original,t.csv(rows).to_utf8_buffer(),t.source("mod.csv"))
	t.check("legacy adapter public dispatch stays active",1,legacy.calls)
	t.check("legacy adapter keeps contribution semantics",applied.resources["text.catalogs:sample"],legacy_result.resources["text.catalogs:sample"])
	registry.dispose()
	var author := preload("res://scripts/data/text_author.gd")
	var encoded: Dictionary = author.encode([{"kind":"text","text":"Leading and trailing spaces "},{"kind":"page_break"},{"kind":"text","text":"After page"},{"kind":"record_end"}],["stable-variant"])
	var authored: Array = t.row("authored","en",encoded.text)
	authored[1] = author.VERSION
	var author_public: Dictionary = t.apply(adapter,original,[authored],"author.csv")
	var author_owned: Dictionary = adapter._apply_owned_csv(original,t.csv([authored]).to_utf8_buffer(),t.source("author.csv"))
	t.check("author codec remains usable",true,author_owned.ok and t.entry(author_owned.resources,"authored").usable)
	t.check("author controls and variant identities match public path",author_public,author_owned)
	var ok: bool = t.checks.all(func(c: Dictionary): return c.expected == c.actual)
	var file := FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify({"ok":ok,"fixture":"text-intake-ownership-v1","count":t.checks.size(),"checks":t.checks,"engine":Engine.get_version_info()},"\t")); file.close()
	quit(0 if ok else 1)
