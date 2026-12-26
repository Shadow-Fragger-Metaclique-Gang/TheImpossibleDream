/datum/surgery/organ_repair
	steps = list(
		/datum/surgery_step/incise,
		/datum/surgery_step/retract,
		/datum/surgery_step/sew_organ,
		/datum/surgery_step/cauterize,
	)
	target_mobtypes = list(/mob/living/carbon/human)
	possible_locs = list(BODY_ZONE_CHEST, BODY_ZONE_HEAD)

/datum/surgery_step/sew_organ
	name = "Sew organ"
	implements = list(
		TOOL_SUTURE = 80,
	)
	target_mobtypes = list(/mob/living/carbon/human)
	time = 5 SECONDS
	surgery_flags = SURGERY_INCISED | SURGERY_RETRACTED
	surgery_flags_blocked = SURGERY_CONSTRUCT
	skill_min = SKILL_LEVEL_APPRENTICE
	skill_median = SKILL_LEVEL_JOURNEYMAN
	preop_sound = 'sound/foley/sewflesh.ogg'
	success_sound = 'sound/surgery/organ2.ogg'
	failure_sound = 'sound/surgery/organ1.ogg'

/datum/surgery_step/sew_organ/tool_check(mob/user, obj/item/tool)
	. = ..()
	var/obj/item/needle/needle = tool
	if(istype(needle) && !needle.infinite && needle.stringamt < 1)
		return FALSE

/datum/surgery_step/sew_organ/validate_bodypart(mob/user, mob/living/carbon/target, obj/item/bodypart/bodypart, target_zone)
	. = ..()
	if(!.)
		return
	return !!get_torn_organ(target, target_zone)

/datum/surgery_step/sew_organ/proc/get_torn_organ(mob/living/carbon/target, target_zone)
	var/list/reachable = target.getorganszone(target_zone, TRUE)
	for(var/datum/wound/lethal/hole in target.get_bodypart(check_zone(target_zone))?.wounds)
		var/obj/item/organ/pierced = hole.get_target_organ()
		if((pierced in reachable) && !pierced.is_destroyed())
			return pierced
	var/obj/item/organ/worst
	for(var/obj/item/organ/organ in reachable)
		if(organ.damage > (worst ? worst.damage : 0) && !organ.is_destroyed())
			worst = organ
	return worst

/datum/surgery_step/sew_organ/preop(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	var/obj/item/organ/organ = get_torn_organ(target, target_zone)
	display_results(user, target, span_notice("I begin to sew up [target]'s [organ.name]..."),
		span_notice("[user] begins to sew up [target]'s [organ.name]."),
		span_notice("[user] begins to sew something inside [target]'s [parse_zone(target_zone)]."))
	return TRUE

/datum/surgery_step/sew_organ/success(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	var/obj/item/organ/organ = get_torn_organ(target, target_zone)
	if(!organ)
		return FALSE
	var/obj/item/needle/needle = tool
	if(istype(needle))
		needle.use(1)
	var/obj/item/bodypart/bodypart = target.get_bodypart(check_zone(target_zone))
	for(var/datum/wound/lethal/hole in bodypart.wounds?.Copy())
		if(hole.get_target_organ() == organ)
			hole.heal_wound(hole.whp)
	organ.setOrganDamage(0)
	display_results(user, target, span_notice("I sew up [target]'s [organ.name]."),
		span_notice("[user] sews up [target]'s [organ.name]."),
		span_notice("[user] finishes sewing inside [target]'s [parse_zone(target_zone)]."))
	return TRUE
