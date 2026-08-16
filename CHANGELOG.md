# Changelog

## [1.0.0] - 2026-08-15

First stable release. Replaces `da_xanims`, which is now deprecated.

### Added
- 128 scenarios across 17 categories
- Data-only scenario configs — no natives or callbacks in `lib/`
- Registry validates at registration and refuses to register on error, naming the
  scenario, state and row rather than crashing later
- Menu tag tree as its own structure, so scenarios name a folder without knowing where
  it lives
- Per-player persistent favorites and key rebinding
- Prop declarations via propsets, with bone and offset data
- Instrument songs as animation timelines over a networked audio stream
- Live registration (`animsRegisterLive`) for in-game authoring from `da_dev`
- `anims` CLI tree: `state`, `list`, `cond`, `props`, `play`, `stop`, `menu reset`

### Breaking
- The scenario config format is not compatible with `da_xanims`. Configs need porting
  by hand — see `docs/CONFIG.md`.
- Do not run `da_anims` and `da_xanims` together; both bind **X**.
