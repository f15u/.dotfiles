import { homedir } from "node:os"
import { join } from "node:path"
import { Effect, Layer } from "effect"
import { NodeRuntime, NodeSocketServer } from "@effect/platform-node"
import { Bus } from "./EventBus.js"
import { DaemonLive } from "./Daemon.js"
import { DefaultAppSettings, Settings } from "./Settings.js"
import { WindowTitle } from "./WindowTitle.js"

/**
 * Entry. Layers compose bottom-up: Settings (file-backed) + Bus + Cornerbar
 * (pure), Unix-socket transport, Daemon session server on top.
 * NodeRuntime: SIGINT/SIGTERM tear down scopes (server closes, fibers die).
 * SIGHUP hot-reloads settings from disk.
 */

const runtimeDir = process.env["XDG_RUNTIME_DIR"] ?? "/tmp"
const socketPath =
  process.env["EFFECT_CINNAMON_SOCKET"] ?? join(runtimeDir, "effect-cinnamon.sock")

const configDir = process.env["XDG_CONFIG_HOME"] ?? join(homedir(), ".config")
const settingsPath =
  process.env["EFFECT_CINNAMON_SETTINGS"] ??
  join(configDir, "effect-cinnamon", "settings.json")

const waitHup = Effect.callback<void>((resume) => {
  process.once("SIGHUP", () => resume(Effect.void))
})

const ReloadLive = Layer.effectDiscard(
  Effect.gen(function* () {
    const settings = yield* Settings
    yield* Effect.forever(Effect.andThen(waitHup, settings.reload)).pipe(
      Effect.forkScoped,
    )
  }),
)

const AppLive = Layer.mergeAll(DaemonLive, ReloadLive).pipe(
  Layer.provide(Bus.live),
  Layer.provide(WindowTitle.live),
  Layer.provide(Settings.live(settingsPath, DefaultAppSettings)),
  Layer.provide(NodeSocketServer.layer({ path: socketPath })),
)

const main = Layer.launch(AppLive).pipe(
  Effect.tapCause((cause) => Effect.logFatal("effect-cinnamon daemon crashed", cause)),
)

NodeRuntime.runMain(main)
