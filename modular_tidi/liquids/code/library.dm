GLOBAL_VAR_INIT(impossible_rust_version, null)
GLOBAL_VAR_INIT(impossible_rust_unavailable, FALSE)

/proc/impossible_rust_load()
	if(GLOB.impossible_rust_version)
		return TRUE
	if(GLOB.impossible_rust_unavailable)
		return FALSE
	GLOB.impossible_rust_unavailable = TRUE
	if(world.system_type != MS_WINDOWS || !fexists("[IMPOSSIBLE_RUST].dll"))
		log_world("ImpossibleRust: library not present, liquids disabled")
		return FALSE
	var/version
	try
		version = call_ext(IMPOSSIBLE_RUST, "byond:impossible_rust_version")()
	catch(var/exception/load_error)
		log_world("ImpossibleRust: failed to load ([load_error.name]), liquids disabled")
		return FALSE
	if(!istext(version) || liquid_failed(version))
		log_world("ImpossibleRust: bad handshake ([version]), liquids disabled")
		return FALSE
	GLOB.impossible_rust_version = version
	GLOB.impossible_rust_unavailable = FALSE
	log_world("ImpossibleRust: loaded [version]")
	return TRUE

/proc/liquid_failed(result)
	return istext(result) && copytext(result, 1, 5) == "ERR:"

/proc/liquid_busy(result)
	return istext(result) && copytext(result, 1, 10) == "ERR:busy:"

/proc/liquid_engine_lost(result)
	if(!istext(result))
		return FALSE
	var/kind = copytext(result, 1, 11)
	return kind == "ERR:state:" || kind == "ERR:panic:"

/proc/liquid_check(result, context)
	if(!liquid_failed(result))
		return TRUE
	if(!liquid_busy(result))
		log_world("ImpossibleRust: [context] failed: [result]")
	return FALSE
