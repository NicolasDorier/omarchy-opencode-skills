import { readFileSync } from "node:fs"
import { homedir } from "node:os"
import { join } from "node:path"

const file = join(process.env.XDG_CONFIG_HOME || join(homedir(), ".config"), "opencode", "skill-discovery.json")

function readSettings() {
  try {
    return readFileSync(file, "utf8")
  } catch (error) {
    if (error.code === "ENOENT") return "{}"
    throw error
  }
}

export default {
  id: "nicolasdorier.skill-discovery",
  async setup(ctx) {
    let previous = "{}"
    let overrides = new Map()
    let registered = false
    let pending

    async function refresh() {
      const raw = readSettings()
      if (raw === previous) return
      const values = JSON.parse(raw)
      if (!values || typeof values !== "object" || Array.isArray(values) ||
          Object.values(values).some(value => typeof value !== "boolean")) {
        throw new Error("Expected a map of skill IDs to booleans")
      }
      overrides = new Map(Object.entries(values))
      if (registered) {
        await ctx.skill.reload()
      } else {
        await ctx.skill.transform(editor => {
          for (const [id, enabled] of overrides) {
            if (editor.get(id)) editor.update(id, skill => { skill.autoinvoke = enabled })
          }
        })
        registered = true
      }
      previous = raw
    }

    // During setup the filesystem skill source hasn't registered yet. At
    // prompt admission all sources are ready, before OpenCode builds context.
    await ctx.session.hook("prompt", async () => {
      try {
        pending ??= refresh().finally(() => { pending = undefined })
        await pending
      } catch (error) {
        // A bad preferences file should never block a prompt.
        console.warn("Could not apply skill discovery preferences:", error.message)
      }
    })
  },
}
