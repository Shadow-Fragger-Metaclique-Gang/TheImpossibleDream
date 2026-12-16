# Impossible AI

**Tag:** `IMPOSSIBLE_AI`

**Created in:** BTPort

**Major changes:**
Verdant Retreat's native pathfinder, run by `ImpossibleRust.dll` (`modular_tidi/impossible_rust/src/ai/`). A nav grid mirror projects Surrealis passability into one byte per turf; planner-tree movement asks the native A* first and falls back to `get_path_to` whenever the native answer can't be trusted or the library isn't loaded.

## Layout

- `_impossible_ai.dme`: local includes.
- `_impossible_ai_defines.dm`: cell, profile and subsystem defines.
- `code/library.dm`: library loader.
- `code/projection.dm`: turf cell codes and mob path profiles.
- `code/subsystem.dm`: `SSnav` mirror load, dirty flush and audit.
- `code/hooks.dm`: turf and object state hooks.
- `code/adapter.dm`: `bt_path_to`, path checks and fallback.
- `code/bt_native.dm`: native behavior-tree VM bridge for non-planner trees.

## Core files changed
