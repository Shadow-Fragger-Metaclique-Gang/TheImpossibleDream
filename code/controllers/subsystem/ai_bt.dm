GLOBAL_LIST_EMPTY(ai_init_queue)
GLOBAL_LIST_EMPTY(npc_list)

PROCESSING_SUBSYSTEM_DEF(ai)
	name = "AI (behavior trees)"
	priority = SS_PRIORITY_AI
	flags = SS_KEEP_TIMING
	runlevels = RUNLEVEL_GAME
	wait = 1

	var/list/active_mobs = list()
	var/list/sleeping_mobs = list()
	var/list/unregister_queue = list()

	var/alist/claimed_turfs
	var/path_searches = 0

/datum/controller/subsystem/processing/ai/Initialize()
	. = ..()
	claimed_turfs = alist()

	for(var/mob/living/M as anything in GLOB.ai_init_queue)
		if(!QDELETED(M))
			Register(M)
	GLOB.ai_init_queue.Cut()

/datum/controller/subsystem/processing/ai/proc/Register(mob/living/M)
	if(!initialized)
		GLOB.ai_init_queue |= M
		return
	M.ai_root?.start_brain()

/datum/controller/subsystem/processing/ai/proc/status_changed(mob/living/M, new_status)
	switch(new_status)
		if(AI_STATUS_ON)
			sleeping_mobs -= M
			if(!active_mobs[M])
				active_mobs[M] = TRUE
				GLOB.npc_list |= M
				M.ai_root.next_think_tick = next_think_pass(world.time)
				M.ai_root.next_move_tick = world.time
		if(AI_STATUS_IDLE)
			active_mobs -= M
			sleeping_mobs[M] = TRUE
		if(AI_STATUS_OFF)
			M.ai_root.cancel_actions()
			active_mobs -= M
			sleeping_mobs -= M

/datum/controller/subsystem/processing/ai/proc/Unregister(mob/living/M)
	if(!M)
		return
	GLOB.ai_init_queue -= M
	M.ai_root?.stop_brain()
	active_mobs -= M
	sleeping_mobs -= M
	GLOB.npc_list -= M
	if(!M.ai_root)
		return
	if(M.ai_root.move_destination)
		M.clear_ai_path()
	QDEL_NULL(M.ai_root)

/datum/controller/subsystem/processing/ai/fire(resumed)
	var/current_time = world.time

	for(var/mob/living/M as anything in active_mobs)
		if(QDELETED(M) || M.stat == DEAD || M.client)
			unregister_queue |= M
			continue
		if(!get_turf(M))
			unregister_queue |= M
			continue
		var/datum/behavior_tree/node/parallel/root/root = M.ai_root
		if(current_time >= root.next_think_tick || root.running_node || (length(root.path) && current_time >= root.next_move_tick))
			var/datum/behavior_tree/node/action/running = root.running_node
			if((!running || (istype(running) && running.my_action.idle)) && root.should_idle())
				root.set_ai_status(AI_STATUS_IDLE)
				continue
			if(root.run_started && current_time - root.run_started < 5 SECONDS)
				continue
			if(root.sync_dispatch)
				M.RunAI()
			else
				INVOKE_ASYNC(M, TYPE_PROC_REF(/mob/living, RunAI))

	run_deferred_passes()

	for(var/mob/living/M as anything in unregister_queue)
		Unregister(M)
	unregister_queue.len = 0

/datum/controller/subsystem/processing/ai/proc/run_deferred_passes()
	return

PROCESSING_SUBSYSTEM_DEF(ai_queues)
	name = "AI (combat queues)"
	flags = SS_POST_FIRE_TIMING|SS_BACKGROUND|SS_NO_INIT
	priority = FIRE_PRIORITY_NPC_ACTIONS
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	wait = 1

PROCESSING_SUBSYSTEM_DEF(ai_idle)
	name = "AI (idle walking)"
	flags = SS_NO_INIT|SS_BACKGROUND
	priority = FIRE_PRIORITY_IDLE_NPC
	wait = 10 SECONDS

/proc/next_think_pass(earliest, interval = BT_THINK_INTERVAL)
	return CEILING(earliest / interval, 1) * interval

// PATHFINDING CLAIM SYSTEM
// Each AI mob claims the tile its path ends on; AI pathing stops short of tiles other mobs have claimed so attackers spread around a target.
/datum/controller/subsystem/processing/ai/proc/claim_turf(turf/T, mob/living/claimer)
	if(!T || !claimer)
		return
	if(claimer.ai_claimed_turf == T)
		return
	release_claim(claimer)
	var/datum/weakref/previous_ref = claimed_turfs[T]
	var/mob/living/previous = previous_ref?.resolve()
	if(previous && previous != claimer)
		previous.ai_claimed_turf = null
	claimed_turfs[T] = WEAKREF(claimer)
	claimer.ai_claimed_turf = T
	nav_mirror_claim(T, claimer)

/datum/controller/subsystem/processing/ai/proc/release_claim(mob/living/claimer)
	var/turf/T = claimer?.ai_claimed_turf
	if(!T)
		return
	claimer.ai_claimed_turf = null
	var/datum/weakref/owner_ref = claimed_turfs[T]
	var/mob/living/owner = owner_ref?.resolve()
	if(!owner || owner == claimer)
		claimed_turfs -= T
	nav_mirror_release_claim(claimer)

/datum/controller/subsystem/processing/ai/proc/turf_claimed_by(turf/T, mob/living/exclude)
	if(!T)
		return null
	var/datum/weakref/weakclaimer = claimed_turfs[T]
	if(!weakclaimer)
		return null
	var/mob/living/hardclaimer = weakclaimer.resolve()
	if(hardclaimer && hardclaimer != exclude && !QDELETED(hardclaimer))
		return hardclaimer
	return null

/// The tile this mob's current path ends on, as claimed in SSai.claimed_turfs.
/mob/living/var/turf/ai_claimed_turf
/mob/living/var/ai_claim_id
GLOBAL_VAR_INIT(ai_claim_ids, 0)

/// A stable number for this mob's claims in the Rust nav.
/mob/living/proc/ai_claim_number()
	if(!ai_claim_id)
		GLOB.ai_claim_ids++
		ai_claim_id = GLOB.ai_claim_ids
	return ai_claim_id

/// Claims the tile a freshly adopted path ends on.
/mob/living/proc/ai_claim_path_end(list/path)
	if(length(path))
		SSai.claim_turf(path[length(path)], src)

/// Per-tick cache of this mob's visibility scans (see ai_visibility_scan).
/mob/var/ai_view_cache_time = 0
/mob/var/list/ai_view_cache

