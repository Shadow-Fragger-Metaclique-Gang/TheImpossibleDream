/proc/bt_has_brain(mob/living/M)
	return M.has_ai_brain() || M.ai_root

/proc/bt_direct_mob_to(mob/living/M, turf/destination)
	if(QDELETED(M) || !destination)
		return FALSE
	if(M.has_ai_brain())
		M.ai_cancel_actions()
		M.post = null
		M.ai_bb_set(AIBLK_WANDER_POINT, destination)
		M.ai_bb_set(AIBLK_TRAVEL_DESTINATION, destination)
		M.ai_append_tail(BT_TAIL_WANDER)
		M.ai_bb_set(AIBLK_AI_ALERT_MODE_UNTIL, world.time + 30 SECONDS)
		M.ai_wake_for_combat()
		return TRUE
	if(M.ai_root)
		return M.set_ai_path_to(destination)
	return FALSE

/datum/admins/var/datum/mass_direct_panel/mass_direct_panel

/client/proc/mass_direct()
	set name = "Direct Mobs"
	set category = "Game Master.Misc"
	if(!holder || !check_rights(R_ADMIN))
		return
	if(!holder.mass_direct_panel)
		holder.mass_direct_panel = new /datum/mass_direct_panel(holder)
	holder.mass_direct_panel.show()

/datum/mass_direct_panel
	var/datum/admins/admin_datum
	var/radius = 20
	var/faction

/datum/mass_direct_panel/New(datum/admins/A)
	admin_datum = A

/datum/mass_direct_panel/Destroy()
	admin_datum = null
	return ..()

/datum/mass_direct_panel/proc/nearby_factions(mob/user)
	var/list/found = list()
	for(var/mob/living/M in range(radius, user))
		if(M.client || !bt_has_brain(M))
			continue
		for(var/F in M.faction)
			found["[F]"] = (found["[F]"] || 0) + 1
	return sortTim(found, GLOBAL_PROC_REF(cmp_text_asc))

/datum/mass_direct_panel/proc/show()
	var/mob/user = admin_datum?.owner?.mob
	if(!user)
		return

	var/list/factions = nearby_factions(user)
	if(faction && !factions[faction])
		faction = null

	var/faction_options = ""
	for(var/F in factions)
		faction_options += "<option value='[html_encode(F)]' [F == faction ? "selected" : ""]>[html_encode(F)] ([factions[F]])</option>"

	var/dat = {"
		<center><B>Mass Direct Mobs</B></center><hr>
		<B>Current Settings:</B><br>
		Radius: [radius]<br>
		<A href='?src=[REF(src)];[HrefToken()];mass_direct=set_radius'>Set Radius</A>
		<A href='?src=[REF(src)];[HrefToken()];mass_direct=refresh'>Refresh</A><br>
		<br>
		Faction: <select onchange="window.location='?src=[REF(src)];[HrefToken()];mass_direct=set_faction;faction=' + encodeURIComponent(this.value)">
			<option value=''>Select Faction</option>
			[faction_options]
		</select><br>
		<br>
		"}

	if(!length(factions))
		dat += "No AI-controlled mobs within [radius] tiles.<br>"

	if(faction)
		dat += {"
			<br>
			<A href='?src=[REF(src)];[HrefToken()];mass_direct=begin_targeting'>Begin Directing Mobs</A><br>
			"}

	user << browse(dat, "window=mass_direct;size=320x420")

/datum/mass_direct_panel/Topic(href, href_list)
	if(!admin_datum || usr?.client != admin_datum.owner || !check_rights(R_ADMIN))
		return
	if(!admin_datum.CheckAdminHref(href, href_list))
		return

	switch(href_list["mass_direct"])
		if("set_radius")
			var/new_radius = input(usr, "Enter new radius (1-50):", "Set Radius", radius) as num|null
			if(new_radius)
				radius = clamp(round(new_radius), 1, 50)

		if("set_faction")
			faction = href_list["faction"] || null

		if("begin_targeting")
			if(!faction)
				to_chat(usr, span_warning("No faction selected!"))
				return
			var/datum/mass_direct_click_intercept/old_handler = usr.client.click_intercept
			if(istype(old_handler))
				old_handler.cleanup()
			to_chat(usr, span_notice("Click on locations to direct mobs. Right click to stop directing."))
			usr.client.click_intercept = new /datum/mass_direct_click_intercept(usr.client, radius, faction)
			return

	show()

/datum/mass_direct_click_intercept
	var/client/owner
	var/radius
	var/faction

/datum/mass_direct_click_intercept/New(client/C, R, F)
	owner = C
	radius = R
	faction = F
	owner.mouse_pointer_icon = 'icons/effects/supplypod_target.dmi'

/datum/mass_direct_click_intercept/proc/InterceptClickOn(mob/user, params, atom/target)
	var/list/modifiers = params2list(params)
	if(modifiers["right"])
		cleanup()
		return TRUE

	if(istype(target, /atom/movable/screen))
		return FALSE

	var/turf/T = get_turf(target)
	if(!T)
		return TRUE

	var/count = 0
	for(var/mob/living/M in range(radius, user))
		if(M.client || M.stat == DEAD)
			continue
		if(!(faction in M.faction))
			continue
		if(bt_direct_mob_to(M, T))
			count++

	to_chat(user, span_notice("Directed [count] [faction] mobs towards ([T.x], [T.y], [T.z])."))
	log_admin("[key_name(user)] has directed [count] [faction] mobs towards [AREACOORD(T)]")
	return TRUE

/datum/mass_direct_click_intercept/proc/cleanup()
	if(!owner)
		return
	if(owner.click_intercept == src)
		owner.click_intercept = null
	owner.mouse_pointer_icon = null
	owner.mob?.update_mouse_pointer()
	owner = null
