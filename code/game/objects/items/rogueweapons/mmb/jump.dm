/datum/intent/jump
	name = "jump"
	candodge = FALSE
	canparry = FALSE
	chargedrain = 0
	chargetime = 0
	noaa = TRUE
	pointer = 'icons/effects/mousemice/human_jump.dmi'

/datum/intent/jump/on_mmb(atom/target, mob/living/user, params)
	user.jump_action(target)

/mob/living/proc/jump_action(atom/A)
	var/turf/standing_on = get_turf(src)
	if(istype(standing_on, /turf/open/water) && !PLATFORM_OVER_LIQUID(standing_on))
		to_chat(src, span_warning("I can't jump while floating."))
		return FALSE

	if(!A || QDELETED(A) || !A.loc)
		return FALSE

	if(A == src || A == loc)
		return FALSE

	if(src.get_num_legs() < 2)
		return FALSE

	if(incapacitated(ignore_restraints = TRUE))
		return FALSE

	if(pulledby && pulledby != src)
		to_chat(src, span_warning("I'm being grabbed."))
		changeNext_move(mmb_intent.clickcd)
		resist_grab()
		return FALSE

	if(IsOffBalanced())
		to_chat(src, span_warning("I haven't regained my balance yet."))
		return FALSE

	if(!(mobility_flags & MOBILITY_STAND))
		if(!HAS_TRAIT(src, TRAIT_LEAPER))// The Jester cares not for such social convention.
			to_chat(src, span_warning("I should stand up first."))
			return FALSE

	if(!isatom(A))
		return FALSE

	if(A.z != z)
		if(!HAS_TRAIT(src, TRAIT_ZJUMP))
			to_chat(src, span_warning("That's too high for me..."))
			return FALSE

	if(has_status_effect(/datum/status_effect/debuff/exposed))
		to_chat(src, span_warning("I'm exposed and lost my footing! I can't jump!"))
		return FALSE

	SEND_SIGNAL(src, COMSIG_LIVING_ONJUMP, A)

	changeNext_move(mmb_intent.clickcd)

	face_atom(A)

	var/jadded
	var/jrange
	var/jextra = FALSE
	var/jroot = FALSE

	if(m_intent == MOVE_INTENT_RUN)
		emote("leap", forced = TRUE)
		OffBalance(30)
		jadded = 45
		jrange = 3
		jroot = TRUE

		if(!HAS_TRAIT(src, TRAIT_LEAPER))// The Jester lands where the Jester wants.
			jextra = TRUE
	else
		emote("jump", forced = TRUE)
		OffBalance(20)
		jadded = 20
		jrange = 2

	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		jadded += H.get_complex_pain()/50
		if(!H.check_armor_skill() || H.legcuffed)
			jadded += 50
			jrange = 1
			to_chat(H, span_warning("My armor is too heavy to jump effectively!"))

	jump_action_resolve(A, jadded, jrange, jextra, jroot)
	return TRUE

#define FLIP_DIRECTION_CLOCKWISE 1
#define FLIP_DIRECTION_ANTICLOCKWISE 0

/// Purely cosmetic acrobatic flip. Spins us a full turn on the spot, then snaps back to how we were.
/mob/living/proc/do_flip_animation()
	var/flip_direction = FLIP_DIRECTION_CLOCKWISE
	if((dir & SOUTH) || (dir & WEST))
		flip_direction = FLIP_DIRECTION_ANTICLOCKWISE
	var/prev_pixel_z = pixel_z
	var/prev_transform = transform
	var/flip_angle = flip_direction ? 120 : -120
	animate(src, pixel_z = pixel_z + 6, transform = turn(transform, flip_angle), time = 1, tag = "jump")
	animate(transform = turn(transform, flip_angle), time=1)
	animate(pixel_z = prev_pixel_z, transform = turn(transform, flip_angle), time=1)
	animate(transform = prev_transform, time = 0)

	// Need to animate the flip separately for the client because FOV cone blocks it.
	var/image/cone_self = get_cone_self_image()
	if(!cone_self)
		return
	var/matrix/prev_cone_transform = cone_self.transform
	animate(cone_self, transform = turn(prev_cone_transform, flip_angle), time = 1)
	animate(transform = turn(prev_cone_transform, flip_angle * 2), time = 1)
	animate(transform = turn(prev_cone_transform, flip_angle * 3), time = 1)
	animate(transform = prev_cone_transform, time = 0)

/mob/living/proc/jump_action_resolve(atom/A, jadded, jrange, jextra, jroot)
	var/do_a_flip = (get_skill_level(/datum/skill/misc/athletics) > 4)
	var/prev_pixel_z = pixel_z
	var/prev_transform = transform

	// [SURREALIS-EDIT] - VRCOMBAT
	// if(stamina_add(min(jadded,100))) // SURREALIS-EDIT - ORIGINAL
	if(stamina_add(min(jadded,100), skill_used = /datum/skill/misc/athletics))
	// [/SURREALIS-EDIT]
		if(do_a_flip)
			do_flip_animation()
		else
			animate(src, pixel_z = pixel_z + 6, time = 1, tag = "jump")
			animate(pixel_z = prev_pixel_z, transform = turn(transform, pick(-12, 0, 12)), time=2)
			animate(transform = prev_transform, time = 0)

		is_jumping = TRUE // Mark as jumping to differentiate from being thrown
		earn_stat(STATKEY_WIL, GROWTH_JUMP)
		if(ckey && ishuman(src))
			var/mob/living/carbon/human/leaper = src
			if(leaper.npc_gap_between(get_turf(src), get_turf(A)))
				earn_stat(STATKEY_SPD, GROWTH_CLIMB)
// [SURREALIS-EDIT] - THROWING_REFACTOR - Turn this into a callback to make it less laggy.
/* ORIGINAL
		if(jextra)
			throw_at(A, jrange, 1, src, spin = FALSE)
			while(src.throwing)
				sleep(1)
			throw_at(get_step(src, src.dir), 1, 1, src, spin = FALSE)
		else
			throw_at(A, jrange, 1, src, spin = FALSE)
			while(src.throwing)
				sleep(1)
		is_jumping = FALSE
		if(jroot && !HAS_TRAIT(src, TRAIT_ZJUMP))	//Jesters and werewolves don't get immobilized at all
			Immobilize((HAS_TRAIT(src, TRAIT_LEAPER) ? 5 : 10))	//Acrobatics get half the time
			if(HAS_TRAIT(src, TRAIT_DEADITE)) //Non-Jester deadites collapse and fall over on landing, you're literally rotting apart.
				Knockdown(10)
		if(isopenturf(src.loc))
			var/turf/open/T = src.loc
			if(T.landsound)
				playsound(T, T.landsound, 100, FALSE)
			T.Entered(src)
*/
		throw_at(A, jrange, 1, src, spin = FALSE, callback = CALLBACK(src, PROC_REF(after_jump)), extra = jextra)
// [/SURREALIS-EDIT]
	else
		animate(src, pixel_z = pixel_z + 6, time = 1, tag = "jump")
		animate(pixel_z = prev_pixel_z, transform = turn(transform, pick(-12, 0, 12)), time=2)
		animate(transform = prev_transform, time = 0)
		is_jumping = TRUE
		throw_at(A, 1, 1, src, spin = FALSE)
		is_jumping = FALSE

	if(mob_offsets)
		for(var/o in mob_offsets)
			if(mob_offsets[o])
				reset_offsets(o)

#undef FLIP_DIRECTION_CLOCKWISE
#undef FLIP_DIRECTION_ANTICLOCKWISE
// [SURREALIS-ADD] - THROWING_REFACTOR - Turn this into a callback to make it less laggy.
/mob/living/proc/after_jump(stumble)
	is_jumping = FALSE
	if(!HAS_TRAIT(src, TRAIT_ZJUMP) && (m_intent == MOVE_INTENT_RUN))	//Jesters and werewolves don't get immobilized at all
		Immobilize((HAS_TRAIT(src, TRAIT_LEAPER) ? 2 : 5))	//Acrobatics get half the time 🤫
		if(HAS_TRAIT(src, TRAIT_DEADITE)) //Non-Jester deadites collapse and fall over on landing, you're literally rotting apart.
			Knockdown(10)
	if(isopenturf(src.loc))
		var/turf/open/T = src.loc
		if(T.landsound)
			playsound(T, T.landsound, 100, FALSE)
		T.Entered(src)


// [/SURREALIS-ADD]
/mob/living/proc/get_jump_range()
	if(!check_armor_skill() || get_item_by_slot(SLOT_LEGCUFFED))
		return 1
	if(m_intent == MOVE_INTENT_RUN)
		return 3
	return 2

/// Returns the stamina cost to jump. Will never use more than 100 stam.
/mob/living/proc/get_jump_stam_cost()
	. = 10
	if(m_intent == MOVE_INTENT_RUN)
		. = 15
	var/mob/living/carbon/human/H = src
	if(istype(H))
		. += H.get_complex_pain()/50
	if(!check_armor_skill() || get_item_by_slot(SLOT_LEGCUFFED))
		. += 50
	return clamp(., 0, 100)

/mob/living/proc/get_jump_offbalance_time()
	if(m_intent == MOVE_INTENT_RUN)
		return 3 SECONDS
	return 2 SECONDS

/// Performs a jump. Used by the jump MMB intent. Returns TRUE if a jump was performed.
/mob/living/proc/can_jump(atom/A)
	var/turf/our_turf = get_turf(src)
	if(istype(our_turf, /turf/open/water) && !PLATFORM_OVER_LIQUID(our_turf))
		to_chat(src, span_warning("I'm floating in [our_turf]."))
		return FALSE
	if(!A || QDELETED(A) || !A.loc)
		return FALSE
	if(A == src || A == src.loc)
		return FALSE
	if(get_num_legs() < 2)
		return FALSE
	if(incapacitated(ignore_restraints = TRUE))
		return FALSE
	if(pulledby && pulledby != src)
		to_chat(src, span_warning("I'm being grabbed."))
		return FALSE
	if(IsOffBalanced())
		to_chat(src, span_warning("I haven't regained my balance yet."))
		return FALSE
	if(!(mobility_flags & MOBILITY_STAND) && !HAS_TRAIT(src, TRAIT_LEAPER))// The Jester cares not for such social convention.
		to_chat(src, span_warning("I should stand up first."))
		return FALSE
	if(A.z != z && !HAS_TRAIT(src, TRAIT_ZJUMP))
		return FALSE
	return TRUE
