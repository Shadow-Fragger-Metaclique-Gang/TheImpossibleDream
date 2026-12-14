/mob/living/simple_animal/Initialize(mapload)
	. = ..()
	if(bt_tree)
		init_ai_root(bt_tree)
		RegisterSignal(src, COMSIG_MOB_LOGOUT, PROC_REF(bt_on_logout))
		RegisterSignal(src, COMSIG_MOB_STATCHANGE, PROC_REF(bt_restore_tree))

/mob/living/simple_animal/proc/bt_on_logout()
	SIGNAL_HANDLER
	addtimer(CALLBACK(src, PROC_REF(bt_restore_tree)), 1)

/mob/living/simple_animal/proc/bt_restore_tree()
	SIGNAL_HANDLER
	if(QDELETED(src) || !bt_tree || client || stat == DEAD)
		return
	if(ai_root)
		if(!SSai.active_mobs[src] && !SSai.sleeping_mobs[src])
			SSai.Register(src)
		return
	init_ai_root(bt_tree)

/mob/living/simple_animal/Destroy()
	if(ai_root)
		SSai.Unregister(src)
	return ..()

/mob/living/simple_animal/configure_ai_root()
	bt_update_move_delay()
	RegisterSignal(src, COMSIG_MOB_MOVESPEED_UPDATED, PROC_REF(bt_update_move_delay), override = TRUE)

/mob/living/simple_animal/hostile/configure_ai_root()
	ai_root.next_attack_delay = used_intent?.clickcd || CLICK_CD_MELEE
	return ..()

/mob/living/simple_animal/proc/bt_update_move_delay()
	SIGNAL_HANDLER
	if(ai_root)
		ai_root.next_move_delay = CEILING(max(cached_multiplicative_slowdown, SIMPLEMOB_MINIMUM_MOVE_DELAY), world.tick_lag)

