/mob/proc/ai_perform_emote(emote_text)
	var/custom = findtext(emote_text, " ") || !length(GLOB.emote_list[LOWER_TEXT(emote_text)])
	emote(emote_text, intentional = custom)

/mob/proc/ai_answer_reinforcements(mob/howler, atom/threat)
	ai_bb_insert_lazylist(AIBLK_BASIC_MOB_RETALIATE_LIST, threat)
	ai_bb_set(AIBLK_BASIC_MOB_REINFORCEMENT_TARGET, howler)
	if(!ismob(threat))
		return
	var/datum/component/ai_aggro_system/aggro_comp = GetComponent(/datum/component/ai_aggro_system)
	if(!aggro_comp)
		return
	aggro_comp.add_threat_to_mob_capped(threat, AGGRO_CALL_FOR_HELP_THREAT, AGGRO_CALL_FOR_HELP_THREAT)
	ai_wake_for_combat()

/mob/proc/has_ai_brain()
	return ai_root

/mob/proc/ai_blackboard()
	return ai_root?.blackboard

/mob/proc/ai_bb_get(key)
	return ai_root?.blackboard[key]

/mob/proc/ai_bb_set(key, thing)
	ai_root?.set_blackboard_key(key, thing)

/mob/proc/ai_bb_clear(key)
	ai_root?.clear_blackboard_key(key)

/mob/proc/ai_bb_insert_lazylist(key, thing)
	ai_root?.insert_blackboard_key_lazylist(key, thing)

/mob/proc/ai_cancel_actions()
	ai_root?.cancel_actions()

/mob/proc/ai_wake_for_combat()
	ai_root?.wake_for_combat()

/mob/proc/ai_recalculate_idle()
	if(ai_root?.ai_status)
		ai_root.recalculate_idle()

/mob/proc/ai_advance_movement_cooldown()
	ai_root?.advance_next_move_tick()

/mob/proc/ai_remove_brain()
	if(ai_root)
		SSai.Unregister(src)

/mob/living/ai_remove_brain()
	bt_tree = null
	return ..()

/mob/proc/ai_life_suspended()
	return ai_root?.ai_status == AI_STATUS_OFF

/mob/proc/ai_current_status()
	return ai_root?.ai_status

/mob/living/carbon/human/proc/upgrade_ai_tree(tree_type)
	if(HAS_TRAIT(src, TRAIT_AI_DISABLED))
		return
	if(istype(ai_root?.possessed_tree, tree_type))
		return
	bt_tree = tree_type
	init_ai_root(tree_type)

/mob/proc/ai_calm_down()
	if(!ai_root)
		return
	ai_bb_clear(AIBLK_BASIC_MOB_RETALIATE_LIST)
	ai_bb_clear(AIBLK_BASIC_MOB_CURRENT_TARGET)
	ai_bb_clear(AIBLK_HIGHEST_THREAT_MOB)
	var/list/board = ai_blackboard()
	if(length(board[AIBLK_MOB_AGGRO_TABLE]))
		board[AIBLK_MOB_AGGRO_TABLE] = list()
	ai_cancel_actions()

/mob/proc/ai_set_status(new_status)
	if(ai_root?.ai_status)
		ai_root.set_ai_status(new_status)

/mob/proc/ai_reset_status()
	if(ai_root?.ai_status)
		ai_root.reset_ai_status()

/mob/proc/ai_give_brain(tree_type)
	return

/mob/living/ai_give_brain(tree_type)
	bt_tree = tree_type
	init_ai_root(tree_type)

/mob/proc/ai_append_tail(tail)
	if(ai_root)
		ai_root.blackboard[AIBLK_APPENDED] |= tail

/mob/proc/ai_drop_tail(tail)
	if(ai_root)
		ai_root.blackboard[AIBLK_APPENDED] &= ~tail
