import { describe, expect, it } from "vitest"
import { Effect, Schema } from "effect"
import {
  AppletEvent,
  AppSettings,
  DaemonCommand,
  WindowTitleSettings,
} from "../src/Schema.js"
import { DefaultAppSettings } from "../src/Settings.js"

const run = <A, E>(effect: Effect.Effect<A, E>) =>
  Effect.runPromise(effect as Effect.Effect<A, never>)

describe("Schema", () => {
  it("decodes the title settings payload", () =>
    run(
      Effect.gen(function* () {
        const payload = { mode: "app-name", maxLength: 30, emptyText: "void" }
        const settings = yield* Schema.decodeUnknownEffect(WindowTitleSettings)(payload)
        expect(settings).toEqual(payload)
      }),
    ))

  it("decodes the full app settings file", () =>
    run(
      Effect.gen(function* () {
        const settings = yield* Schema.decodeUnknownEffect(AppSettings)(
          JSON.parse(JSON.stringify(DefaultAppSettings)),
        )
        expect(settings).toEqual(DefaultAppSettings)
      }),
    ))

  it("rejects unknown title modes", () =>
    run(
      Effect.gen(function* () {
        const bad = { ...DefaultAppSettings.title, mode: "explode" }
        const exit = yield* Effect.exit(Schema.decodeUnknownEffect(WindowTitleSettings)(bad))
        expect(exit._tag).toBe("Failure")
      }),
    ))

  it("round-trips set-label through encode/decode", () =>
    run(
      Effect.gen(function* () {
        const command = { _tag: "set-label", text: "nixos:rebuild" } as const
        const encoded = yield* Schema.encodeEffect(DaemonCommand)(command)
        const decoded = yield* Schema.decodeUnknownEffect(DaemonCommand)(
          JSON.parse(JSON.stringify(encoded)),
        )
        expect(decoded).toEqual(command)
      }),
    ))

  it("decodes each event variant", () =>
    run(
      Effect.gen(function* () {
        const events: Array<AppletEvent> = [
          { _tag: "title-settings", atMs: 40, settings: DefaultAppSettings.title },
          {
            _tag: "windows",
            atMs: 50,
            windows: [
              {
                id: 1,
                appId: "kitty",
                title: "nixos:rebuild",
                monitor: 0,
                workspace: 0,
                windowType: "NORMAL",
                focused: true,
              },
            ],
          },
        ]
        for (const event of events) {
          expect(yield* Schema.decodeUnknownEffect(AppletEvent)(event)).toEqual(event)
        }
      }),
    ))
})
