# Domain docs

This is a single-context repo. Before exploring the codebase, read the root `GLOSSARY.md` and any ADRs in `docs/adr/` that touch the area you're working in.

If either is missing, proceed silently. The domain-modeling skill creates these docs when terms or decisions are settled.

Use glossary terms in issue titles, proposals, hypotheses, and test names. If a term is missing, check whether an existing term fits; otherwise note the gap for domain modeling.

If a proposal conflicts with an ADR, cite the ADR and explain why the decision may be worth revisiting.

## Dependency sources

Noctua builds on `package:nocterm`, whose sources live in the pub cache at `%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\nocterm-<version>` (`~/.pub-cache` on Linux/macOS). Read them directly when behavior is undocumented; do not guess at framework semantics.

For anchored or overlapping presentation, the load-bearing primitives are `Stack` + `Positioned` with `clipBehavior: Clip.none` (`src/components/stack.dart`, `render_stack.dart`). For interaction tests, the harness is `src/test/nocterm_tester.dart` with terminal-state inspection in `src/test/terminal_state.dart`.
