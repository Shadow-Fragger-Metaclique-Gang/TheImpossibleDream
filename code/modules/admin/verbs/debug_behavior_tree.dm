GLOBAL_LIST_EMPTY(aiblk_hash_lookup)

/proc/reverse_lookup_hash(hash_value)
	if(!isnum(hash_value))
		return "[hash_value]"

	if(!length(GLOB.aiblk_hash_lookup))
		GLOB.aiblk_hash_lookup = list(
			"[AIBLK_ABILITY_COMMITTED_UNTIL]" = "AIBLK_ABILITY_COMMITTED_UNTIL", "[AIBLK_ABYSSAL_RETALIATION]" = "AIBLK_ABYSSAL_RETALIATION",
			"[AIBLK_ACTION_TIMEOUT]" = "AIBLK_ACTION_TIMEOUT", "[AIBLK_LAST_ATTACKED_AT]" = "AIBLK_LAST_ATTACKED_AT", "[AIBLK_LAST_ATTACKER]" = "AIBLK_LAST_ATTACKER",
			"[AIBLK_AGGRO_RANGE]" = "AIBLK_AGGRO_RANGE", "[AIBLK_AI_ALERT_MODE_UNTIL]" = "AIBLK_AI_ALERT_MODE_UNTIL",
			"[AIBLK_APPENDED]" = "AIBLK_APPENDED", "[AIBLK_ARCHER_NPC_AIM_LOCK_TURF]" = "AIBLK_ARCHER_NPC_AIM_LOCK_TURF",
			"[AIBLK_ARCHER_NPC_AIM_RELEASE]" = "AIBLK_ARCHER_NPC_AIM_RELEASE", "[AIBLK_ARCHER_NPC_BOW]" = "AIBLK_ARCHER_NPC_BOW",
			"[AIBLK_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY]" = "AIBLK_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY", "[AIBLK_ARCHER_NPC_HOLD_UNTIL]" = "AIBLK_ARCHER_NPC_HOLD_UNTIL",
			"[AIBLK_ARCHER_NPC_NEXT_SHOT]" = "AIBLK_ARCHER_NPC_NEXT_SHOT", "[AIBLK_ARCHER_NPC_QUIVER]" = "AIBLK_ARCHER_NPC_QUIVER",
			"[AIBLK_ARCHER_NPC_REPOSITION_TURF]" = "AIBLK_ARCHER_NPC_REPOSITION_TURF", "[AIBLK_ARCHER_NPC_REPOSITION_UNTIL]" = "AIBLK_ARCHER_NPC_REPOSITION_UNTIL",
			"[AIBLK_ARCHER_NPC_MELEEING]" = "AIBLK_ARCHER_NPC_MELEEING", "[AIBLK_ARCHER_NPC_TARGET_ARROW]" = "AIBLK_ARCHER_NPC_TARGET_ARROW",
			"[AIBLK_ARMOR_CLASS]" = "AIBLK_ARMOR_CLASS", "[AIBLK_BASIC_FOODS]" = "AIBLK_BASIC_FOODS",
			"[AIBLK_BASIC_MOB_COCOON_TARGET]" = "AIBLK_BASIC_MOB_COCOON_TARGET", "[AIBLK_BASIC_MOB_CORPSE_TARGET]" = "AIBLK_BASIC_MOB_CORPSE_TARGET",
			"[AIBLK_BASIC_MOB_CURRENT_TARGET]" = "AIBLK_BASIC_MOB_CURRENT_TARGET", "[AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION]" = "AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION",
			"[AIBLK_BASIC_MOB_FLEEING]" = "AIBLK_BASIC_MOB_FLEEING", "[AIBLK_BASIC_MOB_FLEE_TARGET]" = "AIBLK_BASIC_MOB_FLEE_TARGET",
			"[AIBLK_BASIC_MOB_FOOD_TARGET]" = "AIBLK_BASIC_MOB_FOOD_TARGET", "[AIBLK_BASIC_MOB_NEXT_FLEEING]" = "AIBLK_BASIC_MOB_NEXT_FLEEING",
			"[AIBLK_BASIC_MOB_REINFORCEMENTS_COOLDOWN]" = "AIBLK_BASIC_MOB_REINFORCEMENTS_COOLDOWN", "[AIBLK_BASIC_MOB_REINFORCEMENT_TARGET]" = "AIBLK_BASIC_MOB_REINFORCEMENT_TARGET",
			"[AIBLK_BASIC_MOB_RETALIATE_LIST]" = "AIBLK_BASIC_MOB_RETALIATE_LIST", "[AIBLK_BASIC_MOB_TAMED]" = "AIBLK_BASIC_MOB_TAMED",
			"[AIBLK_CALL_FOR_HELP_COOLDOWN]" = "AIBLK_CALL_FOR_HELP_COOLDOWN", "[AIBLK_CHOSEN_ACTION]" = "AIBLK_CHOSEN_ACTION",
			"[AIBLK_COCOONING]" = "AIBLK_COCOONING", "[AIBLK_COCOON_ACTIVE]" = "AIBLK_COCOON_ACTIVE",
			"[AIBLK_COCOON_PERFORM_AT]" = "AIBLK_COCOON_PERFORM_AT", "[AIBLK_COCOON_READY_AT]" = "AIBLK_COCOON_READY_AT",
			"[AIBLK_COCOON_SEARCH_READY_AT]" = "AIBLK_COCOON_SEARCH_READY_AT", "[AIBLK_COMBAT_QUEUE]" = "AIBLK_COMBAT_QUEUE",
			"[AIBLK_CORPSE_READY_AT]" = "AIBLK_CORPSE_READY_AT", "[AIBLK_CORPSE_SEARCH_FIELD]" = "AIBLK_CORPSE_SEARCH_FIELD",
			"[AIBLK_CORPSE_SEARCH_READY_AT]" = "AIBLK_CORPSE_SEARCH_READY_AT", "[AIBLK_CURRENT_PET_TARGET]" = "AIBLK_CURRENT_PET_TARGET",
			"[AIBLK_DEADITE_MIGRATION_PATH]" = "AIBLK_DEADITE_MIGRATION_PATH", "[AIBLK_DEADITE_MIGRATION_TARGET]" = "AIBLK_DEADITE_MIGRATION_TARGET",
			"[AIBLK_DEADITE_TRAVEL_TARGET]" = "AIBLK_DEADITE_TRAVEL_TARGET", "[AIBLK_EATING]" = "AIBLK_EATING",
			"[AIBLK_EAT_READY_AT]" = "AIBLK_EAT_READY_AT", "[AIBLK_EAT_RESULT]" = "AIBLK_EAT_RESULT",
			"[AIBLK_ENGAGE_AT]" = "AIBLK_ENGAGE_AT", "[AIBLK_FAILED_PATH_DEST]" = "AIBLK_FAILED_PATH_DEST",
			"[AIBLK_FAILED_PATH_TIME]" = "AIBLK_FAILED_PATH_TIME", "[AIBLK_FLEE_TO]" = "AIBLK_FLEE_TO",
			"[AIBLK_FOLLOW_TARGET]" = "AIBLK_FOLLOW_TARGET", "[AIBLK_FOOD_READY_AT]" = "AIBLK_FOOD_READY_AT",
			"[AIBLK_FOOD_SEARCH_FIELD]" = "AIBLK_FOOD_SEARCH_FIELD", "[AIBLK_FOOD_SEARCH_READY_AT]" = "AIBLK_FOOD_SEARCH_READY_AT",
			"[AIBLK_FORCED_ATTACK_ZONE]" = "AIBLK_FORCED_ATTACK_ZONE", "[AIBLK_FRIENDS_LIST]" = "AIBLK_FRIENDS_LIST",
			"[AIBLK_GRAB_REACTION_AT]" = "AIBLK_GRAB_REACTION_AT", "[AIBLK_GRAB_REACTION_GRABBER]" = "AIBLK_GRAB_REACTION_GRABBER",
			"[AIBLK_HELD_CONSUMABLE]" = "AIBLK_HELD_CONSUMABLE", "[AIBLK_HIGHEST_THREAT_MOB]" = "AIBLK_HIGHEST_THREAT_MOB",
			"[AIBLK_HUMAN_NPC_CURRENT_INTENT_ATTACKS_LEFT]" = "AIBLK_HUMAN_NPC_CURRENT_INTENT_ATTACKS_LEFT", "[AIBLK_HUMAN_NPC_FEINT_COOLDOWN]" = "AIBLK_HUMAN_NPC_FEINT_COOLDOWN",
			"[AIBLK_HUMAN_NPC_HARASS_COOLDOWN]" = "AIBLK_HUMAN_NPC_HARASS_COOLDOWN", "[AIBLK_HUMAN_NPC_HARASS_MODE]" = "AIBLK_HUMAN_NPC_HARASS_MODE",
			"[AIBLK_HUMAN_NPC_HARASS_RETREATING]" = "AIBLK_HUMAN_NPC_HARASS_RETREATING", "[AIBLK_HUMAN_NPC_JUMP_COOLDOWN]" = "AIBLK_HUMAN_NPC_JUMP_COOLDOWN",
			"[AIBLK_HUMAN_NPC_LAST_ATTACK_ZONE]" = "AIBLK_HUMAN_NPC_LAST_ATTACK_ZONE", "[AIBLK_HUMAN_NPC_SPECIAL_EVAL_AT]" = "AIBLK_HUMAN_NPC_SPECIAL_EVAL_AT",
			"[AIBLK_HUMAN_NPC_SWINGS_TAKEN]" = "AIBLK_HUMAN_NPC_SWINGS_TAKEN", "[AIBLK_HUMAN_NPC_SWINGS_TARGET]" = "AIBLK_HUMAN_NPC_SWINGS_TARGET",
			"[AIBLK_HUMAN_NPC_TECHNIQUE_CD]" = "AIBLK_HUMAN_NPC_TECHNIQUE_CD", "[AIBLK_HUMAN_NPC_WEAKPOINT]" = "AIBLK_HUMAN_NPC_WEAKPOINT",
			"[AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER]" = "AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER", "[AIBLK_KICK_ACTIVE]" = "AIBLK_KICK_ACTIVE",
			"[AIBLK_KICK_COOLDOWN]" = "AIBLK_KICK_COOLDOWN", "[AIBLK_KICK_READY_AT]" = "AIBLK_KICK_READY_AT",
			"[AIBLK_LAST_HIT_TIME]" = "AIBLK_LAST_HIT_TIME", "[AIBLK_LAST_RANGED_ATTACKER]" = "AIBLK_LAST_RANGED_ATTACKER",
			"[AIBLK_LAST_RANGED_HIT_TIME]" = "AIBLK_LAST_RANGED_HIT_TIME", "[AIBLK_LAST_TARGET_SWITCH_TIME]" = "AIBLK_LAST_TARGET_SWITCH_TIME",
			"[AIBLK_LEAP_TICK]" = "AIBLK_LEAP_TICK", "[AIBLK_LEASH_CELL]" = "AIBLK_LEASH_CELL",
			"[AIBLK_LEASH_TURF]" = "AIBLK_LEASH_TURF", "[AIBLK_LOOT_BLACKLIST]" = "AIBLK_LOOT_BLACKLIST",
			"[AIBLK_LOOT_NEXT_SCAN]" = "AIBLK_LOOT_NEXT_SCAN", "[AIBLK_LOOT_TARGET]" = "AIBLK_LOOT_TARGET",
			"[AIBLK_MAIN_TARGET]" = "AIBLK_MAIN_TARGET", "[AIBLK_MELEE_APPROACH]" = "AIBLK_MELEE_APPROACH",
			"[AIBLK_MELEE_PREPARED]" = "AIBLK_MELEE_PREPARED", "[AIBLK_MELEE_READY_AT]" = "AIBLK_MELEE_READY_AT",
			"[AIBLK_MIGRATION_STEP_READY_AT]" = "AIBLK_MIGRATION_STEP_READY_AT", "[AIBLK_MINION_MODE]" = "AIBLK_MINION_MODE",
			"[AIBLK_MINION_PASS]" = "AIBLK_MINION_PASS", "[AIBLK_MOB_AGGRO_TABLE]" = "AIBLK_MOB_AGGRO_TABLE",
			"[AIBLK_MOB_EQUIP_TARGET]" = "AIBLK_MOB_EQUIP_TARGET", "[AIBLK_UNREACHABLE_WEAPON]" = "AIBLK_UNREACHABLE_WEAPON", "[AIBLK_MOVE_GOAL]" = "AIBLK_MOVE_GOAL",
			"[AIBLK_OBSTACLE_BASH_TARGET]" = "AIBLK_OBSTACLE_BASH_TARGET", "[AIBLK_OBSTACLE_BASH_UNTIL]" = "AIBLK_OBSTACLE_BASH_UNTIL",
			"[AIBLK_OBSTACLE_READY_AT]" = "AIBLK_OBSTACLE_READY_AT", "[AIBLK_OBSTACLE_TARGETING_WHITELIST]" = "AIBLK_OBSTACLE_TARGETING_WHITELIST",
			"[AIBLK_PATH_ATTEMPTS]" = "AIBLK_PATH_ATTEMPTS", "[AIBLK_PET_TARGETING_DATUM]" = "AIBLK_PET_TARGETING_DATUM",
			"[AIBLK_THINK_HOLD]" = "AIBLK_THINK_HOLD", "[AIBLK_THINK_HOLDER]" = "AIBLK_THINK_HOLDER",
			"[AIBLK_PURSUIT_HOLD]" = "AIBLK_PURSUIT_HOLD", "[AIBLK_PURSUIT_LAST_KNOWN_LOC]" = "AIBLK_PURSUIT_LAST_KNOWN_LOC", "[AIBLK_PURSUIT_LAST_SEEN_AT]" = "AIBLK_PURSUIT_LAST_SEEN_AT",
			"[AIBLK_PURSUIT_LOST_AT]" = "AIBLK_PURSUIT_LOST_AT", "[AIBLK_PURSUIT_MEMORY_AT]" = "AIBLK_PURSUIT_MEMORY_AT",
			"[AIBLK_PURSUIT_SEARCH_AT]" = "AIBLK_PURSUIT_SEARCH_AT", "[AIBLK_PURSUIT_SEARCH_FROM]" = "AIBLK_PURSUIT_SEARCH_FROM",
			"[AIBLK_PURSUIT_SEEN_TARGET]" = "AIBLK_PURSUIT_SEEN_TARGET", "[AIBLK_RAT_SUMMONING]" = "AIBLK_RAT_SUMMONING",
			"[AIBLK_RAT_SUMMON_READY]" = "AIBLK_RAT_SUMMON_READY", "[AIBLK_RECOVERING]" = "AIBLK_RECOVERING", "[AIBLK_RELOADING]" = "AIBLK_RELOADING", "[AIBLK_RELOADING_TURF]" = "AIBLK_RELOADING_TURF",
			"[AIBLK_ARCHER_NPC_LANE_SOUGHT]" = "AIBLK_ARCHER_NPC_LANE_SOUGHT", "[AIBLK_ARCHER_NPC_OPENING_SEEN]" = "AIBLK_ARCHER_NPC_OPENING_SEEN",
			"[AIBLK_ARCHER_NPC_OPENING_CHECK_AT]" = "AIBLK_ARCHER_NPC_OPENING_CHECK_AT", "[AIBLK_PATROL_AT]" = "AIBLK_PATROL_AT",
			"[AIBLK_RECOVER_READY_AT]" = "AIBLK_RECOVER_READY_AT", "[AIBLK_REINFORCEMENTS_EMOTE]" = "AIBLK_REINFORCEMENTS_EMOTE",
			"[AIBLK_REINFORCEMENTS_SAY]" = "AIBLK_REINFORCEMENTS_SAY", "[AIBLK_REPATH_READY_AT]" = "AIBLK_REPATH_READY_AT",
			"[AIBLK_RESISTING]" = "AIBLK_RESISTING", "[AIBLK_RETALIATE_ATTACKS_LEFT]" = "AIBLK_RETALIATE_ATTACKS_LEFT",
			"[AIBLK_RETALIATE_COOLDOWN]" = "AIBLK_RETALIATE_COOLDOWN", "[AIBLK_RETALIATE_READY_AT]" = "AIBLK_RETALIATE_READY_AT",
			"[AIBLK_SCANNED]" = "AIBLK_SCANNED", "[AIBLK_SCAN_READY_AT]" = "AIBLK_SCAN_READY_AT",
			"[AIBLK_SNEAK_FAILS]" = "AIBLK_SNEAK_FAILS", "[AIBLK_SWINGS_SINCE_CIRCLING]" = "AIBLK_SWINGS_SINCE_CIRCLING",
			"[AIBLK_SWING_AT]" = "AIBLK_SWING_AT", "[AIBLK_SWING_MODIFIERS]" = "AIBLK_SWING_MODIFIERS",
			"[AIBLK_SWING_TURF]" = "AIBLK_SWING_TURF", "[AIBLK_TARGETTING_DATUM]" = "AIBLK_TARGETTING_DATUM",
			"[AIBLK_TARGET_SCAN_READY_AT]" = "AIBLK_TARGET_SCAN_READY_AT", "[AIBLK_TARGET_UNTHOUGHT]" = "AIBLK_TARGET_UNTHOUGHT",
			"[AIBLK_TECH_HELP_QUEUED]" = "AIBLK_TECH_HELP_QUEUED", "[AIBLK_TECH_HELP_READY_AT]" = "AIBLK_TECH_HELP_READY_AT",
			"[AIBLK_TECH_KICK_QUEUED]" = "AIBLK_TECH_KICK_QUEUED", "[AIBLK_TECH_KICK_READY_AT]" = "AIBLK_TECH_KICK_READY_AT",
			"[AIBLK_TECH_LEAP_QUEUED]" = "AIBLK_TECH_LEAP_QUEUED", "[AIBLK_TECH_LEAP_READY_AT]" = "AIBLK_TECH_LEAP_READY_AT",
			"[AIBLK_TECH_THINK_AT]" = "AIBLK_TECH_THINK_AT", "[AIBLK_TECH_THROW_KNIFE]" = "AIBLK_TECH_THROW_KNIFE",
			"[AIBLK_TECH_THROW_READY_AT]" = "AIBLK_TECH_THROW_READY_AT", "[AIBLK_THREAT_THRESHOLD]" = "AIBLK_THREAT_THRESHOLD",
			"[AIBLK_THROW_WINDUP_UNTIL]" = "AIBLK_THROW_WINDUP_UNTIL", "[AIBLK_TRAVEL_DESTINATION]" = "AIBLK_TRAVEL_DESTINATION",
			"[AIBLK_UTIL_BOWING]" = "AIBLK_UTIL_BOWING", "[AIBLK_UTIL_BOW_READY_AT]" = "AIBLK_UTIL_BOW_READY_AT",
			"[AIBLK_UTIL_CHOICE]" = "AIBLK_UTIL_CHOICE", "[AIBLK_UTIL_CLIMB_READY_AT]" = "AIBLK_UTIL_CLIMB_READY_AT",
			"[AIBLK_UTIL_FIND_QUEUED]" = "AIBLK_UTIL_FIND_QUEUED", "[AIBLK_UTIL_FIND_TARGET]" = "AIBLK_UTIL_FIND_TARGET",
			"[AIBLK_UTIL_LOOT_READY_AT]" = "AIBLK_UTIL_LOOT_READY_AT", "[AIBLK_UTIL_RETRIEVE_READY_AT]" = "AIBLK_UTIL_RETRIEVE_READY_AT",
			"[AIBLK_UTIL_STRUGGLE_READY_AT]" = "AIBLK_UTIL_STRUGGLE_READY_AT", "[AIBLK_UTIL_STRUGGLING]" = "AIBLK_UTIL_STRUGGLING",
			"[AIBLK_UTIL_TRUNK]" = "AIBLK_UTIL_TRUNK", "[AIBLK_WANDER_POINT]" = "AIBLK_WANDER_POINT",
			"[AIBLK_WEAPON_SEARCH_FIELD]" = "AIBLK_WEAPON_SEARCH_FIELD", "[AIBLK_WEAPON_SEARCH_READY_AT]" = "AIBLK_WEAPON_SEARCH_READY_AT",
			"[AIBLK_WEAPON_TYPE]" = "AIBLK_WEAPON_TYPE"
		)

	var/key_str = "[hash_value]"
	return GLOB.aiblk_hash_lookup[key_str] || key_str

/proc/bt_debug_short_type(path)
	var/text = "[path]"
	var/last_slash = findlasttext(text, "/")
	if(last_slash)
		text = copytext(text, last_slash + 1)
	return text

/proc/bt_debug_value_text(value, depth = 0)
	if(isnull(value))
		return "null"
	if(isweakref(value))
		var/datum/weakref/ref = value
		var/datum/resolved = ref.resolve()
		return "weakref([resolved ? bt_debug_value_text(resolved, depth + 1) : "null"])"
	if(islist(value))
		var/list/items = value
		if(depth >= 2)
			return "list([length(items)])"
		var/list/parts = list()
		var/shown = 0
		for(var/entry in items)
			if(++shown > 8)
				parts += "..."
				break
			var/part = bt_debug_value_text(entry, depth + 1)
			if(!isnum(entry) && !isnull(items[entry]))
				part += " = [bt_debug_value_text(items[entry], depth + 1)]"
			parts += part
		return "list([length(items)]): [jointext(parts, ", ")]"
	if(isatom(value))
		var/atom/thing = value
		return "[thing] ([thing.type])"
	if(isdatum(value))
		var/datum/thing = value
		return "[thing.type]"
	return "[value]"

/datum/behavior_tree_view
	var/mob/living/target
	var/datum/behavior_tree/node/parallel/root/root
	var/client/viewer
	var/obj/effect/outline_image
	var/image/outline_holder
	var/list/selected_mobs = list()
	var/selecting_mode = FALSE
	var/turf/drag_start
	var/drag_finished_at = -1

/datum/behavior_tree_view/New(client/C)
	viewer = C
	selected_mobs = list()

/datum/behavior_tree_view/Destroy()
	cleanup()
	viewer = null
	return ..()

/datum/behavior_tree_view/proc/set_target(mob/living/M)
	if(outline_holder && viewer)
		viewer.images -= outline_holder
	if(outline_holder)
		outline_holder.vis_contents.Cut()
		outline_holder = null
	if(outline_image)
		qdel(outline_image)
		outline_image = null
	var/mob/living/old_target = target
	target = istype(M) && !QDELETED(M) ? M : null
	if(old_target && old_target != target && !selected_mobs[old_target])
		UnregisterSignal(old_target, COMSIG_PARENT_QDELETING)
	if(!target)
		root = null
		return

	root = target.ai_root
	RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(on_watched_deleted), override = TRUE)
	outline_holder = image(icon = 'icons/mob/roguehud64.dmi', loc = target, icon_state = "blank")
	outline_holder.override = TRUE
	outline_image = new
	outline_image.appearance = target.appearance
	outline_image.vis_flags |= VIS_INHERIT_DIR
	outline_image.filters = filter(type = "outline", size = 2, color = "#00ffff")
	outline_holder.vis_contents += outline_image
	if(viewer)
		viewer.images += outline_holder

/datum/behavior_tree_view/proc/on_watched_deleted(datum/source)
	SIGNAL_HANDLER
	if(selected_mobs[source])
		remove_from_selection(source)
	if(source == target)
		set_target(null)
	SStgui.update_uis(src)

/datum/behavior_tree_view/ui_state(mob/user)
	return ADMIN_STATE(R_DEBUG)

/datum/behavior_tree_view/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "BehaviorTreeDebug")
		ui.open()

/datum/behavior_tree_view/ui_static_data(mob/user)
	var/list/data = list()
	data["spawn_categories"] = get_spawn_categories()
	return data

/datum/behavior_tree_view/ui_data(mob/user)
	var/list/data = list()

	data["selected_count"] = length(selected_mobs)
	var/list/selected_list = list()
	for(var/mob/living/M as anything in selected_mobs)
		selected_list += M.name
	data["selected_mobs"] = selected_list
	data["selecting"] = selecting_mode
	data["mob_name"] = target ? target.name : ""
	data["blackboard"] = list()
	data["tree"] = null
	data["ai_state"] = null

	root = target?.ai_root
	if(QDELETED(root))
		root = null

	if(!target || !root)
		data["has_ai"] = FALSE
		data["mode"] = "none"
		return data

	data["has_ai"] = TRUE
	data["mode"] = "verdant"
	fill_verdant_data(data)
	return data

/datum/behavior_tree_view/proc/fill_verdant_data(list/data)
	var/list/ai_state = list()
	ai_state["has_target"] = root.target ? TRUE : FALSE
	ai_state["target_name"] = root.target ? "[root.target]" : "none"
	ai_state["target_stat"] = root.target && isliving(root.target) ? "[root.target:stat]" : "N/A"
	ai_state["has_move_destination"] = root.move_destination ? TRUE : FALSE
	ai_state["move_destination"] = root.move_destination ? "[root.move_destination]" : "none"
	ai_state["destination_same_as_target"] = (root.move_destination == root.target) ? TRUE : FALSE
	ai_state["path_length"] = length(root.path)
	ai_state["has_running_node"] = root.running_node ? TRUE : FALSE
	ai_state["running_node_type"] = root.running_node ? "[root.running_node.type]" : "none"
	ai_state["active_node_text"] = root.active_node_text ? "[root.active_node_text]" : "none"
	ai_state["next_think_tick"] = root.next_think_tick
	ai_state["next_move_tick"] = root.next_move_tick
	ai_state["world_time"] = world.time
	ai_state["can_think"] = (world.time >= root.next_think_tick) ? TRUE : FALSE
	ai_state["can_move"] = (world.time >= root.next_move_tick) ? TRUE : FALSE
	if(root.target)
		ai_state["distance_to_target"] = get_dist(target, root.target)
		ai_state["adjacent_to_target"] = target.Adjacent(root.target) ? TRUE : FALSE
	data["ai_state"] = ai_state
	data["blackboard"] = get_blackboard_rows(root.blackboard)
	data["tree"] = get_node_data(root)

/datum/behavior_tree_view/proc/get_blackboard_rows(list/board)
	var/list/rows = list()
	for(var/key in board)
		rows += list(list("key" = reverse_lookup_hash(key), "value" = bt_debug_value_text(board[key])))
	return rows

/datum/behavior_tree_view/proc/get_spawn_categories()
	var/static/list/categories
	if(categories)
		return categories

	var/list/humanoids = list()
	for(var/mob/living/carbon/human/path as anything in subtypesof(/mob/living/carbon/human))
		if(!initial(path.bt_tree))
			continue
		if(findtext("[path]", "bt_parity") || findtext("[path]", "bt_temp"))
			continue
		humanoids[spawn_entry_name(path, humanoids)] = "[path]"

	var/list/creatures = list()
	for(var/mob/living/simple_animal/path as anything in subtypesof(/mob/living/simple_animal))
		if(!initial(path.bt_tree))
			continue
		if(findtext("[path]", "bt_parity") || findtext("[path]", "bt_temp"))
			continue
		creatures[spawn_entry_name(path, creatures)] = "[path]"

	categories = list()
	categories["Humanoids"] = sortTim(humanoids, GLOBAL_PROC_REF(cmp_text_asc))
	categories["Creatures"] = sortTim(creatures, GLOBAL_PROC_REF(cmp_text_asc))
	return categories

/datum/behavior_tree_view/proc/spawn_entry_name(path, list/existing)
	var/mob/living/typed = path
	var/display = replacetext(replacetext("[initial(typed.name)]", "\improper", ""), "\proper", "")
	var/list/segments = splittext("[path]", "/")
	var/suffix = length(segments) >= 2 ? "[segments[length(segments) - 1]]/[segments[length(segments)]]" : "[path]"
	var/label = "[display] ([suffix])"
	if(existing[label])
		label = "[display] ([path])"
	return label

/datum/behavior_tree_view/proc/get_action_diagnostics(bt_action/action, mob/living/user)
	var/list/diag = list()

	if(!action || !user || !user.ai_root)
		return diag

	if(istype(action, /bt_action/check_think_valid))
		diag["user_stat"] = user.stat
		diag["is_dead"] = (user.stat == DEAD) ? TRUE : FALSE
		diag["world_time"] = world.time
		diag["next_think_tick"] = user.ai_root.next_think_tick
		diag["can_think"] = (world.time >= user.ai_root.next_think_tick) ? TRUE : FALSE
		diag["incapacitated"] = user.incapacitated(ignore_restraints = 1) ? TRUE : FALSE

	else if(istype(action, /bt_action/check_move_valid))
		diag["world_time"] = world.time
		diag["next_move_tick"] = user.ai_root.next_move_tick
		diag["can_move"] = (world.time >= user.ai_root.next_move_tick) ? TRUE : FALSE

	else if(istype(action, /bt_action/check_has_path))
		diag["has_path"] = length(user.ai_root.path) > 0 ? TRUE : FALSE
		diag["path_length"] = length(user.ai_root.path)

	diag["action_type"] = "[action.type]"

	return diag

/datum/behavior_tree_view/proc/get_node_data(datum/behavior_tree/node/N)
	if(!N)
		return null

	var/list/node_data = list()
	node_data["type"] = "[N.type]"
	node_data["state"] = N.node_state
	node_data["children"] = list()
	node_data["diagnostics"] = list()
	node_data["name"] = bt_debug_short_type(N.type)

	if(istype(N, /datum/behavior_tree/node/action))
		var/datum/behavior_tree/node/action/A = N
		if(A.my_action)
			node_data["name"] = bt_debug_short_type(A.my_action.type)
			node_data["diagnostics"] = get_action_diagnostics(A.my_action, target)

	else if(istype(N, /datum/behavior_tree/node/selector))
		var/datum/behavior_tree/node/selector/S = N
		for(var/datum/behavior_tree/node/child in S.my_nodes)
			var/child_data = get_node_data(child)
			if(child_data)
				node_data["children"] += list(child_data)

	else if(istype(N, /datum/behavior_tree/node/sequence))
		var/datum/behavior_tree/node/sequence/S = N
		for(var/datum/behavior_tree/node/child in S.my_nodes)
			var/child_data = get_node_data(child)
			if(child_data)
				node_data["children"] += list(child_data)

	else if(istype(N, /datum/behavior_tree/node/decorator))
		var/datum/behavior_tree/node/decorator/D = N
		if(D.child)
			var/child_data = get_node_data(D.child)
			if(child_data)
				node_data["children"] += list(child_data)

	else if(istype(N, /datum/behavior_tree/node/parallel))
		var/datum/behavior_tree/node/parallel/P = N
		for(var/datum/behavior_tree/node/child in P.my_nodes)
			var/child_data = get_node_data(child)
			if(child_data)
				node_data["children"] += list(child_data)

	return node_data

/datum/behavior_tree_view/ui_close(mob/user)
	. = ..()
	cleanup()

/datum/behavior_tree_view/proc/cleanup()
	set_target(null)
	clear_selections()
	stop_selecting()

/datum/behavior_tree_view/proc/start_selecting()
	if(!viewer)
		return
	viewer.click_intercept = src
	viewer.mouse_pointer_icon = 'icons/effects/mousemice/human_looking.dmi'
	selecting_mode = TRUE
	RegisterSignal(viewer, COMSIG_CLIENT_MOUSEDOWN, PROC_REF(on_mouse_down), override = TRUE)
	RegisterSignal(viewer, COMSIG_CLIENT_MOUSEUP, PROC_REF(on_mouse_up), override = TRUE)

/datum/behavior_tree_view/proc/stop_selecting()
	selecting_mode = FALSE
	drag_start = null
	if(!viewer)
		return
	UnregisterSignal(viewer, list(COMSIG_CLIENT_MOUSEDOWN, COMSIG_CLIENT_MOUSEUP))
	if(viewer.click_intercept == src)
		viewer.click_intercept = null
		viewer.mouse_pointer_icon = null
		viewer.mob?.update_mouse_pointer()

/datum/behavior_tree_view/proc/clear_selections()
	for(var/mob/living/M as anything in selected_mobs)
		if(M != target)
			UnregisterSignal(M, COMSIG_PARENT_QDELETING)
		var/image/sel_img = selected_mobs[M]
		if(viewer)
			viewer.images -= sel_img
	selected_mobs = list()

/datum/behavior_tree_view/proc/add_to_selection(mob/living/M)
	if(selected_mobs[M])
		return
	var/image/sel_img = new /image
	sel_img.override = TRUE
	sel_img.appearance = M.appearance
	sel_img.loc = M
	sel_img.filters += filter(type = "outline", size = 2, color = "#ffff00")
	selected_mobs[M] = sel_img
	RegisterSignal(M, COMSIG_PARENT_QDELETING, PROC_REF(on_watched_deleted), override = TRUE)
	if(viewer)
		viewer.images += sel_img

/datum/behavior_tree_view/proc/remove_from_selection(mob/living/M)
	var/image/sel_img = selected_mobs[M]
	if(!sel_img)
		return
	selected_mobs -= M
	if(M != target)
		UnregisterSignal(M, COMSIG_PARENT_QDELETING)
	if(viewer)
		viewer.images -= sel_img

/datum/behavior_tree_view/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("start_selecting")
			start_selecting()
			. = TRUE

		if("clear_selection")
			clear_selections()
			. = TRUE

		if("spawn_mob")
			var/path_string = params["path"]
			var/mob_path = text2path(path_string)
			if(!ispath(mob_path, /mob/living))
				to_chat(viewer.mob, span_warning("Path is not a mob: [path_string]"))
				return TRUE
			var/turf/spawn_loc = get_turf(viewer.mob)
			if(!spawn_loc)
				return TRUE
			var/mob/living/new_mob = new mob_path(spawn_loc)
			log_admin("[key_name(viewer)] spawned [mob_path] at [AREACOORD(spawn_loc)] from the behavior tree debugger.")
			to_chat(viewer.mob, span_notice("Spawned [new_mob.name] at your location"))
			. = TRUE

		if("delete_selected")
			var/count = 0
			for(var/mob/living/M as anything in selected_mobs)
				if(M.client)
					continue
				qdel(M)
				count++
			clear_selections()
			to_chat(viewer.mob, span_notice("Deleted [count] selected mobs"))
			. = TRUE

/datum/behavior_tree_view/proc/InterceptClickOn(mob/user, params, atom/target_atom)
	var/list/modifiers = params2list(params)
	if(modifiers["right"])
		stop_selecting()
		SStgui.update_uis(src)
		return TRUE

	if(istype(target_atom, /atom/movable/screen))
		return FALSE

	if(modifiers["shift"] && drag_finished_at == world.time)
		return TRUE

	var/mob/living/clicked_mob = null
	if(isliving(target_atom))
		clicked_mob = target_atom
	else
		var/turf/T = get_turf(target_atom)
		if(T)
			clicked_mob = locate(/mob/living) in T

	if(!clicked_mob)
		to_chat(user, span_warning("No mob found at that location."))
		return TRUE

	if(modifiers["ctrl"])
		if(selected_mobs[clicked_mob])
			remove_from_selection(clicked_mob)
		else
			add_to_selection(clicked_mob)
		SStgui.update_uis(src)
		return TRUE

	set_target(clicked_mob)
	stop_selecting()
	SStgui.update_uis(src)
	to_chat(user, span_notice("Now debugging behavior tree for: [clicked_mob.name]"))
	return TRUE

/datum/behavior_tree_view/proc/on_mouse_down(client/source, atom/object, location, control, params)
	SIGNAL_HANDLER
	var/list/modifiers = params2list(params)
	if(!modifiers["shift"] || !modifiers["left"])
		return NONE
	drag_start = get_turf(object)
	if(!drag_start)
		return NONE
	return COMPONENT_CLIENT_MOUSEDOWN_INTERCEPT

/datum/behavior_tree_view/proc/on_mouse_up(client/source, atom/object, location, control, params)
	SIGNAL_HANDLER
	if(!drag_start)
		return NONE

	var/turf/drag_end = get_turf(object)
	if(!drag_end || drag_end.z != drag_start.z)
		drag_start = null
		return NONE

	clear_selections()
	for(var/turf/T as anything in block(locate(min(drag_start.x, drag_end.x), min(drag_start.y, drag_end.y), drag_start.z), locate(max(drag_start.x, drag_end.x), max(drag_start.y, drag_end.y), drag_start.z)))
		for(var/mob/living/M in T)
			add_to_selection(M)

	drag_start = null
	drag_finished_at = world.time
	SStgui.update_uis(src)
	to_chat(source, span_notice("Selected [length(selected_mobs)] mobs"))
	return COMPONENT_CLIENT_MOUSEUP_INTERCEPT

/client/proc/debug_behavior_tree()
	set name = "Debug Behavior Tree"
	set category = "Debug"
	if(!check_rights(R_DEBUG))
		return
	var/datum/behavior_tree_view/BTV = new(src)
	BTV.ui_interact(mob)
