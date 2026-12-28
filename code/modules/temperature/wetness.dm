/obj/item
	var/warmth = 0

/obj/item/clothing
	var/absorbency
	var/left_wet_at = 0

/obj/item/clothing/cloak/raincloak
	absorbency = 0.15

/obj/item/clothing/cloak/wickercloak
	absorbency = 0.15

/obj/item/clothing/head/hooded/rainhood
	absorbency = 0.15

/obj/item/clothing/proc/get_absorbency()
	if(isnull(absorbency))
		switch(armor_material || guess_armor_material())
			if("leather")
				absorbency = 0.4
			if("fur")
				absorbency = 0.6
			if("padded")
				absorbency = 1
			else
				absorbency = (sewrepair && !anvilrepair) ? 1 : 0
	return absorbency

/obj/item/clothing/proc/soak(amount)
	var/rate = get_absorbency()
	if(!rate)
		return
	wetness = amount >= 100 ? 100 : min(100, wetness + amount * rate)

/obj/item/clothing/proc/dry_off_body()
	if(!left_wet_at)
		return
	wetness = max(0, wetness - (world.time - left_wet_at) / DRYING_OFF_BODY)
	left_wet_at = world.time

/obj/item/clothing/equipped(mob/user, slot)
	. = ..()
	dry_off_body()
	left_wet_at = 0

/obj/item/clothing/dropped(mob/user)
	. = ..()
	if(wetness)
		left_wet_at = world.time

/obj/item/clothing/proc/describe_warmth()
	switch(warmth)
		if(12 to INFINITY)
			. = span_info("It would keep out the bitterest <b>cold</b>.")
		if(6 to 12)
			. = span_info("It is <b>warm</b>.")
		if(3 to 6)
			. = span_info("It offers a little warmth.")

/obj/item/clothing/proc/describe_wetness()
	dry_off_body()
	switch(wetness)
		if(75 to INFINITY)
			. = span_warning("It is soaked through.")
		if(35 to 75)
			. = span_warning("It is wet.")
		if(10 to 35)
			. = span_notice("It is damp.")

/mob/living
	var/skin_wetness = 0

/obj/item/clothing
	var/draped_over = 0

/obj/item/clothing/cloak
	draped_over = CHEST

/obj/item/proc/absorb_water(locations, amount)
	return amount

/obj/item/clothing/absorb_water(locations, amount)
	var/covered = body_parts_covered | draped_over
	if(!(covered & locations))
		return amount
	soak(amount)
	if(amount >= 100 || !(covered & CHEST))
		return amount
	return amount * (1 - 0.9 * min(1, insulation / SHELTERING_INSULATION) * (1 - wetness / 100))

/mob/living/carbon/human/proc/wet_gear(locations, amount)
	var/beneath = amount
	if(cloak)
		beneath = cloak.absorb_water(locations, beneath)
	if(wear_armor)
		beneath = wear_armor.absorb_water(locations, beneath)
	if(wear_shirt)
		beneath = wear_shirt.absorb_water(locations, beneath)
	wear_pants?.absorb_water(locations, beneath)
	head?.absorb_water(locations, amount)
	wear_mask?.absorb_water(locations, amount)
	wear_neck?.absorb_water(locations, amount)
	gloves?.absorb_water(locations, amount)
	shoes?.absorb_water(locations, amount)
	wear_wrists?.absorb_water(locations, amount)
	if(locations & CHEST)
		skin_wetness = min(100, skin_wetness + beneath)

#define COUNT_WARMTH(layer) \
	if(layer?.warmth) { \
		if(layer.wetness) { \
			layer.wetness = max(0, layer.wetness - drying); \
		} \
		. += layer.warmth * (1 - layer.wetness * WET_WARMTH_LOSS) * (layer.obj_broken ? 0.5 : 1); \
	}

/mob/living/carbon/human/proc/get_worn_warmth(drying = 0)
	. = 0
	COUNT_WARMTH(cloak)
	COUNT_WARMTH(wear_armor)
	COUNT_WARMTH(wear_shirt)
	COUNT_WARMTH(wear_pants)
	COUNT_WARMTH(shoes)
	COUNT_WARMTH(gloves)
	COUNT_WARMTH(head)
	COUNT_WARMTH(wear_neck)
	COUNT_WARMTH(wear_mask)
	COUNT_WARMTH(wear_wrists)
	COUNT_WARMTH(backr)
	COUNT_WARMTH(backl)
	COUNT_WARMTH(skin_armor)

#undef COUNT_WARMTH

/mob/living/proc/get_insulation()
	return 1

/mob/living/carbon/human/get_insulation()
	return 1 - min(get_worn_warmth(), INSULATION_FULL) / INSULATION_FULL * INSULATION_MAX_SHIELD
