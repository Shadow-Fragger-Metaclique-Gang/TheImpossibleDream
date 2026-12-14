/client/var/debug_ai_tree_active = FALSE
/client/var/list/ai_debug_images
/client/var/ai_debug_loop_token = 0

/client/proc/debug_ai_tree()
	set name = "Show Current AI Node"
	set category = "Debug"
	if(!check_rights(R_DEBUG))
		return

	debug_ai_tree_active = !debug_ai_tree_active
	to_chat(src, span_notice("AI Tree Node View: [debug_ai_tree_active ? "ON" : "OFF"]"))

	if(debug_ai_tree_active)
		start_ai_debug_loop()
	else
		clear_ai_debug_images()

/client/proc/clear_ai_debug_images()
	for(var/key in ai_debug_images)
		images -= ai_debug_images[key]
	ai_debug_images = null

/client/proc/start_ai_debug_loop()
	set waitfor = FALSE
	var/token = ++ai_debug_loop_token
	clear_ai_debug_images()
	ai_debug_images = list()
	while(debug_ai_tree_active && token == ai_debug_loop_token)
		update_ai_debug_images()
		sleep(5)
	if(token == ai_debug_loop_token)
		clear_ai_debug_images()

/client/proc/ai_debug_node_text(mob/living/M)
	var/datum/behavior_tree/node/parallel/root/brain = M.ai_root
	return brain.active_node_text || "Idle"

/client/proc/ai_debug_mark(mob/living/M, list/current_mobs)
	current_mobs[M] = TRUE
	var/image/I = ai_debug_images[M]
	if(!I)
		I = image(loc = M)
		I.pixel_y = 32
		I.plane = HUD_PLANE
		I.layer = ABOVE_ALL_MOB_LAYER
		I.appearance_flags = RESET_TRANSFORM
		I.maptext_width = 128
		I.maptext_x = -32
		I.maptext_y = 4
		ai_debug_images[M] = I
		images += I
	I.maptext = "<div style='text-align: center; color: #55ff55; font-size: 6pt; -dm-text-outline: 1px black;'>[ai_debug_node_text(M)]</div>"

/client/proc/update_ai_debug_images()
	if(!mob || !ai_debug_images)
		return
	var/z_level = mob.z
	var/list/current_mobs = list()

	for(var/mob/living/M as anything in GLOB.npc_list)
		if(QDELETED(M) || M.z != z_level || !M.ai_root)
			continue
		ai_debug_mark(M, current_mobs)

	var/list/stale
	for(var/key in ai_debug_images)
		if(!current_mobs[key])
			LAZYADD(stale, key)
	for(var/key in stale)
		images -= ai_debug_images[key]
		ai_debug_images -= key
