## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues. Before reading or publishing tickets, see `docs/agents/issue-tracker.md`.

### Triage labels

This repo uses the default triage labels. When triaging, see `docs/agents/triage-labels.md`.

### Domain docs

This repo uses single-context domain docs. Before exploring domain code, see `docs/agents/domain.md`.

## Verification

Use these commands before reporting code changes complete:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

`dart analyze` is expected to report zero issues. Treat any output as a regression to fix, not noise to classify.

For executable prototypes, additionally compile with output outside the repository, for example under the system temporary directory.
