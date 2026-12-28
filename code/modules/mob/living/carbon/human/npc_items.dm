/// Checks if melee should wait for the weapon search
/mob/living/carbon/human/proc/npc_melee_waits_for_weapon()
	if(!npc_needs_weapon())
		return FALSE
	var/unreachable = ai_bb_get(AIBLK_UNREACHABLE_WEAPON)
	for(var/obj/item/rogueweapon/nearby_weapon in view(7, src))
		if(isturf(nearby_weapon.loc) && nearby_weapon != unreachable)
			return TRUE
	return FALSE

/// Returns a better weapon in view
/mob/living/carbon/human/proc/npc_find_better_weapon(weapon_type, search_range)
	if(incapacitated())
		return null
	if(!npc_needs_weapon())
		return null
	var/obj/item/held_item = get_active_held_item()
	if(istype(held_item, /obj/item/rogueweapon/shield))
		swap_hand()
		held_item = get_active_held_item()
	var/list/weapons = list()
	var/unreachable = ai_bb_get(AIBLK_UNREACHABLE_WEAPON)
	for(var/obj/item/local_candidate in oview(search_range, src))
		if(!istype(local_candidate, weapon_type) || local_candidate == unreachable || !npc_in_post(get_turf(local_candidate)))
			continue
		if(held_item && held_item.force >= local_candidate.force)
			continue
		weapons += local_candidate
	if(length(weapons))
		return pick(weapons)
	return null

/// Checks if an item is a weapon worth getting
/mob/living/carbon/human/proc/npc_weapon_wanted(atom/movable/checking, weapon_type)
	if(checking == src || incapacitated() || !npc_needs_weapon() || checking == ai_bb_get(AIBLK_UNREACHABLE_WEAPON))
		return FALSE
	if(!istype(checking, weapon_type) || !npc_in_post(get_turf(checking)))
		return FALSE
	var/obj/item/held_item = get_active_held_item()
	if(istype(held_item, /obj/item/rogueweapon/shield))
		held_item = get_inactive_held_item()
	if(held_item)
		if(istype(held_item, /obj/item/rogueweapon/shield))
			return FALSE
		var/obj/item/candidate = checking
		if(held_item.force >= candidate.force)
			return FALSE
	return TRUE

/mob/living/carbon/human/proc/npc_equip_weapon(obj/item/target)
	if(incapacitated() || QDELETED(target) || !isturf(target.loc))
		return FALSE
	return put_in_hands(target)

/// Checks if the inventory takes this item
/mob/living/proc/npc_loot_wanted(obj/item/candidate)
	if(!candidate.flags_ai_inventory)
		return FALSE
	if(istype(candidate, /obj/item/gun))
		return FALSE
	if(istype(candidate, /obj/item/rogueweapon) && !(candidate.flags_ai_inventory & AI_ITEM_THROWING))
		return FALSE
	if(candidate.anchored)
		return FALSE
	if(HAS_TRAIT(candidate, TRAIT_NODROP))
		return FALSE
	return TRUE

/mob/living/proc/npc_loot_candidate(scan_range, list/blacklist)
	for(var/obj/item/candidate in view(scan_range, src))
		if(!isturf(candidate.loc))
			continue
		if(blacklist && (candidate in blacklist))
			continue
		if(!npc_loot_wanted(candidate) || !npc_in_post(candidate.loc))
			continue
		return candidate
	return null

/// Stores loot in a container
/mob/living/proc/npc_loot_pick_up(obj/item/target, datum/component/ai_inventory_manager/inv)
	if(QDELETED(target) || !isturf(target.loc))
		return FALSE
	if(incapacitated() || !Adjacent(target) || !inv)
		return FALSE
	var/slot_flag = inv.find_space_for(target)
	if(!slot_flag)
		visible_message(span_notice("[src] looks at [target] but has no room for it."))
		return NPC_LOOT_NO_ROOM
	var/obj/item/container = inv.container_refs[slot_flag]
	var/datum/component/storage/STR = container?.GetComponent(/datum/component/storage)
	if(!STR)
		return FALSE
	STR.handle_item_insertion(target, prevent_warning = TRUE, user = src)
	return TRUE

/mob/living/carbon/human/proc/npc_can_use_items()
	return !HAS_TRAIT(src, TRAIT_CHUNKYFINGERS)

/mob/living/carbon/human/proc/npc_needs_weapon()
	return npc_can_use_items() && !ai_npc_has_weapon(src)

/proc/ai_npc_has_weapon(mob/living/carbon/human/pawn)
	if(!istype(pawn))
		return FALSE
	var/archer = pawn.npc_is_archer()
	for(var/obj/item/held in pawn.held_items)
		if(istype(held, /obj/item/rogueweapon/shield))
			continue
		if(istype(held, /obj/item/rogueweapon) || (!archer && istype(held, /obj/item/gun)))
			return TRUE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = _find_archer_bow(pawn)
	if(!archer)
		return !!bow
	if(bow && (bow.chambered || _quiver_has_ammo(pawn)))
		return TRUE
	var/datum/component/ai_inventory_manager/inventory = pawn.GetComponent(/datum/component/ai_inventory_manager)
	return !!inventory?.find_melee_weapon()
