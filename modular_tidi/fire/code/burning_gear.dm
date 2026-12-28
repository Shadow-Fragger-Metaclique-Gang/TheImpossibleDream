GLOBAL_LIST_INIT(gear_fire_materials, list(
	"fur" = list(70, 20, 3),
	"cloth" = list(60, 30, 3),
	"padded" = list(45, 60, 3),
	"leather" = list(20, 90, 1),
))

GLOBAL_LIST_INIT(gear_flame_damage, list(1, 3, 6))

GLOBAL_LIST_INIT(gear_fire_zones, list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))

/mob/living/carbon/human
	var/next_hiss = 0

/obj/effect/temp_visual/fire_flash
	icon = 'icons/mob/OnFire.dmi'
	icon_state = "Generic_mob_burning"
	layer = ABOVE_MOB_LAYER
	duration = 8

/obj/item/clothing
	var/never_burns = FALSE

/obj/item/clothing/cloak/templar/astratan
	never_burns = TRUE

/obj/item/clothing/cloak/templar/astratancleric
	never_burns = TRUE

/obj/item/clothing/suit/roguetown/shirt/robe/astrata
	never_burns = TRUE

/obj/item/clothing/suit/roguetown/shirt/robe/priest
	never_burns = TRUE

/obj/item/clothing/head/roguetown/roguehood/astrata
	never_burns = TRUE

/obj/item/clothing/head/roguetown/priestmask
	never_burns = TRUE

/obj/item/clothing/head/roguetown/roguehood/lich_sectarian
	never_burns = TRUE

/obj/item/clothing/suit/roguetown/armor/vestments_padded/lich
	never_burns = TRUE

/obj/item/clothing/suit/roguetown/armor/gambeson/baotha
	never_burns = TRUE

/obj/item/clothing/wrists/roguetown/bracers/leather/baotha
	never_burns = TRUE

/obj/item/clothing/neck/roguetown/coif/baotha
	never_burns = TRUE

/obj/item/clothing/under/roguetown/skirt/baotha
	never_burns = TRUE

/obj/item/clothing/suit/roguetown/shirt/blamellar
	never_burns = TRUE

/obj/item/clothing/suit/roguetown/shirt/ilamellar
	never_burns = TRUE

/obj/item/clothing/cloak/donator_goldmaillekini
	never_burns = TRUE

/obj/item/clothing/cloak/scaledcloak
	never_burns = TRUE

/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward/dragonhide
	never_burns = TRUE

/obj/item/clothing/head/roguetown/helmet/leather/saiga
	never_burns = TRUE

/obj/item/clothing/head/roguetown/decoration/gazelleskull
	never_burns = TRUE

/obj/item/clothing/head/roguetown/decoration/broche
	never_burns = TRUE

/obj/item/clothing/head/roguetown/circlet
	never_burns = TRUE

/obj/item/clothing/mask/rogue/iamcrystalclear
	never_burns = TRUE

/obj/item/clothing/shoes/roguetown/anklets
	never_burns = TRUE

/obj/item/clothing/wrists/roguetown/gem
	never_burns = TRUE

/obj/item/clothing/neck/necklace/dope
	never_burns = TRUE

/obj/item/clothing/accessory/medal
	never_burns = TRUE

/obj/item/clothing/Initialize(mapload)
	. = ..()
	if(fire_material())
		resistance_flags = (resistance_flags & ~FIRE_PROOF) | FLAMMABLE

/obj/item/clothing/proc/fire_material()
	if(never_burns || (resistance_flags & INDESTRUCTIBLE))
		return null
	var/material = armor_material || guess_armor_material()
	switch(material)
		if("fur", "leather")
			return material
		if("padded")
			return has_armor_value() ? "padded" : "cloth"
	if(!material && sewrepair && !anvilrepair)
		return "cloth"
	return null

/obj/item/clothing/proc/burnt_out(zone)
	return obj_broken || get_zone_integrity_ratio(zone) <= 0

/obj/item/clothing
	var/scorch = 0
	var/unscorched_color

/obj/item/clothing/proc/add_scorch(amount)
	if(round(clamp(scorch + amount, 0, 1) * GEAR_SCORCH_STEPS) == round(scorch * GEAR_SCORCH_STEPS))
		scorch = clamp(scorch + amount, 0, 1)
		return
	if(!round(scorch * GEAR_SCORCH_STEPS))
		unscorched_color = color
	scorch = clamp(scorch + amount, 0, 1)
	show_scorch()
	update_slot_icon()

/obj/item/clothing/proc/show_scorch()
	if(islist(unscorched_color))
		return
	color = round(scorch * GEAR_SCORCH_STEPS) ? BlendRGB(unscorched_color || "#ffffff", GEAR_SCORCH_COLOR, round(scorch * GEAR_SCORCH_STEPS) / GEAR_SCORCH_STEPS * GEAR_SCORCH_DEPTH) : unscorched_color

/obj/item/clothing/update_atom_colour()
	. = ..()
	if(round(scorch * GEAR_SCORCH_STEPS))
		unscorched_color = color
		show_scorch()

/obj/item/clothing/obj_fix(mob/user, full_repair = TRUE)
	. = ..()
	if(full_repair && scorch)
		add_scorch(-scorch)

/obj/item/clothing/fire_act(added, maxstacks)
	var/mob/living/wearer = loc
	if(isliving(wearer) && HAS_TRAIT(wearer, TRAIT_NO_IGNITE) && !(src in wearer.held_items))
		return
	. = ..()
	if(resistance_flags & ON_FIRE)
		add_scorch(GEAR_SCORCH_LIT)

/obj/item/clothing/proc/burn_zone(zone, fraction)
	add_scorch(fraction * GEAR_SCORCH_RATE)
	if(!has_zone_integrity(zone))
		take_damage(max(1, max_integrity * (1 - integrity_failure) * fraction), BURN, "fire", FALSE, null, 100)
		return
	smoulder(zone, fraction)
	if(zone == BODY_ZONE_CHEST && !QDELETED(src) && !obj_broken && has_zone_integrity(BODY_ZONE_PRECISE_GROIN) && get_zone_integrity(BODY_ZONE_PRECISE_GROIN) > 0)
		smoulder(BODY_ZONE_PRECISE_GROIN, fraction)

/obj/item/clothing
	var/reacts_to_damage = FALSE

/obj/item/clothing/suit/roguetown/armor/regenerating
	reacts_to_damage = TRUE

/obj/item/clothing/suit/roguetown/armor/manual/arcyne_ward
	reacts_to_damage = TRUE

/obj/item/clothing/mask/rogue/goblin_mask
	reacts_to_damage = TRUE

/obj/item/clothing/barding/drider
	reacts_to_damage = TRUE

/obj/item/clothing/proc/smoulder(zone, fraction)
	var/zone_max = get_zone_max_integrity(zone)
	var/amount = max(1, zone_max * fraction)
	var/integrity = get_zone_integrity(zone)
	var/remaining = integrity - amount
	var/mob/wearer = loc
	if(reacts_to_damage || obj_broken || polished || remaining <= 0 || !ismob(wearer) || wearer.client || comp_lookup?[COMSIG_OBJ_TAKE_DAMAGE] || CEILING(integrity / zone_max * 4, 1) != CEILING(remaining / zone_max * 4, 1))
		damage_zone(zone, amount, BURN, "fire", FALSE, 100)
		return
	zone_integrity[CANONICAL_INTEGRITY_ZONE(zone)] = remaining
	update_overall_integrity()

/obj/item/clothing/proc/keep_burning()
	if(QDELETED(src))
		return
	fire_act()
	var/mob/living/holder = loc
	if(isliving(holder) && (src in holder.held_items))
		holder.face_hazard("fire")
		holder.apply_damage(GEAR_HAND_SCORCH, BURN, (holder.get_held_index_of_item(src) % 2) ? BODY_ZONE_L_ARM : BODY_ZONE_R_ARM)
		to_chat(holder, span_userdanger("The burning [name] sears my hand!"))

/obj/item/clothing/equipped(mob/user, slot)
	. = ..()
	if(!(resistance_flags & ON_FIRE) || !ishuman(user))
		return
	var/mob/living/carbon/human/wearer = user
	if(!(src in wearer.gear_layers()))
		return
	extinguish()
	wearer.relight(src)

/mob/living/proc/set_alight(strength = 1, zone)
	if(strength <= 0 || QDELETED(src) || HAS_TRAIT(src, TRAIT_NOFIRE) || HAS_TRAIT(src, TRAIT_NO_IGNITE) || ("lava" in weather_immunities) || has_status_effect(/datum/status_effect/buff/emberward))
		return FALSE
	var/blamed = !live_harm_source() && face_hazard("fire")
	var/was_burning = on_fire
	. = catch_fire(strength, zone)
	if(. && !was_burning)
		new /obj/effect/temp_visual/fire_flash(get_turf(src))
	if(blamed)
		pause_harm()

/mob/living/proc/engulf(zone)
	return set_alight(GEAR_ENGULF_STRENGTH, zone)

/mob/living/carbon/human/engulf(zone)
	if(QDELETED(src) || HAS_TRAIT(src, TRAIT_NOFIRE) || HAS_TRAIT(src, TRAIT_NO_IGNITE) || ("lava" in weather_immunities) || has_status_effect(/datum/status_effect/buff/emberward))
		return FALSE
	zone = check_zone(zone || pick(GLOB.gear_fire_zones))
	if(!get_bodypart(zone))
		return FALSE
	var/obj/item/clothing/layer = next_layer(zone)
	var/list/stats = layer?.fire_material() ? GLOB.gear_fire_materials[layer.fire_material()] : null
	if(layer && !stats)
		return FALSE
	var/blamed = !live_harm_source() && face_hazard("fire")
	var/datum/status_effect/fire_handler/fire_stacks/gear/fire = gear_fire()
	if(layer)
		fire?.light_gear(layer, zone, stats[3])
	else
		fire?.light_skin(zone, SKIN_FLAME_TICKS + GEAR_ENGULF_STRENGTH)
	if(blamed)
		pause_harm()
	return !!fire

/mob/living/proc/catch_fire(strength, zone)
	var/datum/status_effect/fire_handler/fire_stacks/afterburn/burn = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/afterburn)
	if(burn)
		burn.adjust_stacks(strength * AFTERBURN_TICKS_PER_STRENGTH)
	else
		apply_status_effect(/datum/status_effect/fire_handler/fire_stacks/afterburn, strength * AFTERBURN_TICKS_PER_STRENGTH)
	return TRUE

/mob/living/carbon/human/catch_fire(strength, zone)
	. = FALSE
	var/zones_lit = clamp(CEILING(strength / 3, 1), 1, length(GLOB.gear_fire_zones))
	if(zone)
		zone = check_zone(zone)
	for(var/i in 1 to zones_lit)
		if(light_zone(zone || pick(GLOB.gear_fire_zones), strength))
			. = TRUE
		zone = null

/mob/living/carbon/human/proc/gear_layers()
	return list(cloak, backr, backl, head, wear_mask, wear_neck, wear_armor, wear_wrists, gloves, shoes, wear_pants, wear_shirt)

/mob/living/carbon/human/proc/next_layer(zone, obj/item/clothing/above)
	var/passed = !above
	for(var/obj/item/clothing/layer in gear_layers())
		if(!passed)
			passed = layer == above
			continue
		if(zone2covered(zone, layer.body_parts_covered_dynamic) && !layer.burnt_out(zone))
			return layer

/mob/living/carbon/human/proc/metal_beneath(zone, obj/item/clothing/above)
	var/obj/item/clothing/layer = next_layer(zone, above)
	while(layer)
		if(!layer.fire_material())
			return TRUE
		layer = next_layer(zone, layer)
	return FALSE

/mob/living/carbon/human/proc/gear_fire()
	RETURN_TYPE(/datum/status_effect/fire_handler/fire_stacks/gear)
	return has_status_effect(/datum/status_effect/fire_handler/fire_stacks/gear) || apply_status_effect(/datum/status_effect/fire_handler/fire_stacks/gear, 0)

/mob/living/carbon/human/proc/light_zone(zone, strength)
	if(!get_bodypart(zone))
		return FALSE
	var/obj/item/clothing/layer = next_layer(zone)
	if((layer ? layer.wetness : skin_wetness) >= WET_FIREPROOF)
		if(layer)
			layer.wetness -= strength * WET_LOSS_PER_FLAME
		else
			skin_wetness -= strength * WET_LOSS_PER_FLAME
		if(world.time >= next_hiss)
			next_hiss = world.time + 10 SECONDS
			visible_message(span_notice("The flames hiss out against [src]'s [layer ? "wet clothes" : "wet skin"]."))
		return FALSE
	var/datum/status_effect/fire_handler/fire_stacks/gear/fire
	if(!layer)
		fire = gear_fire()
		fire?.light_skin(zone, SKIN_FLAME_TICKS + strength)
		return !!fire
	var/list/stats = GLOB.gear_fire_materials[layer.fire_material()]
	if(!stats || !prob(stats[1] * strength))
		return FALSE
	fire = gear_fire()
	fire?.light_gear(layer, zone, strength >= 3 ? 2 : 1)
	return !!fire

/mob/living/carbon/human/proc/relight(obj/item/clothing/item)
	if(!item.fire_material() || HAS_TRAIT(src, TRAIT_NO_IGNITE))
		return
	for(var/zone in GLOB.gear_fire_zones)
		if(zone2covered(zone, item.body_parts_covered_dynamic) && !item.burnt_out(zone))
			gear_fire()?.light_gear(item, zone, 1)

/mob/living/proc/pat_out(mob/living/carbon/helper)
	var/datum/status_effect/fire_handler/fire_stacks/gear/fire = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/gear)
	if(!fire)
		return FALSE
	helper.visible_message(span_warning("[helper] beats at the flames on [src]!"), span_warning("I beat at the flames on [src]!"))
	playsound(src, 'sound/items/firesnuff.ogg', 60, TRUE)
	fire.pat_down()
	var/mob/living/carbon/human/handy = helper
	if(!ishuman(helper) || !handy.gloves)
		helper.face_hazard("fire")
		helper.apply_damage(GEAR_HAND_SCORCH, BURN, (helper.active_hand_index % 2) ? BODY_ZONE_L_ARM : BODY_ZONE_R_ARM)
	return TRUE

/mob/living/proc/smother_flames(mob/living/user, obj/item/blanket)
	var/datum/status_effect/fire_handler/fire_stacks/gear/fire = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/gear)
	if(!fire)
		return FALSE
	user.changeNext_move(CLICK_CD_MELEE)
	user.visible_message(span_warning("[user] smothers the flames on [src] with [blanket]!"), span_warning("I smother the flames on [src] with [blanket]!"))
	playsound(src, 'sound/items/firesnuff.ogg', 80, TRUE)
	fire.douse(GEAR_FIRE_SMOTHER)
	return TRUE

/obj/item/clothing/cloak/attack(mob/living/M, mob/living/user)
	if(isliving(M) && !user.cmode && M.smother_flames(user, src))
		return TRUE
	return ..()

/obj/item/bodypart/proc/queue_charred_bone(charred = TRUE)
	if(!burn_was_maxed || skeletonized || !is_organic_limb())
		return
	addtimer(CALLBACK(src, PROC_REF(burn_to_bone), owner.live_harm_source(), owner.damage_record?.means, charred), 0)

/obj/item/bodypart/proc/is_spent_bone()
	return skeletonized && burn_dam >= max_damage && owner?.stat == DEAD

/obj/item/bodypart/proc/char_in_flames(damage)
	queue_charred_bone()
	var/datum/wound/burn/charred/wound = add_wound(/datum/wound/burn/charred, FALSE, FALSE, damage)
	if(istype(wound))
		owner.visible_message(wound.get_crit_message(owner, src))

/datum/status_effect/fire_handler/fire_stacks/gear
	id = "fire_stacks_gear"
	var/list/burning = list()
	var/list/shielded = list()
	var/list/skin = list()
	var/list/heat = list()
	var/ticking = FALSE

/datum/status_effect/fire_handler/fire_stacks/gear/on_creation(mob/living/new_owner, new_stacks, forced = FALSE)
	. = ..()
	if(!QDELETED(src) && owner)
		ignite(TRUE)

/datum/status_effect/fire_handler/fire_stacks/gear/adjust_stacks(new_stacks)
	if(new_stacks < 0)
		douse(-new_stacks)

/datum/status_effect/fire_handler/fire_stacks/gear/on_remove()
	for(var/obj/item/clothing/item in burning.Copy())
		forget_gear(item)
	return ..()

/datum/status_effect/fire_handler/fire_stacks/gear/proc/claim_blame()
	harm_source = owner.live_harm_source() || harm_source

/datum/status_effect/fire_handler/fire_stacks/gear/proc/light_skin(zone, ticks)
	claim_blame()
	if(!skin[zone])
		to_chat(owner, span_userdanger("The fire licks at my bare [parse_zone(zone)]!"))
	skin[zone] = max(skin[zone], ticks)
	recount()

/datum/status_effect/fire_handler/fire_stacks/gear/proc/light_gear(obj/item/clothing/item, zone, level)
	claim_blame()
	var/list/zones = burning[item]
	if(!zones)
		zones = list()
		burning[item] = zones
		shielded[item] = list()
		RegisterSignal(item, COMSIG_ITEM_DROPPED, PROC_REF(gear_removed))
		RegisterSignal(item, COMSIG_PARENT_QDELETING, PROC_REF(gear_gone))
		item.add_overlay(GLOB.fire_overlay, TRUE)
		playsound(owner, 'sound/misc/enflame.ogg', 80, TRUE)
		owner.visible_message(span_danger("[owner]'s [item.name] catches fire!"), span_userdanger("My [item.name] catches fire!"))
	var/list/stats = GLOB.gear_fire_materials[item.fire_material()]
	zones[zone] = clamp(level, zones[zone], stats ? stats[3] : 1)
	var/mob/living/carbon/human/victim = owner
	shielded[item][zone] = victim.metal_beneath(zone, item)
	recount()

/datum/status_effect/fire_handler/fire_stacks/gear/proc/forget_gear(obj/item/clothing/item)
	UnregisterSignal(item, list(COMSIG_ITEM_DROPPED, COMSIG_PARENT_QDELETING))
	burning -= item
	shielded -= item
	if(!QDELETED(item))
		item.cut_overlay(GLOB.fire_overlay, TRUE)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/gear_removed(obj/item/clothing/item, mob/user)
	SIGNAL_HANDLER
	if(QDELETED(src) || !burning[item])
		return
	forget_gear(item)
	addtimer(CALLBACK(item, TYPE_PROC_REF(/obj/item/clothing, keep_burning)), 0)
	recount()
	die_out()

/datum/status_effect/fire_handler/fire_stacks/gear/proc/gear_gone(obj/item/clothing/item)
	SIGNAL_HANDLER
	forget_gear(item)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/die_out()
	if(ticking || length(burning) || length(skin))
		return FALSE
	qdel(src)
	return TRUE

/datum/status_effect/fire_handler/fire_stacks/gear/proc/douse(amount)
	if(QDELETED(src))
		return
	for(var/obj/item/clothing/item in burning)
		var/list/zones = burning[item]
		for(var/zone in zones)
			if(amount <= 0)
				break
			var/taken = min(amount, zones[zone])
			amount -= taken
			zones[zone] -= taken
	for(var/zone in skin)
		if(amount <= 0)
			break
		amount--
		skin[zone] = 0
	clear_dead_flames()
	recount()
	die_out()

/datum/status_effect/fire_handler/fire_stacks/gear/proc/pat_down()
	douse(GEAR_FIRE_PAT)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/roll_out()
	douse(GEAR_FIRE_ROLL)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/splash(volume)
	douse(CEILING(volume * GEAR_FIRE_SPLASH_PER_UNIT, 1))

/datum/status_effect/fire_handler/fire_stacks/gear/proc/clear_dead_flames()
	for(var/i in length(burning) to 1 step -1)
		var/obj/item/clothing/item = burning[i]
		if(QDELETED(item))
			burning.Cut(i, i + 1)
			continue
		var/list/zones = burning[item]
		for(var/j in length(zones) to 1 step -1)
			if(zones[zones[j]] <= 0)
				zones.Cut(j, j + 1)
		if(!length(zones))
			forget_gear(item)
	for(var/i in length(skin) to 1 step -1)
		if(skin[skin[i]] <= 0)
			skin.Cut(i, i + 1)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/recount()
	var/total = length(skin)
	for(var/obj/item/clothing/item in burning)
		var/list/zones = burning[item]
		for(var/zone in zones)
			total += zones[zone]
	if(total != stacks)
		set_stacks(total)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/burn_through(obj/item/clothing/item, zone)
	var/mob/living/carbon/human/victim = owner
	var/obj/item/clothing/layer = victim.next_layer(zone, item.loc == victim ? item : null)
	if(!layer)
		light_skin(zone, SKIN_FLAME_TICKS)
	else if(layer.fire_material())
		light_gear(layer, zone, 1)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/burn_gear(obj/item/clothing/item)
	var/list/stats = GLOB.gear_fire_materials[item.fire_material()]
	var/list/zones = burning[item]
	if(!stats)
		for(var/zone in zones)
			zones[zone] = 0
		return
	var/fraction = 2 / stats[2]
	for(var/zone in zones)
		var/level = zones[zone]
		if(level <= 0)
			continue
		heat[zone] = max(heat[zone], GLOB.gear_flame_damage[CEILING(level, 1)] * (shielded[item][zone] ? GEAR_METAL_SHIELD_MULT : 1))
		item.burn_zone(zone, fraction)
		if(QDELETED(item))
			return
		if(item.burnt_out(zone))
			zones[zone] = 0
			burn_through(item, zone)
			if(!burning[item])
				return
			continue
		if(!burning[item])
			return
		if(level < stats[3] && prob(GEAR_FLAME_GROW_CHANCE))
			zones[zone] = min(level + 1, stats[3])
		if(prob(GEAR_FLAME_SPREAD_CHANCE * level))
			var/target_zone = pick(GLOB.gear_fire_zones)
			if(!zones[target_zone] && zone2covered(target_zone, item.body_parts_covered_dynamic) && !item.burnt_out(target_zone))
				light_gear(item, target_zone, 1)

/datum/status_effect/fire_handler/fire_stacks/gear/proc/burn_flesh()
	var/mob/living/carbon/human/victim = owner
	if(victim.get_thermal_protection() >= FIRE_IMMUNITY_MAX_TEMP_PROTECT)
		return
	var/multiplier = (HAS_TRAIT(victim, TRAIT_FIRE_RESIST) ? 0.5 : 1) * victim.dna.species.heatmod * victim.physiology.heat_mod
	if(multiplier <= 0)
		return
	var/redraw = FALSE
	var/injured = !!victim.client
	for(var/zone in heat)
		var/damage = heat[zone] * multiplier
		var/obj/item/bodypart/part = damage > 0 && victim.get_bodypart(zone)
		if(!part || part.is_spent_bone())
			continue
		var/burn_was = part.burn_dam
		redraw |= part.receive_damage(0, damage, updating_health = FALSE, wounds_handled = TRUE)
		injured ||= part.burn_dam != burn_was
		part.sear(damage)
		if(prob(GEAR_CHAR_PER_DAMAGE * damage + GEAR_CHAR_FULL_BURN * part.burn_dam / part.max_damage))
			part.char_in_flames(damage)
		if(QDELETED(src) || QDELETED(victim))
			return
	if(injured)
		victim.updatehealth()
	if(redraw)
		victim.update_damage_overlays()
	if(victim.stat < UNCONSCIOUS && prob(GEAR_FIRE_SCREAM_CHANCE))
		victim.emote("firescream")

/datum/status_effect/fire_handler/fire_stacks/gear/tick(wait)
	if(!ishuman(owner) || HAS_TRAIT(owner, TRAIT_NOFIRE))
		qdel(src)
		return
	if(owner.surrendering)
		owner.resist_fire()
		if(QDELETED(src))
			return
	ticking = TRUE
	for(var/zone in GLOB.gear_fire_zones)
		heat[zone] = 0
	for(var/zone in skin)
		heat[zone] = GLOB.gear_flame_damage[1]
		skin[zone]--
	for(var/obj/item/clothing/item in burning)
		if(QDELETED(item) || item.loc != owner)
			forget_gear(item)
			continue
		burn_gear(item)
	burn_flesh()
	if(QDELETED(src))
		return
	ticking = FALSE
	clear_dead_flames()
	recount()
	if(die_out())
		return
	var/turf/location = get_turf(owner)
	location?.hotspot_expose(700, 5, TRUE)

/datum/status_effect/fire_handler/fire_stacks/afterburn
	id = "fire_stacks_afterburn"
	stack_limit = AFTERBURN_MAX_TICKS

/datum/status_effect/fire_handler/fire_stacks/afterburn/on_creation(mob/living/new_owner, new_stacks, forced = FALSE)
	. = ..()
	if(!QDELETED(src) && owner)
		ignite(TRUE)

/datum/status_effect/fire_handler/fire_stacks/afterburn/tick(wait)
	if(owner.stat == DEAD || stacks <= 0 || HAS_TRAIT(owner, TRAIT_NOFIRE))
		qdel(src)
		return
	owner.adjustFireLoss(AFTERBURN_DAMAGE)
	if(QDELETED(src))
		return
	adjust_stacks(-1)
	if(stacks <= 0)
		qdel(src)
