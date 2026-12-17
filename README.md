# Agent Collaboration Protocol

A minimal, file-based protocol for running several AI agents as a team
under one human owner, without a server, a database, or a framework.

The human talks to one **coordinator** agent. The coordinator dispatches
work to **worker** agents through a shared folder (the *board*), collects
receipts, and escalates only the decisions that genuinely need the human.
Workers never need the human to log into their sessions: when a worker is
blocked on an approval, the request travels through the board, the human
approves in the coordinator's session, and the approval travels back.

This protocol was extracted from a system that runs real daily work
(production orders, capture pipelines, software builds) on a home server,
and that system is itself deployed from this repository: the only
instance-specific parts are configuration (paths, agent names, task
categories). Protocol or script changes land here and in the running
deployment in the same round — the open-source version and the
self-used version must never fork into two systems.
It is deliberately boring: plain Markdown files, one shared directory,
small shell scripts. Boring is the point — every piece can be inspected,
diffed, and repaired by hand.

## What's inside

- `PROTOCOL.md` — the protocol itself: roles, board layout, letter
  formats, pre-approved categories, blocked-approval relay, and the
  per-project permission set.
- `scripts/board-watch.sh` — zero-cost watcher: polls an inbox folder,
  stays silent when nothing is new, runs a wake command when a new
  letter arrives.
- `scripts/guard-push.sh` — example fixed-entry guard: a worker may push
  only from an allowed directory, only to branches with its own prefix,
  and only with an approved author email.
- `examples/board/` — a fake board with one full round trip:
  task → blocked → approval → done.
- `tests/run.sh` — self-test for the two scripts using fake data.

## Companion project

This protocol governs *how agents dispatch and report*. What an agent is
allowed to touch on the machine (sandboxing, audit, least privilege) is a
separate concern, handled by
[agent-guard](https://github.com/renxiaoyaoo/agent-guard). The two are
designed to be used together but neither depends on the other.

## Quick start

1. Create a board folder readable/writable by all agents:
   `board/inbox-<agent>/` per agent, plus one status file per worker.
2. Give each worker the protocol (`PROTOCOL.md`) and a list of
   pre-approved task categories.
3. Run `scripts/board-watch.sh` on a timer (cron/systemd) per inbox,
   with `WAKE_CMD` set to whatever wakes that agent.
4. Dispatch the first task letter and watch the receipts come back.

## Status

Draft extracted from a running system; the blocked-approval relay was
verified end-to-end in production before extraction.

## License

MIT. See `LICENSE`.
