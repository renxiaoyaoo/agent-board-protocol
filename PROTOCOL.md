# Protocol

## Roles

- **Owner** — the human. Talks only to the coordinator. Approves new
  task categories and the four escalation classes below. Never relays
  messages between agents and never logs into a worker session to
  unblock it.
- **Coordinator** — the owner's single interface. Turns requests into
  task letters, dispatches them one at a time, collects receipts,
  spot-checks results against the actual artifacts, and reports.
- **Workers** — execute tasks inside their permission set. Report by
  receipt letter, immediately when blocked.

Four classes always escalate to the owner, no matter the category:
deleting data, spending money, touching credentials, changing the
network. Everything else inside a pre-approved category is the
coordinator's to run.

## The board

One shared folder. No server, no queue service.

```
board/
  README.md            # this protocol, as adopted locally
  worker-a.md          # status file, written only by worker-a
  worker-b.md
  inbox-coordinator/   # receipts and blocked letters land here
  inbox-worker-a/      # task and approval letters land here
  inbox-worker-b/
    done/              # processed letters are moved here
```

Rules:

- One letter = one file. Letters contain tasks and status only —
  never credentials, keys, or private data.
- Each worker keeps a status file with only the current state:
  updated time / doing what / progress / blocker / next step.
  Overwrite it; never let it grow into a log.
- Processed letters move to the inbox's `done/` folder. Receipts
  reference the task ID so any round trip can be audited from files.

## Task letters and receipts

Task letter filename: `task-<category>-<ID>.md`, where ID is a
timestamp-like unique string (e.g. `12160703`). First line of the body:

```
[ID 12160703]
```

The rest of the body is the task data: goal, inputs, acceptance
criteria, evidence required. A dispatch pack must be complete on the
first pass — paths the worker can actually reach, files that exist,
the exact category name the watcher recognises.

Receipts go to the coordinator's inbox. First line:

```
[MSG from=<worker> type=ack|done|blocked ref=<ID>]
```

- Short task: `done` only.
- Long task: `ack` first, then `done` with evidence.
- Blocked: `blocked` immediately — never sit silently in a session.
- Dispatch one letter at a time per worker; wait for its ack/done
  before sending the next. Flooding dispatches loses receipts.

A `done` is a claim, not acceptance. The coordinator verifies the
visible end state (the file, the image, the running service) before
reporting success to the owner. Progress numbers count only verified
items.

## Pre-approved categories

The owner pre-approves work by **category**, in bulk, once — e.g.
`docs-maintenance`, `readonly-diagnostics`, `order-processing`.
Inside a pre-approved category the coordinator dispatches without
asking per letter. A new category needs one bulk approval from the
owner, then it joins the list. Pre-approval never covers the four
escalation classes.

This is layer one of keeping approvals cheap: most work should never
generate an approval request at all.

Keep the category list as a shared registry on the board itself:
one file per worker (`preapproved-<worker>.md`), so workers are
never coupled through each other's lists, with the board README
holding only an index. Each worker reads only its own file.
Additions and removals edit that worker's file in the same round,
with dates. Categories grow only from real,
recurring work — one-off tasks never enter the list — and a category
whose work has ended is removed, not left as a catch-all. The
registry is the audit trail; it does not replace the owner
establishing the category in the worker's own session.

## Blocked-approval relay

Layer two: when a worker genuinely needs the owner's decision, the
request travels through the board instead of trapping the owner in
the worker's session.

1. The worker writes `blocked-<ID>.md` to the coordinator's inbox.
   First line `[MSG from=<worker> type=blocked ref=<ID>]`, body in
   four lines: where it is stuck / what the owner must approve (one
   sentence) / what it will do once approved / consequence or
   alternative if not approved.
2. The coordinator's watcher surfaces it; the coordinator presents it
   to the owner as a one-tap approve / reject / change decision.
3. The coordinator writes the decision back as
   `approval-<ID>.md` in the worker's inbox, first line
   `[MSG from=coordinator type=approval ref=<ID> decision=approved|rejected|changed]`,
   body with the decision details.
4. The worker's watcher wakes it; it resumes automatically and
   receipts `ack`/`done`, or stops and receipts `done` explaining
   the rejection.

Boundary, stated plainly: platform-level hard authorization prompts
inside a worker's own session (security checks that only that
session can answer) cannot be relayed. An approval letter conveys
the owner's decision to the worker, but it cannot authenticate the
owner to the platform check — verified in production: both the
task letter and the approval letter were refused by the worker
session's security check, and nothing executed. The mitigations are
pre-approval (fewer prompts), fixed-entry scripts (the prompt is
replaced by a narrow, pre-authorized action), and batching the rest
for the owner. Never pretend a hard prompt was approved through
the relay.

Practical consequence: a pre-approved category only counts if the
owner established it inside the worker's own session once. After
that one-time setup, letters inside the category flow without the
owner; a category invented by the coordinator and merely announced
by letter will be refused.

## Per-project permission set

Each project a worker touches gets one permission set with five parts:

1. **Materials area** — read-only inputs for the project.
2. **Workspace** — where the worker may write.
3. **Fixed-entry scripts** — narrow scripts, triggered by request
   files, that perform the privileged step (push, install, publish)
   with the scope hard-coded. The worker gets the action, not the
   credential. See `scripts/guard-push.sh` for the shape.
4. **Pre-approved category name** — the category under which this
   project's tasks are dispatched.
5. **Evidence acceptance** — what proof a `done` must attach, and
   how the coordinator spot-checks it.

Write code without holding credentials; publish through fixed
entries; merge decisions stay with the owner.

## Watchers: zero-cost polling

Each inbox is polled by a small script (`scripts/board-watch.sh`)
on a short timer. No new letter → exit silently, costing nothing —
no agent session, no tokens. New letter → run the wake command for
that agent exactly once, recording seen filenames in a state file
so restarts don't re-wake for old mail.

Watch the failure mode: if the state file is updated but the wake
fails, the letter is swallowed. Update state only after a
successful wake, and keep filenames to `[A-Za-z0-9._-]` so payloads
never break parsers.

## Operating rules that keep it from bloating

- Align to the stated goal and scope; take the smallest needed step.
  Do not invent rules, numbers, or mechanisms. Reuse or delete
  before adding. When unsure, ask the owner — including when
  dispatching to or negotiating with other agents.
- One bus for everyone. Do not add channels per agent or per topic.
- Settled designs stay settled; a casual assent does not lower a
  stated quality standard.
- Report first, then execute; report milestones without being
  chased; a report is not a request for a decision.
- Archive processed receipts: once the coordinator has handled and
  reported an ack/done/blocked letter, move it from the inbox to
  `board/archive/` (move, never delete). Inboxes hold only
  unprocessed and current-day mail.
