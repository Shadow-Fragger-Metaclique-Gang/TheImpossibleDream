#ifndef IMPOSSIBLE_RUST
/var/__impossible_rust

/proc/__detect_impossible_rust()
	return __impossible_rust = (world.system_type == UNIX ? "./libImpossibleRust.so" : "ImpossibleRust")

#define IMPOSSIBLE_RUST (__impossible_rust || __detect_impossible_rust())
#define IMPOSSIBLE_RUST_FILE (world.system_type == UNIX ? "libImpossibleRust.so" : "ImpossibleRust.dll")
#endif

#define INIT_ORDER_FIRE -22

#define FIRE_OP_IGNITE 1
#define FIRE_OP_EXTINGUISH 2
#define FIRE_OP_SET_FUEL 3
#define FIRE_OP_SET_SPREAD 4
#define FIRE_OP_SET_EXPOSED 5
#define FIRE_OP_MIN_FUEL 7
#define FIRE_OP_SET_TERRAIN 8

#define FIRE_ROWS_LEVEL 1
#define FIRE_ROWS_BURNT 2
#define FIRE_ROWS_SMOKE 3
#define FIRE_ROWS_SURVEY 4

#define FIRE_TICK_INTERVAL (1 SECONDS)
#define FIRE_EMBERS -1
#define FIRE_MAX_LEVEL 3
#define FIRE_MAX_SPREAD 15
#define FIRE_ADOPT_TIMEOUT (10 SECONDS)
#define FIRE_OBJECT_TEMPERATURE (100 + T0C)
#define FIRE_CHARRED 0.4
#define FIRE_SCORCH_COLOR "#57504a"

#define FIRE_REAGENT_FUEL 0.2
#define FIRE_REAGENT_FUEL_MAX 60
#define FIRE_CORPSE_FUEL 25
#define FIRE_CORPSE_DAMAGE 10
#define FIRE_CATCH_LIGHT 12
#define FIRE_CATCH_DENSE 3
#define FIRE_CATCH_GREASY 1
#define FIRE_OIL_SPLASH_FUEL 20
#define FIRE_OIL_SPLASH_LEVEL 2

#define OBJECT_BURNS(O) ((O).fuel_left > 0 && (O).max_integrity && !((O).resistance_flags & (FIRE_PROOF|INDESTRUCTIBLE)))

#define GEAR_FLAME_GROW_CHANCE 35
#define GEAR_FLAME_SPREAD_CHANCE 10
#define GEAR_METAL_SHIELD_MULT 0.5
#define GEAR_CHAR_PER_DAMAGE 1
#define GEAR_CHAR_FULL_BURN 10
#define GEAR_HAND_SCORCH 4
#define GEAR_FIRE_SCREAM_CHANCE 15
#define GEAR_FIRE_PAT 2
#define GEAR_FIRE_ROLL 6
#define GEAR_FIRE_SMOTHER 6
#define GEAR_FIRE_SPLASH_PER_UNIT 0.2
#define SKIN_FLAME_TICKS 3
#define GEAR_ENGULF_STRENGTH 4
#define GEAR_SCORCH_COLOR "#1b1714"
#define GEAR_SCORCH_STEPS 8
#define GEAR_SCORCH_DEPTH 0.85
#define GEAR_SCORCH_RATE 0.5
#define GEAR_SCORCH_LIT 0.15
#define SOAKED_GEAR_TIME (30 SECONDS)
#define AFTERBURN_TICKS_PER_STRENGTH 3
#define AFTERBURN_MAX_TICKS 12
#define AFTERBURN_DAMAGE 5

#define SMOKE_BAND_THIN 1
#define SMOKE_BAND_MEDIUM 2
#define SMOKE_BAND_THICK 3
#define SMOKE_BLUR 4
#define SMOKE_HAZE_DURATION (6 SECONDS)
#define SMOKE_GASPING_DRAIN 2
#define SMOKE_CHOKE_MULT 0.5
