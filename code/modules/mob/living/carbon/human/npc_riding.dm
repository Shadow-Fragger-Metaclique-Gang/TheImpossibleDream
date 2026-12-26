/mob/living/proc/npc_steed()
	var/mob/living/simple_animal/steed = buckled
	return (!client && istype(steed) && steed.tame && steed.stat != DEAD) ? steed : null

/mob/living/proc/npc_can_move()
	var/mob/living/mover = npc_steed() || src
	return mover.mobility_flags & MOBILITY_MOVE

/mob/living/carbon/human/proc/npc_mount(steed_type)
	if(buckled || !isturf(loc))
		return
	var/mob/living/simple_animal/steed = new steed_type(loc)
	steed.faction |= faction
	if(steed.buckle_mob(src, TRUE))
		RegisterSignal(src, COMSIG_LIVING_DEATH, PROC_REF(npc_fall_from_saddle), override = TRUE)

/mob/living/carbon/human/proc/npc_fall_from_saddle(datum/source)
	SIGNAL_HANDLER
	UnregisterSignal(src, COMSIG_LIVING_DEATH)
	buckled?.unbuckle_mob(src, TRUE)

/mob/living/simple_animal/proc/rider_changed(mob/living/rider)
	if(!rider.ai_root)
		return
	if(rider.npc_steed() == src)
		ai_root?.pause(AI_PAUSE_RIDDEN)
	else
		ai_root?.unpause(AI_PAUSE_RIDDEN)
	rider.clear_ai_path()
	rider.ai_root.update_move_delay()
