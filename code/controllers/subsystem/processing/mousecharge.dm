#define GAUGE_MARK_FRAMES 6
#define GAUGE_CANVAS_MARGIN 16
#define GAUGE_PAIR_SHIFT 7

// Smooth HUD updates, but low priority
PROCESSING_SUBSYSTEM_DEF(mousecharge)
	name = "mouse charging prog"
	wait = 1
	flags = SS_KEEP_TIMING //Surely nothing bad will happen.
	priority = FIRE_PRIORITY_MOUSECHARGE
	stat_tag = "MOUSE"
	var/list/mouse_icons = list(
	'icons/effects/mousemice/swang/0.dmi',\
	'icons/effects/mousemice/swang/5.dmi',\
	'icons/effects/mousemice/swang/10.dmi',\
	'icons/effects/mousemice/swang/15.dmi',\
	'icons/effects/mousemice/swang/20.dmi',\
	'icons/effects/mousemice/swang/25.dmi',\
	'icons/effects/mousemice/swang/30.dmi',\
	'icons/effects/mousemice/swang/35.dmi',\
	'icons/effects/mousemice/swang/40.dmi',\
	'icons/effects/mousemice/swang/45.dmi',\
	'icons/effects/mousemice/swang/50.dmi',\
	'icons/effects/mousemice/swang/55.dmi',\
	'icons/effects/mousemice/swang/60.dmi',\
	'icons/effects/mousemice/swang/65.dmi',\
	'icons/effects/mousemice/swang/70.dmi',\
	'icons/effects/mousemice/swang/75.dmi',\
	'icons/effects/mousemice/swang/80.dmi',\
	'icons/effects/mousemice/swang/85.dmi',\
	'icons/effects/mousemice/swang/90.dmi',\
	'icons/effects/mousemice/swang/95.dmi',\
	'icons/effects/mousemice/swang/100.dmi'
)
	var/list/paired_cursors = new((PAIRED_GAUGE_FULL + 1) * (PAIRED_GAUGE_FULL + 1))
	var/icon/gauge_canvas

/datum/controller/subsystem/processing/mousecharge/fire(resumed = 0)
	if (!resumed)
		currentrun = processing.Copy()
	//cache for sanic speed (lists are references anyways)
	var/list/current_run = currentrun

	while(current_run.len)
		var/datum/thing = current_run[current_run.len]
		current_run.len--
		if(QDELETED(thing))
			processing -= thing
		else if(thing.process(wait) == PROCESS_KILL)
			// fully stop so that a future START_PROCESSING will work
			STOP_PROCESSING(src, thing)
		if (MC_TICK_CHECK)
			return

/datum/controller/subsystem/processing/mousecharge/proc/preload_cursors(client/target)
	for(var/cursor in mouse_icons)
		target << load_resource(cursor, -1)
	target << load_resource('icons/effects/mousemice/swang/acharging.dmi', 'icons/effects/mousemice/swang/acharged.dmi', -1)
	for(var/left_step in 0 to PAIRED_GAUGE_FULL)
		for(var/right_step in 0 to PAIRED_GAUGE_FULL)
			target << load_resource(paired_cursor(left_step, right_step), -1)

/datum/controller/subsystem/processing/mousecharge/proc/paired_cursor(left_step, right_step)
	var/index = (left_step * (PAIRED_GAUGE_FULL + 1)) + right_step + 1
	if(paired_cursors[index])
		return paired_cursors[index]
	if(!gauge_canvas)
		gauge_canvas = icon('icons/effects/mousemice/human.dmi', "all")
		gauge_canvas.Crop(1 - GAUGE_CANVAS_MARGIN, 1 - GAUGE_CANVAS_MARGIN, 64 + GAUGE_CANVAS_MARGIN, 64 + GAUGE_CANVAS_MARGIN)
	var/icon/cursor = new
	for(var/frame in 1 to ((left_step == PAIRED_GAUGE_FULL || right_step == PAIRED_GAUGE_FULL) ? GAUGE_MARK_FRAMES : 1))
		var/icon/layer = icon(gauge_canvas)
		add_gauge(layer, left_step, frame, -GAUGE_PAIR_SHIFT)
		add_gauge(layer, right_step, frame, GAUGE_PAIR_SHIFT)
		cursor.Insert(layer, "all", frame = frame, delay = 1)
	paired_cursors[index] = fcopy_rsc(cursor)
	return paired_cursors[index]

/datum/controller/subsystem/processing/mousecharge/proc/add_gauge(icon/layer, step, frame, shift)
	var/icon/bar = icon(mouse_icons[(step * 5) + 1], "all", frame = 1)
	bar.Crop(59, 13, 63, 34)
	bar.DrawBox(null, 1, 1, 1, 1)
	layer.Blend(bar, ICON_OVERLAY, 59 + GAUGE_CANVAS_MARGIN + shift, 13 + GAUGE_CANVAS_MARGIN)
	if(step != PAIRED_GAUGE_FULL)
		return
	var/icon/mark = icon('icons/effects/mousemice/swang/acharged.dmi', "all", frame = frame)
	mark.Crop(53, 18, 64, 31)
	mark.DrawBox(null, 1, 1, 3, 1)
	mark.DrawBox(null, 1, 2, 1, 2)
	layer.Blend(mark, ICON_OVERLAY, 55 + GAUGE_CANVAS_MARGIN + shift, 36 + GAUGE_CANVAS_MARGIN)

/datum/controller/subsystem/processing/mousecharge/proc/access(percentage)
	percentage = clamp(percentage,0,100)///Only here bc I'm a lazy ass and want all my math on one screen.
	return SSmousecharge.mouse_icons[floor(percentage / 5) + 1]

#undef GAUGE_MARK_FRAMES
#undef GAUGE_CANVAS_MARGIN
#undef GAUGE_PAIR_SHIFT
