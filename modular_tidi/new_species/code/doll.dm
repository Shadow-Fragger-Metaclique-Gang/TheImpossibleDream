/datum/species/construct/metal/porcelain
	name = "Doll"
	id = "doll"
	is_subrace = TRUE
	base_name = "Artificials"
	desc_title = "Doll"
	desc = "The pinnacle of art, craftsmanship, and arcanist witch-engineering, the Marionette is a soul of artifice; a mortal replication of the godspawn Aasimari.  \n \n\
	One of the youngest <i>'species'</i> of the World, if one could call them that, Marionettes - or <i>'dolls,'</i> as they are often referred, are typically formed out of countless layers of enchanted brass, glass, and porcelain; the ideal material-mediums for a series of complex hexes and runes to render them animate - and couch lux within their internals. \n \n\
	Thanks to this extravagantly expensive art, they speak, act, and think - and do not need to sleep, eat, or breathe. \
	However, as imperfect imitations of the divine Aasimar, these constructs are frail, fragile things; built brittle and easily sundered. \n \n\
	A single Marionette can be of exorbitant cost, depending on the workshop: the priciest remain the products of Otavais workshops. \
	Thus, they remain pawns and gifts of the nobility almost exclusively - a thoughtful servant, an efficient clerk, and a general aid around the manor, among other things- their bodies built to serve, but never to last. \n \n\
	Some call it pitiful. Some call it proper.  \n \n\
	As for what they themselves think of their fate…  \n \n\
	<i>Few can say what thoughts <b>boil</b> behind those artificed eyes.</i>"
	mechanics_explanations = list(
		"Their limbs are brittle and easily lost, but any limb can be attached to them with ease, including their own.",
		"A limb or head can be popped out of its socket by GRABbing it aggressively and TWISTing it, unless armor holds it in place. Heads take far longer to pop free.",
		"Twisting the limbs of an unarmored doll does no damage, as they simply turn in their sockets.",
		"Their wounds open like flesh, and any critical wound shatters them outright. Healing miracles, rest and medicine do nothing for them; they must be mended by another's hammer or mending magic, as they cannot repair themselves.",
		"Light wounds can be mended with just a hammer, but more severe injuries need a pair of tongs or a wrench held in the off hand for the hammer to work.",
		"Cannot regain energy via campfire or potions. Meditation - or simply laying down - will recover their power.",
		"Unlike other constructs, they cannot eat minerals, break stone or fell trees.",
		"Cannot benefit from Critical Resistance, even when their role would grant it.",
		"As products of witch-engineering, they carry an attunement for thaumaturgy. +1 Arcane and Reading. All dolls come with prestidigitation and 4 utility spell points. They cannot take the Arcyne Potential virtue.",
	)
	skin_tone_wording = "Material"
	use_skin_tone_wording_for_examine = FALSE
	default_color = "FFFFFF"
	species_traits = list(EYECOLOR,HAIR,FACEHAIR,LIPS,STUBBLE,OLDGREY,NOBLOOD)
	default_features = MANDATORY_FEATURE_LIST
	use_skintones = TRUE
	possible_ages = ALL_AGES_LIST
	skinned_type = /obj/item/ingot/steel
	disliked_food = NONE
	liked_food = NONE
	inherent_traits = list(
		TRAIT_MARIONETTE,
		TRAIT_NOHUNGER,
		TRAIT_BLOODLOSS_IMMUNE,
		TRAIT_NOBREATH,
		TRAIT_CRITICAL_WEAKNESS,
		TRAIT_BEAUTIFUL,
		TRAIT_EASYDISMEMBER,
		TRAIT_LIMBATTACHMENT,
		TRAIT_NOMETABOLISM,
		TRAIT_NOPAIN,
		TRAIT_ZOMBIE_IMMUNE,
		TRAIT_ARCYNE,
		)
	changesource_flags = MIRROR_BADMIN | WABBAJACK | MIRROR_MAGIC | MIRROR_PRIDE | RACE_SWAP | SLIME_EXTRACT
	limbs_icon_m = 'modular_tidi/new_species/icons/doll_masc.dmi'
	limbs_icon_f = 'modular_tidi/new_species/icons/doll_femme.dmi'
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
		OFFSET_BREASTS = list(0,1), \
		OFFSET_ID_F = list(0,-1), OFFSET_GLOVES_F = list(0,0), OFFSET_WRISTS_F = list(0,0), OFFSET_HANDS_F = list(0,0), \
		OFFSET_CLOAK_F = list(0,0), OFFSET_FACEMASK_F = list(0,-1), OFFSET_HEAD_F = list(0,-1), \
		OFFSET_FACE_F = list(0,-1), OFFSET_BELT_F = list(0,0), OFFSET_BACK_F = list(0,-1), \
		OFFSET_NECK_F = list(0,-1), OFFSET_MOUTH_F = list(0,-1), OFFSET_PANTS_F = list(0,0), \
		OFFSET_SHIRT_F = list(0,0), OFFSET_ARMOR_F = list(0,0), OFFSET_UNDIES_F = list(0,-1), \
		OFFSET_BREASTS_F = list(0,-1), \
		)
	race_bonus = list(STAT_INTELLIGENCE = 2, STAT_SPEED = 1, STAT_STRENGTH = -2)
	enflamed_icon = "widefire"
	organs = list(
		ORGAN_SLOT_BRAIN = /obj/item/organ/brain/construct,
		ORGAN_SLOT_HEART = /obj/item/organ/heart/construct,
		ORGAN_SLOT_LUNGS = /obj/item/organ/lungs/construct,
		ORGAN_SLOT_EYES = /obj/item/organ/eyes/construct,
		ORGAN_SLOT_EARS = /obj/item/organ/ears,
		ORGAN_SLOT_TONGUE = /obj/item/organ/tongue/construct,
		ORGAN_SLOT_LIVER = /obj/item/organ/liver/construct,
		ORGAN_SLOT_STOMACH = /obj/item/organ/stomach/construct,
		)
	customizers = list(
		/datum/customizer/organ/eyes/humanoid,
		/datum/customizer/bodypart_feature/hair/head/humanoid,
		/datum/customizer/bodypart_feature/accessory,
		/datum/customizer/bodypart_feature/face_detail,
		/datum/customizer/bodypart_feature/underwear,
		/datum/customizer/bodypart_feature/legwear,
		/datum/customizer/organ/ears/demihuman,
		/datum/customizer/organ/horns/demihuman,
		/datum/customizer/organ/tail/demihuman,
		/datum/customizer/organ/tail/manticore,
		/datum/customizer/organ/wings/anthro,
		/datum/customizer/organ/penis/anthro,
		/datum/customizer/organ/breasts/human,
		/datum/customizer/organ/vagina/human_anthro,
		/datum/customizer/organ/testicles/anthro,
		)
	body_marking_sets = list(
		/datum/body_marking_set/none,
	)
	body_markings = list(
		/datum/body_marking/flushed_cheeks,
		/datum/body_marking/eyeliner,
		/datum/body_marking/tonage,
		/datum/body_marking/nose,
		/datum/body_marking/bangs,
		/datum/body_marking/bun,
		/datum/body_marking/womb_tattoo,
		/datum/body_marking/butterfly,
		/datum/body_marking/waist,
		/datum/body_marking/plain,
	)

	restricted_virtues = list(/datum/virtue/utility/noble, /datum/virtue/utility/hollow, /datum/virtue/combat/magical_potential)



/datum/species/construct/metal/porcelain/New()
	. = ..()
	// The construct's own New() (modular_tidi/sexcon) appends customizers we already list.
	customizers = uniqueList(customizers)

/datum/species/construct/metal/porcelain/on_species_gain(mob/living/carbon/C, datum/species/old_species, datum/preferences/pref_load)
	. = ..()
	RegisterSignal(C, SIGNAL_ADDTRAIT(TRAIT_CRITICAL_RESISTANCE), PROC_REF(strip_critical_resistance))
	strip_critical_resistance(C)

/datum/species/construct/metal/porcelain/on_species_loss(mob/living/carbon/human/C, datum/species/new_species, pref_load)
	. = ..()
	UnregisterSignal(C, SIGNAL_ADDTRAIT(TRAIT_CRITICAL_RESISTANCE))

/datum/species/construct/metal/porcelain/proc/strip_critical_resistance(mob/living/carbon/source)
	SIGNAL_HANDLER
	var/list/sources = source.status_traits?[TRAIT_CRITICAL_RESISTANCE]
	if(!length(sources))
		return
	REMOVE_TRAIT(source, TRAIT_CRITICAL_RESISTANCE, sources.Copy())

/// Innate arcyne gift: the benefits of the Arcyne Potential virtue, without the virtue. Runs after jobs and advclasses set up mage spells, so it is never overwritten.
/datum/species/construct/metal/porcelain/after_post_equipment(mob/living/carbon/human/H)
	if(!H.mind)
		return
	H.adjust_skillrank(/datum/skill/magic/arcane, 1, TRUE)
	H.adjust_skillrank(/datum/skill/misc/reading, 1, TRUE)
	if(!H.mind.has_spell(/datum/action/cooldown/spell/touch/prestidigitation))
		H.mind.AddSpell(new /datum/action/cooldown/spell/touch/prestidigitation)
	if(!LAZYLEN(H.mind.mage_aspect_config))
		H.mind.setup_mage_aspects(list("mastery" = FALSE, "major" = 0, "minor" = 0, "utilities" = 0), grant_attunement = FALSE)
	H.mind.mage_aspect_config["utilities"] += 4
	H.mind.check_learnspell()

/datum/species/construct/metal/porcelain/check_roundstart_eligible()
	return TRUE

/datum/species/construct/metal/porcelain/get_skin_list()
	return list(
		"Porcelain" = DOLL_PORCELAIN,
		"Sienna" = DOLL_SIENNA,
		"Lotus" = DOLL_KAZENGUN,
		"Scarlet" = DOLL_SCARLET_REACH,
		"Walnut" = DOLL_WALNUT,
		"Gloom" = DOLL_GLOOMHAVEN,
		"Ebon" = DOLL_EBON,
	)

/datum/species/construct/metal/porcelain/get_hairc_list()
	return sortList(list(
	"black - midnight" = "1d1b2b",
	"red - blood" = "822b2b"
	))

/mob/living/carbon/human/species/construct/metal/porcelain
	race = /datum/species/construct/metal/porcelain


