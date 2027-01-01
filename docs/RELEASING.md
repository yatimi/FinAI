# Releases

FinAI uses `main` for released source and `develop` for integration. Feature and maintenance pull requests target `develop`. Releases are reviewed pull requests from `develop` to `main`.

## Versioning

- `0.x.0`: a coherent, tested set of capabilities during early development.
- `0.x.y`: corrections to an existing release.
- `1.0.0`: a release ready for dependable everyday use, after privacy, persistence, migration and usability validation.
- Xcode `MARKETING_VERSION` matches the release version. Git tags add a `v` prefix, such as `v0.1.0`.
- `CURRENT_PROJECT_VERSION` is a separate integer build number. Start at 1 and increase it for every distributed app build; do not reset it when changing the release version.
- GitHub source releases do not imply App Store or TestFlight availability.

## Planned scope

These are provisional capability targets, not delivery dates. Split or adjust scope when validation warrants it.

| Version | Target |
| --- | --- |
| 0.1.0 | Local foundation, demo, CSV import, merchant suggestions, search and basic analytics |
| 0.2.0 | Recurring payments and subscriptions, improved import and duplicate review |
| 0.3.0 | Spending assistant, initial goals/budgets/forecast/what-if/debts, and text-based Sparkasse PDF import |
| 0.4.0 | Three-month comparisons, income and cash flow, recurring and upcoming payments, what-if questions and a budget until payday |
| 0.5.0 | Document, screenshot and receipt import |
| 1.0.0 | Validated everyday-use experience |

The initial text-based Sparkasse PDF format is implemented. Additional banks, scanned documents and receipt extraction remain separate future scopes. Connected banking requires a separate investigation before release scope is committed.

## Physical device validation

The 0.3.0 source release defers physical iPhone verification. The release notes record this exception. Before distributing an app build, use synthetic data on an iPhone with a passcode and verify the following.

- Run `StoreFileProtectionTests` and confirm the physical-device test runs. Check that the store and SQLite sidecars use Complete Data Protection. Verify protected files are inaccessible while locked and that data remains intact after unlocking.
- Open a transaction editor, change a field and enter the app switcher. Confirm the preview hides the editor and financial data. Return to the app and confirm the unsaved edit remains.
- With Foundation Models available, ask a free-text question about spending at a saved merchant last month. Compare the answer and transaction list with the same filters. Check that an unsupported period such as spring is rejected.
- Use VoiceOver to navigate a transaction, its amount and currency, a spending chart and a budget summary. Check the date range and currency in an assistant answer, then enter a payday budget and verify that VoiceOver reads the daily amount or shortfall.

Record the device model, iOS version, tested revision and results without personal data or device identifiers.

## Release checklist

1. Finish the selected scope in `develop`; defer unfinished capabilities explicitly.
2. Prepare version metadata and `CHANGELOG.md` on a focused working branch and merge its reviewed pull request into `develop` after local checks pass.
3. Run `swift test` and the complete local simulator suite on the candidate. Record the commit SHA, simulator destination, both bundle counts and any skips in the release PR. Repeat if the tested files change. A manual **iOS CI** run is optional. Confirm a generic iOS Release build. Check persistence/migration implications and ensure sensitive or personal data is absent.
4. Open `develop` → `main`, review the final diff and verify that the recorded local results match the candidate. Use a merge commit for this release PR to preserve shared ancestry between the long-lived branches.
5. Confirm the merged `main` tree matches the tested candidate. If it differs, repeat local validation before tagging. Then create an annotated `vX.Y.Z` tag at that exact commit and publish GitHub release notes describing only implemented capabilities and known limitations.
6. Synchronize the release merge back into `develop` through a pull request so both branches share the released history. Close the release milestone.

Never move a published release tag or force-push a protected branch. Critical fixes start from the released `main`, pass through a reviewed pull request and patch release, and are propagated back to `develop`.
