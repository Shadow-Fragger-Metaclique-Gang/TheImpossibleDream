macro_rules! tuning {
    ($($name:ident = $value:expr,)*) => {
        #[derive(Clone)]
        pub struct Tuning {
            $(pub $name: f32,)*
        }

        impl Default for Tuning {
            fn default() -> Tuning {
                Tuning { $($name: $value,)* }
            }
        }

        impl Tuning {
            fn slot(&mut self, name: &str) -> Option<&mut f32> {
                match name {
                    $(stringify!($name) => Some(&mut self.$name),)*
                    _ => None,
                }
            }

            pub fn accepts(name: &str, value: f32) -> bool {
                let signed = matches!(name, "wind_x" | "wind_y");
                [$(stringify!($name),)*].contains(&name) && value.is_finite() && (signed || value >= 0.0)
            }
        }
    };
}

tuning! {
    douse_threshold = 5.0,

    burn_dense = 0.15,
    burn_light = 0.3,
    burn_volatile = 1.0,
    burn_greasy = 0.06,
    heat_dense = 1.0,
    heat_light = 1.5,
    heat_volatile = 3.0,
    heat_greasy = 0.3,
    ease_dense = 3.0,
    ease_light = 12.0,
    ease_volatile = 15.0,
    ease_greasy = 1.5,
    light_turf_spread = 8.0,

    fuel_support = 6.0,
    fuel_medium = 24.0,
    fuel_raging = 60.0,
    near_medium = 3.0,
    near_raging = 6.0,
    grow = 0.08,
    shrink = 0.15,
    fizzle = 0.04,

    spread_weak = 0.08,
    spread_medium = 0.2,
    spread_raging = 0.5,
    spread_up = 0.5,

    rain = 0.0,
    rain_factor = 0.5,
    rain_douse = 0.03,
    wind_x = 0.0,
    wind_y = 0.0,
    wind_spread = 0.8,
    wind_smoke = 0.15,

    ember_rate = 4.0,
    ember_max = 45.0,
    ember_rekindle = 0.05,

    survey_burning = 10.0,
    survey_front = 30.0,

    smoke_dense = 60.0,
    smoke_light = 45.0,
    smoke_volatile = 90.0,
    smoke_greasy = 120.0,
    smoke_ember = 8.0,
    smoke_rise = 0.4,
    smoke_flow = 0.22,
    smoke_vent = 0.3,
    smoke_settle = 0.006,
    smoke_thin = 60.0,
    smoke_medium = 250.0,
    smoke_thick = 600.0,
    smoke_hold = 0.7,

    cap_levels = 400.0,
    cap_burnt = 100.0,
    cap_smoke = 400.0,
    cap_surveys = 200.0,
}

impl Tuning {
    pub fn set(&mut self, name: &str, value: f32) -> bool {
        if !Tuning::accepts(name, value) {
            return false;
        }
        match self.slot(name) {
            Some(slot) => {
                *slot = value;
                true
            }
            None => false,
        }
    }
}
