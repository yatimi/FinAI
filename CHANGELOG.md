# Changelog

## 0.4.0 — 2027-01-01

The assistant now connects questions about past spending with short-term planning.

- Review spending over the previous three complete calendar months, narrow the answer by merchant or category, and open the matching transactions.
- Compare those months with the preceding three and see which categories contributed to the change. If either period has no matching records for a currency, FinAI omits the change for that currency.
- Switch between income and net cash flow, change the reporting period and inspect the records behind each currency total.
- Review recurring charges and possible subscriptions, including the transactions that established each pattern.
- See estimated payments through month end alongside the spending forecast. Known charges remain visible when history is insufficient for a full projection.
- Open an editable what-if scenario from a question or forecast to see how one change affects this month’s spending and net cash flow.
- Calculate a daily budget from today through the day before payday. Confirm the date, currency, available funds, unpaid bills and reserve. A shortfall replaces the daily amount when funds are insufficient.

### Scope and limitations

Results depend on saved history. Currencies stay separate. A forecast cannot establish the available balance. The payday calculator uses only the amounts entered in the form. Closing either calculator discards the scenario without changing saved records.

Physical iPhone checks remain outstanding for file protection during lock and unlock, app-switcher privacy, live Foundation Models interpretation and VoiceOver.

## 0.3.0 — 2026-12-28

Local spending assistance, planning and a first supported PDF statement format.

- Ask about this or last month's spending, compare months, and narrow answers to a category or saved merchant. Follow up with a month change or explicitly exclude a merchant for rent; inspect the transactions behind each answer.
- Use suggested questions without Apple Intelligence, with optional on-device Foundation Models interpretation of supported free-text questions. Swift validates queries and calculates all financial results.
- Create monthly category budgets and savings goals with manually recorded progress, and see their summaries in Plan.
- Inspect an explainable month-end forecast and compare one temporary what-if change without modifying saved financial records.
- Record personal debts in either direction and dated partial repayments, with exact outstanding amounts and due-date status.
- Import supported text-based German Sparkasse PDF statements locally, with balance reconciliation, duplicate review and explicit confirmation.
- Review imports in a compact layout and correct saved transactions while preserving their original values and import identity.
- Explore calendar-month charts, category and merchant breakdowns, and the contributing transactions through Home, Transactions and Plan.
- Apply iOS Complete Data Protection to the local store and SQLite sidecars, and cover inactive app screens and sheets with a privacy window. System backups remain supported.
- Choose a saved System, Light or Dark appearance, use the interface in English or Ukrainian, and review local processing, imports, backups and privacy protection in Settings.

### Scope and limitations

This is a source release for iOS 26 or later, built with Xcode 27 or later. No App Store or TestFlight distribution is included. Physical iPhone testing is outstanding for store and SQLite sidecar protection during lock and unlock, app-switcher previews with an editor open, live Foundation Models interpretation and VoiceOver.

The assistant supports a limited set of read-only spending queries, without persistent conversation history, remote processing or arbitrary date ranges. Suggested questions remain available when the on-device model is unavailable. Financial records are not supplied to the model.

Forecasts depend on imported history and stated assumptions; they are not balances or affordability assessments. What-if scenarios cover one current-month change. Goal savings are manual inputs. Debts and repayments are independent of transactions and cannot yet be corrected or deleted. Original currencies remain separate, without exchange-rate conversion.

PDF support is limited to the documented text-based Sparkasse layout. Other bank formats, scanned documents, receipts, manual transaction creation and connected banking remain future work. The privacy window does not authenticate access or prevent screenshots of an active app; system backups may include financial data.

Automatic checks on pull requests to `main` and pushes to `main` run domain tests and compile the app and both iOS test bundles. Full simulator regression runs locally before release, with an optional manual GitHub Actions run.

## 0.2.0 — 2026-10-05

Second source release, improving local import review and recurring-payment analysis.

- Inspect possible weekly, monthly and yearly recurring expenses, with payment evidence, estimated next dates, stale-pattern warnings and subscription hints.
- Review exact and conservative similar-transaction duplicate hints with matching evidence and explicit skip or keep-both choices.
- Save local merchant and category rules from import previews, and edit or delete them from Accounts.
- Preserve imported financial fields while applying user rules before built-in merchant suggestions.
- Strengthen persistence regression coverage for migration, reopening, concurrent retries, cancellation and rollback after save failures.
- Use typed localized strings and shared UI resources consistently across the app and UI tests.
- Explain currencies with no current-month expenses or refunds instead of showing empty breakdown sections.
- Restore the readable import loading message instead of displaying a localization key.

### Scope and limitations

Requires Xcode 27 or later and iOS 26 or later. This is a source release, with no App Store or TestFlight build.

Recurring payments are conservative suggestions based on at least three matching expenses. Missing periods, changed prices or irregular dates may prevent detection; suggestions are not confirmed subscriptions or account balances. Duplicate hints require user review and never merge or delete saved transactions automatically. Merchant rules apply to newly built previews and do not change saved history.

Data stays on the device. Currencies remain separate, and no exchange-rate conversion is performed. General transaction editing/deletion, manual entry, PDF/document import, AI assistance, planning and bank connections remain unimplemented.

## 0.1.0 — 2026-09-28

First source release of FinAI for iOS.

- Explore synthetic transactions across multiple accounts without connecting a bank.
- Import CSV files with column mapping, validation, editable previews and confirmation before saving.
- Review local merchant and category suggestions, with warnings for exact duplicates.
- Keep accounts and transactions on the device, preserving original amounts, currencies and descriptions.
- View monthly income, expenses, refunds and net flow, with currencies kept separate.
- Search transactions and combine date, account, category, type and currency filters.
- Explore spending by category and merchant, and compare net spending with the previous month.

### Scope and limitations

Requires Xcode 27 or later and iOS 26 or later. This release is built from source; it does not include an App Store or TestFlight build. General transaction editing/deletion, manual entry, automatic recurring-payment detection, AI assistance, planning, document extraction and bank connections are not implemented yet.

Analytics uses saved transactions. The current month can be incomplete; refunds reduce spending in their recorded month and category. No exchange-rate conversion is performed.
