import { describe, expect, it } from "vitest"
import { Effect, Ref } from "effect"
import { readEvents, writeCommand } from "../src/Protocol.js"
import type { Pull } from "../src/Protocol.js"
import type { AppletEvent } from "../src/Schema.js"
import { Stream } from "effect"

const encoder = new TextEncoder()

const pullOf = (frames: Array<string>): Pull => {
  let index = 0
  return () => {
    const frame = frames[index++] ?? ""
    return Effect.succeed(frame === "" ? [] : [encoder.encode(frame)])
  }
}

const windowLine = (title: string) =>
  `{"_tag":"windows","atMs":0,"windows":[{"id":7,"appId":"kitty","title":"${title}","monitor":0,"workspace":0,"windowType":"NORMAL","focused":true}]}\n`

describe("Protocol", () => {
  it("frames split NDJSON across batches", () =>
    Effect.runPromise(
      Effect.gen(function* () {
        const full = windowLine("abc")
        const cut = Math.floor(full.length / 2)
        const pull = pullOf([full.slice(0, cut), full.slice(cut)])
        const events = yield* Stream.runCollect(readEvents(pull))
        expect(Array.from(events)).toEqual([
          {
            _tag: "windows",
            atMs: 0,
            windows: [
              {
                id: 7,
                appId: "kitty",
                title: "abc",
                monitor: 0,
                workspace: 0,
                windowType: "NORMAL",
                focused: true,
              },
            ],
          },
        ])
      }),
    ))

  it("drops malformed lines and invalid events, keeps the rest", () =>
    Effect.runPromise(
      Effect.gen(function* () {
        const pull = pullOf([
          `not-json\n${windowLine("kept")}{"_tag":"windows"}\n`,
        ])
        const events = yield* Stream.runCollect(readEvents(pull))
        expect(Array.from(events)).toHaveLength(1)
        expect(events[0]?._tag).toBe("windows")
      }),
    ))

  it("encodes set-label as a single NDJSON frame", () =>
    Effect.runPromise(
      Effect.gen(function* () {
        const frames = yield* Ref.make<Array<string>>([])
        const writer = {
          write: (chunk: unknown) =>
            Ref.update(frames, (all) => [...all, String(chunk)]).pipe(Effect.asVoid),
          writeAll: () => Effect.void,
        }
        yield* writeCommand(writer, { _tag: "set-label", text: "nixos:rebuild" })
        expect(yield* Ref.get(frames)).toEqual([
          `{"_tag":"set-label","text":"nixos:rebuild"}\n`,
        ])
      }),
    ))

  it("keeps event order across many frames", () =>
    Effect.runPromise(
      Effect.gen(function* () {
        const mk = (n: number): AppletEvent => ({
          _tag: "title-settings",
          atMs: n,
          settings: { mode: "window-title", maxLength: 60, emptyText: "Desktop" },
        })
        const lines = Array.from({ length: 25 }, (_, n) => JSON.stringify(mk(n)) + "\n")
        const pull = pullOf([lines.slice(0, 10).join(""), lines.slice(10).join("")])
        const events = yield* Stream.runCollect(readEvents(pull))
        expect(Array.from(events)).toEqual(lines.map((_, n) => mk(n)))
      }),
    ))
})
