# effect-cinnamon

Cinnamon behavior owned by Effect v4. Migrated surfaces:

- **cornerbar**: hover peek timing, click dispatch, scroll debounce.
- **window-title**: active window label. Shim snapshots live windows
  (focus/title/workspace signals), daemon computes + diffs the label,
  shim renders `set-label`. Thin GJS shims render only.

## Layout

- `src/Schema.ts` — domain + protocol, single source of truth.
- `src/Settings.ts` — file-backed settings service, SIGHUP reload.
- `src/EventBus.ts` — daemon-internal pub/sub (observability backbone).
- `src/Cornerbar.ts` — pure decisions migrated from upstream JS.
- `src/Protocol.ts` — NDJSON over Effect Socket, Schema at boundary.
- `src/Daemon.ts` — per-connection sessions, owns all timing.
- `src/main.ts` — layer composition + Node entry.
- `applet/effect-cornerbar@f15u/` — GJS shim. Renders, decides nothing.
- `settings/cornerbar.json` — daemon boot fallback (shim pushes live
  Cinnamon settings on connect/change, which then win).

## Develop

```sh
npm ci
npm run typecheck
npm test
npm run build
EFFECT_CINNAMON_SOCKET=/tmp/effect-cinnamon.sock node dist/main.js
```

Smoke test against a live daemon over a real unix socket:

```sh
node scripts/smoke.mjs
```

## Enable on NixOS

Imported from `home.nix`. Deploys the applet to
`~/.local/share/cinnamon/applets/effect-cornerbar@f15u/`, the daemon as a
user systemd service, and the boot settings to
`~/.config/effect-cinnamon/cornerbar.json`.

Add the panel applets once via Cinnamon panel settings
(right-click panel → Add applets → "Effect Cornerbar" and
"Effect Window Title").
