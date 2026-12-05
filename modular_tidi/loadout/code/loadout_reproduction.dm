// Based on Ratwood 2.0's loadout item handling: items taken from the loadout stash are weakened copies of the real thing.

/// Armor ratings are reduced by this much (to a minimum of 1 if the item had any protection).
#define LOADOUT_ARMOR_RATING_PENALTY 2
/// Weapon force (one- and two-handed) is multiplied by this.
#define LOADOUT_FORCE_MULT 0.7
/// Weapon defense is multiplied by this.
#define LOADOUT_WDEFENSE_MULT 0.5

/datum/loadout_item
	/// If TRUE, items from this loadout entry keep their normal stats instead of being weakened.
	var/keep_loadout_stats = FALSE

/// Weakens a freshly spawned stash item if it came from a loadout entry.
/// Items from other stash sources (special traits, quirks) are left alone.
/proc/surrealis_apply_loadout_reproduction(obj/item/spawned_item, loadout_name, item_path)
	if(!istype(spawned_item))
		return
	var/datum/loadout_item/loadout_item = GLOB.loadout_items_by_name[loadout_name]
	if(!loadout_item || loadout_item.path != item_path || loadout_item.keep_loadout_stats)
		return
	spawned_item.apply_loadout_reproduction()

/// Turns this item into a loadout reproduction: weaker armor, weaker weapon stats, and a note on examine.
/obj/item/proc/apply_loadout_reproduction()
	if(desc)
		desc += " This item carries no value, save to its owner."
	else
		desc = "This item carries no value, save to its owner."

	if(istype(src, /obj/item/clothing))
		var/obj/item/clothing/clothing = src
		var/datum/armor/item_armor = clothing.armor
		if(istype(item_armor) && (item_armor.blunt > 0 || item_armor.slash > 0 || item_armor.stab > 0 || item_armor.piercing > 0 || item_armor.fire > 0))
			if(clothing.armor_class != ARMOR_CLASS_NONE)
				clothing.armor_class = ARMOR_CLASS_LIGHT
			clothing.armor = item_armor.setRating(
				loadout_reduced_rating(item_armor.blunt),
				loadout_reduced_rating(item_armor.slash),
				loadout_reduced_rating(item_armor.stab),
				loadout_reduced_rating(item_armor.piercing),
			)
			// Light chest armor integrity with some variance, never raising an item above its original durability.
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

/// Returns an armor rating reduced by the loadout penalty, keeping at least 1 if it had any protection.
/proc/loadout_reduced_rating(rating)
	if(rating <= 0)
		return 0
	return max(1, rating - LOADOUT_ARMOR_RATING_PENALTY)

#undef LOADOUT_ARMOR_RATING_PENALTY
#undef LOADOUT_FORCE_MULT
#undef LOADOUT_WDEFENSE_MULT
