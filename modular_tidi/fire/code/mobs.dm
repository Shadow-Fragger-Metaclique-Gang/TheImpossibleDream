/mob/living/proc/burn_on_tile(level)
	if(HAS_TRAIT(src, TRAIT_NOFIRE) || has_status_effect(/datum/status_effect/buff/emberward))
		return
	var/datum/harm_source/arsonist = SSfire.arsonists[loc]
	if(arsonist && HAS_TRAIT(src, TRAIT_BOMBER_EXPERT) && arsonist.get_mob() == src)
		return
	var/blamed = resume_harm(arsonist, "burning ground") || face_hazard("burning ground")
	switch(level)
		if(FIRE_EMBERS)
			step_on_embers()
		if(1)
			scorch_skin(1)
			if(prob(10))
				fire_act(1, 20)
		if(2)
			scorch_skin(3)
			if(prob(60))
				fire_act(2, 20)
		if(FIRE_MAX_LEVEL)
			scorch_skin(6)
			fire_act(4, 20)
	if(blamed)
		pause_harm()

/mob/living/proc/scorch_skin(amount)
	if(HAS_TRAIT(src, TRAIT_FIRE_RESIST))
		amount /= 2
	apply_damage(amount, BURN, lying ? BODY_ZONE_CHEST : pick(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))

/mob/living/carbon/human/scorch_skin(amount)
	if(stat == DEAD && lying)
		var/obj/item/bodypart/chest = get_bodypart(BODY_ZONE_CHEST)
		if(chest?.is_spent_bone())
			return
	if(get_thermal_protection() < FIRE_IMMUNITY_MAX_TEMP_PROTECT)
		return ..()

/mob/living/proc/step_on_embers()
	return

/mob/living/carbon/human/step_on_embers()
	if((!lying && shoes) || buckled || throwing || (movement_type & (FLYING|FLOATING)))
		return
	scorch_skin(1)
	if(stat == CONSCIOUS && prob(25))
		to_chat(src, span_warning(lying ? "The embers sear me!" : "The embers sear my bare feet!"))
