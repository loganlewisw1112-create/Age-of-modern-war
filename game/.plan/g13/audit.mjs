// Audit finished workflow agents (G13 scope run, 2026-12-06).
// Workflow agents' meta files carry no "finished" flag, so meter.mjs never prints DONE for them. This takes the
// real numbers from each agent's finished transcript, as meter.mjs does (unique tool_use ids; last usage =
// input + cache creation + cache read + output), and runs guard.mjs --audit with them. Run it only for agents whose
// transcript is final (the agent has returned). It skips agents already audited on the board.
// usage: node audit.mjs --board <board.jsonl> --map <meter-map.json> --dir <transcript dir> <board id> [...]
import fs from 'node:fs'
import path from 'node:path'
import { execFileSync } from 'node:child_process'

const args = process.argv.slice(2)
const opt = (k) => { const i = args.indexOf(k); if (i < 0) return undefined; const v = args[i + 1]; args.splice(i, 2); return v }
const board = opt('--board'), mapFile = opt('--map'), dir = opt('--dir')
const ids = args
const GUARD = 'C:/CODING/SKILLS/tools/agent-board-v2/guard.mjs'
const map = JSON.parse(fs.readFileSync(mapFile, 'utf8'))
const audited = new Set(fs.readFileSync(board, 'utf8').split('\n').filter((l) => l.includes('budget.audit'))
  .map((l) => { try { return JSON.parse(l).data?.agent } catch { return null } }))
for (const id of ids) {
  if (audited.has(id)) { console.log(`SKIP ${id}: already audited`); continue }
  const hid = map[id]
  if (!hid) { console.log(`SKIP ${id}: not in meter-map`); continue }
  const tool = new Set(); let usage = null
  for (const l of fs.readFileSync(path.join(dir, `agent-${hid}.jsonl`), 'utf8').split('\n')) {
    if (!l) continue
    let m; try { m = JSON.parse(l) } catch { continue }
    if (m.type !== 'assistant') continue
    for (const c of m.message?.content ?? []) if (c?.type === 'tool_use' && c.id) tool.add(c.id)
    if (m.message?.usage) usage = m.message.usage
  }
  const real = usage ? (usage.input_tokens ?? 0) + (usage.cache_creation_input_tokens ?? 0) + (usage.cache_read_input_tokens ?? 0) + (usage.output_tokens ?? 0) : 0
  if (!real) { console.log(`NO-USAGE ${id}: transcript has no usage block (died before a reply), calls=${tool.size}`); continue }
  const out = execFileSync('node', [GUARD, '--audit', '--board', board, '--agent', id, '--real', String(real), '--calls', String(tool.size)], { encoding: 'utf8' })
  console.log(out.trim())
}
