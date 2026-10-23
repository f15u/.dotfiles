import { describe, expect, it } from "vitest"
import { Effect, Fiber, Layer, Queue, Ref } from "effect"
import { TestClock } from "effect/testing"
import type * as Socket from "effect/socket/Socket"
import { Bus } from "../src/EventBus.js"
import { serveConnection } from "../src/Daemon.js"
import { DefaultAppSettings, Settings } from "../src/Settings.js"
import { WindowTitle } from "../src/WindowTitle.js"
import type { AppSettings } from "../src/Schema.js"

const encoder = new TextEncoder()

interface Harness {
  readonly offer: (line: string) => Effect.Effect<void>
  readonly written: () => Effect.Effect<Array<unknown>>
  readonly runSession: Effect.Effect<void, never, Settings | Bus | WindowTitle>
}

const makeHarness = Effect.gen(function* () {
  const inbound = yield* Queue.unbounded<Uint8Array>()
  const outbox = yield* Ref.make<Array<unknown>>([])

  const socket = {
    reader: Effect.succeed({
      pull: Queue.take(inbound).pipe(Effect.map((chunk) => [chunk] as const)),
      upgrade: () => Effect.void,
    }),
    writer: Effect.succeed({
      write: (chunk: Uint8Array | string) =>
        Ref.update(outbox, (all) => [
          ...all,
          JSON.parse(typeof chunk === "string" ? chunk : new TextDecoder().decode(chunk)),
        ]).pipe(Effect.asVoid),
      writeAll: () => Effect.void,
    }),
  } as unknown as Socket.Socket

  return {
    offer: (line: string) => Queue.offer(inbound, encoder.encode(line)),
    written: () => Ref.get(outbox),
    runSession: Effect.scoped(serveConnection(socket)).pipe(Effect.orDie),
  } satisfies Harness
})

const settingsLayer = (overrides: Partial<AppSettings>) =>
  Layer.effect(
    Settings,
    Effect.gen(function* () {
      const ref = yield* Ref.make<AppSettings>({
        ...DefaultAppSettings,
        ...overrides,
      })
      return Settings.of({
        get: Ref.get(ref),
        set: (next) => Ref.set(ref, next),
        setTitle: (next) => Ref.update(ref, (s) => ({ ...s, title: next })),
        reload: Effect.void,
      })
    }),
  )

const testLayers = (overrides: Partial<AppSettings> = {}) =>
  Layer.mergeAll(Bus.live, WindowTitle.live, settingsLayer(overrides)).pipe(
    Layer.provideMerge(TestClock.layer()),
  )

const snapshot = (title: string, focused: boolean) =>
  `{"_tag":"windows","atMs":0,"windows":${JSON.stringify([
    {
      id: 7,
      appId: "kitty",
      title,
      monitor: 0,
      workspace: 0,
      windowType: "NORMAL",
      focused,
    },
  ])}}\n`

describe("Daemon session", () => {
  it("pushes set-label on window snapshots, diffed", () =>
    Effect.runPromise(
      Effect.scoped(
        Effect.gen(function* () {
          const harness = yield* makeHarness
          const fiber = yield* Effect.forkScoped(harness.runSession)

          yield* harness.offer(snapshot("nixos:rebuild", true))
          yield* TestClock.adjust(0)
          // Identical snapshot: no second frame (diffed).
          yield* harness.offer(snapshot("nixos:rebuild", true))
          yield* TestClock.adjust(0)
          yield* harness.offer(snapshot("other", true))
          yield* TestClock.adjust(0)
          expect(yield* harness.written()).toEqual([
            { _tag: "set-label", text: "nixos:rebuild" },
            { _tag: "set-label", text: "other" },
          ])

          yield* Fiber.interrupt(fiber)
        }),
      ).pipe(Effect.provide(testLayers())),
    ))

  it("labels empty desktop with emptyText", () =>
    Effect.runPromise(
      Effect.scoped(
        Effect.gen(function* () {
          const harness = yield* makeHarness
          const fiber = yield* Effect.forkScoped(harness.runSession)

          yield* harness.offer(`{"_tag":"windows","atMs":0,"windows":[]}\n`)
          yield* TestClock.adjust(0)
          expect(yield* harness.written()).toEqual([
            { _tag: "set-label", text: "Desktop" },
          ])

          yield* Fiber.interrupt(fiber)
        }),
      ).pipe(Effect.provide(testLayers())),
    ))

  it("applies title settings pushed by the shim", () =>
    Effect.runPromise(
      Effect.scoped(
        Effect.gen(function* () {
          const harness = yield* makeHarness
          const fiber = yield* Effect.forkScoped(harness.runSession)

          yield* harness.offer(
            `{"_tag":"title-settings","atMs":0,"settings":${JSON.stringify({
              mode: "app-name",
              maxLength: 60,
              emptyText: "Desktop",
            })}}\n`,
          )
          yield* TestClock.adjust(0)
          yield* harness.offer(snapshot("nixos:rebuild", true))
          yield* TestClock.adjust(0)
          expect(yield* harness.written()).toEqual([
            { _tag: "set-label", text: "kitty" },
          ])

          yield* Fiber.interrupt(fiber)
        }),
      ).pipe(Effect.provide(testLayers())),
    ))
})
