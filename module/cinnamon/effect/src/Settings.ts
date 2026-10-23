import { readFile } from "node:fs/promises"
import { Context, Effect, Layer, Ref, Schema } from "effect"
import type { AppSettings, WindowTitleSettings } from "./Schema.js"
import { AppSettings as AppSettingsSchema } from "./Schema.js"

/**
 * Settings service. Loads + validates the daemon settings JSON
 * (cornerbar keys mirror settings-schema.json / Cinnamon spice payloads).
 * Mutable via Ref: shims push live Cinnamon settings over the socket,
 * SIGHUP reloads from disk. Last writer wins.
 */

export class SettingsError extends Schema.TaggedError<SettingsError>()(
  "effect-cinnamon/SettingsError",
  {
    message: Schema.String,
    cause: Schema.Defect(),
  },
) {}

const loadSettings = (path: string) =>
  Effect.tryPromise({
    try: () => readFile(path, "utf8"),
    catch: (cause) => new SettingsError({ message: `read ${path}`, cause }),
  }).pipe(
    Effect.flatMap((raw) =>
      Effect.try({
        try: () => JSON.parse(raw) as unknown,
        catch: (cause) => new SettingsError({ message: `parse ${path}`, cause }),
      })
    ),
    Effect.flatMap((json) =>
      Schema.decodeUnknownEffect(AppSettingsSchema)(json).pipe(
        Effect.mapError(
          (cause) => new SettingsError({ message: `validate ${path}`, cause }),
        ),
      )
    ),
  )

export class Settings extends Context.Service<Settings, {
  readonly get: Effect.Effect<AppSettings>
  readonly set: (next: AppSettings) => Effect.Effect<void>
  readonly setTitle: (next: WindowTitleSettings) => Effect.Effect<void>
  readonly reload: Effect.Effect<void>
}>()("effect-cinnamon/Settings") {
  static readonly live = (path: string, fallback: AppSettings) =>
    Layer.effect(
      Settings,
      Effect.gen(function* () {
        const ref = yield* Ref.make<AppSettings>(fallback)
        const load = loadSettings(path).pipe(
          Effect.tap((next) => Ref.set(ref, next)),
          Effect.tap(() => Effect.logInfo(`settings loaded from ${path}`)),
          Effect.catch((error) =>
            Effect.logWarning("settings file unusable, keeping current", error)
          ),
        )
        yield* load
        return Settings.of({
          get: Ref.get(ref),
          set: (next) => Ref.set(ref, next),
          setTitle: (next) => Ref.update(ref, (s) => ({ ...s, title: next })),
          reload: load,
        })
      }),
    )
}

export const DefaultAppSettings: AppSettings = {
  title: {
    mode: "window-title",
    maxLength: 60,
    emptyText: "Desktop",
  },
}
