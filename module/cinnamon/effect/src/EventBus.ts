import { Context, Effect, Layer, PubSub } from "effect"
import type { AppletEvent, DaemonCommand } from "./Schema.js"

/**
 * Event bus. Daemon-internal pub/sub, mirrors opencode's Bus pattern:
 * sessions publish validated AppletEvents, observability + future consumers
 * (window tracker, metrics) subscribe. Bounded command side never blocks.
 */

export class Bus extends Context.Service<Bus, {
  readonly events: PubSub.PubSub<AppletEvent>
  readonly commands: PubSub.PubSub<DaemonCommand>
  readonly publishEvent: (event: AppletEvent) => Effect.Effect<boolean>
  readonly publishCommand: (command: DaemonCommand) => Effect.Effect<boolean>
}>()("effect-cinnamon/Bus") {
  static readonly live = Layer.effect(
    Bus,
    Effect.gen(function* () {
      const events = yield* PubSub.unbounded<AppletEvent>()
      const commands = yield* PubSub.bounded<DaemonCommand>(64)
      return Bus.of({
        events,
        commands,
        publishEvent: (event) => PubSub.publish(events, event),
        publishCommand: (command) => PubSub.publish(commands, command),
      })
    }),
  )
}
