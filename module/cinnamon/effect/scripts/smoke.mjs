import net from "node:net"
import { spawn } from "node:child_process"
import { mkdirSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const root = join(dirname(fileURLToPath(import.meta.url)), "..")
const dir = join(tmpdir(), "effect-cinnamon-smoke")
mkdirSync(dir, { recursive: true })
const socketPath = join(dir, "effect-cinnamon.sock")
const settingsPath = join(dir, "settings.json")
writeFileSync(
  settingsPath,
  JSON.stringify({
    title: { mode: "window-title", maxLength: 60, emptyText: "Desktop" },
  }),
)

const env = {
  ...process.env,
  EFFECT_CINNAMON_SOCKET: socketPath,
  EFFECT_CINNAMON_SETTINGS: settingsPath,
}

const daemon = spawn("node", [join(root, "dist", "main.js")], {
  env,
  stdio: "inherit",
})

const waitForSocket = async () => {
  for (let i = 0; i < 100; i++) {
    try {
      await new Promise((resolve, reject) => {
        const s = net.createConnection(socketPath)
        s.once("connect", () => {
          s.end()
          resolve(null)
        })
        s.once("error", reject)
      })
      return
    } catch {
      await new Promise((r) => setTimeout(r, 100))
    }
  }
  throw new Error("daemon never listened")
}

await waitForSocket()

const received = []
const client = net.createConnection(socketPath)
await new Promise((resolve) => client.once("connect", resolve))
let buffer = ""
client.on("data", (chunk) => {
  buffer += chunk.toString()
  const lines = buffer.split("\n")
  buffer = lines.pop() ?? ""
  for (const line of lines) {
    if (line.trim() !== "") received.push(JSON.parse(line))
  }
})

const send = (obj) => client.write(JSON.stringify(obj) + "\n")
const window = (title) => ({
  id: 7,
  appId: "kitty",
  title,
  monitor: 0,
  workspace: 0,
  windowType: "NORMAL",
  focused: true,
})

send({ _tag: "windows", atMs: 0, windows: [window("nixos:rebuild")] })
await new Promise((r) => setTimeout(r, 300))
// Identical snapshot: diffed, no second frame.
send({ _tag: "windows", atMs: 100, windows: [window("nixos:rebuild")] })
await new Promise((r) => setTimeout(r, 300))
send({ _tag: "windows", atMs: 200, windows: [] })
await new Promise((r) => setTimeout(r, 300))

client.end()
daemon.kill()

console.log("RECEIVED:", JSON.stringify(received))

const expected = [
  { _tag: "set-label", text: "nixos:rebuild" },
  { _tag: "set-label", text: "Desktop" },
]
const ok = JSON.stringify(received) === JSON.stringify(expected)
console.log(ok ? "SMOKE_OK" : "SMOKE_MISMATCH")
process.exit(ok ? 0 : 1)
