/mob/living/Logout()
	update_z(null)
	UnregisterSignal(src, GLOB.sight_trait_signals)
	UnregisterSignal(src, list(SIGNAL_ADDTRAIT(TRAIT_CARTOGRAPHER), SIGNAL_REMOVETRAIT(TRAIT_CARTOGRAPHER)))
	..()
	stop_looking()
	if(!key && mind)	//key and mind have become separated.
		mind.active = 0	//This is to stop say, a mind.transfer_to call on a corpse causing a ghost to re-enter its body.
	last_logout_time = world.time
	disconnected_admin_alert_sent = FALSE
	queue_disconnected_admin_alert()
	if(!HAS_TRAIT(src, TRAIT_NOSSDINDICATOR))
		set_ssd_indicator(TRUE)
