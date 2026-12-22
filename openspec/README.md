# DropLater specifications

DropLater lets someone collect files from several windows, then drag or share them together. The original files stay where they are.

## Where to start

1. Check the [roadmap](roadmap.md) for the milestone and its exit conditions. Leave later milestones deferred until the foundation passes.
2. Read the relevant requirements and the [foundation proposal](changes/validate-native-foundation/proposal.md). The [design](changes/validate-native-foundation/design.md) explains the adapters and native test procedure.
3. Resume the earliest unfinished [task](changes/validate-native-foundation/tasks.md) available on this host, prioritizing macOS.

## Current contracts

| Capability | What it covers |
| --- | --- |
| [Shelf](specs/shelf/spec.md) | File identity, order, ownership, selection and copy semantics |
| [Sharing](specs/sharing/spec.md) | Share scope, frozen payloads, unavailable files and cancellation |
| [macOS shelf](specs/macos-shelf/spec.md) | File chooser, stack, grid, windows, docking, colors and preferences |

These contracts describe expected behavior. Check [native results](changes/validate-native-foundation/tasks.md#native-results) for per-platform evidence. The Windows application currently has a model and CLI probe. Its desktop adapters remain open work.

## Change workflow

Use the repository's [spec-driven configuration](config.yaml). The [OpenSpec CLI](https://github.com/Fission-AI/OpenSpec/blob/main/docs/cli.md) is optional for building the apps. Run planning commands from the repository root.

```sh
openspec list --specs
openspec list
openspec status --change validate-native-foundation
openspec validate --all --strict
```

- For a new change, run `openspec new change <change-name>`. State the problem, scope and affected capabilities in `proposal.md`.
- Put requirement changes under `changes/<change-name>/specs/<capability>/spec.md` within this directory. Use an added or modified requirement with a concrete trigger and expected result. When modifying an existing requirement, preserve its heading and include all scenarios that still apply.
- Record design decisions and tradeoffs in `design.md`. Break the implementation into numbered, verifiable checkboxes in `tasks.md`. Keep each milestone runnable.
- Run the relevant [build and test commands](../README.md) and validate the changes. Update the change's `tasks.md` with verified results and reproduction steps for failures. Keep unavailable desktop tests open, even when the code compiles.
- After the change passes its acceptance criteria, archive it with `openspec archive <change-name>`, review the resulting specifications and validate again. Update active links when the change moves.

## Shared fixtures

Both test suites read [cases.tsv](../specs/fixtures/cases.tsv) in place. Each row has eight tab-separated columns. Paths are relative to [the fixture directory](../specs/fixtures/). Commas separate paths, and `-` represents an empty list except in `reselect`, where it retains the previous selection.

1. Read `case`, append `input` in order and apply `selection`.
2. Freeze the payload for `action`. The deliberately absent `missing.txt` simulates a file disappearing before handoff.
3. Apply `add` and `reselect` to the live shelf. Compare the frozen result with `payload`, the shelf with `final` and the selection with the expected selection.
4. Discarding a snapshot exercises model behavior. Verify OS copy, cancellation and draft attachments separately on a real desktop.

## Working agreements

Inspect the repository and applicable instructions before editing. Extend existing projects and preserve unrelated changes and local file exclusions. Leave credentials and private configuration alone. Keep implementation, tests, documentation and default UI text in English.

Use synthetic data and unsent drafts. Never send real user content, push changes, publish a release or enroll in a paid service without explicit authorization. A missing second platform does not prevent independent work on the available one.

### Session prompts

- **Continue locally** — Resume the earliest unfinished task for this host in the active change, run the available checks and record the evidence alongside the task.
- **Verify Windows** — Build from a clean checkout, then exercise Explorer, an unsent Outlook draft, shake during a drag and Windows Share. Fix failures and record the observed results without sending.
- **Review release readiness** — Once the roadmap permits it, audit the MVP checks, dry-run packaging and verify architecture, file ownership, selection, cancellation, cache cleanup and first launch. Report blockers without publishing.
