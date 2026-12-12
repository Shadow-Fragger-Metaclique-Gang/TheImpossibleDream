/// Whether a restrained NPC struggles against its restraints this think pass.
/mob/living/carbon/proc/npc_break_restraints_wanted(seconds_per_tick)
	if(!handcuffed && !legcuffed)
		return FALSE
	return SPT_PROB(50, seconds_per_tick)

/// Struggles against the worn restraints, sleeping for the struggle; FALSE when the NPC cannot.
/mob/living/carbon/proc/npc_break_restraints()
	if(incapacitated(ignore_restraints = TRUE))
		return FALSE
	if(handcuffed)
		cuff_resist(handcuffed)
	else if(legcuffed)
		cuff_resist(legcuffed)
	else
		return FALSE
	return TRUE

/// Whether the NPC holds a two-hander it has not wielded while a hand is free.
/mob/living/proc/npc_wield_wanted()
	var/obj/item/active = get_active_held_item()
	var/obj/item/inactive = get_inactive_held_item()
	if(active && inactive)
		return FALSE
	return (active?.gripped_intents && !active.wielded) || (inactive?.gripped_intents && !inactive.wielded)

/// Wields a held two-hander, moving it to the active hand first when it sits in a free off hand.
/mob/living/proc/npc_wield()
	var/obj/item/active = get_active_held_item()
	var/obj/item/inactive = get_inactive_held_item()
	var/obj/item/to_wield = null
	if(active?.gripped_intents && !active.wielded)
		to_wield = active
	else if(inactive?.gripped_intents && !inactive.wielded)
		to_wield = inactive
	if(!to_wield)
		return FALSE
	if(to_wield == inactive && !active)
		// Wielding needs the off hand free, so a two-hander held there has to move to the active hand first.
		swap_hand()
	to_wield.wield(src)
	return TRUE

/// Whether the NPC struggles free this think pass, given whether its last struggle left it still caught.
/mob/living/proc/npc_resist_wanted(still_resisting)
	return still_resisting || SHOULD_RESIST(src)

/// Struggles once and returns whether the NPC is still caught afterwards.
/mob/living/proc/npc_resist()
	execute_resist()
	return !QDELETED(src) && SHOULD_RESIST(src)

/// Whether a resting NPC gets up this think pass.
/mob/living/proc/npc_stand_wanted(seconds_per_tick)
	if(IsKnockdown() || IsStun() || IsParalyzed())
		return FALSE
	return SHOULD_STAND(src) && SPT_PROB(50, seconds_per_tick) && !HAS_TRAIT(src, TRAIT_FLOORED) && !stat

/// The trunk to climb when the target stands on a branch of a tree rooted on this NPC's level, or null.
/mob/living/carbon/human/proc/npc_climb_trunk_for(atom/target)
	if(!target)
		return null
	var/turf/my_turf = get_turf(src)
	var/turf/their_turf = get_turf(target)
	if(!my_turf || !their_turf || their_turf.z != my_turf.z + 1)
		return null
	if(!istransparentturf(their_turf))
		return null
	var/obj/structure/flora/newbranch/the_branch = locate() in their_turf
	if(!the_branch)
		return null
	var/obj/structure/flora/newtree/the_tree = locate() in get_step_multiz(the_branch, REVERSE_DIR(the_branch.dir)|DOWN)
	if(!the_tree || the_tree.z != my_turf.z)
		return null
	return the_tree

/// Climbs the trunk from beside it, sleeping for the climb; FALSE when there is no open space above to climb into.
/mob/living/carbon/human/proc/npc_climb_tree(obj/structure/flora/newtree/trunk)
	if(QDELETED(trunk))
		return FALSE
	var/turf/above = get_step_multiz(src, UP)
	if(!istype(above, /turf/open/transparent/openspace))
		return FALSE
	walk(src, 0)
	trunk.attack_hand(src)
	return TRUE
