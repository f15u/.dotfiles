import { Context, Layer } from "effect"
import type { WindowInfo, WindowTitleSettings } from "./Schema.js"

/**
 * Window-title label decisions. Pure: focused window + mode -> panel text.
 * Modes mirror grouped-window-list title-display values.
 */

/** Ellipsize to maxLength code points. maxLength <= 0 means unbounded. */
export const truncateLabel = (text: string, maxLength: number): string => {
  if (maxLength <= 0) return text
  const points = Array.from(text)
  if (points.length <= maxLength) return text
  if (maxLength <= 1) return "…".slice(0, maxLength)
  return points.slice(0, maxLength - 1).join("") + "…"
}

/** Label for the focused window, or emptyText when nothing focusable. */
export const computeLabelTitle = (
  settings: WindowTitleSettings,
  focused: WindowInfo | null,
): string => {
  if (settings.mode === "none") return ""
  if (focused === null) return settings.emptyText
  const raw = settings.mode === "app-name" ? focused.appId : focused.title
  return truncateLabel(raw, settings.maxLength)
}

export class WindowTitle extends Context.Service<WindowTitle, {
  readonly computeLabel: (
    settings: WindowTitleSettings,
    focused: WindowInfo | null,
  ) => string
  readonly truncate: (text: string, maxLength: number) => string
}>()("effect-cinnamon/WindowTitle") {
  static readonly live = Layer.succeed(
    WindowTitle,
    WindowTitle.of({
      computeLabel: computeLabelTitle,
      truncate: truncateLabel,
    }),
  )
}

/** Focused window of a snapshot, skipping desktop/dock chrome. */
export const focusedWindow = (
  windows: ReadonlyArray<WindowInfo>,
): WindowInfo | null => {
  const direct = windows.find((w) => w.focused === true)
  if (direct !== undefined && direct.windowType === "NORMAL") return direct
  const fallback = windows.find(
    (w) => w.focused === true && w.windowType !== "DESKTOP" && w.windowType !== "DOCK",
  )
  return fallback ?? null
}
