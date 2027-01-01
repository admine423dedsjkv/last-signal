# SPLURT graphical assets (raw library)

Physical-world sprite assets copied from
[SPLURT-Station/S.P.L.U.R.T-tg](https://github.com/SPLURT-Station/S.P.L.U.R.T-tg)
(commit `2eb72ba`, master) on 2027-01-01, for use as the raw art library
of Last Signal: floors/walls (`icons/turf`), characters (`icons/mob`),
props/objects (`icons/obj`), effects (`icons/effects`) and areas
(`icons/area`), plus the matching `icons/` trees from the modular
folders (`modular_zzplurt`, `modular_skyrat`, `modular_zubbers`).
HUD/UI/title-screen art was intentionally left out.

## License

S.P.L.U.R.T-tg is licensed under the **GNU Affero General Public
License v3.0 (AGPL-3.0)**; the full text is in
`LICENSE-AGPL-3.0.txt` next to this file. These assets keep that
license. Distributing a game that incorporates them can trigger
AGPL-3.0 obligations (source availability for the combined work),
so check before shipping a build that includes extracted sprites.

## Format and use

Files are BYOND `.dmi` sprite sheets (PNG with embedded state
metadata). Godot does not import `.dmi` directly, and this folder
carries a `.gdignore` so the editor skips the raw library. To use a
sprite in a room, extract the needed state/direction frames to PNG
(the way the medical wing and laboratory sprites were extracted)
and put the PNGs under `assets/sprites/`; keep the source `.dmi`
path noted with the extraction for attribution.
