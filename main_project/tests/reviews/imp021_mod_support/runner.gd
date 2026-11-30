extends SceneTree
## Review-only host: ordinary startup/composition, separate bounded review suite.
class ReviewShell:
	extends "res://scripts/startup/startup_shell.gd"
	func run_fixture() -> void:
		var suite: RefCounted = preload("res://tests/reviews/imp021_mod_support/npc_probe.gd").new() if fixture.get("npc_probe",false) else preload("res://tests/reviews/imp021_mod_support/cases.gd").new()
		var result: Dictionary = await suite.run(self,fixture)
		var output := FileAccess.open(fixture.sandbox.path_join("result.json"),FileAccess.WRITE)
		output.store_string(JSON.stringify(result,"\t")); output.close()
		get_tree().quit(0 if result.ok else 1)
func _initialize() -> void:
	root.add_child.call_deferred(ReviewShell.new())
