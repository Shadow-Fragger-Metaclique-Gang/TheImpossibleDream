#define WEATHER_SCROLL_MARGIN 512
#define WEATHER_SCROLL_AHEAD 240
#define WEATHER_SCROLL_JUMP 2
#define WEATHER_SCROLL_WARM 15
#define WEATHER_SCROLL_FADE 5
#define WEATHER_SCROLL_REACH 384
#define WEATHER_SHEET_FREE 0
#define WEATHER_SHEET_WARMING 1
#define WEATHER_SHEET_SHOWN 2
#define WEATHER_SHEET_LEAVING 3

SUBSYSTEM_DEF(weather_scroll)
	name = "Weather Scroll"
	flags = SS_NO_INIT|SS_TICKER
	wait = 1
	runlevels = RUNLEVEL_GAME|RUNLEVEL_POSTGAME
	var/list/datum/weather_scroll/moved = list()
	var/list/datum/weather_scroll/gliding = list()

/datum/controller/subsystem/weather_scroll/fire(resumed = FALSE)
	if(length(moved))
		var/list/current = moved
		moved = list()
		for(var/datum/weather_scroll/scroll in current)
			scroll.queued = FALSE
			scroll.follow()
	for(var/datum/weather_scroll/scroll in gliding)
		if(world.time >= scroll.glide_until)
			scroll.settle()

/proc/weather_axis(value, index)
	if(isnull(value))
		return 0
	if(isnum(value))
		return index == 1 ? value : 0
	if(islist(value))
		var/list/value_list = value
		return length(value_list) >= index ? value_list[index] : 0
	var/vector/value_vector = value
	switch(index)
		if(1)
			return value_vector.x
		if(2)
			return value_vector.y
	return value_vector.z

/particles/weather/proc/measure()
	var/pull_x = weather_axis(gravity, 1)
	var/pull_y = weather_axis(gravity, 2)
	var/pull_z = weather_axis(gravity, 3)
	var/keep = 1 - (isnum(friction) ? friction : 0)
	var/life = (isnum(lifespan) ? lifespan : 300) + (isnum(fade) ? fade : 0)
	var/start_z = (spawn_box[3] + spawn_box[6]) / 2
	var/lived = 0
	reach = list(wander, wander, wander, wander)
	for(var/column in 1 to 5)
		for(var/row in 1 to 5)
			var/from_x = spawn_box[1] + (spawn_box[4] - spawn_box[1]) * (column - 0.5) / 5
			var/from_y = spawn_box[2] + (spawn_box[5] - spawn_box[2]) * (row - 0.5) / 5
			var/x = from_x
			var/y = from_y
			var/z = start_z
			var/speed_x = 0
			var/speed_y = 0
			var/speed_z = 0
			var/inside = TRUE
			for(var/age in 1 to life)
				speed_x = (speed_x + pull_x) * keep
				speed_y = (speed_y + pull_y) * keep
				speed_z = (speed_z + pull_z) * keep
				x += speed_x
				y += speed_y
				z += speed_z
				if(z < kill_box[3] || z > kill_box[6])
					break
				if(inside && (x < kill_box[1] || x > kill_box[4] || y < kill_box[2] || y > kill_box[5]))
					inside = FALSE
				if(inside)
					lived++
				reach[1] = max(reach[1], from_x - x + wander)
				reach[2] = max(reach[2], from_y - y + wander)
				reach[3] = max(reach[3], x - from_x + wander)
				reach[4] = max(reach[4], y - from_y + wander)
	for(var/side in 1 to 4)
		reach[side] = CEILING(min(reach[side], WEATHER_SCROLL_REACH), 2)
	mean_life = max(lived / 25, 1)

/atom/movable/screen/weather_host
	icon_state = "blank"
	screen_loc = "CENTER-2:-16,CENTER"
	plane = WEATHER_PARTICLE_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/weather_emitter
	name = ""
	plane = WEATHER_PARTICLE_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE

/datum/weather_sheet
	var/atom/movable/weather_emitter/emitter
	var/particles/weather/particles
	var/state = WEATHER_SHEET_FREE
	var/anchor_x = 0
	var/anchor_y = 0
	var/center_x = 0
	var/center_y = 0
	var/fresh = FALSE
	var/alpha_from = 255
	var/alpha_to = 255
	var/fade_start = 0
	var/fade_end = 0
	var/boost_until = 0

/datum/weather_sheet/New()
	emitter = new

/datum/weather_sheet/Destroy()
	release()
	QDEL_NULL(emitter)
	return ..()

/datum/weather_sheet/proc/release()
	state = WEATHER_SHEET_FREE
	fresh = FALSE
	particles = null
	emitter.particles = null

/datum/weather_sheet/proc/alpha_at(time)
	if(time >= fade_end)
		return alpha_to
	if(time <= fade_start)
		return alpha_from
	return round(alpha_from + (alpha_to - alpha_from) * (time - fade_start) / (fade_end - fade_start))

/datum/weather_sheet/proc/fade_to(target)
	alpha_from = alpha_at(world.time)
	alpha_to = target
	fade_start = world.time
	fade_end = world.time + WEATHER_SCROLL_FADE

/datum/weather_scroll
	var/atom/movable/screen/weather_host/host
	var/mob/viewer
	var/datum/movement_detector/detector
	var/list/datum/weather_sheet/sheets = list()
	var/datum/weather_sheet/shown
	var/datum/weather_sheet/incoming
	var/atom/last_eye
	var/last_x = 0
	var/last_y = 0
	var/last_z = 0
	var/cam_x = 0
	var/cam_y = 0
	var/held_x = 0
	var/held_y = 0
	var/wide = 0
	var/tall = 0
	var/offset_x = 0
	var/offset_y = 0
	var/glide_until = 0
	var/glide_easing = LINEAR_EASING
	var/generation = 0
	var/warm_stamp = 0
	var/handoffs = 0
	var/queued = FALSE
	var/settling = FALSE

/datum/weather_scroll/New()
	host = new

/datum/weather_scroll/Destroy()
	clear()
	viewer?.client?.screen -= host
	viewer = null
	QDEL_NULL(host)
	return ..()

/datum/weather_scroll/proc/bind(mob/target)
	if(viewer != target)
		clear()
		viewer = target
	if(!target.client)
		return
	target.client.screen |= host
	if(shown)
		note_eye()
	else
		refresh()

/datum/weather_scroll/proc/clear()
	generation++
	QDEL_NULL(detector)
	shown = null
	incoming = null
	for(var/datum/weather_sheet/sheet in sheets)
		host.vis_contents -= sheet.emitter
		qdel(sheet)
	sheets.Cut()
	last_eye = null
	if(settling)
		settling = FALSE
		SSweather_scroll.gliding -= src

/datum/weather_scroll/proc/refresh()
	clear()
	if(!SSParticleWeather.particleEffect || !viewer?.client)
		return
	detector = new(viewer, CALLBACK(src, PROC_REF(moved)))
	note_eye()
	build()

/datum/weather_scroll/proc/build()
	var/particles/weather/master = SSParticleWeather.particleEffect
	var/list/kill = master.kill_box
	var/list/reach = master.reach
	wide = CEILING(kill[4] - kill[1], 2) + WEATHER_SCROLL_MARGIN * 2 + reach[1] + reach[3]
	tall = CEILING(kill[5] - kill[2], 2) + WEATHER_SCROLL_MARGIN * 2 + reach[2] + reach[4]
	offset_x = round((kill[1] + kill[4] + reach[3] - reach[1]) / 2)
	offset_y = round((kill[2] + kill[5] + reach[4] - reach[2]) / 2)
	held_x = cam_x
	held_y = cam_y
	glide_until = 0
	shown = claim(cam_x, cam_y, WEATHER_SHEET_SHOWN)
	aim()
	drive(shown, TRUE)

/datum/weather_scroll/proc/note_eye()
	last_eye = viewer.client.eye
	var/turf/here = get_turf(last_eye)
	last_x = here?.x
	last_y = here?.y
	last_z = here?.z

/datum/weather_scroll/proc/moved()
	if(queued)
		return
	queued = TRUE
	SSweather_scroll.moved += src

/datum/weather_scroll/proc/follow()
	var/client/watcher = viewer?.client
	if(!watcher || !shown)
		return
	var/atom/eye = watcher.eye
	var/turf/here = get_turf(eye)
	var/shift_x = here ? here.x - last_x : 0
	var/shift_y = here ? here.y - last_y : 0
	var/same_view = eye == last_eye && here && here.z == last_z && abs(shift_x) <= WEATHER_SCROLL_JUMP && abs(shift_y) <= WEATHER_SCROLL_JUMP
	note_eye()
	if(!same_view || (!shift_x && !shift_y))
		return
	shift(shift_x * world.icon_size, shift_y * world.icon_size, glide_time(eye, shift_x, shift_y))

/datum/weather_scroll/proc/glide_time(atom/eye, shift_x, shift_y)
	var/atom/movable/glider = ismovableatom(eye) ? eye : viewer
	return sqrt(shift_x * shift_x + shift_y * shift_y) * world.icon_size / max(glider.glide_size, 1) * world.tick_lag

/datum/weather_scroll/proc/shift(shift_x, shift_y, time, easing = LINEAR_EASING, travelling = TRUE)
	if(!shown)
		return
	shift_x *= SSParticleWeather.follow_x
	shift_y *= SSParticleWeather.follow_y
	if(!shift_x && !shift_y)
		return
	held_x = cam_x
	held_y = cam_y
	cam_x += shift_x
	cam_y += shift_y
	glide_until = world.time + time
	glide_easing = easing
	if(!incoming && (leaving(shift_x, cam_x - shown.anchor_x, time) || leaving(shift_y, cam_y - shown.anchor_y, time)))
		warm_stamp++
		incoming = claim(cam_x + (travelling ? ahead(shift_x, time) : 0), cam_y + (travelling ? ahead(shift_y, time) : 0), WEATHER_SHEET_WARMING)
		addtimer(CALLBACK(src, PROC_REF(swap), generation, warm_stamp), warm_time())
	if(outrun(shift_x, cam_x - shown.anchor_x) || outrun(shift_y, cam_y - shown.anchor_y))
		if(incoming && (abs(cam_x - incoming.anchor_x) > WEATHER_SCROLL_MARGIN - world.icon_size * 2 || abs(cam_y - incoming.anchor_y) > WEATHER_SCROLL_MARGIN - world.icon_size * 2))
			incoming.release()
			incoming = null
		if(!incoming)
			incoming = claim(cam_x + SIGN(shift_x) * (WEATHER_SCROLL_MARGIN - world.icon_size * 2), cam_y + SIGN(shift_y) * (WEATHER_SCROLL_MARGIN - world.icon_size * 2), WEATHER_SHEET_WARMING)
		warm_stamp++
		promote()
	aim()
	for(var/datum/weather_sheet/sheet in sheets)
		if(sheet.state)
			drive(sheet, TRUE)
	if(!settling)
		settling = TRUE
		SSweather_scroll.gliding += src

/datum/weather_scroll/proc/leaving(step, offset, time)
	if(!step || (step > 0) != (offset > 0))
		return FALSE
	return lead(step, time) < WEATHER_SCROLL_MARGIN && abs(offset) > WEATHER_SCROLL_MARGIN - lead(step, time)

/datum/weather_scroll/proc/outrun(step, offset)
	return step && (step > 0) == (offset > 0) && abs(offset) > WEATHER_SCROLL_MARGIN - world.icon_size * 2

/datum/weather_scroll/proc/lead(step, time)
	return abs(step) / max(time, world.tick_lag) * (warm_time() + WEATHER_SCROLL_FADE + 2)

/datum/weather_scroll/proc/ahead(step, time)
	return SIGN(step) * round(clamp(WEATHER_SCROLL_MARGIN - lead(step, time) * 2 - world.icon_size, 0, WEATHER_SCROLL_AHEAD))

/datum/weather_scroll/proc/warm_time()
	var/particles/weather/master = SSParticleWeather.particleEffect
	return clamp(min(master.count / max(master.spawning, 0.01), master.mean_life), 2, WEATHER_SCROLL_WARM)

/datum/weather_scroll/proc/rate(datum/weather_sheet/sheet)
	var/particles/weather/master = SSParticleWeather.particleEffect
	if((sheet.state != WEATHER_SHEET_WARMING && world.time >= sheet.boost_until) || !master.spawning)
		return master.spawning
	return max(master.spawning, min(master.count, master.spawning * master.mean_life) / warm_time())

/datum/weather_scroll/proc/swap(stamp, token)
	if(stamp != generation || token != warm_stamp || !incoming)
		return
	promote()

/datum/weather_scroll/proc/promote()
	var/datum/weather_sheet/outgoing = shown
	shown = incoming
	incoming = null
	handoffs++
	if(shown.fresh)
		shown.boost_until = world.time + warm_time()
		addtimer(CALLBACK(src, PROC_REF(update_rates)), warm_time() + world.tick_lag)
	shown.state = WEATHER_SHEET_SHOWN
	shown.fade_to(255)
	outgoing.state = WEATHER_SHEET_LEAVING
	outgoing.fade_to(0)
	shown.particles.spawning = rate(shown)
	drive(shown, FALSE)
	drive(outgoing, FALSE)
	addtimer(CALLBACK(src, PROC_REF(drop), outgoing, generation), WEATHER_SCROLL_FADE)

/datum/weather_scroll/proc/drop(datum/weather_sheet/sheet, stamp)
	if(stamp != generation || sheet.state != WEATHER_SHEET_LEAVING)
		return
	sheet.release()

/datum/weather_scroll/proc/settle()
	settling = FALSE
	SSweather_scroll.gliding -= src
	if(!shown)
		return
	held_x = cam_x
	held_y = cam_y
	aim()

/datum/weather_scroll/proc/drive(datum/weather_sheet/sheet, snap)
	var/slide = max(glide_until - world.time, 0)
	var/target_x = round(sheet.center_x - cam_x)
	var/target_y = round(sheet.center_y - cam_y)
	if(sheet.fresh)
		sheet.fresh = FALSE
		animate(sheet.emitter, pixel_x = round(sheet.center_x - held_x), pixel_y = round(sheet.center_y - held_y), alpha = sheet.alpha_at(world.time), time = 0, flags = ANIMATION_END_NOW)
		animate(pixel_x = target_x, pixel_y = target_y, alpha = sheet.alpha_at(world.time + slide), time = slide, easing = glide_easing)
	else if(snap)
		animate(sheet.emitter, pixel_x = round(sheet.center_x - held_x), pixel_y = round(sheet.center_y - held_y), alpha = sheet.alpha_at(world.time), time = 0)
		animate(pixel_x = target_x, pixel_y = target_y, alpha = sheet.alpha_at(world.time + slide), time = slide, easing = glide_easing)
	else
		animate(sheet.emitter, pixel_x = target_x, pixel_y = target_y, alpha = sheet.alpha_at(world.time + slide), time = slide, easing = glide_easing)
	if(sheet.fade_end > world.time + slide)
		animate(alpha = sheet.alpha_to, time = sheet.fade_end - world.time - slide)

/datum/weather_scroll/proc/aim()
	var/particles/weather/master = SSParticleWeather.particleEffect
	var/list/kill = master.kill_box
	var/list/spawn_box = master.spawn_box
	var/low_x = min(cam_x, held_x)
	var/low_y = min(cam_y, held_y)
	var/high_x = max(cam_x, held_x)
	var/high_y = max(cam_y, held_y)
	for(var/datum/weather_sheet/sheet in sheets)
		if(!sheet.state)
			continue
		sheet.particles.position = generator("box", list(cam_x + spawn_box[1] - sheet.center_x, cam_y + spawn_box[2] - sheet.center_y, spawn_box[3]), list(cam_x + spawn_box[4] - sheet.center_x, cam_y + spawn_box[5] - sheet.center_y, spawn_box[6]))
		sheet.particles.bound1 = list(low_x + kill[1] - sheet.center_x, low_y + kill[2] - sheet.center_y, kill[3])
		sheet.particles.bound2 = list(high_x + kill[4] - sheet.center_x, high_y + kill[5] - sheet.center_y, kill[6])

/datum/weather_scroll/proc/claim(anchor_x, anchor_y, state)
	var/particles/weather/master = SSParticleWeather.particleEffect
	var/datum/weather_sheet/chosen
	for(var/datum/weather_sheet/sheet in sheets)
		if(!sheet.state)
			chosen = sheet
			break
	if(!chosen)
		chosen = new
		sheets += chosen
		host.vis_contents += chosen.emitter
	chosen.state = state
	chosen.anchor_x = anchor_x
	chosen.anchor_y = anchor_y
	chosen.center_x = anchor_x + offset_x
	chosen.center_y = anchor_y + offset_y
	chosen.alpha_from = state == WEATHER_SHEET_SHOWN ? 255 : 1
	chosen.alpha_to = chosen.alpha_from
	chosen.fade_start = 0
	chosen.fade_end = 0
	chosen.boost_until = 0
	chosen.fresh = TRUE
	chosen.particles = new master.type
	chosen.particles.width = wide
	chosen.particles.height = tall
	chosen.particles.spawning = rate(chosen)
	chosen.emitter.color = SSParticleWeather.particle_color
	chosen.emitter.blend_mode = SSParticleWeather.particle_blend
	chosen.emitter.particles = chosen.particles
	return chosen

/datum/weather_scroll/proc/update_rates()
	if(!SSParticleWeather.particleEffect)
		return
	for(var/datum/weather_sheet/sheet in sheets)
		if(sheet.state)
			sheet.particles.spawning = rate(sheet)

/mob/proc/weather_scroll() as /datum/weather_scroll
	var/atom/movable/screen/plane_master/weather_particles/screen = hud_used?.plane_masters["[WEATHER_PARTICLE_PLANE]"]
	return screen?.scroll

#undef WEATHER_SCROLL_MARGIN
#undef WEATHER_SCROLL_AHEAD
#undef WEATHER_SCROLL_JUMP
#undef WEATHER_SCROLL_WARM
#undef WEATHER_SCROLL_FADE
#undef WEATHER_SCROLL_REACH
#undef WEATHER_SHEET_FREE
#undef WEATHER_SHEET_WARMING
#undef WEATHER_SHEET_SHOWN
#undef WEATHER_SHEET_LEAVING
