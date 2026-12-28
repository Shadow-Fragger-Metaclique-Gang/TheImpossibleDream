/obj/item/bodypart/examine(mob/user)
	. = ..()
	. += inspect_limb(user)

/obj/item/bodypart/head/examine(mob/user)
	. = ..()
	if(owner)
		return
	var/list/head_status = list()
	if(!brain)
		head_status += span_dead("The brain is missing.")
	/*
	else if(brain.suicided || brainmob?.suiciding)
		. += span_info("There's a pretty dumb expression on [real_name]'s face; they must have really hated life. There is no hope of recovery.")
	else if(brain.brain_death || brainmob?.health <= HEALTH_THRESHOLD_DEAD)
		. += span_info("")
	else if(brainmob)
		if(brainmob.get_ghost(FALSE, TRUE))
			. += span_info("Its muscles are still twitching slightly... It still seems to have a bit of life left to it.")
		else
			. += span_info("It seems particularly lifeless. Perhaps there'll be a chance for them later.")
	else if(brain?.decoy_override)
		. += span_info("It seems particularly lifeless. Perhaps there'll be a chance for them later.")
	else
		. += span_info("It seems completely devoid of life.")
	*/

	if(!eyes)
		head_status += span_warning("The eyes appear to be missing.")

	if(!ears)
		head_status += span_warning("The ears appear to be missing.")

	if(!tongue)
		head_status += span_warning("The tongue appears to be missing.")

	if(length(head_status))
		. += "<B>Organs:</B>"
		. += head_status

/obj/item/bodypart/proc/inspect_limb(mob/user)
	var/bodypart_status = list("<B>[capitalize(name)]:</B>")
	var/observer_privilege = isobserver(user)
	if(owner && disabled)
		switch(disabled)
			if(BODYPART_DISABLED_DAMAGE)
				bodypart_status += "[src] is numb to touch."
			if(BODYPART_DISABLED_PARALYSIS)
				bodypart_status += "[src] is limp."
			if(BODYPART_DISABLED_CLAMPED)
				bodypart_status += "[src] is clamped."
			else
				bodypart_status += "[src] is crippled."
	if(has_wound(/datum/wound/fracture))
		bodypart_status += "[src] is fractured."
	if(has_wound(/datum/wound/dislocation))
		bodypart_status += "[src] is dislocated."
	var/location_accessible = TRUE
	if(owner)
		location_accessible = get_location_accessible(owner, body_zone)
		if(!observer_privilege && !location_accessible)
			bodypart_status += "Obscured by clothing."
	var/owner_ref = owner ? REF(owner) : REF(src)
	if(observer_privilege || location_accessible)
		if(skeletonized)
			bodypart_status += charred_bone ? "[src] is nothing but charred bone." : "[src] is skeletonized."
		// [SURREALIS-EDIT] - VRCOMBAT
		// else if(rotted) // SURREALIS-EDIT - ORIGINAL
		else if(rotted && (observer_privilege || !bandage))
		// [/SURREALIS-EDIT]
			bodypart_status += "[src] is necrotic."

		var/brute = brute_dam
		var/burn = burn_dam
		if(user?.hallucinating())
			if(prob(30))
				brute += rand(20,40)
			if(prob(30))
				burn += rand(20,40)

		if(can_hold_flesh_wounds())
			brute = 0
			burn = 0
		if(brute >= DAMAGE_PRECISION)
			switch(brute/max_damage)
				if(0.75 to INFINITY)
					bodypart_status += "[src] is [heavy_brute_msg]."
				if(0.25 to 0.75)
					bodypart_status += "[src] is [medium_brute_msg]."
				else
					bodypart_status += "[src] is [light_brute_msg]."
		if(burn >= DAMAGE_PRECISION)
			switch(burn/max_damage)
				if(0.75 to INFINITY)
					bodypart_status += "[src] is [heavy_burn_msg]."
				if(0.25 to 0.75)
					bodypart_status += "[src] is [medium_burn_msg]."
				else
					bodypart_status += "[src] is [light_burn_msg]."

		if(!location_accessible)
			bodypart_status += "Obscured by clothing."

		if(splint)
			bodypart_status += "<a href='?src=[owner_ref];splinted_limb=[REF(src)]' class='notice'>Splinted</a>"
		if(bandage || length(wounds))
			bodypart_status += "<B>Wounds:</B>"
			if(bandage)
				var/usedclass = HAS_BLOOD_DNA(bandage) ? "bloody" : "notice"
				var/extra_text = HAS_BLOOD_DNA(bandage) ? " (bloody)" : ""
				if(istype(bandage, /obj/item/natural/cloth))
					var/obj/item/natural/cloth/cloth = bandage
					extra_text = cloth.condition_suffix()
					if(!extra_text && cloth.medicine_amount)
						extra_text = " (medicated)"
				bodypart_status += "<a href='?src=[owner_ref];bandage=[REF(bandage)];bandaged_limb=[REF(src)]' class='[usedclass]'>Bandaged[extra_text]</a>"
			if(!bandage || observer_privilege)
				for(var/datum/wound/wound as anything in wounds)
					if(wound == null)
						continue
					bodypart_status += wound.get_visible_name(user)

	if(length(bodypart_status) <= 1)
		bodypart_status += "[src] is healthy."

	if(length(embedded_objects))
		bodypart_status += "<B>Embedded objects:</B>"
		for(var/obj/item/embedded as anything in embedded_objects)
			bodypart_status += "<a href='?src=[owner_ref];embedded_object=[REF(embedded)];embedded_limb=[REF(src)]'>[embedded.name]</a>"

	return bodypart_status

/obj/item/bodypart/proc/check_for_injuries(mob/user, advanced = FALSE)
	var/examination = "<span class='info'>"
	examination += "☼ [capitalize(src.name)]: "

	var/list/status = get_injury_status(user, advanced)
	if(!length(status))
		examination += span_green("OK")
	else
		examination += status.Join(" | ")

	examination += "</span>"
	return examination

/obj/item/bodypart/proc/get_injury_status(mob/user, advanced = FALSE)
	var/list/status = list()

	var/brute = brute_dam
	var/burn = burn_dam
	if(user?.hallucinating())
		if(prob(30))
			brute += rand(20,40)
		if(prob(30))
			burn += rand(20,40)

	if(can_hold_flesh_wounds())
		var/pain = describe_pain(user)
		if(pain)
			status += pain

	if(advanced)
		if(brute)
			status += brute >= 10 ? span_danger("[brute] BRUTE") : span_warning("[brute] BRUTE")
		if(burn)
			status += burn >= 10 ? span_danger("[burn] BURN") : span_warning("[burn] BURN")
	else if(!can_hold_flesh_wounds())
		if(brute >= DAMAGE_PRECISION)
			switch(brute/max_damage)
				if(0.75 to INFINITY)
					status += span_userdanger("<B>[heavy_brute_msg]</B>")
				if(0.5 to 0.75)
					status += span_userdanger("[heavy_brute_msg]")
				if(0.25 to 0.5)
					status += span_danger("[medium_brute_msg]")
				else
					status += span_warning("[light_brute_msg]")

		if(burn >= DAMAGE_PRECISION)
			switch(burn/max_damage)
				if(0.75 to INFINITY)
					status += span_userdanger("<B>[heavy_burn_msg]</B>")
				if(0.5 to 0.75)
					status += span_userdanger("[medium_burn_msg]")
				if(0.25 to 0.5)
					status += span_danger("[medium_burn_msg]")
				else
					status += span_warning("[light_burn_msg]")

	var/bleed_rate = get_bleed_rate()
	if(bleed_rate && owner && !owner.get_bleed_rate())
		bleed_rate = 0
	if(bleed_rate)
		if(bleed_rate > 1) //Totally arbitrary value
			status += wound_tooltip(STATUS_TIP_BLEEDING, span_bloody("<B>BLEEDING</B>"))
		else
			status += wound_tooltip(STATUS_TIP_BLEEDING, span_bloody("BLEEDING"))

	var/crazy_infection = FALSE
	var/list/wound_tips = list()
	for(var/datum/wound/wound in wounds)
		crazy_infection ||= wound.has_special_infection()
		if(!wound.check_name)
			continue
		// [SURREALIS-EDIT] - VRCOMBAT
		// wound_strings |= wound.get_check_name(user) // SURREALIS-EDIT - ORIGINAL
		var/list/tips = wound_tips[wound.check_name]
		if(!tips)
			tips = list()
			wound_tips[wound.check_name] = tips
		var/tip = wound.get_check_tip(user)
		if(tip)
			tips |= tip
		// [/SURREALIS-EDIT]
	for(var/label in wound_tips)
		var/list/label_tips = wound_tips[label]
		status += wound_tooltip(label_tips.Join(" "), label)

	if(crazy_infection)
		status += wound_tooltip(STATUS_TIP_CURSED, span_infection("CURSED"))

	if(skeletonized)
		status += wound_tooltip(skeleton_tip(), charred_bone ? span_charred("<B>CHARRED BONE</B>") : span_dead("SKELETON"))
	// [SURREALIS-EDIT] - VRCOMBAT
	// else if(rotted) // SURREALIS-EDIT - ORIGINAL
	else if(rotted)
	// [/SURREALIS-EDIT]
		status += wound_tooltip(necrosis_tip(), span_necrosis("NECROSIS"))

	var/owner_ref = owner ? REF(owner) : REF(src)
	for(var/obj/item/embedded as anything in embedded_objects)
		if(embedded.embedding?.embedded_bloodloss)
			status += "<a href='?src=[owner_ref];embedded_limb=[REF(src)];embedded_object=[REF(embedded)];' class='danger'>[uppertext(embedded.name)]</a>"
		else
			status += "<a href='?src=[owner_ref];embedded_limb=[REF(src)];embedded_object=[REF(embedded)];' class='info'>[uppertext(embedded.name)]</a>"

	if(bandage)
		var/usedclass = HAS_BLOOD_DNA(bandage) ? "bloody" : "info"
		var/bandage_label = uppertext(bandage.name)
		var/extra_text = HAS_BLOOD_DNA(bandage) ? " (bloody)" : ""
		if(istype(bandage, /obj/item/natural/cloth))
			var/obj/item/natural/cloth/cloth = bandage
			bandage_label = uppertext(initial(cloth.name))
			extra_text = cloth.condition_suffix()
			if(!extra_text && cloth.medicine_amount)
				extra_text = " (medicated)"
		status += "<a href='?src=[owner_ref];bandaged_limb=[REF(src)];bandage=[REF(bandage)]' class='[usedclass]'>[bandage_label][extra_text]</a>"

	if(splint)
		status += "<a href='?src=[owner_ref];splinted_limb=[REF(src)]' class='info'>SPLINT</a>"

	if(disabled)
		status += wound_tooltip(STATUS_TIP_CRIPPLED, span_deadsay("CRIPPLED"))

	if(bleed_rate)
		var/stemmed_number = 0
		for(var/obj/item/grabbing/grab in grabbedby)
			if(grab.bleed_suppressing < 1)
				stemmed_number++
		if(stemmed_number)
			status += wound_tooltip(STATUS_TIP_STEMMED, span_boldgreen("STEMMED*[stemmed_number]"))

	return status

/*
	for(var/body_zone in body_zones)
		var/self_aware = FALSE
		if(HAS_TRAIT(src, TRAIT_SELF_AWARE))
			self_aware = TRUE
		var/max_damage = max_damage
		var/status = ""
		var/brutedamage = brute_dam
		var/burndamage = burn_dam
		if(hallucination)
			if(prob(30))
				brutedamage += rand(30,40)
			if(prob(30))
				burndamage += rand(30,40)

		if(HAS_TRAIT(src, TRAIT_SELF_AWARE))
			status = "[brutedamage] brute damage and [burndamage] burn damage"
			if(!brutedamage && !burndamage)
				status = "no damage"

		else
			if(brutedamage > 0)
				status = light_brute_msg
			if(brutedamage > max_damage * 0.4))
				status = medium_brute_msg
			if(brutedamage > max_damage * 0.8))
				status = heavy_brute_msg
			if(brutedamage > 0 && burndamage > 0)
				examination += " and "

			if(burndamage > max_damage * 0.8))
				examination += heavy_burn_msg
			else if(burndamage > max_damage * 0.2))
				examination += medium_burn_msg
			else if(burndamage > 0)
				examination += light_burn_msg

			if(status == "")
				status = "OK"
		var/no_damage
		if(status == "OK" || status == "no damage")
			no_damage = TRUE
		var/isdisabled = " "
		if(is_disabled())
			isdisabled = " is disabled "
			if(no_damage)
				isdisabled += " but otherwise "
			else
				isdisabled += " and "
		to_chat(src, "\t <span class='[no_damage ? "notice" : "warning"]'>My [name][isdisabled][self_aware ? " has " : " is "][status].</span>")

		for(var/obj/item/I in embedded_objects)
			to_chat(src, "\t <a href='?src=[REF(src)];embedded_object=[REF(I)];embedded_limb=[REF(LB)]' class='warning'>There is \a [I] in my [name]!</a>")

	for(var/t in missing)
		to_chat(src, span_boldannounce("My [parse_zone(t)] is missing!"))

	if(bleed_rate)
		to_chat(src, span_danger("I am bleeding!"))
	if(getStaminaLoss())
		if(getStaminaLoss() > 30)
			to_chat(src, span_info("You're completely exhausted."))
		else
			to_chat(src, span_info("I feel fatigued."))
	if(HAS_TRAIT(src, TRAIT_SELF_AWARE))
		if(toxloss)
			if(toxloss > 10)
				to_chat(src, span_danger("I feel sick."))
			else if(toxloss > 20)
				to_chat(src, span_danger("I feel nauseated."))
			else if(toxloss > 40)
				to_chat(src, span_danger("I feel very unwell!"))
		if(oxyloss)
			if(oxyloss > 10)
				to_chat(src, span_danger("I feel lightheaded."))
			else if(oxyloss > 20)
				to_chat(src, span_danger("My thinking is clouded and distant."))
			else if(oxyloss > 30)
				to_chat(src, span_danger("You're choking!"))

	if(!HAS_TRAIT(src, TRAIT_NOHUNGER))
		switch(nutrition)
			if(NUTRITION_LEVEL_FULL to INFINITY)
				to_chat(src, span_info("You're completely stuffed!"))
			if(NUTRITION_LEVEL_WELL_FED to NUTRITION_LEVEL_FULL)
				to_chat(src, span_info("You're well-fed!"))
			if(NUTRITION_LEVEL_FED to NUTRITION_LEVEL_WELL_FED)
				to_chat(src, span_info("You're not hungry."))
			if(NUTRITION_LEVEL_HUNGRY to NUTRITION_LEVEL_FED)
				to_chat(src, span_info("I could use a bite to eat."))
			if(NUTRITION_LEVEL_STARVING to NUTRITION_LEVEL_HUNGRY)
				to_chat(src, span_info("I feel quite hungry."))
			if(0 to NUTRITION_LEVEL_STARVING)
				to_chat(src, span_danger("You're starving!"))

	//Compiles then shows the list of damaged organs and broken organs
	var/list/broken = list()
	var/list/damaged = list()
	var/broken_message
	var/damaged_message
	var/broken_plural
	var/damaged_plural
	//Sets organs into their proper list
	for(var/O in internal_organs)
		var/obj/item/organ/organ = O
		if(organ.organ_flags & ORGAN_FAILING)
			if(broken.len)
				broken += ", "
			broken += organ.name
		else if(organ.damage > organ.low_threshold)
			if(damaged.len)
				damaged += ", "
			damaged += organ.name
	//Checks to enforce proper grammar, inserts words as necessary into the list
	if(broken.len)
		if(broken.len > 1)
			broken.Insert(broken.len, "and ")
			broken_plural = TRUE
		else
			var/holder = broken[1]	//our one and only element
			if(holder[length(holder)] == "s")
				broken_plural = TRUE
		//Put the items in that list into a string of text
		for(var/B in broken)
			broken_message += B
		to_chat(src, span_warning("My [broken_message] [broken_plural ? "are" : "is"] non-functional!"))
	if(damaged.len)
		if(damaged.len > 1)
			damaged.Insert(damaged.len, "and ")
			damaged_plural = TRUE
		else
			var/holder = damaged[1]
			if(holder[length(holder)] == "s")
				damaged_plural = TRUE
		for(var/D in damaged)
			damaged_message += D
		to_chat(src, span_info("My [damaged_message] [damaged_plural ? "are" : "is"] hurt."))


	var/max_damage = FB.max_damage
	var/status = ""
	var/brutedamage = FB.brute_dam
	var/burndamage = FB.burn_dam
	var/wounddamage = 0
	for(var/datum/wound/wound as anything in FB.wounds)
		wounddamage = wounddamage + wound.woundpain
	if(hallucination)
		if(prob(30))
			brutedamage += rand(30,40)
		if(prob(30))
			burndamage += rand(30,40)

	if(brutedamage > 0)
		status = FB.light_brute_msg
	if(brutedamage > max_damage * 0.4))
		status = FB.medium_brute_msg
	if(brutedamage > max_damage * 0.8))
		status = FB.heavy_brute_msg
	if(brutedamage > 0)
		if(burndamage > 0 && wounddamage > 0)
			examination += ", "
		else if(burndamage > 0 || wounddamage > 0)
			examination += " and "

	if(burndamage > max_damage * 0.8))
		examination += FB.heavy_burn_msg
	else if(burndamage > max_damage * 0.2))
		examination += FB.medium_burn_msg
	else if(burndamage > 0)
		examination += FB.light_burn_msg
	if(burndamage > 0)
		if(brutedamage > 0 && wounddamage > 0)
			examination += ", and "
		else if(wounddamage > 0)
			examination += " and "

	if(wounddamage > 0)
		if(wounddamage > 80)
			examination += "has incredibly painful wounds."
		else if(wounddamage > 40)
			examination += "has painful wounds."
		else
			examination += "has light wounds."

	if(status == "")
		status = "is OK."
	var/no_damage
	if(status == "is OK." || status == "no damage")
		no_damage = TRUE
	var/isdisabled = ""
	switch(FB.is_disabled())
		if(BODYPART_DISABLED_WOUND)
			isdisabled = "broken "
		if(BODYPART_DISABLED_DAMAGE)
			isdisabled = "numb "
		if(BODYPART_DISABLED_PARALYSIS)
			isdisabled = "limp "
		if(BODYPART_DISABLED_ROT)
			if(FB.skeletonized)
				isdisabled = "skelelonized "
			else
				isdisabled = "rotting "
	to_chat(src, "\t <span class='[no_damage ? "notice" : "warning"]'>My [isdisabled][FB.name] [status].</span>")

	for(var/obj/item/I in FB.embedded_objects)
		to_chat(src, "\t <a href='?src=[REF(src)];embedded_object=[REF(I)];embedded_limb=[REF(FB)]' class='warning'>There is \a [I] in my [FB.name]!</a>")
*/
