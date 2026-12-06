# Issue tracker: GitHub

Issues and specs live in GitHub Issues for `louiss0/vesper`. Run `gh` from the repo root so it can infer the repository from the remote.

- **Publish a ticket or spec:** `gh issue create --title "..." --body-file <path>`.
- **Fetch a ticket:** `gh issue view <number> --comments`. For structured output, use `--json number,title,body,labels,comments`.
- **List tickets:** `gh issue list --state open --json number,title,body,labels,comments`. Add `--label` or change `--state` as needed.
- **Comment:** `gh issue comment <number> --body "..."`.
- **Label:** `gh issue edit <number> --add-label "..."` or `--remove-label "..."`.
- **Close:** `gh issue close <number> --comment "..."`.

## Pull requests as a triage surface

**PRs as a request surface: no.**

If enabled, use the corresponding `gh pr` commands and include only external PRs (author associations `CONTRIBUTOR`, `FIRST_TIME_CONTRIBUTOR`, or `NONE`). Issues and PRs share a number space; use `gh pr view <number>` to distinguish them when needed.

## Wayfinding

- Use one issue labelled `wayfinder:map` for Notes, Decisions-so-far, and Fog. Link tickets as sub-issues and label each `wayfinder:<type>` (`research`, `prototype`, `grilling`, or `task`). If sub-issues are unavailable, list tickets in the map's task list and add `Part of #<map>` to each ticket.
- Record blockers with GitHub's native issue dependencies. POST to `repos/<owner>/<repo>/issues/<child>/dependencies/blocked_by` with `gh api -F issue_id=<blocker-db-id>`; get the database ID with `gh api repos/<owner>/<repo>/issues/<blocker> --jq .id`. If native dependencies are unavailable, add `Blocked by: #<n>, #<n>` to the ticket.
- Pick the first open, unassigned ticket in map order with no open blockers. Claim it with `gh issue edit <number> --add-assignee @me`.
- Resolve it by commenting with the answer, closing the ticket, and adding a short summary and ticket link to Decisions-so-far.
