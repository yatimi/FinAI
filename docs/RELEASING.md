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
| 0.4.0 | Broader assistant queries and richer planning, subject to a separately agreed scope |
| 0.5.0 | Document, screenshot and receipt import |
| 1.0.0 | Validated everyday-use experience |

The initial text-based Sparkasse PDF format is implemented. Additional banks, scanned documents and receipt extraction remain separate future scopes. Connected banking requires a separate investigation before release scope is committed.

Before publishing 0.3.0, verify store protection through physical-device lock/unlock, inspect app-switcher previews with a presented editor, and exercise free-text interpretation on a device with Foundation Models ready. Simulator results alone do not establish these behaviors. Keep the release PR in draft until these checks are recorded and the full simulator regression suite passes. Replace the changelog's Unreleased marker and update the README's latest-release statement as part of final release preparation.

## Release checklist

1. Finish the selected scope in `develop`; defer unfinished capabilities explicitly.
2. Prepare version metadata and `CHANGELOG.md` on a focused working branch and merge its reviewed pull request into `develop` after CI passes.
3. Run **iOS CI** manually on the candidate commit with **Include the full UI regression suite** enabled. Record the commit SHA, run link and both passing bundle counts in the release PR. Repeat after any candidate change. Confirm a generic iOS Release build. Check persistence/migration implications and ensure sensitive or personal data is absent.
4. Open `develop` → `main`, check the final diff and wait for required CI. Use a merge commit for this release PR to preserve shared ancestry between the long-lived branches.
5. Confirm the merged `main` build passes, then create an annotated `vX.Y.Z` tag at that exact commit and publish GitHub release notes describing only implemented capabilities and known limitations.
6. Synchronize the release merge back into `develop` through a pull request so both branches share the released history. Close the release milestone.

Never move a published release tag or force-push a protected branch. Critical fixes start from the released `main`, pass through a reviewed pull request and patch release, and are propagated back to `develop`.
