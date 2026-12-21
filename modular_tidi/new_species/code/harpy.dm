/mob/living/carbon/human/species/harpy
	race = /datum/species/harpy

/datum/species/harpy
	name = "Harpy"
	id = "harpy"
	is_subrace = TRUE
	base_name = "Beastbloods"
	desc_title = "Harpy"
	desc = "Harpies! There'll be lore for them later."
	mechanics_explanations = list(
		"Can take flight with the Harpy Flight ability, but only while wearing no armor. Taking off drops whatever is held and bares the talons, which act as a two-handed weapon.",
		"Flight costs stamina every second (less with higher Athletics, and double while carrying someone). Flight ends when stamina runs out, when knocked over, buckled, grabbed by someone else, or when the talons are dropped.",
		"While flying, the Fly or Swim Up and Fly or Swim Down keybinds (Page Up / Page Down by default) change elevation. Flying harpies ignore terrain slowdown, stay dry over water, and pass over tables, racks and railings.",
		"Using the talon grab intent on someone while flying snatches them up to be carried. Using the talons in hand lets them go.",
		"Can sing without an instrument through the Harpy's Song ability.",
		"Cannot wear shoes. Their feet are covered by a tough hide that mends while they sleep.",
	)
	skin_tone_wording = "Ancestry"
	default_color = "FFFFFF"
	species_traits = list(EYECOLOR, LIPS, HAIR, OLDGREY, MUTCOLORS)
	default_features = MANDATORY_FEATURE_LIST
	possible_ages = ALL_AGES_LIST
	disliked_food = NONE
	liked_food = NONE
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_MAGIC | MIRROR_PRIDE | RACE_SWAP | SLIME_EXTRACT
	limbs_icon_m = 'modular_tidi/new_species/icons/harpy_masc.dmi'
	limbs_icon_f = 'modular_tidi/new_species/icons/harpy_femme.dmi'
	dam_icon = 'icons/roguetown/mob/bodies/dam/dam_male.dmi'
	dam_icon_f = 'icons/roguetown/mob/bodies/dam/dam_female.dmi'
	soundpack_m = /datum/voicepack/male
	soundpack_f = /datum/voicepack/female
	offset_features = list(
		OFFSET_ID = list(0,1), OFFSET_GLOVES = list(0,1), OFFSET_WRISTS = list(0,1),\
		OFFSET_CLOAK = list(0,1), OFFSET_FACEMASK = list(0,1), OFFSET_HEAD = list(0,1), \
		OFFSET_FACE = list(0,1), OFFSET_BELT = list(0,1), OFFSET_BACK = list(0,1), \
		OFFSET_NECK = list(0,1), OFFSET_MOUTH = list(0,1), OFFSET_PANTS = list(0,0), \
		OFFSET_SHIRT = list(0,1), OFFSET_ARMOR = list(0,1), OFFSET_HANDS = list(0,1), OFFSET_UNDIES = list(0,1), \
		OFFSET_ID_F = list(0,-1), OFFSET_GLOVES_F = list(0,0), OFFSET_WRISTS_F = list(0,0), OFFSET_HANDS_F = list(0,0), \
		OFFSET_CLOAK_F = list(0,0), OFFSET_FACEMASK_F = list(0,-1), OFFSET_HEAD_F = list(0,-1), \
		OFFSET_FACE_F = list(0,-1), OFFSET_BELT_F = list(0,0), OFFSET_BACK_F = list(0,-1), \
		OFFSET_NECK_F = list(0,-1), OFFSET_MOUTH_F = list(0,-1), OFFSET_PANTS_F = list(0,0), \
		OFFSET_SHIRT_F = list(0,0), OFFSET_ARMOR_F = list(0,0), OFFSET_UNDIES_F = list(0,-1), \
		)
	race_bonus = list(STAT_CONSTITUTION = -3, STAT_STRENGTH = -2, STAT_PERCEPTION = 1, STAT_INTELLIGENCE = 1, STAT_SPEED = 2)
	inherent_traits = list(TRAIT_HARDSOLE, TRAIT_NOFALLDAMAGE1, TRAIT_STRONGBITE) // TRAIT_HARDSOLE is TIDI's caltrop immunity
	/// Skill ranks granted on top of whatever the character already has.
	var/list/inherent_skills = list(
		/datum/skill/misc/music = 3,
	)
	enflamed_icon = "widefire"
	organs = list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain,
		ORGAN_SLOT_HEART = /obj/item/organ/heart,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes,
		ORGAN_SLOT_EARS = /obj/item/organ/ears/harpy,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/wild_tongue/harpy,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach,
		ORGAN_SLOT_APPENDIX = /obj/item/organ/appendix,
		ORGAN_SLOT_GUTS = /obj/item/organ/guts,
		ORGAN_SLOT_TAIL = /obj/item/organ/tail/harpy,
		ORGAN_SLOT_WINGS = /obj/item/organ/wings/harpy,
		ORGAN_SLOT_VOICE = /obj/item/organ/vocal_cords/harpy,
		)
	bodypart_features = list(
		/datum/bodypart_feature/hair/head,
		/datum/bodypart_feature/hair/facial,
	)
	customizers = list(
		/datum/customizer/organ/eyes/humanoid,
		/datum/customizer/bodypart_feature/hair/head/humanoid,
		/datum/customizer/bodypart_feature/hair/facial/humanoid,
		/datum/customizer/bodypart_feature/accessory,
		/datum/customizer/bodypart_feature/face_detail,
		/datum/customizer/bodypart_feature/underwear,
		/datum/customizer/organ/ears/harpy,
		/datum/customizer/organ/horns/anthro,
		/datum/customizer/organ/tail/harpy,
		/datum/customizer/organ/wings/harpy,
		/datum/customizer/organ/testicles/anthro,
		/datum/customizer/organ/penis/anthro,
		/datum/customizer/organ/breasts/human,
		/datum/customizer/organ/vagina/anthro,
		/datum/customizer/bodypart_feature/pubes/feathered,
		/datum/customizer/bodypart_feature/pits/feathered,
		/datum/customizer/organ/snout/harpy,
		/datum/customizer/organ/neck_feature/anthro,
		/datum/customizer/organ/horns/wings,
		)
	body_marking_sets = list(
		/datum/body_marking_set/none,
		/datum/body_marking_set/belly,
		/datum/body_marking_set/socks,
		/datum/body_marking_set/tiger,
		/datum/body_marking_set/tiger_dark,
		/datum/body_marking_set/harpy_feet_claws,
		/datum/body_marking_set/harpy_leg,
	)
	body_markings = list(
		/datum/body_marking/flushed_cheeks,
		/datum/body_marking/eyeliner,
		/datum/body_marking/tonage,
		/datum/body_marking/socklonger,
		/datum/body_marking/tips,
		/datum/body_marking/nose,
		/datum/body_marking/bangs,
		/datum/body_marking/bun,
		/datum/body_marking/womb_tattoo,
		/datum/body_marking/butterfly,
		/datum/body_marking/waist,
		/datum/body_marking/harpy_feet_claws,
		/datum/body_marking/harpy_leg,
	)
	descriptor_choices = list(
		/datum/descriptor_choice/trait,
		/datum/descriptor_choice/stature,
		/datum/descriptor_choice/height,
		/datum/descriptor_choice/body,
		/datum/descriptor_choice/face,
		/datum/descriptor_choice/face_exp,
		/datum/descriptor_choice/skin_all,
		/datum/descriptor_choice/voice,
		/datum/descriptor_choice/prominent_one_wild,
		/datum/descriptor_choice/prominent_two_wild,
		/datum/descriptor_choice/prominent_three_wild,
		/datum/descriptor_choice/prominent_four_wild,
	)

/datum/species/harpy/check_roundstart_eligible()
	return TRUE

/datum/species/harpy/qualifies_for_rank(rank, list/features)
	return TRUE

/datum/species/harpy/on_species_gain(mob/living/carbon/C, datum/species/old_species, datum/preferences/pref_load)
	. = ..()
	for(var/skill in inherent_skills)
		C.adjust_skillrank(skill, inherent_skills[skill], TRUE)

/datum/species/harpy/on_species_loss(mob/living/carbon/human/C, datum/species/new_species, pref_load)
	. = ..()
	for(var/skill in inherent_skills)
		C.adjust_skillrank(skill, -inherent_skills[skill], TRUE)

/datum/species/harpy/after_equip_job(datum/job/J, mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(visualsOnly)
		return
	var/obj/item/organ/wings/harpy/wings = H.getorganslot(ORGAN_SLOT_WINGS)
	if(istype(wings))
		wings.grant_harpy_abilities(H)
	var/obj/item/organ/vocal_cords/harpy/vocal_cords = H.getorganslot(ORGAN_SLOT_VOICE)
	if(istype(vocal_cords))
		vocal_cords.grant_song(H)

/datum/species/harpy/can_equip(obj/item/I, slot, disable_warning, mob/living/carbon/human/H, bypass_equip_delay_self = FALSE)
	if(slot == SLOT_SHOES)
		return FALSE
	return ..()

/datum/species/harpy/get_pants_clip_mask(mob/living/carbon/human/H)
	var/static/icon/harpy_clip_mask
	if(!harpy_clip_mask)
		harpy_clip_mask = icon('modular_tidi/new_species/icons/harpy_femme.dmi', "harpy_clipmask")
	return harpy_clip_mask

/datum/species/harpy/get_random_features()
	var/list/returned = MANDATORY_FEATURE_LIST
	var/main_color
	var/random = rand(1,8)
	//Choose from a variety of mostly brightish, animal, matching colors
	switch(random)
		if(1)
			main_color = ORANGE_FUR
		if(2)
			main_color = LIGHTGREY_FUR
		if(3)
			main_color = DARKGREY_FUR
		if(4)
			main_color = LIGHTORANGE_FUR
		if(5)
			main_color = LIGHTBROWN_FUR
		if(6)
			main_color = WHITEBROWN_FUR
		if(7)
			main_color = DARKBROWN_FUR
		if(8)
			main_color = BLACK_FUR
	returned["mcolor"] = main_color
	returned["mcolor2"] = main_color
	returned["mcolor3"] = main_color
	return returned

/datum/species/harpy/get_skin_list()
	return list(
		"Grenzelhoft" = SKIN_COLOR_GRENZELHOFT,
		"Hammerhold" = SKIN_COLOR_HAMMERHOLD,
		"Avar" = SKIN_COLOR_AVAR,
		"Rockhill" = SKIN_COLOR_ROCKHILL,
		"Otava" = SKIN_COLOR_OTAVA,
		"Etrusca" = SKIN_COLOR_ETRUSCA,
		"Gronn" = SKIN_COLOR_GRONN,
		"North Raneshen (Chorodiaki)" = SKIN_COLOR_GIZA,
		"West Raneshen (Vrdaqnan)" = SKIN_COLOR_SHALVISTINE,
		"East Raneshen (Nshkormh)" = SKIN_COLOR_LALVESTINE,
		"Naledi" = SKIN_COLOR_NALEDI,
		"Naledi South" = SKIN_COLOR_NALEDI_LIGHT,
		"Naledi West" = SKIN_COLOR_NALEDI_B,
		"Naledi East" = SKIN_COLOR_NALEDI_D,
		"Kazengun" = SKIN_COLOR_KAZENGUN
	)

/// Lets a species clip worn pants to its own leg shape. Taur clip masks take priority. See update_inv_pants().
/datum/species/proc/get_pants_clip_mask(mob/living/carbon/human/H)
	return null

/obj/item/organ/ears/harpy
	name = "harpy ears"
	desc = "You are a monster."

/obj/item/organ/snout/harpy
	name = "harpy beak"
	desc = "Thine cruelty knows no bounds, vile cur..."
	accessory_type = /datum/sprite_accessory/snout/bird

/obj/item/organ/tail/harpy
	name = "harpy plumage"
	desc = "Why?"

/obj/item/organ/tongue/wild_tongue/harpy
	name = "bird tongue"
	desc = "Chirp chirp chirp chirp chirp!!"
	icon_state = "tongue-con"
	say_mod = "chirps"
	taste_sensitivity = 5
	modifies_speech = FALSE
	emote_verbs = list(
		/mob/living/carbon/human/proc/emote_caw,
		/mob/living/carbon/human/proc/emote_peep,
		/mob/living/carbon/human/proc/emote_hoot,
		/mob/living/proc/emote_squeak,
		/mob/living/carbon/human/proc/emote_trill,
		/mob/living/carbon/human/proc/emote_purr,
		/mob/living/carbon/human/proc/emote_growl,
		/mob/living/carbon/human/proc/emote_warble,
		/mob/living/carbon/human/proc/emote_chirp,
		/mob/living/carbon/human/proc/emote_hissgrowl,
		/mob/living/carbon/human/proc/emote_hisspurr,
	)

/obj/item/organ/wings/harpy
	name = "harpy wings"
	desc = "Oh, to fly again and feel the wind..."
	/// Abstract items kept out of the world until flight needs them (the talons).
	var/list/nullspace_items = list()

/obj/item/organ/wings/harpy/Insert(mob/living/carbon/M, special = FALSE, drop_if_replaced = TRUE)
	. = ..()
	if(ishuman(M) && M.mind)
		grant_harpy_abilities(M)

/obj/item/organ/wings/harpy/Remove(mob/living/carbon/M, special = FALSE, drop_if_replaced = TRUE)
	if(M?.has_status_effect(/datum/status_effect/debuff/harpy_flight))
		M.remove_status_effect(/datum/status_effect/debuff/harpy_flight)
	. = ..()
	if(M?.mind)
		M.mind.RemoveSpell(/obj/effect/proc_holder/spell/self/harpy_flight)

/obj/item/organ/wings/harpy/Destroy()
	QDEL_LIST(nullspace_items)
	return ..()

/obj/item/organ/wings/harpy/proc/grant_harpy_abilities(mob/living/carbon/human/H)
	if(!H?.mind)
		return
	if(!isharpy(H))
		to_chat(H, span_bloody("I have the wings, yes... BUT HOW THE FARK DO I USE THEM?!!"))
		return
	if(!(locate(/obj/effect/proc_holder/spell/self/harpy_flight) in H.mind.spell_list))
		H.mind.AddSpell(new /obj/effect/proc_holder/spell/self/harpy_flight)
	get_talons()
	if(!H.skin_armor)
		H.skin_armor = new /obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin(H)

/// Returns this pair of wings' talons, making a new pair if they were lost.
/obj/item/organ/wings/harpy/proc/get_talons()
	for(var/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/talons in nullspace_items)
		if(!QDELETED(talons))
			return talons
		nullspace_items -= talons
	var/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/new_talons = new
	nullspace_items += new_talons
	return new_talons

/obj/item/organ/vocal_cords/harpy
	name = "harpy's song"
	icon = 'modular_tidi/new_species/icons/harpy_misc.dmi'
	icon_state = "harpysong" //Pulsating heart energy thing.
	desc = "The blessed essence of harpysong. How did you get this... you monster!"
	var/obj/item/rogue/instrument/vocals/harpy_vocals/vocals

/obj/item/organ/vocal_cords/harpy/Initialize(mapload)
	. = ..()
	vocals = new(src)

/obj/item/organ/vocal_cords/harpy/Destroy()
	QDEL_NULL(vocals)
	return ..()

/obj/item/organ/vocal_cords/harpy/Insert(mob/living/carbon/M, special = FALSE, drop_if_replaced = TRUE)
	. = ..()
	if(M?.mind)
		grant_song(M)

/obj/item/organ/vocal_cords/harpy/Remove(mob/living/carbon/M, special = FALSE, drop_if_replaced = TRUE)
	if(M?.has_status_effect(/datum/status_effect/buff/harpy_sing))
		M.remove_status_effect(/datum/status_effect/buff/harpy_sing)
	. = ..()
	if(M?.mind)
		M.mind.RemoveSpell(/obj/effect/proc_holder/spell/self/harpy_sing)

/// Safe to call more than once.
/obj/item/organ/vocal_cords/harpy/proc/grant_song(mob/living/carbon/M)
	if(!M?.mind)
		return
	if(!(locate(/obj/effect/proc_holder/spell/self/harpy_sing) in M.mind.spell_list))
		M.mind.AddSpell(new /obj/effect/proc_holder/spell/self/harpy_sing)

/obj/effect/proc_holder/spell/self/harpy_flight
	name = "Harpy Flight"
	desc = "Take to the air, or come back down to land."
	releasedrain = 0 // flight costs stamina per tick instead
	chargedrain = 0
	chargetime = 0
	overlay_state = "zad"
	movement_interrupt = FALSE
	associated_skill = null
	antimagic_allowed = TRUE
	ignore_cockblock = TRUE
	recharge_time = 5
	miracle = FALSE
	var/baseline_stamina_cost = 9
	var/list/swoop_sound = list(
		'modular_tidi/new_species/sounds/flight/swooping1.ogg',
		'modular_tidi/new_species/sounds/flight/swooping2.ogg',
		'modular_tidi/new_species/sounds/flight/swooping3.ogg',
	)

/obj/effect/proc_holder/spell/self/harpy_flight/cast(list/targets, mob/living/carbon/human/user)
	if(!ishuman(user))
		return FALSE
	if(user.has_status_effect(/datum/status_effect/debuff/harpy_flight))
		to_chat(user, span_bloody("Wah, back on the ground! How quaint!"))
		user.remove_status_effect(/datum/status_effect/debuff/harpy_flight)
		playsound(user, pick(swoop_sound), 100)
		harpy_wings_message(user, FALSE)
		return TRUE

	if(user.highest_ac_worn() != ARMOR_CLASS_NONE)
		to_chat(user, span_bloody("THE ARMOR WEIGHS ME DOWN!"))
		return FALSE
	if(user.buckled)
		to_chat(user, span_bloody("I CAN'T GET OFF THE GROUND WHILE... STUCK LIKE THIS!!"))
		return FALSE
	if(user.pulledby)
		to_chat(user, span_bloody("SOMEONE'S <b>HOLDING ME</b>, I CAN'T GET OFF THE GROUND LIKE THIS! </br> THE CRUELTY!"))
		return FALSE
	if(!(user.mobility_flags & MOBILITY_STAND))
		to_chat(user, span_bloody("I can't fly while imbalanced like this! AGHH!"))
		return FALSE
	if(user.restrained(ignore_grab = FALSE))
		to_chat(user, span_bloody("The chains are restricting my freedom!"))
		return FALSE
	if(HAS_TRAIT(user, TRAIT_INFINITE_STAMINA))
		to_chat(user, span_bloody("I am too energetic to control my flight!</br>AGHH!"))
		user.Knockdown(10)
		return FALSE

	user.visible_message(span_notice("[user] prepares to take flight."))
	if(!move_after(user, 3 SECONDS, target = user))
		return FALSE

	var/athletics_skill = max(user.get_skill_level(/datum/skill/misc/athletics), SKILL_LEVEL_NOVICE)
	var/stamina_cost_final = round((baseline_stamina_cost - athletics_skill), 1)
	user.apply_status_effect(/datum/status_effect/debuff/harpy_flight, stamina_cost_final)
	playsound(user, pick(swoop_sound), 100)
	harpy_wings_message(user, TRUE)
	if(prob(1)) // somebody, call saint jiub!!
		playsound(user, 'modular_tidi/new_species/sounds/flight/cliffracer.ogg', 100)
	return TRUE

/proc/harpy_wings_message(mob/living/carbon/human/H, taking_off)
	if(taking_off)
		H.visible_message(
			span_biginfo("<span style='color:#[H.voice_color];text-shadow:-1px -1px 0 #000,1px -1px 0 #000,-1px 1px 0 #000,1px 1px 0 #000;'><b>[H]</b></span><span style='color: #c9c1ba;text-shadow:-1px -1px 0 #000,1px -1px 0 #000,-1px 1px 0 #000,1px 1px 0 #000;'> spreads [H.p_their()] wings, preparing to fly!</span>"),
			runechat_message = "spreads [H.p_their()] wings!"
		)
	else
		H.visible_message(
			span_biginfo("<span style='color:#[H.voice_color];text-shadow:-1px -1px 0 #000,1px -1px 0 #000,-1px 1px 0 #000,1px 1px 0 #000;'><b>[H]</b></span><span style='color: #c9c1ba;text-shadow:-1px -1px 0 #000,1px -1px 0 #000,-1px 1px 0 #000,1px 1px 0 #000;'> flaps [H.p_their()] wings no more, as [H.p_they()] [H.p_are()] back on the ground!</span>"),
			runechat_message = "stops flapping [H.p_their()] wings!"
		)

/obj/effect/proc_holder/spell/self/harpy_sing
	name = "Harpy's Song"
	desc = "Project your voice through song."
	action_icon = 'modular_tidi/new_species/icons/harpy_misc.dmi'
	releasedrain = 10
	chargedrain = 0
	chargetime = 0
	overlay_state = "love"
	movement_interrupt = FALSE
	associated_skill = null
	antimagic_allowed = TRUE
	ignore_cockblock = TRUE
	recharge_time = 20
	miracle = FALSE

/obj/effect/proc_holder/spell/self/harpy_sing/cast(list/targets, mob/living/carbon/human/user)
	var/obj/item/organ/vocal_cords/harpy/vocal_cords = user?.getorganslot(ORGAN_SLOT_VOICE)
	if(!istype(vocal_cords) || !vocal_cords.vocals)
		return FALSE
	. = ..()
	if(!user.has_status_effect(/datum/status_effect/buff/playing_music))
		user.emote("clearthroat", forced = TRUE)
	vocal_cords.vocals.attack_self(user)
	if(prob(1)) // somebody, call saint jiub!!
		playsound(user, 'modular_tidi/new_species/sounds/flight/cliffracer.ogg', 100)

/// The instrument that lives inside a harpy's vocal cords. Plays from the harpy, since organs sit in nullspace.
/obj/item/rogue/instrument/vocals/harpy_vocals
	name = "harpy's song"
	desc = "The blessed essence of harpysong. How did you get this, you monster!?"
	icon = 'modular_tidi/new_species/icons/harpy_misc.dmi'
	icon_state = "harpysong" //Pulsating heart energy thing.
	not_held = TRUE

#define MOVESPEED_ID_HARPY_FLIGHT "HARPY_FLIGHT_SPEEDMOD"

/datum/status_effect/debuff/harpy_flight
	id = "harpy_flight"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/harpy_flight
	tick_interval = 10
	var/obj/effect/flyer_shadow/shadow
	var/mob/living/carbon/human/harpy
	var/mob/living/carbon/human/passenger
	var/stamcost = 9
	var/obj/item/organ/wings/harpy/harpy_wings
	/// Buckled mob if someone decides to mount the flying harpy
	var/datum/weakref/buckled_mob

/datum/status_effect/debuff/harpy_flight/on_creation(mob/living/new_owner, new_stamcost)
	if(!isnull(new_stamcost))
		stamcost = new_stamcost
	harpy_wings = new_owner.getorganslot(ORGAN_SLOT_WINGS)
	return ..()

/datum/status_effect/debuff/harpy_flight/on_apply()
	. = ..()
	harpy = owner
	animate(harpy, pixel_y = harpy.pixel_y + 3, time = 6, loop = -1, tag = "harpy_flight") // thank you shadowdeath6
	animate(pixel_y = harpy.pixel_y - 3, time = 6) // thank you oog
	harpy.drop_all_held_items()
	if(istype(harpy_wings))
		harpy.put_in_hands(harpy_wings.get_talons(), FALSE, FALSE, TRUE)
	harpy.setMovetype((harpy.movement_type & ~GROUND) | FLYING)
	passtable_on(harpy, id)
	harpy.remove_movespeed_modifier(MOVESPEED_ID_LIVING_TURF_SPEEDMOD)
	harpy.add_movespeed_modifier(MOVESPEED_ID_HARPY_FLIGHT, TRUE, 100, override = TRUE, multiplicative_slowdown = 0.3)
	harpy.apply_status_effect(/datum/status_effect/debuff/flight_sound_loop)
	ADD_TRAIT(harpy, TRAIT_SPELLCOCKBLOCK, TRAIT_STATUS_EFFECT)
	harpy.flying = TRUE
	init_signals()
	if(!length(harpy.buckled_mobs))
		return
	var/mob/buckled_rider = harpy.buckled_mobs[1]
	buckled_mob = WEAKREF(buckled_rider)
	buckled_rider.setMovetype(buckled_rider.movement_type | FLYING)

/datum/status_effect/debuff/harpy_flight/tick()
	. = ..()
	harpy = owner
	var/stamcost_final = stamcost
	if(harpy.pulling)
		stamcost_final = stamcost * 2
	harpy.stamina_add(stamcost_final)
	if(harpy.pulledby)
		passenger = harpy.pulling
		if(harpy.pulledby != passenger)
			to_chat(harpy, span_bloody("I can't fly while someone's grabbing me like this, AUGH!"))
			harpy.remove_status_effect(/datum/status_effect/debuff/harpy_flight)
			return
	if(harpy.buckled)
		to_chat(harpy, span_bloody("Ha-ha, time to rest my wings!"))
		harpy.remove_status_effect(/datum/status_effect/debuff/harpy_flight)
		return
	if(harpy.highest_ac_worn() != ARMOR_CLASS_NONE)
		to_chat(harpy, span_bloody("THE ARMOR WEIGHS ME DOWN!"))
		harpy.remove_status_effect(/datum/status_effect/debuff/harpy_flight)
		return
	if(harpy.mind)
		harpy.mind.add_sleep_experience(/datum/skill/misc/athletics, (harpy.STAINT*0.03), FALSE)
	if(!(harpy.mobility_flags & MOBILITY_STAND))
		to_chat(harpy, span_bloody("I can't flap my wings while imbalanced like this! KAGH!"))
		harpy.remove_status_effect(/datum/status_effect/debuff/harpy_flight)
		return
	if(harpy.stamina >= harpy.max_stamina)
		to_chat(harpy, span_bloody("I can't flap my wings for much more! AAGHH!"))
		harpy.remove_status_effect(/datum/status_effect/debuff/harpy_flight)

/datum/status_effect/debuff/harpy_flight/on_remove()
	. = ..()
	harpy = owner
	if(harpy.pulling)
		harpy.stop_pulling()
	harpy.remove_status_effect(/datum/status_effect/debuff/flight_sound_loop)
	harpy.setMovetype((harpy.movement_type & ~FLYING) | GROUND)
	passtable_off(harpy, id)
	harpy.remove_movespeed_modifier(MOVESPEED_ID_HARPY_FLIGHT)
	harpy.flying = FALSE
	remove_signals()
	animate(harpy, tag = "harpy_flight")
	REMOVE_TRAIT(harpy, TRAIT_SPELLCOCKBLOCK, TRAIT_STATUS_EFFECT)
	for(var/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/talons in harpy.held_items)
		harpy.dropItemToGround(talons, TRUE)
	var/mob/living/buckled_rider = buckled_mob?.resolve()
	if(!isnull(buckled_rider))
		buckled_rider.setMovetype(buckled_rider.movement_type & ~FLYING)
	buckled_mob = null
	var/turf/tile_under_harpy = get_turf(harpy)
	tile_under_harpy?.zFall(harpy)

/atom/movable/screen/alert/status_effect/debuff/harpy_flight
	name = "Flying..."
	desc = "Teehee!"
	icon_state = "muscles"

/obj/effect/flyer_shadow
	name = "humanoid shadow"
	desc = "A shadow cast from something flying above."
	icon = 'modular_tidi/new_species/icons/harpy_misc.dmi'
	icon_state = "shadow"
	anchored = TRUE
	layer = BELOW_MOB_LAYER
	alpha = 130
	pixel_y = -5
	var/datum/weakref/flying_ref

/obj/effect/flyer_shadow/Initialize(mapload, flying_mob)
	. = ..()
	if(flying_mob)
		flying_ref = WEAKREF(flying_mob)
	transform = matrix() * 0.8 // Make the shadow slightly smaller

/obj/effect/flyer_shadow/Destroy()
	flying_ref = null
	return ..()

/datum/status_effect/debuff/harpy_flight/proc/init_signals()
	RegisterSignal(owner, COMSIG_MOVABLE_MOVED, PROC_REF(check_movement))
	RegisterSignal(owner, COMSIG_MOVABLE_BUCKLE, PROC_REF(harpy_mob_buckled))
	RegisterSignal(owner, COMSIG_MOVABLE_UNBUCKLE, PROC_REF(harpy_mob_unbuckle))

/datum/status_effect/debuff/harpy_flight/proc/check_movement(datum/source) // rewritten by @tmyqlfpir
	SIGNAL_HANDLER

	var/turf/cur_turf = get_turf(owner)
	if(!cur_turf)
		return
	if(!shadow)
		shadow = new /obj/effect/flyer_shadow(cur_turf, owner)
	while(isopenspace(cur_turf))
		var/turf/temp_turf = GET_TURF_BELOW(cur_turf)
		if(!temp_turf || isclosedturf(temp_turf))
			break
		cur_turf = temp_turf
	shadow.forceMove(cur_turf)

/// Updates flight when a mob is buckled as a harpy is already in flight
/datum/status_effect/debuff/harpy_flight/proc/harpy_mob_buckled(datum/source, mob/living/M, force = FALSE)
	SIGNAL_HANDLER
	if(isnull(M))
		return
	buckled_mob = WEAKREF(M)
	M.setMovetype(M.movement_type | FLYING)

/// Updates flight when a mob is unbuckled as a harpy is already in flight
/datum/status_effect/debuff/harpy_flight/proc/harpy_mob_unbuckle(datum/source, mob/living/M, force = FALSE)
	SIGNAL_HANDLER
	var/mob/living/unbuckling_mob = buckled_mob?.resolve() || M
	buckled_mob = null
	if(isnull(unbuckling_mob))
		return
	unbuckling_mob.setMovetype(unbuckling_mob.movement_type & ~FLYING)
	var/turf/tile_under_rider = get_turf(unbuckling_mob)
	if(tile_under_rider)
		INVOKE_ASYNC(tile_under_rider, TYPE_PROC_REF(/turf, zFall), unbuckling_mob) // landing can sleep, and this is a signal handler

/datum/status_effect/debuff/harpy_flight/proc/remove_signals()
	UnregisterSignal(owner, list(
		COMSIG_MOVABLE_MOVED,
		COMSIG_MOVABLE_BUCKLE,
		COMSIG_MOVABLE_UNBUCKLE,
	))
	QDEL_NULL(shadow)

/datum/status_effect/debuff/harpy_passenger
	id = "harpy_passenger"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/harpy_passenger
	tick_interval = 5
	var/mob/living/carbon/human/passenger
	var/mob/living/carbon/human/harpy

/datum/status_effect/debuff/harpy_passenger/on_apply()
	. = ..()
	passenger = owner
	animate(passenger, pixel_y = passenger.pixel_y + 3, time = 6, loop = -1, tag = "harpy_flight") // thank you shadowdeath6
	animate(pixel_y = passenger.pixel_y - 3, time = 6) // thank you oog
	passenger.setMovetype(passenger.movement_type | FLYING)
	passenger.drop_all_held_items() // think fast chucklenuts
	passenger.put_in_hands(new /obj/item/harpy_leg, TRUE, FALSE, TRUE)

/datum/status_effect/debuff/harpy_passenger/tick()
	. = ..()
	passenger = owner
	if(!passenger.pulledby)
		passenger.remove_status_effect(/datum/status_effect/debuff/harpy_passenger)

/datum/status_effect/debuff/harpy_passenger/on_remove()
	. = ..()
	passenger = owner
	animate(passenger, tag = "harpy_flight")
	for(var/obj/item/harpy_leg/I in passenger.held_items)
		qdel(I)
	if(passenger.pulledby)
		harpy = passenger.pulledby
		harpy.stop_pulling()
	passenger.setMovetype(passenger.movement_type & ~FLYING)
	var/turf/tile_under_passenger = get_turf(passenger)
	tile_under_passenger?.zFall(passenger)

/atom/movable/screen/alert/status_effect/debuff/harpy_passenger
	name = "Being carried..."
	desc = "ARGHHHH - GET ME DOWN!"
	icon_state = "muscles"

/datum/status_effect/debuff/flight_sound_loop
	id = "flight_sound_loop"
	tick_interval = 16
	alert_type = null
	var/list/wing_flap_sound = list(
		'modular_tidi/new_species/sounds/flight/wingflap1.ogg',
		'modular_tidi/new_species/sounds/flight/wingflap2.ogg',
		'modular_tidi/new_species/sounds/flight/wingflap3.ogg',
		'modular_tidi/new_species/sounds/flight/wingflap4.ogg',
		'modular_tidi/new_species/sounds/flight/wingflap5.ogg',
		'modular_tidi/new_species/sounds/flight/wingflap6.ogg',
	)

/datum/status_effect/debuff/flight_sound_loop/tick()
	. = ..()
	playsound(owner, pick(wing_flap_sound), 100)

// I don't wanna refactor how instruments function, so this is how we go about an instrument that can't be dropped bc it's inside of us,
// since stopping playing relies on dropping the item to stop unconscious people playing music.
/datum/status_effect/buff/harpy_sing
	id = "harpy_sing"
	alert_type = null
	tick_interval = 10
	duration = -1

/datum/status_effect/buff/harpy_sing/tick()
	. = ..()
	if(owner.has_status_effect(STATUS_EFFECT_UNCONSCIOUS) || owner.has_status_effect(STATUS_EFFECT_SLEEPING) || owner.stat >= UNCONSCIOUS)
		owner.remove_status_effect(/datum/status_effect/buff/harpy_sing)

/datum/status_effect/buff/harpy_sing/on_remove()
	. = ..()
	if(!owner.has_status_effect(/datum/status_effect/buff/playing_music))
		return
	var/obj/item/organ/vocal_cords/harpy/vocal_cords = owner.getorganslot(ORGAN_SLOT_VOICE)
	if(istype(vocal_cords) && vocal_cords.vocals?.playing)
		vocal_cords.vocals.attack_self(owner)


/obj/item/rogueweapon/huntingknife/idagger/harpy_talons
	name = "talons"
	desc = "Harpy talons. Birds of prey and all..."
	experimental_inhand = FALSE
	icon = 'modular_tidi/new_species/icons/harpy_misc.dmi'
	icon_state = "harpy_talon"
	drop_sound = 'sound/blank.ogg'
	gripped_intents = list(/datum/intent/wing/cut, /datum/intent/wing/shred, /datum/intent/wing/grab, /datum/intent/wing/pick)
	associated_skill = /datum/skill/combat/unarmed
	w_class = WEIGHT_CLASS_HUGE
	wlength = WLENGTH_GREAT
	twohands_required = TRUE
	force = 20
	max_blade_int = 200
	max_integrity = 250
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	no_effect = FALSE
	pickup_sound = 'sound/blank.ogg'
	/// The amount of integrity the talons will repair themselves
	var/repair_amount = 5
	/// The amount of time between each repair
	var/repair_time = 250
	/// Last time the talons got repaired
	var/last_repair

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NOEMBED, TRAIT_GENERIC)

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/take_damage(damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armor_penetration)
	. = ..()
	if(obj_integrity < max_integrity)
		START_PROCESSING(SSobj, src)

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/process()
	if(obj_integrity >= max_integrity)
		STOP_PROCESSING(SSobj, src)
		visible_message(span_notice("[src] are in a much better shape now, enough resting!"), vision_distance = 1)
		return
	if(world.time > last_repair + repair_time)
		last_repair = world.time
		obj_integrity = min(obj_integrity + repair_amount, max_integrity)

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/equipped(mob/user, slot, initial)
	. = ..()
	wielded = TRUE

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/attack_self(mob/user)
	if(!isliving(user.pulling))
		return
	var/mob/living/passenger = user.pulling
	user.stop_pulling()
	passenger.remove_status_effect(/datum/status_effect/debuff/harpy_passenger)

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/dropped(mob/living/carbon/human/user)
	. = ..()
	moveToNullspace()
	if(!istype(user))
		return
	if(isliving(user.pulling))
		var/mob/living/passenger = user.pulling
		user.stop_pulling(TRUE)
		passenger.remove_status_effect(/datum/status_effect/debuff/harpy_passenger)
	user.remove_status_effect(/datum/status_effect/debuff/harpy_flight)

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/intercept_zImpact(atom/movable/AM, levels = 1) // with this it doesn't generate "X falls through open space". thank u guppyluxx
	. = ..()
	. |= FALL_NO_MESSAGE

/obj/item/rogueweapon/huntingknife/idagger/harpy_talons/attack(mob/living/target, mob/living/carbon/human/user)
	if(user.used_intent.type != /datum/intent/wing/grab || !isliving(target) || target == user)
		return ..()
	if(user.pulling)
		user.stop_pulling(TRUE)
		return ..()
	if(target.checkdefense(user.used_intent, user))
		return FALSE
	user.start_pulling(target, state = 1, supress_message = TRUE, item_override = src)
	if(user.pulling)
		to_chat(user, span_bloody("I am carrying [target] with my talons!! Ha ha ha!!"))
		var/obj/item/grabbing/I = user.get_inactive_held_item()
		if(istype(I))
			I.icon_state = null
		target.apply_status_effect(/datum/status_effect/debuff/harpy_passenger)
		user.buckle_mob(target, TRUE, FALSE)
	return ..()

/datum/intent/wing/cut
	name = "cut"
	icon_state = "incut"
	attack_verb = list("cuts", "slashes")
	animname = "cut"
	blade_class = BCLASS_CUT
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = PEN_NONE
	chargetime = 0
	swingdelay = 0
	clickcd = 8
	item_d_type = "slash"

/datum/intent/wing/shred
	name = "shred"
	icon_state = "inchop"
	attack_verb = list("shreds")
	animname = "chop"
	blade_class = BCLASS_CHOP
	hitsound = list('sound/combat/hits/bladed/smallslash (1).ogg', 'sound/combat/hits/bladed/smallslash (2).ogg', 'sound/combat/hits/bladed/smallslash (3).ogg')
	penfactor = PEN_LIGHT
	damfactor = 1.5
	swingdelay = 5
	clickcd = 10
	item_d_type = "slash"

/datum/intent/wing/grab
	name = "talon grab"
	icon_state = "ingrab"
	attack_verb = list("digs", "impales")
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_BSTEEL
	clickcd = 15
	swingdelay = 0
	damfactor = 1.3
	blade_class = BCLASS_PICK

/datum/intent/wing/pick
	name = "talon pick"
	icon_state = "inpick"
	attack_verb = list("stabs", "impales")
	hitsound = list('sound/combat/hits/bladed/genstab (1).ogg', 'sound/combat/hits/bladed/genstab (2).ogg', 'sound/combat/hits/bladed/genstab (3).ogg')
	penfactor = PEN_HEAVY
	clickcd = 14
	swingdelay = 12
	damfactor = 1.1
	blade_class = BCLASS_PICK

/// Held by someone a flying harpy is carrying, so they can't use their hands.
/obj/item/harpy_leg
	name = "harpy's leg"
	item_state = "grabbing"
	icon_state = "grabbing"
	icon = 'icons/mob/roguehudgrabs.dmi'
	drop_sound = 'sound/blank.ogg'
	experimental_inhand = FALSE
	max_integrity = 10
	w_class = WEIGHT_CLASS_HUGE
	item_flags = ABSTRACT
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	no_effect = TRUE

/obj/item/harpy_leg/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NODROP, CURSED_ITEM_TRAIT)

/obj/item/harpy_leg/dropped(mob/living/carbon/human/user)
	. = ..()
	if(QDELETED(src))
		return
	qdel(src)

/obj/item/harpy_leg/intercept_zImpact(atom/movable/AM, levels = 1)
	. = ..()
	. |= FALL_NO_MESSAGE

/// The hide on a harpy's feet and legs. Stands in for footwear, since harpies can't wear any.
/obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin
	slot_flags = null
	name = "harpy's feet skin"
	desc = ""
	icon_state = null
	body_parts_covered = FEET|LEGS
	body_parts_inherent = FEET|LEGS
	armor = ARMOR_PADDED
	blocksound = SOFTHIT
	blade_dulling = DULLING_BASHCHOP
	sewrepair = FALSE
	max_integrity = 75
	resistance_flags = FIRE_PROOF

/obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin/Initialize(mapload)
	. = ..()
	ADD_TRAIT(src, TRAIT_NODROP, CURSED_ITEM_TRAIT)

/obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin/dropped(mob/living/carbon/human/user)
	. = ..()
	if(QDELETED(src))
		return
	qdel(src)

/obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin/obj_destruction(damage_flag)
	var/mob/living/carbon/human/wearer = loc
	if(istype(wearer))
		wearer.visible_message(span_warning("The skin on [wearer]'s feet is torn!"), span_bloody("<b>THE SKIN ON MY FEET IS TORN!!</b>"))
	return ..()

/// Sharpen talons on a stone, like any other blade.
/obj/item/natural/stone/attackby(obj/item/W, mob/living/user, params)
	if(!istype(W, /obj/item/rogueweapon/huntingknife/idagger/harpy_talons) || user.cmode)
		return ..()
	if(!istype(user.used_intent, /datum/intent/wing/shred) && !istype(user.used_intent, /datum/intent/wing/cut))
		return ..()
	user.changeNext_move(CLICK_CD_MELEE)
	playsound(loc, pick('sound/items/sharpen_long1.ogg', 'sound/items/sharpen_long2.ogg'), 100, TRUE)
	user.visible_message(span_notice("[user] sharpens [W]!"))
	W.add_bintegrity(12, user)
	if(prob(35))
		var/datum/effect_system/spark_spread/tinder/S = new()
		var/turf/front = get_step(user, user.dir)
		S.set_up(1, 1, front)
		S.start()

// Heeeeeeeere's all the snowflake organs for harpies, and their customizers, too.

/datum/customizer/organ/ears/harpy
	name = "Harpy Ears"
	customizer_choices = list(/datum/customizer_choice/organ/ears/harpy)
	allows_disabling = TRUE
	default_disabled = TRUE

/datum/customizer_choice/organ/ears/harpy
	name = "Harpy Ears"
	organ_type = /obj/item/organ/ears/harpy
	generic_random_pick = TRUE
	sprite_accessories = list(
		/datum/sprite_accessory/ears/bat,
		/datum/sprite_accessory/ears/bigwolf,
		/datum/sprite_accessory/ears/bigwolf_inner,
		/datum/sprite_accessory/ears/bunny_perky,
		/datum/sprite_accessory/ears/cat_big,
		/datum/sprite_accessory/ears/cat_normal,
		/datum/sprite_accessory/ears/eevee,
		/datum/sprite_accessory/ears/elf,
		/datum/sprite_accessory/ears/fennec,
		/datum/sprite_accessory/ears/fox,
		/datum/sprite_accessory/ears/vulp,
		/datum/sprite_accessory/ears/kangaroo,
		/datum/sprite_accessory/ears/otie,
		/datum/sprite_accessory/ears/sergal,
		/datum/sprite_accessory/ears/shark,
		/datum/sprite_accessory/ears/perky,
		/datum/sprite_accessory/ears/big/sandfox_large,
		/datum/sprite_accessory/ears/lynx,
		/datum/sprite_accessory/ears/wispy,
		/datum/sprite_accessory/ears/small,
	)

/datum/customizer/organ/snout/harpy
	name = "Harpy Beak"
	customizer_choices = list(/datum/customizer_choice/organ/snout/harpy)
	allows_disabling = TRUE
	default_disabled = TRUE

/datum/customizer_choice/organ/snout/harpy
	name = "Harpy Beak"
	organ_type = /obj/item/organ/snout/harpy
	sprite_accessories = list(
		/datum/sprite_accessory/snout/bird,
		/datum/sprite_accessory/snout/bigbeak,
		/datum/sprite_accessory/snout/bigbeakshort,
		/datum/sprite_accessory/snout/slimbeak,
		/datum/sprite_accessory/snout/slimbeakshort,
		/datum/sprite_accessory/snout/slimbeakalt,
		/datum/sprite_accessory/snout/hookbeak,
		/datum/sprite_accessory/snout/hookbeakbig,
		/datum/sprite_accessory/snout/scanid,
		/datum/sprite_accessory/snout/scanidalt,
		/datum/sprite_accessory/snout/scanidalt2,
		/datum/sprite_accessory/snout/scanidalt3,
		/datum/sprite_accessory/snout/sharp,
		/datum/sprite_accessory/snout/round,
		/datum/sprite_accessory/snout/sharplight,
		/datum/sprite_accessory/snout/roundlight,
		/datum/sprite_accessory/snout/front/sharp,
		/datum/sprite_accessory/snout/front/round,
		/datum/sprite_accessory/snout/front/sharplight,
		/datum/sprite_accessory/snout/front/roundlight,
		/datum/sprite_accessory/snout/shortnosed,
		/datum/sprite_accessory/snout/stubby,
		/datum/sprite_accessory/snout/stubbyalt,
	)

/datum/customizer/organ/tail/harpy
	name = "Harpy Plumage"
	customizer_choices = list(/datum/customizer_choice/organ/tail/harpy)
	allows_disabling = TRUE
	default_disabled = TRUE

/datum/customizer_choice/organ/tail/harpy
	name = "Harpy Plumage"
	organ_type = /obj/item/organ/tail/harpy
	generic_random_pick = TRUE
	sprite_accessories = list(
		/datum/sprite_accessory/tail/corvid,
		/datum/sprite_accessory/tail/hawk,
		/datum/sprite_accessory/tail/owl,
		/datum/sprite_accessory/tail/forked_long,
		/datum/sprite_accessory/tail/haven,
		/datum/sprite_accessory/tail/swallow,
	)

/datum/customizer/organ/wings/harpy
	name = "Harpy Wings"
	customizer_choices = list(/datum/customizer_choice/organ/wings/harpy)
	allows_disabling = FALSE

/datum/customizer_choice/organ/wings/harpy
	name = "Harpy Wings"
	organ_type = /obj/item/organ/wings/harpy
	sprite_accessories = list(
		/datum/sprite_accessory/wings/wide/harpywings,
		/datum/sprite_accessory/wings/wide/harpywingsalt1,
		/datum/sprite_accessory/wings/wide/harpywingsalt2,
		/datum/sprite_accessory/wings/wide/harpywings_top,
		/datum/sprite_accessory/wings/wide/harpywingsalt1_top,
		/datum/sprite_accessory/wings/wide/harpywingsalt2_top,
		/datum/sprite_accessory/wings/large/harpyswept,
		/datum/sprite_accessory/wings/large/harpyswept_alt,
		/datum/sprite_accessory/wings/large/harpyfluff,
		/datum/sprite_accessory/wings/large/harpyfolded,
		/datum/sprite_accessory/wings/large/harpyowl,
		/datum/sprite_accessory/wings/large/harpybat_alt,
		/datum/sprite_accessory/wings/feathery,
		/datum/sprite_accessory/wings/featheryv2,
		/datum/sprite_accessory/wings/huge/angel,
	)

/datum/body_marking/harpy_feet_claws
	icon = 'modular_tidi/new_species/icons/harpy_markings.dmi'
	name = "Feet Claws"
	icon_state = "hclaw"
	affected_bodyparts = LEG_LEFT | LEG_RIGHT
	default_color = DEFAULT_SECONDARY

/datum/body_marking/harpy_leg
	icon = 'modular_tidi/new_species/icons/harpy_markings.dmi'
	name = "Avian Leg Color Override"
	icon_state = "hleg"
	affected_bodyparts = LEG_LEFT | LEG_RIGHT
	default_color = DEFAULT_SECONDARY

/datum/body_marking_set/harpy_feet_claws
	name = "Feet Claws"
	body_marking_list = list(
		/datum/body_marking/harpy_feet_claws,
	)

/datum/body_marking_set/harpy_leg
	name = "Harpy Leg Color Override"
	body_marking_list = list(
		/datum/body_marking/harpy_leg,
	)

/datum/emote/living/warble
	key = "warble"
	key_third_person = "warbles!"
	message = "warbles!"
	emote_type = EMOTE_AUDIBLE | EMOTE_VISIBLE
	message_muffled = "makes a muffled sound!"
	sound = list('modular_tidi/new_species/sounds/bird/thrill1.ogg', 'modular_tidi/new_species/sounds/bird/thrill2.ogg')
	vary = TRUE
	show_runechat = FALSE
	is_animal = TRUE

/mob/living/carbon/human/proc/emote_warble()
	set name = "Warble"
	set category = "Emotes.Wildtongue"
	if(!istype(getorganslot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/wild_tongue))
		to_chat(src, span_warning("Your tongue doesn't do that"))
		return
	emote("warble", intentional = TRUE, animal = TRUE)

/datum/emote/living/caw
	sound = list('sound/vo/mobs/bird/CROW_01.ogg', 'sound/vo/mobs/bird/CROW_03.ogg', 'modular_tidi/new_species/sounds/bird/crowcall.ogg', 'modular_tidi/new_species/sounds/bird/caw.ogg')

/datum/emote/living/chirp
	key = "chirp"
	key_third_person = "chirps!"
	message = "chirps!"
	emote_type = EMOTE_AUDIBLE | EMOTE_VISIBLE
	message_muffled = "makes a muffled sound!"
	sound = list('modular_tidi/new_species/sounds/bird/teshsqueak.ogg', 'modular_tidi/new_species/sounds/bird/teshchirp.ogg')
	vary = TRUE
	show_runechat = FALSE
	is_animal = TRUE

/mob/living/carbon/human/proc/emote_chirp()
	set name = "Chirp"
	set category = "Emotes.Wildtongue"
	if(!istype(getorganslot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/wild_tongue))
		to_chat(src, span_warning("Your tongue doesn't do that"))
		return
	emote("chirp", intentional = TRUE, animal = TRUE)

/datum/emote/living/hissgrowl
	key = "hissgrowl"
	key_third_person = "produces a low, terrible growl."
	message = "produces a low, terrible growl."
	emote_type = EMOTE_AUDIBLE | EMOTE_VISIBLE
	message_muffled = "makes a muffled sound!"
	sound = list('modular_tidi/new_species/sounds/bird/raptorgrowl1.ogg')
	vary = TRUE
	show_runechat = FALSE
	is_animal = TRUE

/mob/living/carbon/human/proc/emote_hissgrowl()
	set name = "Hissing Growl"
	set category = "Emotes.Wildtongue"
	if(!istype(getorganslot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/wild_tongue))
		to_chat(src, span_warning("Your tongue doesn't do that"))
		return
	emote("hissgrowl", intentional = TRUE, animal = TRUE)

/datum/emote/living/hisspurr
	key = "hisspurr"
	key_third_person = "produces a dense, sibilant purr."
	message = "produces a dense, sibilant purr."
	emote_type = EMOTE_AUDIBLE | EMOTE_VISIBLE
	message_muffled = "makes a muffled sound!"
	sound = list('modular_tidi/new_species/sounds/bird/raptor_purr.ogg')
	vary = TRUE
	show_runechat = FALSE
	is_animal = TRUE

/mob/living/carbon/human/proc/emote_hisspurr()
	set name = "Hissing Purr"
	set category = "Emotes.Wildtongue"
	if(!istype(getorganslot(ORGAN_SLOT_TONGUE), /obj/item/organ/tongue/wild_tongue))
		to_chat(src, span_warning("Your tongue doesn't do that"))
		return
	emote("hisspurr", intentional = TRUE, animal = TRUE)

// New keybinds, because of course there needs to be...

/datum/keybinding/mob/fly_up
	hotkey_keys = list("Northeast")
	name = "fly_up"
	full_name = "Fly or Swim Up"
	description = "Rise to the level above while flying, or swim up to the surface."
	category = CATEGORY_HUMAN

/datum/keybinding/mob/fly_up/down(client/user)
	var/mob/living/L = user.mob
	return isliving(L) && L.move_vertically(UP)

/datum/keybinding/mob/fly_down
	hotkey_keys = list("Southeast")
	name = "fly_down"
	full_name = "Fly or Swim Down"
	description = "Descend to the level below while flying, or dive under the water."
	category = CATEGORY_HUMAN

/datum/keybinding/mob/fly_down/down(client/user)
	var/mob/living/L = user.mob
	return isliving(L) && L.move_vertically(DOWN)

/mob/living/proc/move_vertically(direction)
	if(world.time < next_move || stat != CONSCIOUS || buckled || incapacitated(ignore_restraints = TRUE))
		return FALSE
	if(flying && ishuman(src))
		return harpy_fly_vertical(src, direction)
	if(movement_type & FLYING)
		return fly_vertically(direction)
	if(swim_vertically(direction))
		return TRUE
	if(isharpy(src))
		to_chat(src, span_red("I'm not flying!"))
		return TRUE
	return FALSE

/mob/living/proc/fly_vertically(direction)
	if(pulledby)
		to_chat(src, span_notice("I can't fly away while being grabbed!"))
		return TRUE
	if(zMove(direction, TRUE))
		changeNext_move(CLICK_CD_MELEE)
		to_chat(src, span_notice("I fly [direction == UP ? "up" : "down"]."))
	return TRUE

/// Moves a flying harpy (and whoever it carries) one z-level up or down.
/proc/harpy_fly_vertical(mob/living/carbon/human/C, direction)
	var/turf/destination = get_step_multiz(C, direction)
	if(!C.canZMove(direction, destination))
		to_chat(C, span_red("I can't fly [direction == UP ? "up" : "down"] there!!"))
		return TRUE

	var/mob/living/carried = isliving(C.pulling) ? C.pulling : null
	var/athletics_skill = max(C.get_skill_level(/datum/skill/misc/athletics), SKILL_LEVEL_NOVICE)
	var/stamina_cost = round(10 - athletics_skill, 1)
	if(carried)
		stamina_cost *= 2

	if(carried)
		carried.forceMove(destination)
	C.forceMove(destination)
	if(carried)
		C.start_pulling(carried, state = 1, supress_message = TRUE)
		if(C.pulling == carried)
			C.buckle_mob(carried, TRUE, TRUE)
			var/obj/item/grabbing/grab = C.get_inactive_held_item()
			if(istype(grab))
				grab.icon_state = null
	C.stamina_add(stamina_cost)
	C.changeNext_move(CLICK_CD_MELEE)
	to_chat(C, span_notice("I fly [direction == UP ? "upwards" : "downwards"]."))
	return TRUE

/obj/structure/fluff/railing/flown_over(atom/movable/mover)
	if(isliving(mover))
		var/mob/living/L = mover
		if(L.is_harpy_airborne())
			return TRUE
	return ..()

/// Carried passengers hang beneath the flying harpy instead of riding on its shoulders.
/datum/component/riding/human/get_offsets(pass_index)
	var/mob/living/carbon/human/human = parent
	if(!human.buckle_lying && human.has_status_effect(/datum/status_effect/debuff/harpy_flight))
		for(var/mob/living/rider in human.buckled_mobs)
			if(rider.has_status_effect(/datum/status_effect/debuff/harpy_passenger))
				return list(TEXT_NORTH = list(0, -24), TEXT_SOUTH = list(0, -24), TEXT_EAST = list(0, -24), TEXT_WEST = list(0, -24))
	return ..()

/// Sleep mends the hide on a harpy's feet.
/datum/species/harpy/spec_life(mob/living/carbon/human/H)
	. = ..()
	if(!H.IsSleeping())
		return
	var/obj/item/clothing/suit/roguetown/armor/skin_armor/harpy_skin/skin = H.skin_armor
	if(!istype(skin))
		return
	if(skin.obj_integrity < skin.max_integrity)
		skin.obj_integrity = min(skin.obj_integrity + 10, skin.max_integrity)
		if(skin.obj_integrity >= skin.max_integrity)
			to_chat(H, span_notice("I can feel the skin on my feet mend..."))
	if(skin.obj_integrity >= skin.max_integrity && skin.obj_broken)
		skin.obj_broken = FALSE

/mob/living
	/// TRUE while this mob is in harpy flight. Lets the fly up/down keybindings act on it.
	var/flying = FALSE

/// Whether this mob is in the air because of harpy flight, either flying or being carried by a flying harpy.
/mob/living/proc/is_harpy_airborne()
	return flying || has_status_effect(/datum/status_effect/debuff/harpy_passenger)
