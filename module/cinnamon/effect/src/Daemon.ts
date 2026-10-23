import { Effect, Layer, Ref, Stream } from "effect"
import type { Socket as SocketService, Writer as SocketWriter } from "effect/socket/Socket"
import { Socket as SocketTypes, SocketServer } from "effect/socket"
import { Bus } from "./EventBus.js"
import { ProtocolError, readEvents, writeCommand } from "./Protocol.js"
import type { AppletEvent } from "./Schema.js"
import { Settings } from "./Settings.js"
import { WindowTitle, focusedWindow } from "./WindowTitle.js"

/**
 * Daemon. Owns window-title labels. Per-connection sessions diff snapshots
 * (set-label only on change, no panel spam). No timers, no hidden state:
 * every label derives from the latest snapshot + current settings.
 */

interface Session {
  readonly writer: SocketWriter
  readonly lastLabel: Ref.Ref<string | null>
}

export type SessionHandle = Session

export const handleEvent = Effect.fn("daemon/handleEvent")(function* (
  session: Session,
  event: AppletEvent,
) {
  const settings = yield* Settings
  const title = yield* WindowTitle
  const bus = yield* Bus
  const config = yield* settings.get

  switch (event._tag) {
    case "title-settings": {
      yield* settings.setTitle(event.settings)
      // Label rules changed: force recompute on next snapshot.
      yield* Ref.set(session.lastLabel, null)
      break
    }
    case "windows": {
      const label = title.computeLabel(config.title, focusedWindow(event.windows))
      const last = yield* Ref.get(session.lastLabel)
      if (label !== last) {
        yield* writeCommand(session.writer, { _tag: "set-label", text: label }).pipe(
          Effect.catch((cause) => Effect.logWarning("set-label write failed", cause)),
        )
        yield* Ref.set(session.lastLabel, label)
      }
      break
    }
  }

  // Observability tap: every validated event hits the bus for future
  // consumers (window tracker, metrics). Bounded bus never blocks sessions.
  yield* bus.publishEvent(event).pipe(Effect.asVoid)
})

/** Socket closes are normal shim disconnects, not warnings. */
const isCleanClose = (error: unknown): boolean =>
  error instanceof ProtocolError &&
  error.cause instanceof SocketTypes.SocketError &&
  error.cause.reason._tag === "SocketCloseError"

export const serveConnection = Effect.fn("daemon/serveConnection")(function* (
  socket: SocketService,
) {
  const writer = yield* socket.writer
  const reader = yield* socket.reader
  const session: Session = { writer, lastLabel: yield* Ref.make<string | null>(null) }
  yield* Effect.logInfo("effect-cinnamon: shim connected")
  yield* Stream.runForEach(readEvents(() => reader.pull), (event) =>
    handleEvent(session, event).pipe(
      Effect.catch((cause) => Effect.logWarning("session event failed", cause)),
    )
  ).pipe(
    Effect.catch((cause) =>
      isCleanClose(cause)
        ? Effect.logDebug("shim closed connection")
        : Effect.logWarning("connection read failed", cause)
    ),
  )
  yield* Effect.logInfo("effect-cinnamon: shim disconnected")
})

const serve = Effect.fn("daemon/serve")(function* () {
  const server = yield* SocketServer.SocketServer
  const bus = yield* Bus
  yield* Stream.runForEach(Stream.fromPubSub(bus.events), (event) =>
    Effect.logDebug("bus event", event)
  ).pipe(Effect.forkScoped)
  yield* Effect.logInfo(`effect-cinnamon: listening on ${String(server.address)}`)
  yield* server.run((socket) => Effect.scoped(serveConnection(socket)))
})

export const DaemonLive = Layer.effectDiscard(serve())
