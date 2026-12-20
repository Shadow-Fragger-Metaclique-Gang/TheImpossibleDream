/datum/wound
	var/damage_kind = BRUTE

/datum/wound/dynamic/burn
	damage_kind = BURN

/datum/wound/burn
	damage_kind = BURN

/datum/wound/lampcautery
	damage_kind = BURN

/datum/wound/infection
	damage_kind = null

/datum/wound/flesh_graft
	damage_kind = null

/datum/wound/sunder
	damage_kind = null

/datum/wound/healing
	name = "healing bruise"
	whp = null
	bleed_rate = null
	woundpain = 0
	can_sew = FALSE
	can_cauterize = FALSE
	healable_by_miracles = FALSE
	passive_healing = 0

/datum/wound/healing/burn
	name = "healing burn"
	damage_kind = BURN

/datum/wound/healing/can_stack_with(datum/wound/other)
	return other.type != type

/datum/wound/healing/record_harm_source()
	return

/obj/item/bodypart/proc/can_hold_flesh_wounds()
	return !skeletonized && is_organic_limb()

/obj/item/bodypart/proc/settle_damage_wounds(datum/wound/closed)
	if(QDELETED(src) || QDELETED(owner) || !can_hold_flesh_wounds())
		return
	settle_wounds_of(BRUTE, brute_dam, /datum/wound/healing, closed)
	settle_wounds_of(BURN, burn_dam, /datum/wound/healing/burn, closed)

/obj/item/bodypart/proc/settle_wounds_of(kind, amount, healing_type, datum/wound/closed)
	var/datum/wound/healing/remains = has_wound(healing_type, TRUE)
	var/covered = FALSE
	for(var/datum/wound/wound in wounds)
		if(wound != remains && wound != closed && !QDELETED(wound) && wound.damage_kind == kind)
			covered = TRUE
			break
	if(covered || amount < DAMAGE_PRECISION)
		if(remains)
			qdel(remains)
		return
	if(remains)
		return
	remains = add_wound(healing_type, TRUE)
	if(remains && closed?.damage_kind == kind)
		remains.name = "healing [initial(closed.name)]"

/obj/item/bodypart/proc/bruise(damage)
	var/datum/wound/dynamic/bruise/bruise = has_wound(/datum/wound/dynamic/bruise) || add_wound(/datum/wound/dynamic/bruise, TRUE)
	if(bruise)
		bruise.upgrade(damage, 0)
	else
		settle_damage_wounds()

/obj/item/bodypart/proc/sear(damage)
	var/datum/wound/dynamic/burn/burn = has_wound(/datum/wound/dynamic/burn)
	if(!burn)
		burn = add_wound(/datum/wound/dynamic/burn, TRUE)
		if(!burn)
			settle_damage_wounds()
			return
		burn.woundpain = min(burn.woundpain, damage * 2)
		burn.whp = min(burn.whp, damage * 2)
	burn.upgrade(damage, 0)

/obj/item/bodypart/proc/has_open_wounds()
	for(var/datum/wound/wound in wounds)
		if(!QDELETED(wound) && !istype(wound, /datum/wound/healing))
			return TRUE
	return FALSE

/obj/item/bodypart/proc/get_pain_percent()
	. = get_pain()
	if(ishuman(owner))
		var/mob/living/carbon/human/human_owner = owner
		if(human_owner.physiology)
			. *= human_owner.physiology.pain_mod
	. = 100 * . / max(owner.pain_threshold, 1)
	if(HAS_TRAIT(owner, TRAIT_NOPAINSTUN) || owner.has_status_effect(/datum/status_effect/buff/psyhealing))
		. = min(., PAIN_AGONIZING)

/obj/item/bodypart/proc/describe_pain(mob/user)
	if(!owner)
		return
	if(owner.stat == DEAD)
		return (brute_dam || burn_dam) ? span_warning("wounded") : null
	if(!owner.feels_pain())
		return (brute_dam || burn_dam) ? span_warning("numb") : null
	var/percent = get_pain_percent()
	if(user?.hallucinating() && prob(30))
		percent += rand(20, 60)
	switch(percent)
		if(PAIN_EXCRUCIATING to INFINITY)
			return "<span class='redtext reallybig'><b>EXCRUCIATING PAIN</b></span>"
		if(PAIN_AGONIZING to PAIN_EXCRUCIATING)
			return "<span class='redtext big'><b>Agonizing pain</b></span>"
		if(PAIN_SEVERE to PAIN_AGONIZING)
			return "<span class='red'><b>Severe pain</b></span>"
		if(PAIN_SHARP to PAIN_SEVERE)
			return "<span class='red'>Sharp pain</span>"
		if(PAIN_MODERATE to PAIN_SHARP)
			return "<span class='red'>Moderate pain</span>"
		if(PAIN_MILD to PAIN_MODERATE)
			return span_warning("mild pain")
