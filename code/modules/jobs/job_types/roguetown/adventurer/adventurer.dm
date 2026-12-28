GLOBAL_LIST_EMPTY(billagerspawns)

GLOBAL_VAR_INIT(adventurer_hugbox_duration, 40 SECONDS)
GLOBAL_VAR_INIT(adventurer_hugbox_duration_still, 3 MINUTES)

/datum/job/roguetown/adventurer
	title = "Adventurer"
	vice_restrictions = list()
	flag = ADVENTURER
	department_flag = WANDERERS
	faction = "Station"
	total_positions = 20
	spawn_positions = 20

	tutorial = "Hero of nothing, a wanderer in foreign lands in search of fame and riches. Whatever led you to this fate is up to the wind to decide, and you've never fancied yourself for much other than the thrill. Some day your pride is going to catch up to you, and you're going to find out why most men don't end up in the annals of history."
	class_categories = TRUE
	townie_contract_gate_exempt = TRUE

	outfit = null
	outfit_female = null

	display_order = JDO_ADVENTURER
	selection_color = JCOLOR_WANDERER
	show_in_credits = FALSE
	min_pq = 0
	max_pq = null

	advclass_cat_rolls = list(CTAG_ADVENTURER = 20)
	PQ_boost_divider = 10

	announce_latejoin = FALSE
	wanderer_examine = TRUE
	advjob_examine = TRUE
	always_show_on_latechoices = TRUE
	job_reopens_slots_on_death = TRUE
	same_job_respawn_delay = 1 MINUTES

	cmode_music = 'sound/music/cmode/adventurer/combat_outlander2.ogg'

	job_subclasses = list(
		/datum/advclass/cleric,
		/datum/advclass/cleric/paladin,
		/datum/advclass/cleric/cantor,
		/datum/advclass/cleric/missionary,
		/datum/advclass/sfighter,
		/datum/advclass/sfighter/duelist,
		/datum/advclass/sfighter/mhunter,
		/datum/advclass/sfighter/barbarian,
		/datum/advclass/sfighter/amazon,
		/datum/advclass/sfighter/ironclad,
		/datum/advclass/sfighter/deprived,
		/datum/advclass/rogue,
		/datum/advclass/rogue/thief,
		/datum/advclass/rogue/bard,
		/datum/advclass/rogue/swashbuckler,
		/datum/advclass/rogue/antiquarian,
		/datum/advclass/mage,
		/datum/advclass/mage/spellsinger,
		/datum/advclass/mage/spellblade,
		/datum/advclass/mage/spellfist,
		/datum/advclass/mage/spellthief,
		/datum/advclass/ranger,
		/datum/advclass/ranger/wayfarer,
		/datum/advclass/ranger/bombardier,
		/datum/advclass/ranger/bwanderer,
		/datum/advclass/noble,
		/datum/advclass/noble/knighte,
		/datum/advclass/noble/squire,
		/datum/advclass/foreigner,
		/datum/advclass/foreigner/yoruku,
		/datum/advclass/foreigner/repentant,
		/datum/advclass/foreigner/refugee,
		/datum/advclass/foreigner/slaver,
		/datum/advclass/foreigner/shepherd,
		/datum/advclass/foreigner/fencerguy,
		/datum/advclass/foreigner/bronzeclad,
		/datum/advclass/foreigner/lesserblackoak,
		/datum/advclass/mercenary/anthrax,
		/datum/advclass/mercenary/anthrax_assassin,
		/datum/advclass/mercenary/atgervi,
		/datum/advclass/mercenary/atgervi_shaman,
		/datum/advclass/mercenary/etrusca_condottiero,
		/datum/advclass/mercenary/etrusca_balestrieri,
		/datum/advclass/mercenary/desert_rider,
		/datum/advclass/mercenary/desert_rider_zeybek,
		/datum/advclass/mercenary/desert_rider_sahir,
		/datum/advclass/mercenary/desert_rider_almah,
		/datum/advclass/mercenary/forlorn,
		/datum/advclass/mercenary/vaquero,
		/datum/advclass/mercenary/freelancer,
		/datum/advclass/mercenary/freelancer_lancer,
		/datum/advclass/mercenary/freelancer_sabrist,
		/datum/advclass/mercenary/grenzelhoft,
		/datum/advclass/mercenary/grenzelhoft_halberdier,
		/datum/advclass/mercenary/grenzelhoft_crossbowman,
		/datum/advclass/mercenary/grenzelhoft_mage,
		/datum/advclass/mercenary/gronn,
		/datum/advclass/mercenary/gronn_heavy,
		/datum/advclass/mercenary/routier,
		/datum/advclass/mercenary/rumaclan,
		/datum/advclass/mercenary/rumaclan_sasu,
		/datum/advclass/mercenary/hangyaku,
		/datum/advclass/mercenary/chonin,
		/datum/advclass/mercenary/steppesman,
		/datum/advclass/mercenary/warscholar,
		/datum/advclass/mercenary/warscholar_pontifex,
		/datum/advclass/mercenary/warscholar_vizier,
		/datum/advclass/mercenary/blackoak,
		/datum/advclass/mercenary/blackoak_ranger,
		/datum/advclass/mercenary/blackoak_adept,
		/datum/advclass/mercenary/underdweller,
		/datum/advclass/mercenary/grudgebearer,
		/datum/advclass/mercenary/grudgebearer_soldier,
		/datum/advclass/mercenary/trollslayer,
		/datum/advclass/blacksmith,
		/datum/advclass/woodworker,
		/datum/advclass/potter,
		/datum/advclass/seamstress,
		/datum/advclass/minstrel,
		/datum/advclass/barbersurgeon,
		/datum/advclass/miner,
		/datum/advclass/peasant,
		/datum/advclass/fisher,
		/datum/advclass/cheesemaker,
		/datum/advclass/drunkard,
		/datum/advclass/hunter,
		/datum/advclass/hunter/spear,
		/datum/advclass/witch,
		/datum/advclass/elder,
		/datum/advclass/thug/goon,
		/datum/advclass/thug/wiseguy,
		/datum/advclass/thug/bigman,
	)
	has_subprefs = TRUE
	default_subprefs = list("favorite_advclass" = null, "witch_type" = null, "witch_form" = null, "witch_skills" = null)
	subprefs_window_height = 400

/datum/job/roguetown/adventurer/favorite_class_options(favorite, list/roleprefs)
	if(favorite != /datum/advclass/witch)
		return ..()
	return {"<br/><b>Witch Type:</b> <a href="?src=[REF(src)];witch_type=1">[roleprefs["witch_type"] || "Select"]</a>
		<br/><b>Second Form:</b> <a href="?src=[REF(src)];witch_form=1">[roleprefs["witch_form"] || "Select"]</a>
		<br/><b>Practical Skills:</b> <a href="?src=[REF(src)];witch_skills=1">[roleprefs["witch_skills"] || "Select"]</a>
		<br/><small>Herbalist tends gardens, cooks and tends to focus on their own spaces; Forager fishes, butchers, and travels through the wilds instead of being dependant on a singular location.</small>"}

/datum/job/roguetown/adventurer/Topic(href, list/href_list)
	. = ..()
	var/list/prefs = get_roleprefs(usr.client)
	if(!prefs)
		return
	if(href_list["witch_type"])
		var/list/choices = list("Old Magick", "Godsblood", "Mystagogue")
		var/choice = tgui_input_list(usr, "How do your powers manifest?", "THE OLD WAYS", choices)
		if(choice)
			prefs["witch_type"] = choice
		update_subprefs_window(usr)
	if(href_list["witch_form"])
		var/list/choices = list("Zad", "Cat", "Cat (Black)", "Bat", "Lesser Volf", "Cabbit", "Small Rous", "Lesser Venard")
		var/choice = tgui_input_list(usr, "What form does your second skin take?", "THE OLD WAYS", choices)
		if(choice)
			prefs["witch_form"] = choice
		update_subprefs_window(usr)
	if(href_list["witch_skills"])
		var/list/choices = list("Herbalist", "Forager")
		var/choice = tgui_input_list(usr, "Which practical skills have you learned?", "THE OLD WAYS", choices)
		if(choice)
			prefs["witch_skills"] = choice
		update_subprefs_window(usr)

/datum/status_effect/advclass_selection
	id = "advclass_selection"
	duration = -1
	tick_interval = 2 SECONDS
	alert_type = null

/datum/status_effect/advclass_selection/on_apply()
	. = ..()
	owner.Stun(5 SECONDS)

/datum/status_effect/advclass_selection/tick()
	var/mob/living/carbon/human/H = owner
	if(!istype(H) || !H.advsetup)
		qdel(src)
		return
	H.Stun(5 SECONDS)

/datum/status_effect/advclass_selection/on_remove()
	if(owner)
		owner.SetStun(0)

/mob/living/carbon/human/proc/set_advsetup(new_value)
	if(advsetup == new_value)
		return
	advsetup = new_value
	if(advsetup)
		apply_status_effect(/datum/status_effect/advclass_selection)
	else
		remove_status_effect(/datum/status_effect/advclass_selection)

/mob/living/carbon/human/proc/adv_hugboxing_start()
	to_chat(src, span_warning("I will be in danger once I start moving."))
	status_flags |= GODMODE
	ADD_TRAIT(src, TRAIT_PACIFISM, HUGBOX_TRAIT)
	RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(adv_hugboxing_moved))
	//Lies, it goes away even if you don't move after enough time
	if(GLOB.adventurer_hugbox_duration_still)
		addtimer(CALLBACK(src, TYPE_PROC_REF(/mob/living/carbon/human, adv_hugboxing_end)), GLOB.adventurer_hugbox_duration_still)

/mob/living/carbon/human/proc/adv_hugboxing_moved()
	UnregisterSignal(src, COMSIG_MOVABLE_MOVED)
	to_chat(src, span_danger("I have [DisplayTimeText(GLOB.adventurer_hugbox_duration)] to begone!"))
	addtimer(CALLBACK(src, TYPE_PROC_REF(/mob/living/carbon/human, adv_hugboxing_end)), GLOB.adventurer_hugbox_duration)

/mob/living/carbon/human/proc/adv_hugboxing_end()
	if(QDELETED(src))
		return
	//hugbox already ended
	if(!(status_flags & GODMODE))
		return
	status_flags &= ~GODMODE
	REMOVE_TRAIT(src, TRAIT_PACIFISM, HUGBOX_TRAIT)
	to_chat(src, span_danger("My joy is gone! Danger surrounds me."))
