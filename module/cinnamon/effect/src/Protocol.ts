import { Effect, Option, Result, Schema, Stream } from "effect"
import type * as Socket from "effect/socket/Socket"
import type { AppletEvent, DaemonCommand } from "./Schema.js"
import {
  AppletEvent as AppletEventSchema,
  DaemonCommand as DaemonCommandSchema,
} from "./Schema.js"

/**
 * NDJSON transport over an Effect Socket. Boundary layer:
 * bytes <-> Schema-validated domain. Invalid lines logged + dropped,
 * never crash the connection fiber. Framing via Stream combinators
 * (paginate / decodeText / splitLines), not hand-rolled buffering.
 */

export class ProtocolError extends Schema.TaggedError<ProtocolError>()(
  "effect-cinnamon/ProtocolError",
  {
    message: Schema.String,
    cause: Schema.Defect(),
  },
) {}

const textEncoder = new TextEncoder()

export type Pull = () => Effect.Effect<
  ReadonlyArray<Uint8Array | string>,
  unknown
>

const toBytes = (part: Uint8Array | string): Uint8Array =>
  typeof part === "string" ? textEncoder.encode(part) : part

const parseLine = Effect.fnUntraced(function* (
  line: string,
): Effect.fn.Return<Result.Result<AppletEvent, "dropped">> {
  const trimmed = line.trim()
  if (trimmed === "") return Result.fail("dropped" as const)
  const parsed = yield* Effect.option(
    Effect.try({
      try: () => JSON.parse(trimmed) as unknown,
      catch: (cause) => cause,
    }),
  )
  if (Option.isNone(parsed)) {
    yield* Effect.logWarning("protocol: dropping malformed line", trimmed)
    return Result.fail("dropped" as const)
  }
  const event = yield* Effect.option(
    Schema.decodeUnknownEffect(AppletEventSchema)(parsed.value),
  )
  if (Option.isNone(event)) {
    yield* Effect.logWarning("protocol: dropping invalid event", trimmed)
    return Result.fail("dropped" as const)
  }
  return Result.succeed(event.value)
})

/** Stream of validated AppletEvents pulled from a connected socket. */
export const readEvents = (pull: Pull): Stream.Stream<AppletEvent, ProtocolError> =>
  Stream.paginate(undefined as void, () =>
    pull().pipe(
      Effect.mapError(
        (cause) => new ProtocolError({ message: "socket read failed", cause }),
      ),
      Effect.map(
        (
          batch,
        ): readonly [ReadonlyArray<Uint8Array | string>, Option.Option<void>] =>
          batch.length === 0 ? [[], Option.none()] : [batch, Option.some(undefined)],
      ),
    ),
  ).pipe(
    Stream.map(toBytes),
    Stream.decodeText(),
    Stream.splitLines,
    Stream.filterMapEffect(parseLine),
  )

/** Encode + write one command frame. */
export const writeCommand = Effect.fn("writeCommand")(function* (
  writer: Socket.Writer,
  command: DaemonCommand,
) {
  const payload = yield* Schema.encodeEffect(DaemonCommandSchema)(command).pipe(
    Effect.mapError(
      (cause) => new ProtocolError({ message: "command encode failed", cause }),
    ),
  )
  yield* writer.write(JSON.stringify(payload) + "\n").pipe(
    Effect.mapError(
      (cause) => new ProtocolError({ message: "socket write failed", cause }),
    ),
  )
})
