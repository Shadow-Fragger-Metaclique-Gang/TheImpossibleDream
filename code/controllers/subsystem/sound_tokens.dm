SUBSYSTEM_DEF(sound_tokens)
	name = "Sound Tokens"
	wait = 1
	flags = SS_TICKER | SS_BACKGROUND | SS_NO_INIT

	/// Clients whose tokens need repositioning. A mark is idempotent, so several steps or source moves
	/// in one tick refresh a client once
	var/list/clients_needing_update = list()
	var/list/currentrun = list()
	var/list/active_tokens = list()
	var/sweep_index = 0
	var/next_sweep = 0

/**
 * Restores movement tracking for token listeners after subsystem recovery.
 *
 * Tokens and mob.sound_tokens survive the old subsystem, but its signal registrations do not.
 * Re-register each listener and queue a positional refresh.
 */
/datum/controller/subsystem/sound_tokens/Recover()
	var/datum/controller/subsystem/sound_tokens/old = SSsound_tokens
	active_tokens = old.active_tokens
	for(var/datum/sound_token/token as anything in active_tokens)
		for(var/mob/listener_mob as anything in token.listeners)
			old.UnregisterSignal(listener_mob, COMSIG_MOVABLE_MOVED)
			RegisterSignal(listener_mob, COMSIG_MOVABLE_MOVED, PROC_REF(on_listener_moved), override = TRUE)
			if(listener_mob.client)
				clients_needing_update[listener_mob.client] = TRUE

/**
 * Registers movement tracking when a mob receives its first sound token.
 *
 * One handler queues all of the mob's tokens, avoiding a separate movement handler for each token.
 */
/datum/controller/subsystem/sound_tokens/proc/track_listener(mob/listener_mob)
	if(LAZYLEN(listener_mob.sound_tokens) > 1)
		return
	RegisterSignal(listener_mob, COMSIG_MOVABLE_MOVED, PROC_REF(on_listener_moved))

/datum/controller/subsystem/sound_tokens/proc/untrack_listener(mob/listener_mob)
	if(LAZYLEN(listener_mob.sound_tokens))
		return
	UnregisterSignal(listener_mob, COMSIG_MOVABLE_MOVED)

/datum/controller/subsystem/sound_tokens/proc/queue_client(client/listener_client, force = FALSE)
	if(force)
		clients_needing_update[listener_client] = 2
	else if(!clients_needing_update[listener_client])
		clients_needing_update[listener_client] = TRUE

/// Queues a positional refresh of the moving listener's tokens
/datum/controller/subsystem/sound_tokens/proc/on_listener_moved(atom/movable/mover)
	SIGNAL_HANDLER
	var/mob/moved_mob = mover
	if(moved_mob.client)
		queue_client(moved_mob.client)

/**
 * Refreshes every token heard by clients in the movement queue.
 *
 * Repeated marks are coalesced until the subsystem drains the queue.
 */
/datum/controller/subsystem/sound_tokens/fire(resumed)
	if(!resumed)
		var/list/drained = currentrun
		currentrun = clients_needing_update
		clients_needing_update = drained
		if(!sweep_index && world.time >= next_sweep)
			next_sweep = world.time + 1 SECONDS
			sweep_index = length(active_tokens)
	while(sweep_index)
		var/datum/sound_token/swept = (sweep_index <= length(active_tokens)) ? active_tokens[sweep_index] : null
		sweep_index--
		if(swept && !QDELETED(swept))
			swept.sweep_listeners()
		if(MC_TICK_CHECK)
			return
	while(length(currentrun))
		var/client/client = currentrun[currentrun.len]
		var/force = currentrun[client] == 2
		currentrun.len--
		// A client may disconnect after being queued
		if(!client)
			continue
		var/mob/owned_mob = client.mob
		if(!owned_mob)
			continue
		for(var/datum/sound_token/token as anything in owned_mob.sound_tokens)
			token.update_listener(owned_mob, force = force)
		if(MC_TICK_CHECK)
			break
