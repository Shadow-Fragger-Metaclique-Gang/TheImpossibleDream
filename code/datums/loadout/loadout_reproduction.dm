#define LOADOUT_DBLOCK_MULT 0.5
#define LOADOUT_DR_MULT 0.6
#define LOADOUT_FORCE_MULT 0.7
#define LOADOUT_WDEFENSE_MULT 0.5

/datum/loadout_item
	var/keep_loadout_stats = FALSE

/obj/item/proc/apply_loadout_reproduction()
	if(desc)
		desc += " This item carries no value, save to its owner."
	else
		desc = "This item carries no value, save to its owner."

	if(istype(src, /obj/item/clothing))
		var/obj/item/clothing/clothing = src
		var/datum/armor/item_armor = clothing.armor
		if(istype(item_armor) && (item_armor.blunt > 0 || item_armor.slash > 0 || item_armor.stab > 0 || item_armor.piercing > 0 || item_armor.fire > 0))
			clothing.armor = item_armor.setRating(
				loadout_reduced_rating(item_armor.blunt, LOADOUT_DR_MULT),
				loadout_reduced_rating(item_armor.slash, LOADOUT_DBLOCK_MULT),
				loadout_reduced_rating(item_armor.stab, LOADOUT_DBLOCK_MULT),
				loadout_reduced_rating(item_armor.piercing, LOADOUT_DBLOCK_MULT),
			)
			var/variance = round(ARMOR_INT_CHEST_LIGHT_BASE * 0.1)
			max_integrity = min(max_integrity, ARMOR_INT_CHEST_LIGHT_BASE + rand(-variance, variance))

	if(force > 0)
		force = round(force * LOADOUT_FORCE_MULT)
	if(force_wielded > 0)
		force_wielded = round(force_wielded * LOADOUT_FORCE_MULT)
	if(wdefense > 0)
		wdefense = round(wdefense * LOADOUT_WDEFENSE_MULT)
		wdefense_dynamic = wdefense

	obj_integrity = max_integrity

/proc/loadout_reduced_rating(rating, multiplier)
	if(rating <= 0)
		return 0
	return max(1, round(rating * multiplier))

#undef LOADOUT_DBLOCK_MULT
#undef LOADOUT_DR_MULT
#undef LOADOUT_FORCE_MULT
#undef LOADOUT_WDEFENSE_MULT
