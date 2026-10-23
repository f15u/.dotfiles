import { Schema } from "effect"

/**
 * Domain models. Window snapshots flow shim -> daemon, label commands
 * flow back. Schema = single source of truth for protocol validation.
 */

export const WindowType = Schema.Literals(["NORMAL", "DESKTOP", "DOCK", "OTHER"])
export type WindowType = typeof WindowType.Type

export const WindowInfo = Schema.Struct({
  id: Schema.Number,
  appId: Schema.String,
  title: Schema.String,
  monitor: Schema.Number,
  workspace: Schema.Number,
  windowType: WindowType,
  focused: Schema.Boolean,
})
export type WindowInfo = typeof WindowInfo.Type

export const TitleMode = Schema.Literals(["app-name", "window-title", "none"])
export type TitleMode = typeof TitleMode.Type

export const WindowTitleSettings = Schema.Struct({
  mode: TitleMode,
  maxLength: Schema.Number,
  emptyText: Schema.String,
})
export type WindowTitleSettings = typeof WindowTitleSettings.Type

/** Whole-daemon settings. Grows per applet, one section each. */
export const AppSettings = Schema.Struct({
  title: WindowTitleSettings,
})
export type AppSettings = typeof AppSettings.Type

/** Events: thin GJS shim -> daemon. `atMs` = shim monotonic ms, diffs only. */
export const AppletEvent = Schema.Union([
  Schema.Struct({
    _tag: Schema.Literals(["title-settings"]),
    atMs: Schema.Number,
    settings: WindowTitleSettings,
  }),
  Schema.Struct({
    _tag: Schema.Literals(["windows"]),
    atMs: Schema.Number,
    windows: Schema.Array(WindowInfo),
  }),
])
export type AppletEvent = typeof AppletEvent.Type

/** Commands: daemon -> shim. Shim renders only, decides nothing. */
export const DaemonCommand = Schema.Struct({
  _tag: Schema.Literals(["set-label"]),
  text: Schema.String,
})
export type DaemonCommand = typeof DaemonCommand.Type
