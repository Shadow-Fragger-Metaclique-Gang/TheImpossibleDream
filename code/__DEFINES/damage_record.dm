#define ASSIST_WINDOW (30 SECONDS)
#define COMBAT_TELEMETRY_DIRECTORY "data/combat_telemetry"

#define HARM_TOXIN 1
#define HARM_SUFFOCATION 2
#define HARM_SURFACE 3

#define JSON_NUMBER(value) ((isnum(value) && value - value == 0) ? value : "null")
#define JSON_PLAIN(value) (value ? "\"[value]\"" : "null")
#define JSON_LABEL(value) (SScombat_telemetry.labels[value] || SScombat_telemetry.encode_label(value))
#define JSON_BOOL(value) (value ? "true" : "false")
