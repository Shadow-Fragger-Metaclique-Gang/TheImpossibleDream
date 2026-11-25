# ImpossibleRust

**Tag:** `IMPOSSIBLE_RUST`

**Created in:** fluids

**Major changes:**
Source of `ImpossibleRust.dll`, a Rust library loaded by DM through byondapi (`call_ext`). It currently holds the liquid simulation used by `modular_tidi/liquids`. Nothing here is compiled by DreamMaker.

## Layout

- `Cargo.toml`, `rustfmt.toml`: crate settings.
- `src/byond.rs`: hand-written byondapi bindings, resolved from `byondcore.dll` at load.
- `src/liquid/engine.rs`: the liquid cellular automaton.
- `src/liquid/grid.rs`: the per-turf terrain byte (edges, blocks flow, openspace) and z-links.
- `src/liquid/service.rs`: shared state, the background tick thread, the published snapshot and the no-stall rules.
- `src/liquid/mod.rs`: the exported `liquid_*` functions.

## Building

`cargo build --release --target i686-pc-windows-msvc`, then copy `target/i686-pc-windows-msvc/release/ImpossibleRust.dll` next to `roguetown.dmb`.

## Core files changed
