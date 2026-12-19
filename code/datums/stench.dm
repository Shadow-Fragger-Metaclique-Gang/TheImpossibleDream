/datum/stench
	var/mob/living/corpse
	var/level = STENCH_NONE

/datum/stench/New(mob/living/new_corpse)
	corpse = new_corpse
	START_PROCESSING(SSpollutants, src)

/datum/stench/Destroy()
	STOP_PROCESSING(SSpollutants, src)
	corpse = null
	return ..()

/datum/stench/proc/reeking()
	return (corpse.stat == DEAD || corpse.rots_on_its_feet()) && isopenturf(corpse.loc) && !corpse.is_submerged()

/datum/stench/proc/nose_near(turf/ground)
	for(var/mob/living/smeller in GLOB.player_list)
		if(smeller.stat != DEAD && smeller.z == ground.z && get_dist(smeller, ground) <= STENCH_REACH)
			return TRUE
	return FALSE

/datum/stench/process()
	if(!reeking())
		return
	var/turf/open/ground = corpse.loc
	if(!nose_near(ground))
		return
	if(level >= STENCH_PUTRID)
		ground.pollute_turf(/datum/pollutant/rot, 40, 160)
	else
		ground.pollute_turf(/datum/pollutant/rot, 15, 60)

/mob/living
	var/datum/stench/stench
	var/reeks_alive = FALSE

/mob/living/proc/set_stench(level)
	if(!level && reeks_alive && stat != DEAD)
		level = STENCH_ROTTING
	if(!level)
		QDEL_NULL(stench)
		return
	if(!stench)
		stench = new(src)
	stench.level = level

/mob/living/proc/start_reeking()
	reeks_alive = TRUE
	set_stench(STENCH_ROTTING)

/mob/living/proc/stop_reeking()
	reeks_alive = FALSE
	set_stench(STENCH_NONE)

/mob/living/proc/rots_on_its_feet()
	return reeks_alive

/mob/living/carbon/rots_on_its_feet()
	if(!reeks_alive)
		return FALSE
	for(var/obj/item/bodypart/part as anything in bodyparts)
		if(part.has_rotten_flesh())
			return TRUE
	return FALSE

/mob/living/carbon
	var/next_gag = 0

/mob/living/carbon/can_smell()
	return !is_holding_breath() && ..()

/mob/living/carbon/proc/sickened_by_rot()
	if(stat != CONSCIOUS || !mind || !can_smell() || ARTIFICIAL_BODY(src))
		return FALSE
	if(HAS_TRAIT(src, TRAIT_NOSTINK) || HAS_TRAIT(src, TRAIT_NOBREATH) || HAS_TRAIT(src, TRAIT_ROTMAN) || HAS_TRAIT(src, TRAIT_DEADITE))
		return FALSE
	return !physician_mask_check(src)

/mob/living/carbon/proc/breathe_rot(amount)
	if(!sickened_by_rot())
		return
	add_stress(/datum/stressevent/miasmagas)
	if(cmode || in_combat_until > world.time)
		return
	var/foul = amount >= ROT_STENCH_FOUL
	if(!mob_timers["puke"] || world.time > mob_timers["puke"] + ROT_PUKE_INTERVAL)
		add_nausea(foul ? 5 : 2)
	if(world.time < next_gag)
		return
	next_gag = world.time + rand(15 SECONDS, 30 SECONDS)
	if(foul)
		INVOKE_ASYNC(src, PROC_REF(emote), "gag")
	else
		visible_message(span_notice("[src] wrinkles [p_their()] nose."), span_warning("The stench turns my stomach."))
