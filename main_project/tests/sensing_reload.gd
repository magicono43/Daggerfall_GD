extends RefCounted
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	var settings: RefCounted = shell.controller.settings
	var checks: Array = []
	checks.append({"scenario":"sensing fresh process reads saved infighting","expected":true,"actual":settings.effective.get("npc/infighting",false)})
	shell.session_shell.synchronize_startup()
	checks.append({"scenario":"sensing fresh process applies saved infighting","expected":true,"actual":shell.session_shell.core.sensing.infighting})
	checks.append({"scenario":"sensing fresh process starts without encounter state","expected":true,"actual":shell.session_shell.core.sensing._tracks.is_empty()})
	return {"ok":checks.all(func(c: Dictionary): return c.expected == c.actual),"checks":checks,"count":checks.size(),"fixture":"npc-sensing-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"inputs":fixture.get("inputs",{}),"process_id":OS.get_process_id()}
