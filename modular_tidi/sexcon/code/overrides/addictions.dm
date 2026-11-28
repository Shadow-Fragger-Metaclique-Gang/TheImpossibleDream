/// For sex freaks. Manually raising their arousal prevents their vices from being sated. Try jerking off.
/datum/status_effect/debuff/false_sensation
	id = "false_sensation"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/false_sensation
	effectedstats = null
	duration = 2 MINUTES
	status_type = STATUS_EFFECT_REFRESH

/atom/movable/screen/alert/status_effect/debuff/false_sensation
	name = "False Sensation"
	desc = "My body is aflame, but it's not real. Only a real touch of passion will sate my urges."
	icon_state = "debuff"

/datum/charflaw/addiction/baothamarked
	name = "Baothan Marked"
	desc = "I've been branded by a Baothan mark."
	time = 45 MINUTES
	needsate_text = "My brand burns painfully."
	sated_text = "The brand's glow lessens, relief washing over me..."
	debuff = /datum/status_effect/debuff/addiction/baothamarked

/datum/status_effect/debuff/addiction/baothamarked
	id = "addiction_baothamark"
	alert_type = /atom/movable/screen/alert/status_effect/debuff/addiction/baothamarked
	effectedstats = list(STATKEY_CON = -4, STATKEY_WIL = -4)

/atom/movable/screen/alert/status_effect/debuff/addiction/baothamarked
	name = "Baothan Mania"
	desc = "That accursed rune. It burns brightly across my flesh, searing my loins with a painful desire for release."
	icon_state = "nymphomaniac"


/datum/sex_controller/proc/adjust_arousal_thrill(amount)
	if(!user.has_flaw(/datum/charflaw/addiction/thrillseeker))
		return
	if(arousal_frozen)
		return
	if(last_ejaculation_time > world.time - (3 MINUTES))
		return
	adjust_arousal(amount)

/datum/sex_controller/proc/thrill_climax()
	if(!user.has_flaw(/datum/charflaw/addiction/thrillseeker))
		return
	user.sate_addiction(/datum/charflaw/addiction/thrillseeker)
	user.add_stress(/datum/stressevent/thrill)
	set_arousal(MAX_AROUSAL)
	if(prob(10))
		user.emote("groan", forced = TRUE)



/datum/status_effect/debuff/jorking_it
	id = "jorking_it"
	alert_type = null
	effectedstats = null
	duration = -1
	status_type = STATUS_EFFECT_REFRESH

/datum/sex_controller/proc/adjust_arousal_maso(amount)
	if(!user.has_flaw(/datum/charflaw/addiction/masochist))
		return
	if(arousal_frozen)
		return
	if(last_ejaculation_time > world.time - (3 MINUTES))
		return
	adjust_arousal(amount)

