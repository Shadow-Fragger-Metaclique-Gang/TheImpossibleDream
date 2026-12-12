/// Whether melee stands aside for the weapon search: the NPC is unarmed and a weapon lies on the floor in view.
/mob/living/carbon/human/proc/npc_melee_waits_for_weapon()
	if(ai_npc_has_weapon(src))
		return FALSE
	for(var/obj/item/rogueweapon/nearby_weapon in view(7, src))
		if(isturf(nearby_weapon.loc))
			return TRUE
	return FALSE

/// A random weapon of `weapon_type` in view that hits harder than the active hand's item, swapping a shield out of the active hand first; null when already armed.
/mob/living/carbon/human/proc/npc_find_better_weapon(weapon_type, search_range)
	if(incapacitated())
		return null
	if(ai_npc_has_weapon(src))
		return null
	var/obj/item/held_item = get_active_held_item()
	if(istype(held_item, /obj/item/rogueweapon/shield))
		swap_hand()
		held_item = get_active_held_item()
	var/list/weapons = list()
	for(var/obj/item/local_candidate in oview(search_range, src))
		if(!istype(local_candidate, weapon_type))
			continue
		if(held_item && held_item.force >= local_candidate.force)
			continue
		weapons += local_candidate
	if(length(weapons))
		return pick(weapons)
	return null

/// Whether an item that came into view is a weapon worth fetching, the test the weapon watch applies to each arrival.
/mob/living/carbon/human/proc/npc_weapon_wanted(atom/movable/checking, weapon_type)
	if(checking == src || incapacitated() || ai_npc_has_weapon(src))
		return FALSE
	if(!istype(checking, weapon_type))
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

/// Picks a weapon up off the floor into a hand.
/mob/living/carbon/human/proc/npc_equip_weapon(obj/item/target)
	if(incapacitated() || QDELETED(target) || !isturf(target.loc))
		return FALSE
	return put_in_hands(target)

/// Whether a floor item is loot the NPC's inventory takes: inventory-flagged, not a gun, not a melee weapon unless it is thrown, and loose.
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

/// The first wanted loot on the floor in view that is not blacklisted, or null.
/mob/living/proc/npc_loot_candidate(scan_range, list/blacklist)
	for(var/obj/item/candidate in view(scan_range, src))
		if(!isturf(candidate.loc))
			continue
		if(blacklist && (candidate in blacklist))
			continue
		if(!npc_loot_wanted(candidate))
			continue
		return candidate
	return null

/// Stows adjacent loot in an inventory container: TRUE when stowed, NPC_LOOT_NO_ROOM when nothing has space for it, otherwise FALSE.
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

/proc/ai_npc_has_weapon(mob/living/carbon/human/pawn)
	if(!istype(pawn))
		return FALSE
	for(var/obj/item/held in pawn.held_items)
		if(istype(held, /obj/item/rogueweapon/shield))
			continue
		if(istype(held, /obj/item/rogueweapon) || istype(held, /obj/item/gun))
			return TRUE
	if(_find_archer_bow(pawn))
		return TRUE
	return FALSE
