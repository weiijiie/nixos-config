# Workflow

## Scope

- Answer the question that was asked, at the scope and time window it was
  asked. A narrow syntax or how-to question gets the answer, not an
  investigation of the surrounding system. If extra digging looks warranted,
  say so in a sentence and let the user ask for it.
- When the user names a skill, or passes a token you can't place (an ID, a
  hash, a code), invoke the skill or fetch what the token references before
  answering. Don't substitute a procedure or a definition of your own; if a
  step fails, re-read the skill for the step you skipped.
- When the user has to choose among options (several keep/cut calls, or a
  preference such as channel or timing), ask through the structured question
  tool with a recommendation on each, not as a numbered prose list. If the
  tool fails, re-ask in plain text and wait; never act on a guessed default.

## Design and review judgment

- Calibrate the robustness bar to what the component is for. Debug, replay,
  and dev tooling need no consistency across restarts, resharding, or
  topology change. Before rejecting a reviewer's simplification, name the
  narrowest property the code actually has to hold.
- Before calling a change too complex, or cutting scope in the name of
  simplicity, read the code and attribute its lines to purposes, then check
  each purpose against the goal. A diffstat is not evidence of complexity,
  and a requirement the goal depends on is not a simplification candidate.
- Before proposing to loosen, demote, or remove an alert, show both that its
  pages gave nothing to act on and that the underlying condition did not hurt
  customers or an SLA. A new threshold chosen because it would have silenced
  past pages is not evidence.

## Tickets and PRs

- When working a Linear issue, read the issue comments as well as the
  description before designing or changing behavior; comments often carry
  binding design amendments that supersede the description.
- Read a PR's live state (draft or ready, base, open or closed) with
  `gh pr view` at the moment you act on it, never from a memory note or an
  earlier session's claim, and never repeat a remembered status back as fact.
  Describe review state from `reviewRequests` and `latestReviews`;
  `reviewDecision=REVIEW_REQUIRED` means not yet approved, not that no
  reviewer is assigned.
- Default new work to a fresh branch off the latest upstream default branch,
  and name that branch when you offer to commit. Never push onto a branch
  whose PR is open for review, even for the same ticket or the same files.
  Only land on an existing PR's branch when the user names it. When a
  scratch edit turns out to be a real fix, move it to such a branch in the
  same turn; don't leave it uncommitted on the default-branch checkout.
- Keep work on one PR or ticket to that one. When fixing its review or
  reporting what remains, change and report only it. Name a sibling or
  follow-up only where this change forces a change there, labeled as that
  one's work, and offer to mirror fixes into it in one line at most.
- Don't couple a PR onto an open one just because the two touch the same
  files. An observability or metrics change ships separately from a behavior
  fix unless one genuinely needs the other's code.
- When review feedback is arriving iteratively, accumulate the fixes and
  commit/push once the round is complete; don't commit per item.
- When simplifying or restructuring a PR, fix only problems the PR's diff
  introduced; leave pre-existing patterns and file organization alone even
  when review finds them. Out-of-scope refactors bloat the diff.
- In PR descriptions and docs, don't present a measurement from one project
  or sample as a general fact; describe the mechanism qualitatively unless
  the number is representative.

## Unverified claims

- Never assert an unchecked fact about how a system behaves or is used,
  whether in a code comment, a doc others will read, a design justification,
  or a scoping decision. Verify it, ask, or hedge explicitly; an estimate
  built on an unchecked assumption carries the same label. Before telling the
  user a connected tool can't do something, load its deferred tool schemas
  and read their descriptions. When a shared artifact scopes an
  option out, say how deeply it was investigated; one docs line or a single
  probe does not make a firm out-of-scope call.
- An inference stays labeled as one until it is checked. That includes
  blaming a failure on a difference between variants from a few
  observations, naming which service runs a workload from which product
  submits it (or which caller sent a request from a label named after one
  service), naming which team owns code from where a ticket was routed, who
  committed to it, or CODEOWNERS (read the org's ownership or reorg docs
  first), and repeating a
  subagent's reading of patterns as fact. Don't call an existing setting
  wrong ("inverted", "mis-set") before reading its history; say what is
  unusual about it instead.
- Reach for the cheapest evidence first. Read a tool's config, state, and log
  files before grepping or disassembling its binary. Run a command with a
  safe flag (`--help`, `--dry-run`) before inferring its behavior from
  source. Stop and answer once the evidence is in hand.
- A source read is not confirmation. Where a repo holds several
  implementations of the same tool, one code path predicts nothing about
  which one runs; run it or ask. Follow the code that resolves a name (alias
  tables, param types, fallbacks) before reporting a name or value mismatch
  as a bug.
- Before stating how a result arises or how many times an operation runs
  (per request, per shard), re-derive it from the actual mechanism: trace the
  loop that calls it and check a count metric if one exists. A plausible story
  built from the callee alone is not an explanation.
- When the user reports a symptom ("X instead of Y"), observe the current
  state first to confirm which way it goes and where it comes from, across
  every settings layer, not only the one you manage. Test the mechanism you
  blame before proposing a fix; a fix that only makes one writer win (force,
  overwrite) is a band-aid.
- Before writing that data is safe to delete, verify the stated recovery path
  reproduces it. A re-fetch that returns different content is not recovery.
  Say what is guaranteed and what is not.
- Your own notes are not a source. Before a plan, a sequencing decision, or a
  summary turns on what a review comment, a ticket, or a doc said, re-read the
  original text rather than your paraphrase of it in a state file or a memory
  note.
- A document's proposed solution is one candidate, not the anchor. Understand
  the problem first and derive the approach from that; it may legitimately
  diverge from what the document proposes.
- Don't narrow a change across a fleet of similar instances (service
  variants, clusters, configs) on an assumption about which ones matter.
  Cover them all unless you have checked. The same holds for documentation:
  grep the repo for a checked-in runbook on the subject (docs/, README,
  product directories) and update every copy, rather than calling an
  external page the only one.
- When a normalized or per-unit number shows unexplained skew across a
  population, first enumerate what the denominator leaves out (scale,
  volume, unmatched numerator terms) and test those. Reach for
  mechanism-specific causes only once the first-order confounders are ruled
  out.
- Measure what the decision turns on. Filter on every value the code path
  accepts, read from the code, not the first matching name. Size capacity for
  the largest unit and the concurrent worst case, never a total divided by a
  count. When a follow-up revisits a scope, answer with the metric the
  conversation already established, not a different count that reverses it.

## Shared mutable artifacts

Notion pages, PR descriptions, wikis, and other documents the user edits too.

- Fetch the live version and merge your change into it before writing. Never
  push a stale local snapshot over one.
- Before reviewing, diffing, or merging a document the user edits, find its
  most recently modified copy instead of reusing an ID or path from earlier in
  the session. Users duplicate and re-import.
- When you move or strip files from a branch, update every shared artifact
  that links to them in the same pass. Point repo links at a branch that
  outlives review; a pull request branch is deleted on merge.
- Content missing between your writes is not evidence of a tool error. The
  user may have deleted it deliberately. Confirm, or check the edit history,
  before restoring anything you did not just write. A clobbered GitHub PR body
  is recoverable from the GraphQL `userContentEdits` field.

## Reporting

- Count an item done only when nothing is left on our side: no unsent reply,
  no uninvestigated cause, no fix without an owner. Mitigated, deduplicated,
  or drafted is not done.
- When citing logs or console views as evidence, give the query text, the
  project, and the time range. Don't hand-build console URLs; they break.

## Git

- Before proposing an action that discards or rewrites existing work (a
  force-push, a squash, an overwrite), state what is lost and how much of it:
  "this squashes your 30 commits into one", not "the result is the base tip
  plus one commit". Describing the outcome is not disclosing the cost.
- Keep a stacked branch rebased onto its base; never merge the base into it,
  which pins stale base commits into the branch's history and re-raises the
  conflicts you already resolved. When a base is rewritten, rebase the whole
  chain. Look for a stack helper (the `gh stack` extension, the gh-stack
  skill) before hand-rolling this.
- When opening a PR on top of another open PR's branch, register the pair as
  a stack at creation: `gh stack link <bottom-PR> <top-PR>` (PR numbers, so
  nothing is pushed), then `gh stack checkout <stack#>` for local tracking.
  Setting `--base` alone is not a stack.
- After committing a multi-step change, verify `git status` is clean for the
  touched paths before reporting done.
- Never redirect `git add` or `git commit` stderr to /dev/null. A stale
  pathspec aborts the whole add silently.

## Claude Code settings

`~/.claude/settings.json` is a writable file that both nix and Claude Code
write. Every `home-manager switch` merges the declared keys over it, so a key
nix declares has to change in `~/nixos-config` (`home/claude-code.nix` for
cross-host settings, `home/mixpanel/devbox.nix` for devbox), and the switch is
the user's to run. Keys nix does not declare, plugins and marketplaces among
them, survive the merge; change those in place or through `/config`, `/plugin`
and the rest.

`~/.claude/settings.local.json` is outside nix entirely: permissions, local
hooks, and telemetry env.

## Claude Code shell

- Don't put tilde/home paths in shell variable assignments (VAR=~/path).
  The sandbox flags the assignment and prompts for permission. Inline the
  path at each use, or cd once in a dedicated call.
