# NEON OUTBREAK development plan

Target Godot 4.3+ on Linux x86_64, GDScript and GL Compatibility. Use a fixed-height club with genuine 3D perspective and vertical aiming. Share a 1 m tile grid across collision, geometry generation, visibility and navigation. Separate the native UI from the scaled world.

1. Prototype movement, looking, collision, enemy pursuit, hits and damage. Check spawn clearance, paths and hit distances.
2. Add pooled crowds and staggered steering over a shared breadth-first distance field, gated rooms, stations, five loadouts and an endless spawn queue. Check reachability across unlock states and wave accounting.
3. Build the club from batched surfaces, a small tiled atlas and colored accent geometry. Generate original sprite sheets and first-person art offline. Inspect asset previews and validate texture coordinates.
4. Add layered menus, HUD, local settings, records, procedural sound cues and music. Check audio, asset links, restart and persistence.
5. Run integration checks, exercise presets and benchmark 10/25/50 enemies. Measure actual frame intervals and RSS. Provide Fedora launch and export paths. Only report observed results.

## Validation environment

Fedora 45 x86_64. Initial inspection found no Godot command, export templates, graphics device or accessible display. Network lookup failed. Search for cached tools. Where execution is unavailable, perform independent data and source checks and include a Godot smoke test for runtime verification. Track limitations in README.

## Development checkpoint

- Prototype source implemented. Checked start clearance, forward wall distance and attack calculations.
- Core loop implemented. All 64 gate states and 600 reference queue scenarios passed the independent checks.
- Club, sprite sheets and title art generated. Inspected scaled previews and checked atlas dimensions.
- UI, persistence and audio implemented. All 15 Vorbis files decoded with FFmpeg. A temporary Python adaptation exercised path steering, shop prompts, hit and reload logic outside the engine.
- Added engine smoke tests, a three-stage benchmark and the Linux export preset. No Godot or display was accessible. Runtime playtesting, profiling, hardware tuning and release export remain pending.

## Club expansion

The follow-up environment provides Godot 4.7.1. Added two raised floors, paired stairwells, expanded ground-floor rooms, elevation-aware routing and hits, per-pellet tracer animations, zombie mages, spider bites and a short damage reaction. Godot headless checks now cover these additions. The benchmark includes the full enemy roster. GPU rendering still requires a graphical session.
