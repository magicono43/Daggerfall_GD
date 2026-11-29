extends RefCounted
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	var checks: Array = []
	var settings: RefCounted = shell.controller.settings
	checks.append({"scenario":"movement fresh process reads explicit off","expected":false,"actual":settings.effective["npc/enhanced_combat_ai"]})
	shell.session_shell.synchronize_startup()
	checks.append({"scenario":"movement fresh process applies explicit off","expected":false,"actual":shell.session_shell.core.sensing.enhanced})
	var fresh := preload("res://scripts/startup/settings_owner.gd").new(settings.adapter,str(fixture.sandbox).path_join("absent-settings"))
	DirAccess.make_dir_recursive_absolute(fresh.path.get_base_dir())
	fresh.declare("npc/enhanced_combat_ai",true,TYPE_BOOL,"live")
	checks.append({"scenario":"movement fresh process absent setting defaults on","expected":true,"actual":fresh.initialize().ok and fresh.effective["npc/enhanced_combat_ai"]})
	checks.append({"scenario":"movement fresh process has no maneuver","expected":true,"actual":shell.session_shell.core.movement._states.is_empty()})
	return {"ok":checks.all(func(c: Dictionary): return c.expected == c.actual),"checks":checks,"count":checks.size(),"fixture":"npc-movement-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"inputs":fixture.get("inputs",{}),"process_id":OS.get_process_id()}
