// Status meter for agent-board v2 (reels13 water run, 2026-12-06).
//
// Why: agents were posting status late. Their transcripts showed one tool call per message, statuses 6-11 real
// calls apart, and self-reported calls_used that ran 2-4 below the real count. A status also cost the agent one of its
// 80 calls, so it kept putting it off. The meter takes the budget numbers away from the agent's memory.
//
// What it does, every poll:
//   - reads each mapped agent's own harness transcript (subagents/agent-<id>.jsonl);
//   - counts its real tool calls (unique tool_use ids) and its real context size (last usage: input + cache + output);
//   - posts a `status` for that agent every `--every` real calls, marked source "meter", carrying the agent's own last
//     checkpoint text as next_action, so the guard always has exact, on-time numbers;
//   - prints METER CHECKPOINT-LATE when the agent's own checkpoint (fact topic "checkpoint") is more than
//     `--checkpoint-every` real calls old, so the orchestrator can apply the strike ladder;
//   - prints METER DONE when the harness marks the agent finished.
// It never edits the guard or its model, and never raises a cap.
//
// usage: node meter.mjs --board <board.jsonl> --map <meter-map.json> --dir <subagents dir>
//                       [--every 5] [--checkpoint-every 10] [--poll 3000]
// meter-map.json: { "<board id>": "<harness agent id>", ... }  (re-read every poll, so agents can be added live)
import fs from 'node:fs'
import path from 'node:path'
import { execFileSync } from 'node:child_process'

const args = process.argv.slice(2)
const opt = (k, d) => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : d }
const board = opt('--board'), mapFile = opt('--map'), dir = opt('--dir')
const every = Number(opt('--every', 5)), ckEvery = Number(opt('--checkpoint-every', 10)), poll = Number(opt('--poll', 3000))
if (!board || !mapFile || !dir) { console.error('usage: node meter.mjs --board <b> --map <m> --dir <d>'); process.exit(2) }
const POST = 'C:/CODING/SKILLS/tools/agent-board-v2/post.mjs'
const say = (s) => console.log(`${new Date().toISOString().slice(11, 19)} ${s}`)

const st = {} // board id -> { posted, ckCalls, ckSeq, lateAt, done }

function readJsonl(f) {
  if (!fs.existsSync(f)) return []
  return fs.readFileSync(f, 'utf8').split('\n').filter(Boolean).map((l) => { try { return JSON.parse(l) } catch { return null } }).filter(Boolean)
}

function meterAgent(hid) {
  const ids = new Set(); let usage = null
  for (const m of readJsonl(path.join(dir, `agent-${hid}.jsonl`))) {
    if (m.type !== 'assistant') continue
    for (const c of m.message?.content ?? []) if (c?.type === 'tool_use' && c.id) ids.add(c.id)
    if (m.message?.usage) usage = m.message.usage
  }
  const tokens = usage ? (usage.input_tokens ?? 0) + (usage.cache_creation_input_tokens ?? 0) + (usage.cache_read_input_tokens ?? 0) + (usage.output_tokens ?? 0) : 0
  return { calls: ids.size, tokens, finished: isFinished(hid) }
}

function isFinished(hid) {
  try { return !!JSON.parse(fs.readFileSync(path.join(dir, `agent-${hid}.meta.json`), 'utf8')).finished } catch { return false }
}

function tick() {
  let map = {}
  try { map = JSON.parse(fs.readFileSync(mapFile, 'utf8')) } catch (e) { say(`METER error reading map: ${e.message}`); return }
  const msgs = readJsonl(board)
  for (const [bid, hid] of Object.entries(map)) {
    if (st[bid] && st[bid].hid !== hid) delete st[bid]   // board id now points at another agent
    const a = (st[bid] ??= { hid, posted: 0, ckCalls: 0, ckSeq: 0, lateAt: 0, done: false })
    if (a.done) {   // a finished agent can be resumed: meter it again
      if (isFinished(hid)) continue
      a.done = false; say(`METER RESUMED agent=${bid}`)
    }
    const { calls, tokens, finished } = meterAgent(hid)
    // the agent's own latest checkpoint (fact/checkpoint, or a status it posted itself)
    const own = [...msgs].reverse().find((m) => m.from === bid && m.data?.source !== 'meter' &&
      ((m.type === 'fact' && m.topic === 'checkpoint') || m.type === 'status' || m.type === 'handoff'))
    if (own && own.seq !== a.ckSeq) { a.ckSeq = own.seq; a.ckCalls = calls; a.lateAt = 0 }
    if (calls - a.ckCalls > ckEvery && a.lateAt !== a.ckSeq + 1) {
      a.lateAt = a.ckSeq + 1
      say(`METER CHECKPOINT-LATE agent=${bid} calls ${a.ckCalls}->${calls} (own checkpoint every ${ckEvery} required)`)
    }
    if (finished) { a.done = true; say(`METER DONE agent=${bid} real_calls=${calls} real_tokens=${tokens}`); continue }
    if (calls >= 1 && (a.posted === 0 || calls - a.posted >= every)) {
      const next = own?.data?.next_action ? `(meter) agent's last checkpoint: ${own.data.next_action}` : '(meter) agent has not posted a checkpoint yet'
      const data = { source: 'meter', calls_used: calls, tokens_used_est: tokens, tokens_real: tokens, next_action: next.slice(0, 300) }
      try {
        execFileSync('node', [POST, '--board', board, bid, 'orch', 'status', 'progress', JSON.stringify(data)], { stdio: ['ignore', 'ignore', 'pipe'] })
        a.posted = calls
      } catch (e) { say(`METER post failed agent=${bid}: ${String(e.stderr ?? e.message).trim().slice(0, 200)}`) }
    }
  }
}

say(`METER ARMED board=${board} every=${every} checkpoint_every=${ckEvery}`)
tick()
setInterval(tick, poll)
