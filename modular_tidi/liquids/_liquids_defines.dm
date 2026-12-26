#ifndef IMPOSSIBLE_RUST
/var/__impossible_rust

/proc/__detect_impossible_rust()
	return __impossible_rust = (world.system_type == UNIX ? "./libImpossibleRust.so" : "ImpossibleRust")

#define IMPOSSIBLE_RUST (__impossible_rust || __detect_impossible_rust())
#define IMPOSSIBLE_RUST_FILE (world.system_type == UNIX ? "libImpossibleRust.so" : "ImpossibleRust.dll")
#endif

#define INIT_ORDER_LIQUID 25
#define FIRE_PRIORITY_LIQUID 9

#define LIQUID_OP_ADD 1
#define LIQUID_OP_SET 2
#define LIQUID_OP_REMOVE 3
#define LIQUID_OP_CLEAR 4
#define LIQUID_OP_SET_SOURCE 5
#define LIQUID_OP_CLEAR_SOURCE 6
#define LIQUID_OP_SET_SINK 7
#define LIQUID_OP_CLEAR_SINK 8
#define LIQUID_OP_SET_FLOW_DIR 9
#define LIQUID_OP_SET_TERRAIN 10
#define LIQUID_OP_TAKE 11
#define LIQUID_OP_PUT 12
#define LIQUID_OP_SET_BASIN 13
#define LIQUID_OP_SET_AQUIFER 14

#define LIQUID_TERRAIN_EDGES 0x0F
#define LIQUID_TERRAIN_BLOCKS 0x10
#define LIQUID_TERRAIN_OPENSPACE 0x20
#define LIQUID_TERRAIN_BREACHED 0x40

#define BODY_ARMOR_CLASS(H) (H:worn_ac_dirty ? H:fresh_body_ac() : H:cached_body_ac)
#define SINKS_IN_WATER(L) (ishuman(L) && !(L).submersion_exempt && !((L).movement_type & FLYING) && ((BODY_ARMOR_CLASS(L) == ARMOR_CLASS_HEAVY && (L).STASTR < 16) || (BODY_ARMOR_CLASS(L) == ARMOR_CLASS_MEDIUM && (L).STASTR < 8)))

#define MIN_FLUID_VOLUME 1
#define MAX_FLUID_VOLUME 100

#define FLUID_BAND_EDGE_1 20
#define FLUID_BAND_EDGE_2 30
#define FLUID_BAND_EDGE_3 40
#define FLUID_BAND_EDGE_4 55
#define FLUID_BAND_EDGE_5 60
#define FLUID_BAND_EDGE_6 95
#define FLUID_EMPTY 0
#define FLUID_VERY_LOW 1
#define FLUID_LOW 2
#define FLUID_MEDIUM 3
#define FLUID_HIGH 4
#define FLUID_VERY_HIGH 5
#define FLUID_FULL 6
#define FLUID_OVERFLOW 7

#define FLUID_LEVEL_FROM_SUM(sum) ( \
	(sum) <= 0 ? FLUID_EMPTY : \
	(sum) <= FLUID_BAND_EDGE_1 ? FLUID_VERY_LOW : \
	(sum) <= FLUID_BAND_EDGE_2 ? FLUID_LOW : \
	(sum) <= FLUID_BAND_EDGE_3 ? FLUID_MEDIUM : \
	(sum) <= FLUID_BAND_EDGE_4 ? FLUID_HIGH : \
	(sum) <= FLUID_BAND_EDGE_5 ? FLUID_VERY_HIGH : \
	(sum) <= FLUID_BAND_EDGE_6 ? FLUID_FULL : \
	FLUID_OVERFLOW )

#define DEPTH_WATCH_SLOTS 258
#define LIQUID_DEPTH(T) ((T) && SSliquid.live ? call_ext(IMPOSSIBLE_RUST, "byond:liquid_total")((T).x, (T).y, (T).z) : 0)
#define LIQUID_REPORTED(T) ((T)?.liquid_cell ? (T).liquid_cell.reported_depth : 0)
#define DEPTH_REACHES(depth, edge) ((SSliquid.watched_depths[(edge) + 1] || SSliquid.watch_depth(edge)) && (depth) >= (edge))
#define LIQUID_REACHES(T, edge) DEPTH_REACHES(LIQUID_REPORTED(T), edge)
#define LIQUID_LEVEL(T) FLUID_LEVEL_FROM_SUM(LIQUID_REPORTED(T))

#define FLUID_FLAMMABLE (1<<0)
#define FLUID_CONDUCTIVE (1<<1)
#define FLUID_CORROSIVE (1<<2)
#define FLUID_PERMEATING (1<<3)

#define WATER /datum/liquid/water

#define LIQUID_VIS_HOLD_TICKS 4
#define LIQUID_WATERLINE_HOLD_TICKS 5
#define LIQUID_WATERLINE_MARGIN 1
#define LIQUID_DELTA_WIDTH 5
#define LIQUID_CROSSED_WET (1<<0)
#define LIQUID_CROSSED_DOUSE (1<<1)
#define LIQUID_CROSSED_LEVEL (1<<2)
#define LIQUID_CROSSED_TIER (1<<3)
#define LIQUID_CROSSED_SWIM (1<<4)
#define LIQUID_CROSSED_IMMERSION (1<<5)
#define LIQUID_CROSSED_BASIN (1<<6)
#define LIQUID_CROSSED_QUERY (1<<7)
#define LIQUID_CROSSED_WATERLINE (1<<8)
#define LIQUID_APPLY_DELTAS_PER_FIRE 400
#define LIQUID_DRAW_CHUNK 16
#define LIQUID_DRAW_MARGIN 16
#define LIQUID_DRAW_INTERVAL (0.2 SECONDS)
#define LIQUID_DRAW_TICK_CHECK 32
#define LIQUID_DRAWN(T) ((T).z <= SSliquid.drawn_levels && (T).x <= SSliquid.drawn_wide && (T).y <= SSliquid.drawn_high && SSliquid.drawn_chunks[((T).z - 1) * SSliquid.chunks_per_level + round(((T).y - 1) / LIQUID_DRAW_CHUNK) * SSliquid.chunks_wide + round(((T).x - 1) / LIQUID_DRAW_CHUNK) + 1])
#define LIQUID_APPLY_BANDS_PER_FIRE 400
#define LIQUID_UBEND_RATE 10
#define LIQUID_FALL_MIST_THRESHOLD 5
#define LIQUID_SURFACE_SINK_RATE 100

#define WATER_OVERLAY_LAYER 3.05
#define LIQUID_TRIM_LAYER (BELOW_MOB_LAYER + 0.005)
#define LIQUID_TRIM_ALPHA 170
#define LIQUID_SHEET_ICON_ALPHA 140
#define LIQUID_ICON 'modular_tidi/liquids/icons/liquid.dmi'
#define LIQUID_SHEET_STACKED_GAIN (2 - LIQUID_SHEET_ICON_ALPHA / 255)

#define LIQUID_DOUSE_THRESHOLD 5
#define LIQUID_BEHAVIOR_INTERVAL (5 SECONDS)
#define LIQUID_SWEEP_SLICE 1000
#define LIQUID_ABSORPTION_INTERVAL (10 SECONDS)
#define LIQUID_ABSORPTION_MAX_DEPTH FLUID_BAND_EDGE_1
#define LIQUID_ABSORPTION_WETNESS_MULT 3
#define LIQUID_EVAP_THRESHOLD 5
#define LIQUID_EVAP_AMOUNT 1
#define LIQUID_EVAP_INTERVAL (112.5 SECONDS)
#define RAIN_INJECT_INTERVAL (2 SECONDS)
#define RAIN_INJECT_DENSITY 0.027
#define RAIN_INJECT_AMOUNT 3

#define LIQUID_TIER_1_DEPTH 20
#define LIQUID_TIER_2_DEPTH 50
#define LIQUID_TIER_3_DEPTH 100
#define LIQUID_TIER_FOR(depth) ((depth) > LIQUID_TIER_2_DEPTH ? 3 : (depth) > LIQUID_TIER_1_DEPTH ? 2 : (depth) > 0 ? 1 : 0)
#define WATER_TIER_FLUID_DEPTH(tier) ((tier) >= 3 ? MAX_FLUID_VOLUME : (tier) == 2 ? 85 : 0)
#define PLATFORM_OVER_LIQUID(T) ((T).platform_atom_count > 0 && (isopenspace(T) || (T).liquid_art || (T).liquid_cell?.basin_level))
#define LIQUID_WADE_DEPTH LIQUID_TIER_1_DEPTH
#define LIQUID_WETNESS_INTERVAL (3 SECONDS)
#define LIQUID_WETNESS_FIRES 10
#define LIQUID_WETNESS_SHARE 64
#define LIQUID_WETNESS_DRY_STEP 10

#define SUBMERSION_NONE 0
#define SUBMERSION_PARTIAL 1
#define SUBMERSION_FULL 2
#define SUBMERSION_FILTER_ID "submersion_mask"
#define SUBMERSION_WHOLE_FILTER_ID "submersion_whole"
#define SUBMERSION_WHOLE_OPACITY 0.45
#define SUBMERSION_LINE_COVERED 100
#define SUBMERSION_LINE_SURFACE (world.icon_size / 2)
#define IMMERSION_STATE(depth) (((depth) > SUBMERSION_PRONE_FLUID_THRESHOLD) + ((depth) >= SUBMERSION_FLUID_THRESHOLD) + ((depth) > FLUID_BAND_EDGE_6))
#define COVERED_BY_LIQUID(T) (LIQUID_REACHES(T, FLUID_BAND_EDGE_6 + 1) && !(T).liquid_art && !isopenspace(T) && !PLATFORM_OVER_LIQUID(T))
#define UNDERWATER_LOOP_VOLUME 0.5
#define SUBMERSION_EXEMPT_FLIGHT (1<<0)
#define SUBMERSION_EXEMPT_THROWN (1<<1)
#define SUBMERSION_EXEMPT_SPECIES (1<<2)
#define SUBMERSION_MASK_OFFSET_WADE -10
#define SUBMERSION_MASK_OFFSET_FULL 14
#define SUBMERSION_MASK_OFFSET_NONE -16
#define SUBMERSION_BOB_HEIGHT 2
#define SUBMERSION_BOB_HALF (1.5 SECONDS)
#define SUBMERSION_BOB_TAG "water_bob"
#define SUBMERSION_ANGLE_STEP 5
#define SUBMERSION_GLIDES(A, from) ((A).glide_size > 0 && isturf(from) && (from).z == (A).z && get_dist(from, A) == 1)
#define SUBMERSION_GLIDE_TIME(A) (CEILING(world.icon_size / max((A).glide_size, 0.1), 1) * world.tick_lag)
#define SUBMERSION_MASK_SIZE 64
#define SUBMERSION_MASK_SOLID rgb(0, 0, 0, 254)
#define SUBMERSION_FRAME(M) ((!(M) || (!(M).b && (M).e == 1 && (M).a == 1)) ? SSliquid.upright_frame : SSliquid.frame_of(M))
#define SUBMERSION_ICON_SIZE(A) (SSliquid.icon_sizes["[(A).icon]"] || SSliquid.measure_icon((A).icon))
#define SUBMERSION_MASK_SHAPE(size, rise) ((max((size)[1], (size)[2]) <= SUBMERSION_MASK_SIZE && (rise) + max((size)[1], (size)[2]) / 2 + SUBMERSION_BOB_HEIGHT <= SUBMERSION_MASK_SIZE / 2) ? null : SSliquid.mask_shape(size, rise))
#define SUBMERSION_SIGNATURE_MAX 255
#define SUBMERSION_SIGNATURE(depth) (GLOB.submersion_signatures[clamp(round(depth), 0, SUBMERSION_SIGNATURE_MAX) + 1])
#define LIQUID_DELTA_TICK_CHECK 64
#define SUBMERSION_WATERLINE(depth) (GLOB.submersion_waterlines[clamp(round(depth), 0, SUBMERSION_SIGNATURE_MAX) + 1])
#define SUBMERSION_FLUID_THRESHOLD 80
#define SUBMERSION_PRONE_FLUID_THRESHOLD FLUID_BAND_EDGE_1

#define BREATH_BASE_TIME (15 SECONDS)
#define BREATH_PER_SWIM_LEVEL (5 SECONDS)
#define BREATH_PER_ENDURANCE (1 SECONDS)
#define BREATH_FLOOR (5 SECONDS)
#define BREATH_DRAIN_PER_TICK (2 SECONDS)
#define BREATH_REGEN_PER_TICK (4 SECONDS)
#define FOUL_AIR_LINGER (3 SECONDS)
#define DROWN_DAMAGE_BASE 30
#define DROWN_DAMAGE_MIN 10
#define DROWN_DAMAGE_ABYSSOR_BONUS 10
#define BREATH_METER_IDLE "idle"
#define BREATH_METER_HOLDING "holding"
#define BREATH_METER_DROWNING "drowning"

#define ENV_UNDERWATER 22
#define SHOCK_CONDUCTED (1 << 5)
#define SHOCK_CONDUCT_MIN_DEPTH 10
#define SHOCK_TILE_CONDUCTIVITY 0.8
#define SHOCK_CONDUCT_MIN_POWER 1

#define LIQUID_REACTION_INTERVAL (2 SECONDS)
#define LIQUID_CURRENT_INTERVAL (0.5 SECONDS)
#define LIQUID_OBSIDIAN_DISSOLVE_COST 20
#define LIQUID_FLAMMABLE_MIN 5
#define LIQUID_FLAMMABLE_BOOZEPWR 40
#define LIQUID_FLAMMABLE_LIQUOR_BOOZEPWR 55
#define LIQUID_BURN_RATE 3
#define LIQUID_FIRE_FUEL (FIRE_MAX_LEVEL * 2 * LIQUID_REACTION_INTERVAL / (1 SECONDS) + 1)
#define LIQUID_TOUCH_DOSE 0.05
#define LIQUID_SKIN_DOSE 0.3
#define LIQUID_SEEP_PULSE round(MAX_FLUID_VOLUME / 7)
#define LIQUID_SEEP_HEAVY_TICKS 14
#define LIQUID_SEEP_LIGHT_TICKS 93
#define LIQUID_BED_SOURCE_RATE 10
#define LIQUID_HAZARD_SOURCE_RATE 3
#define LIQUID_ARM_HEIGHT 10
#define LIQUID_CHEST_HEIGHT 12
#define LIQUID_HEAD_HEIGHT 24
#define LAVA_ZONE_STRIKE 150
#define ACID_ZONE_STRIKE 35
#define LAVA_CORPSE_WASTING 50
#define LAVA_HEAT_STRIKE 90
#define LIQUID_HEAT_INTERVAL (1 SECONDS)
#define ACID_CORPSE_WASTING 10
