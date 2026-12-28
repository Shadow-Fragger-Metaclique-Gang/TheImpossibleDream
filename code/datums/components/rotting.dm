										//(This isn't exact time. Extended 5 -> 7 because only takes 2-3 min in testing at 5.)

#define CORPSE_ROT_START_TIME 5 MINUTES
#define CORPSE_SKELETONIZE_TIME 12 MINUTES
#define CORPSE_DUST_TIME 20 MINUTES

#define SIMPLE_CORPSE_ROT_START 12 MINUTES
#define SIMPLE_CORPSE_DUST_TIME 15 MINUTES

#define HUNT_CORPSE_ROT_START 20 MINUTES
#define HUNT_CORPSE_DUST_TIME 35 MINUTES

/datum/component/rot
	var/amount = 0
	var/last_process = 0
	/// Whether this corpse has flies. Heard only while it lies on a turf, see place_flies()
	var/flies_playing = FALSE

/datum/component/rot/Initialize(new_amount)
	..()
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE

	if(new_amount)
		amount = new_amount

	START_PROCESSING(SSroguerot, src)

/datum/component/rot/Destroy()
	set_flies(FALSE)
	var/mob/living/body = parent
	if(isliving(body) && !QDELETED(body))
		body.set_stench(STENCH_NONE)
	. = ..()

/**
 * Enables or removes this corpse's point ambience source.
 *
 * Mobs at or below MOB_SIZE_TINY cannot produce flies. Source placement is handled by place_flies()
 * so corpses inside containers remain silent.
 *
 * Arguments:
 * * state - TRUE enables flies for an eligible parent. FALSE removes them.
 */
/datum/component/rot/proc/set_flies(state)
	if(state)
		var/mob/living/rotting_mob = parent
		if(istype(rotting_mob) && rotting_mob.mob_size <= MOB_SIZE_TINY)
			state = FALSE
	// The rot process polls this state repeatedly. Only transitions need registration work
	if(!state == !flies_playing)
		return
	flies_playing = state
	if(!state)
		UnregisterSignal(parent, COMSIG_MOVABLE_MOVED)
		SSpoint_ambience.unregister_source(parent, /datum/point_ambience_category/rot)
		return
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(on_body_moved))
	place_flies()

/datum/component/rot/proc/on_body_moved(datum/source)
	SIGNAL_HANDLER
	place_flies()

/**
 * Updates fly ambience when the corpse moves.
 *
 * Only corpses directly on a turf produce sound. Container movement does not move the corpse
 * itself, so contained corpses are unregistered until placed back on a turf.
 */
/datum/component/rot/proc/place_flies()
	var/atom/movable/body = parent
	if(isturf(body.loc))
		SSpoint_ambience.register_source(parent, /datum/point_ambience_category/rot)
	else
		SSpoint_ambience.unregister_source(parent, /datum/point_ambience_category/rot)

/datum/component/rot/process()

	var/amt2add = 10 // 1 Second. Base increment.
	var/current_time = world.time

	// time elapsed since the last rot/process
	var/elapsed_time = last_process ? (current_time - last_process) : 0
	last_process = current_time

	// Add amount based on the time elapsed. This is used to calculate when to wake/decompose
	amount += (elapsed_time / 10) * amt2add

	return

/datum/component/rot/corpse/Initialize(mapload)
	if(!iscarbon(parent))
		return COMPONENT_INCOMPATIBLE
	. = ..()
/*
	ZOMBIFICATION
*/
/datum/component/rot/corpse/process()
	var/time_elapsed = last_process ? (world.time - last_process)/10 : 1
	..()
	if(has_world_trait(/datum/world_trait/pestra_mercy))
		amount -= 5 * time_elapsed

	var/mob/living/carbon/C = parent

	var/is_zombie
	if(HAS_TRAIT(C, TRAIT_DNR))
		return
	if(C.mind)
		if(C.mind.has_antag_datum(/datum/antagonist/zombie))
			is_zombie = TRUE
	if(!is_zombie)
		if(C.stat != DEAD)
			qdel(src)
			return

	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	// Bodies that ever belonged to a player are exempt from auto-decay/dusting.
	var/was_player = C.mind || C.last_mind || C.ckey
	if(was_player && !is_zombie)
		return
	*/
	var/was_player = C.mind || C.last_mind || C.ckey
	// [/SURREALIS-EDIT]

	var/area/A = get_area(C)
	if (istype(A, /area/rogue/indoors/town))	//Stops rotting inside town buildings; will stop your zombification such as at church or appothocary.
		return
	if (istype(A, /area/rogue/indoors/deathsedge))	//Stops rotting inside Death's Edge (Death's Door spell area)
		return

	if(!(C.mob_biotypes & (MOB_ORGANIC|MOB_UNDEAD)))
		qdel(src)
		return

	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	if(amount > DEAD_TO_ZOMBIE_TIME)
		if(is_zombie)
			var/datum/antagonist/zombie/Z = C.mind.has_antag_datum(/datum/antagonist/zombie)
			if(Z && !Z.has_turned && !Z.revived && C.stat == DEAD)
				C.infected = TRUE
				wake_zombie(C, infected_wake = TRUE, converted = FALSE)
	*/
	if(is_zombie)
		var/datum/antagonist/zombie/Z = C.mind.has_antag_datum(/datum/antagonist/zombie)
		if(Z && !Z.has_turned && !Z.revived && C.stat == DEAD && amount > Z.rise_time)
			C.infected = TRUE
			wake_zombie(C, infected_wake = TRUE, converted = FALSE)
	// [/SURREALIS-EDIT]

	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	var/findonerotten = FALSE
	var/shouldupdate = FALSE
	var/dustme = FALSE
	for(var/obj/item/bodypart/B in C.bodyparts)
		if(!B.skeletonized && B.is_organic_limb())
			if(!B.rotted)
				if(amount > CORPSE_ROT_START_TIME)
					B.rotted = TRUE
					findonerotten = TRUE
					shouldupdate = TRUE
					C.apply_status_effect(/datum/status_effect/debuff/rotted_zombie)	//-3 con, -8 int to rotting zombie corpse.
			else
				if(amount > CORPSE_SKELETONIZE_TIME)
					if(!is_zombie)
						B.skeletonize()
						if(C.dna && C.dna.species)
							C.dna.species.species_traits |= NOBLOOD
						C.apply_status_effect(/datum/status_effect/debuff/rotted_zombie)	//-3 con, -8 int to rotting zombie corpse - duplicate as a failsafe.
						shouldupdate = TRUE
				else
					findonerotten = TRUE
		if(amount > CORPSE_DUST_TIME)
			if(!is_zombie)
				if(B.skeletonized)
					dustme = TRUE
	*/
	var/shouldupdate = rot_flesh(C, C.stat == DEAD || is_zombie)
	var/findonerotten = flesh_rotting
	if(shouldupdate && necrotic)
		C.apply_status_effect(/datum/status_effect/debuff/rotted_zombie)
	var/dustme = !is_zombie && !was_player && ready_to_dust()
	// [/SURREALIS-EDIT]

	if(dustme)
		qdel(src)
		return C.dust(drop_items=FALSE)

	if(!findonerotten || C.stat != DEAD)
		C.set_stench(STENCH_NONE)
	else
		C.set_stench(necrotic ? STENCH_PUTRID : STENCH_ROTTING)
	var/buried = FALSE
	// Sanity check: if we're a human and we've been buried, we kill the sound.
	if(ishuman(C))
		var/mob/living/carbon/human/H = C
		buried = H.buried
	if(findonerotten)
		var/turf/open/T = C.loc
		if(istype(T))
			if(!C.stench)
				T.pollute_turf(/datum/pollutant/rot, 5)
			set_flies(!is_zombie && !buried)
		else
			set_flies(FALSE)
	else
		set_flies(FALSE)
	if(shouldupdate)
		if(findonerotten)
			if(ishuman(C))
				var/mob/living/carbon/human/H = C
				if(!H.original_skin_tone) // let's have this here just in case
					H.original_skin_tone = H.skin_tone
				H.skin_tone = "878f79" // dont fix what's not broken
			set_flies(!is_zombie && !buried)
		C.update_body()

/datum/component/rot/simple
	var/rot_start = SIMPLE_CORPSE_ROT_START
	var/dust_time = SIMPLE_CORPSE_DUST_TIME

/datum/component/rot/simple/process()
	..()
	var/mob/living/L = parent
	if(L.stat != DEAD)
		qdel(src)
		return
	// Player-controlled (or formerly player-controlled) creatures don't auto-decay.
	if(L.mind || L.ckey)
		return
	if(amount > rot_start)
		var/turf/open/T = get_turf(L)
		// Gated on an open turf like /rot/corpse, since nothing else in this branch turns the flies off
		set_flies(istype(T))
		L.set_stench(amount > (rot_start + dust_time) / 2 ? STENCH_PUTRID : STENCH_ROTTING)
	if(amount > dust_time)
		qdel(src)
		return L.dust(drop_items=TRUE)

/datum/component/rot/simple/hunt
	rot_start = HUNT_CORPSE_ROT_START
	dust_time = HUNT_CORPSE_DUST_TIME

/datum/component/rot/gibs
	amount = MIASMA_GIBS_MOLES

/datum/component/walking_flies
	var/buzzing = FALSE
	var/mutable_appearance/swarm

/datum/component/walking_flies/Initialize()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

/datum/component/walking_flies/RegisterWithParent()
	RegisterSignal(parent, COMSIG_LIVING_DEATH, PROC_REF(on_death))
	RegisterSignal(parent, COMSIG_LIVING_REVIVE, PROC_REF(on_revive))
	var/mob/living/rotter = parent
	swarm = mutable_appearance('icons/roguetown/mob/rotten.dmi', "rotten")
	rotter.add_overlay(swarm)
	set_buzzing(rotter.stat != DEAD)

/datum/component/walking_flies/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_LIVING_DEATH, COMSIG_LIVING_REVIVE))
	var/mob/living/rotter = parent
	rotter.cut_overlay(swarm)
	swarm = null
	set_buzzing(FALSE)

/datum/component/walking_flies/proc/set_buzzing(state)
	if(buzzing == state)
		return
	buzzing = state
	if(!state)
		UnregisterSignal(parent, COMSIG_MOVABLE_MOVED)
		SSpoint_ambience.unregister_source(parent, /datum/point_ambience_category/rot)
		return
	RegisterSignal(parent, COMSIG_MOVABLE_MOVED, PROC_REF(place_flies))
	place_flies()

/datum/component/walking_flies/proc/place_flies()
	SIGNAL_HANDLER
	var/atom/movable/rotter = parent
	rotter.update_point_ambience_source(/datum/point_ambience_category/rot, TRUE)

/datum/component/walking_flies/proc/on_death()
	SIGNAL_HANDLER
	set_buzzing(FALSE)

/datum/component/walking_flies/proc/on_revive()
	SIGNAL_HANDLER
	set_buzzing(TRUE)

#undef CORPSE_ROT_START_TIME
#undef CORPSE_SKELETONIZE_TIME
#undef CORPSE_DUST_TIME
#undef SIMPLE_CORPSE_ROT_START
#undef SIMPLE_CORPSE_DUST_TIME
#undef HUNT_CORPSE_ROT_START
#undef HUNT_CORPSE_DUST_TIME
