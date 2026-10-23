import { describe, expect, it } from "vitest"
import { computeLabelTitle, focusedWindow, truncateLabel } from "../src/WindowTitle.js"
import { DefaultAppSettings } from "../src/Settings.js"
import type { WindowInfo, WindowTitleSettings } from "../src/Schema.js"

const win = (overrides: Partial<WindowInfo>): WindowInfo => ({
  id: 1,
  appId: "kitty",
  title: "nixos:rebuild — dotfiles",
  monitor: 0,
  workspace: 0,
  windowType: "NORMAL",
  focused: true,
  ...overrides,
})

const Title = DefaultAppSettings.title

describe("WindowTitle", () => {
  it("shows window title by default", () => {
    expect(computeLabelTitle(Title, win({}))).toBe("nixos:rebuild — dotfiles")
  })

  it("shows app id in app-name mode", () => {
    const settings: WindowTitleSettings = { ...Title, mode: "app-name" }
    expect(computeLabelTitle(settings, win({}))).toBe("kitty")
  })

  it("shows nothing in none mode", () => {
    const settings: WindowTitleSettings = { ...Title, mode: "none" }
    expect(computeLabelTitle(settings, win({}))).toBe("")
  })

  it("shows emptyText with no focused window", () => {
    expect(computeLabelTitle(Title, null)).toBe("Desktop")
  })

  it("truncates to maxLength code points with ellipsis", () => {
    expect(truncateLabel("abcdefghij", 6)).toBe("abcde…")
    expect(truncateLabel("abc", 6)).toBe("abc")
    expect(truncateLabel("abc", 0)).toBe("abc")
    expect(truncateLabel("…test", 5)).toBe("…test")
  })

  it("computeLabelTitle truncates long titles", () => {
    const settings: WindowTitleSettings = { ...Title, maxLength: 10 }
    expect(computeLabelTitle(settings, win({ title: "0123456789abcdef" }))).toBe(
      "012345678…",
    )
  })

  it("focusedWindow skips desktop/dock chrome", () => {
    expect(focusedWindow([])).toBe(null)
    expect(
      focusedWindow([
        win({ id: 1, windowType: "DESKTOP", focused: true }),
        win({ id: 2, focused: false }),
      ]),
    ).toBe(null)
    expect(
      focusedWindow([win({ id: 1, focused: false }), win({ id: 2, focused: true })])?.id,
    ).toBe(2)
  })
})
