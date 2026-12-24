class_name HullModels
extends RefCounted
## Loads the models of a hull in the background, so that nothing stutters when one turns up on the map.

static func files(id: String) -> PackedStringArray:
	var model := id if PilotCatalog.is_tank(id) else "mech_" + id
	var out := PackedStringArray([ComicLook.SCULPTS + model + ".glb"])
	for kind: String in ["_a", "_n", "_m"] + ([] if PilotCatalog.is_tank(id) else ["_z"]):
		out.append(ComicLook.SCULPTS + model + kind + ".webp")
	return out


static var _held := {}


static func request(id: String) -> void:
	if _held.has(id) or DisplayServer.get_name() == "headless":
		return
	for path in files(id):
		if not ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path)


## True once everything lies in memory.
static func ready_for(id: String) -> bool:
	if _held.has(id) or DisplayServer.get_name() == "headless":
		return true
	for path in files(id):
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	var kept := []
	for path in files(id):
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			kept.append(ResourceLoader.load_threaded_get(path))
		else:
			kept.append(load(path))
	_held[id] = kept
	return true
