GLOBAL_VAR_INIT(impossible_ai_version, null)
GLOBAL_VAR_INIT(impossible_ai_unavailable, FALSE)

/proc/impossible_ai_load()
	if(GLOB.impossible_ai_version)
		return TRUE
	if(GLOB.impossible_ai_unavailable)
		return FALSE
	GLOB.impossible_ai_unavailable = TRUE
	if(world.system_type != MS_WINDOWS || !fexists("[IMPOSSIBLE_RUST].dll"))
		log_world("ImpossibleRust: library not present, native pathfinding disabled")
		return FALSE
	var/version
	try
		version = call_ext(IMPOSSIBLE_RUST, "byond:impossible_rust_version")()
	catch(var/exception/load_error)
		log_world("ImpossibleRust: failed to load ([load_error.name]), native pathfinding disabled")
		return FALSE
	if(!istext(version) || impossible_ai_failed(version))
		log_world("ImpossibleRust: bad handshake ([version]), native pathfinding disabled")
		return FALSE
	GLOB.impossible_ai_version = version
	GLOB.impossible_ai_unavailable = FALSE
	impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:keep_library_loaded")("[RUST_G].dll"), "keep_library_loaded")
	rustg_iconforge_cleanup()
	return TRUE

/proc/impossible_rust_shutdown()
	if(!GLOB?.impossible_ai_version)
		return
	impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:impossible_rust_shutdown")(), "impossible_rust_shutdown")

/proc/impossible_ai_failed(result)
	return istext(result) && copytext(result, 1, 5) == "ERR:"

/proc/impossible_ai_check(result, context)
	if(!impossible_ai_failed(result))
		return TRUE
	log_world("ImpossibleRust: [context] failed: [result]")
	return FALSE

/proc/nav_mirror_cell(turf/T)
	return call_ext(IMPOSSIBLE_RUST, "byond:nav_cell")(T.x, T.y, T.z)

/proc/bt_parity_set_native_paths(enabled)
	. = SSnav.native_paths
	SSnav.native_paths = enabled
