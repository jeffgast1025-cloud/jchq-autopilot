# HQ live status from the phone: can Claude Code hooks push it? (2026-12-12)

RoAutomation gap item 9 (approved by Jeff 12-11, 18:31 CT). Goal: Jeff sees on his phone what each agent is doing right now, without scheduled tasks.

## What ships today (no new infrastructure)
- Live, Team, Home and the rail show each agent's **current step** ("Now") and its **last log line** ("Log"), each with a relative time (green < 30 min, amber < 1 h, orange < 2 h, red after).
- The phone's floating "agents working" strip shows task · step · time.
- Agents already post these through their activity doc (`rbx/studio/activity/<agent>-<task-slug>`: `step`, `updatedAt`, `log[]`); the rules ask for an update at least every 10 minutes.
- Approve and note are one tap from the phone bar: **Approve** tab → approval cards with the note box and Approve / Ask for changes buttons (checked at 390 px).

## Can hooks push status? Findings
Source: Claude Code hooks reference, https://code.claude.com/docs/en/hooks (read 12-12).
- Hook events include `PreToolUse`, `PostToolUse`, `PostToolBatch`, `SubagentStart`, `SubagentStop`, `TaskCreated`, `TaskCompleted`, `Stop`, `SessionStart`, `SessionEnd`.
- Hook types: `command`, `http`, `mcp_tool`, `prompt`, `agent` (experimental).
  - `http` POSTs the hook's JSON input to a `url`. **Not usable:** the HQ database has no public HTTP endpoint. We would need our own relay server (new infrastructure).
  - `mcp_tool` calls a tool on a configured MCP server (`server`, `tool`, optional `input` with `${path}` substitution from the hook input, e.g. `${tool_input.file_path}`). In principle a `PostToolUse` hook could call `mcp__claude-artifacts__db_write` itself.
- Hooks can live in subagent frontmatter (`hooks:` in `.claude/agents/sniped-*.md`), so they would only run while that agent runs. `async: true` keeps a command hook from blocking.

### Why the `mcp_tool` route is not switched on yet
1. **ifVersion.** `db_write` refuses any write to an existing doc without the current `ifVersion`. A hook can't read the version first, so it can't update the agent's activity doc. It could only create a **new doc per tool call** (e.g. `rbx/studio/beats/<session>-<tool_use_id>`), which floods the DB (hundreds of docs per run) and needs cleanup.
2. **Unverified in our setup.** It's unclear whether the claude-artifacts connector (a claude.ai remote MCP) is reachable as an `mcp_tool` hook server inside cloud/remote sessions, and whether each hook call triggers a permission prompt. Not tested.
3. **Rate limits.** `db_write` ops count against a rate limit; a write on every tool step could starve the agents' real writes.

### If we want it later (smallest version)
- Per agent, in frontmatter: a `PostToolBatch` (not per tool) `mcp_tool` hook → `db_write` op `set` on `rbx/studio/beats/<agent>-<session_id>-<n>` with `{agent, at, tool}`; the HQ shows the newest beat per agent as "last tool step". Cleanup by the lead once a day.
- Better: a tiny relay (Cloudflare Worker) for `http` hooks that holds the version and merges into the activity doc. That is new infrastructure, so it needs Jeff's yes.

## Decision
Ship the read side only (step + last log + times on Live / Team / Home / phone strip). Agents keep posting `step`/`log` themselves. No hooks, no scheduled tasks.
