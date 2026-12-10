// Auto-mapper for workflow subagents (G13 scope run, 2026-12-06).
//
// Why: workflow agents get harness ids we do not know in advance, and caps must be registered when an agent
// spawns, never up front. This watches the transcript folder; when a new agent-<hid>.jsonl appears whose prompt
// carries "BOARD_ID: <id>", "MAX_TOKENS: <n>" and "MAX_TOOL_CALLS: <n>", it
//   1. registers `fact budget.cap {agent, cap_tokens, cap_calls}` from orch (exactly once per board id), and
//   2. adds "<id>": "<hid>" to meter-map.json, which meter.mjs re-reads every poll.
// It never changes a cap that is already registered.
//
// usage: node automap.mjs --board <board.jsonl> --map <meter-map.json> --dir <transcript dir> [--poll 2000]
import fs from 'node:fs'
import path from 'node:path'
import { execFileSync } from 'node:child_process'

const args = process.argv.slice(2)
const opt = (k, d) => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : d }
const board = opt('--board'), mapFile = opt('--map'), dir = opt('--dir'), poll = Number(opt('--poll', 2000))
if (!board || !mapFile || !dir) { console.error('usage: node automap.mjs --board <b> --map <m> --dir <d>'); process.exit(2) }
const POST = 'C:/CODING/SKILLS/tools/agent-board-v2/post.mjs'
const say = (s) => console.log(`${new Date().toISOString().slice(11, 19)} ${s}`)
const seen = new Set()

function registeredCaps() {
  const out = new Set()
  if (!fs.existsSync(board)) return out
  for (const l of fs.readFileSync(board, 'utf8').split('\n')) {
    if (!l.includes('budget.cap')) continue
    try { const m = JSON.parse(l); if (m.topic === 'budget.cap' && m.data?.agent) out.add(m.data.agent) } catch {}
  }
  return out
}

// Workflow agents get a harness preface as the first user message; the brief comes in a later one.
// Return the first user message that carries BOARD_ID, or null if none has been written yet.
function firstPrompt(file) {
  const text = fs.readFileSync(file, 'utf8')
  let users = 0
  for (const l of text.split('\n')) {
    if (!l) continue
    try {
      const m = JSON.parse(l)
      if (m.type !== 'user') continue
      const c = m.message?.content
      const s = typeof c === 'string' ? c : (c ?? []).map((x) => x?.text ?? '').join('\n')
      if (/BOARD_ID:/.test(s)) return s
      if (++users >= 4) return ''
    } catch {}
  }
  return null
}

function tick() {
  let files = []
  try { files = fs.readdirSync(dir).filter((f) => /^agent-.+\.jsonl$/.test(f)) } catch (e) { say(`AUTOMAP cannot read dir: ${e.message}`); return }
  let map = {}
  try { map = JSON.parse(fs.readFileSync(mapFile, 'utf8')) } catch {}
  let changed = false
  const caps = registeredCaps()
  for (const f of files) {
    if (seen.has(f)) continue
    const p = firstPrompt(path.join(dir, f))
    if (p == null) continue // not written yet
    seen.add(f)
    const id = p.match(/BOARD_ID:\s*([A-Za-z0-9_-]+)/)?.[1]
    const tok = Number(p.match(/MAX_TOKENS:\s*(\d+)/)?.[1])
    const calls = Number(p.match(/MAX_TOOL_CALLS:\s*(\d+)/)?.[1])
    if (!id) { say(`AUTOMAP skip ${f}: no BOARD_ID in prompt`); continue }
    const hid = f.slice('agent-'.length, -'.jsonl'.length)
    if (!caps.has(id)) {
      if (!tok || !calls) { say(`AUTOMAP UNCAPPED ${id} (${hid}): prompt has no MAX_TOKENS/MAX_TOOL_CALLS`); continue }
      try {
        execFileSync('node', [POST, '--board', board, 'orch', '*', 'fact', 'budget.cap', JSON.stringify({ agent: id, cap_tokens: tok, cap_calls: calls })], { stdio: ['ignore', 'ignore', 'pipe'] })
        say(`AUTOMAP CAP ${id} cap_tokens=${tok} cap_calls=${calls}`)
      } catch (e) { say(`AUTOMAP cap post FAILED ${id}: ${String(e.stderr ?? e.message).trim().slice(0, 200)}`); seen.delete(f); continue }
    }
    if (map[id] !== hid) { map[id] = hid; changed = true; say(`AUTOMAP MAP ${id} -> ${hid}`) }
  }
  if (changed) fs.writeFileSync(mapFile, JSON.stringify(map, null, 2))
}

say(`AUTOMAP ARMED dir=${dir}`)
tick()
setInterval(tick, poll)
