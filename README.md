<h1 align="center">
  <picture>
    <source media="(max-width: 700px)" srcset="docs/Cover-mobile.svg" />
    <img src="docs/Cover.svg" width="100%" alt="FinAI — Personal finance for iOS" />
  </picture>
</h1>

A local-first personal finance app for iOS for importing transactions, understanding spending and planning savings.

This README describes FinAI **0.4.0**. For published source, see [GitHub Releases](https://github.com/yatimi/FinAI/releases/latest). Build and run FinAI with Xcode. There is no App Store or TestFlight distribution. See the [changelog](CHANGELOG.md) and [release process](docs/RELEASING.md).

**Device testing.** Store protection during lock and unlock, app-switcher previews with an editor open, live Foundation Models interpretation and VoiceOver remain unverified on a physical iPhone. Use the demo data to explore the app.

## Available today

- Synthetic demo data across bank, savings and credit accounts
- CSV import with column mapping, validation, editable preview and explicit confirmation
- Local text-based German Sparkasse PDF statement import with balance reconciliation and the same editable review flow
- Local merchant normalization and category suggestions, editable before import
- Saved local merchant and category rules, with explicit matching and rule management
- Exact and conservative similar-transaction duplicate hints, with match evidence and explicit skip/keep-both review
- Atomic, retry-safe import persistence
- Persistent on-device accounts and transactions using SwiftData
- Monthly income, expenses, refunds, net spending and net flow, grouped by original currency
- Current-month spending by category and saved merchant, with previous-month net spending comparisons per currency
- Possible weekly, monthly and yearly recurring expenses, with evidence counts, estimated dates and subscription hints
- Transaction search across merchant names and original descriptions, with combined date, account, category, type and currency filters
- Transaction details with original descriptions, categories, source and account information
- An explainable month-end spending and net-flow forecast using previous-month activity and detected recurring expenses, separated by currency
- Temporary current-month what-if scenarios for additional expenses/income or reductions of estimated remaining amounts
- A temporary daily budget until payday based on funds, bills and a buffer you confirm
- Repeating monthly category budgets with exact limits, net spending, remaining amounts and overspend per original currency
- Local savings goals with editable targets, deadlines and manually recorded savings; deterministic remaining amounts and monthly contribution schedules
- Personal debts in either direction, with optional due dates, dated partial repayments and exact remaining amounts in the original currency
- Saved-transaction editing from a list swipe action or transaction details, with validation, explicit saving and preserved original values
- A read-only assistant for spending, income, cash flow, recurring payments and possible subscriptions, with links to the underlying transactions
- English and Ukrainian interfaces with locale-aware money and date formatting
- Settings with saved System, Light and Dark appearance, an iOS app-language shortcut and an in-app privacy explanation

Demo data is loaded only after confirmation and only into an empty store. It includes salary, rent, groceries, transport, subscriptions, utilities, shopping, refunds and transfers across three months. No bank account or personal data is needed.

## How it works

The three tabs are **Home**, **Transactions** and **Plan**. Home links to analytics and accounts. Plan shows monthly budget limits, net spending, remaining amounts and overspend alongside manually recorded goal savings, remaining targets and deadline status. Progress bars accompany exact currency amounts. Create a budget or goal from the plus menu and open a saved item to edit it.

Open Settings from the gear button on Home. Appearance changes apply immediately and persist on this device. Choose English or Ukrainian through the app's language setting in iOS Settings; regional money, number and date formats remain separate from the interface language.

Swift code calculates every total using `Decimal`. Currencies are kept separate, transfers are excluded from spending and income, and refunds reduce net spending without becoming income. Adjustments and unknown transactions are excluded from the monthly summary. The overview describes activity, not account balances. Analytics compares the current calendar month with the full previous month using saved transactions; the current month may be incomplete. Refunds apply to their recorded month and category. Percentage changes are shown only for a positive previous net spending total.

The app preserves original amounts, currencies, descriptions and source metadata. CSV and supported PDF statements are parsed locally. Nothing is saved until the selected transactions are confirmed. Import sessions retain the source filename and record numbers; the original file is neither copied into storage nor modified.

## Architecture

```text
SwiftUI → TCA feature → dependency client → domain services / persistence
```

- **Domain:** value types and deterministic financial calculations, independent of UI and persistence frameworks
- **Features:** TCA state, actions, navigation, confirmation, loading, errors and cancellation
- **Dependencies:** an injectable client connecting features to domain services and storage
- **Infrastructure:** actor-isolated SwiftData access with explicit saves and no model contexts exposed to features

The project uses Swift 6 with strict concurrency checking, SwiftUI, The Composable Architecture 1.26.2, SwiftData, PDFKit, Swift Testing and XCTest UI tests. Package versions are checked in for reproducible resolution with Xcode 27.

## Getting started

Requirements: Xcode 27 or later and an iOS 26 or later simulator or device.

1. Open `FinAI.xcodeproj` and let Xcode resolve Swift packages.
2. Enable the package macros when Xcode prompts.
3. Select the shared **FinAI** scheme and an iOS simulator, then run.
4. Choose **Explore demo**, or use **Import transactions** to load CSV or a supported PDF statement.

For a physical device, choose your own signing team for the app and test targets. Data persists between launches. The first confirmed import replaces synthetic demo records, with a warning before confirmation. Saved transactions can be edited; deletion and manual entry are not available yet.

## Personal debts

Open **Plan → Personal debts**, or choose **Add debt** from the Plan plus menu. Record who you owe or who owes you, the original positive amount and currency, the debt date and an optional due date. Record each repayment to see the remaining amount, repayment history and active, overdue or settled status.

Repayments must be positive, use the debt’s currency and cannot exceed the remaining amount. Future debt and repayment dates are rejected; due dates may be in the future. These planning records do not create transactions or change spending, income, forecasts or account balances. Existing debts and repayments cannot be edited or deleted in this initial version.

## Correcting transactions

Swipe left on a transaction and choose **Edit transaction**, or open its details and tap **Edit transaction**. Change the merchant, date, nonnegative amount, currency, existing account, money direction, type, category or income source, then save. Cancelled edits do not change saved data; unsaved changes require a discard decision.

The app preserves the values before the first correction, along with the original description and import provenance. These original values remain available in transaction details and keep repeat imports from creating duplicates. Corrections update the list, active search results, overview, analytics and recurring-payment hints. Changing a currency corrects the record; it does not perform exchange-rate conversion. If a transaction changed while its editor was open, saving is rejected so it cannot silently overwrite the newer version.

## CSV import

1. Choose a file from Files and select an existing account or name a new one.
2. Map date, amount and description columns. Currency and transaction type are optional.
3. Choose the date format, decimal separator and money direction convention.
4. Review valid rows and validation errors, adjust merchant names, transaction types and categories, and select which rows to keep.
5. Confirm the import. Invalid rows are skipped and possible duplicates start unchecked.

Try [the synthetic sample](Examples/transactions.csv) to exercise expenses, income, transfers and refunds without personal data.

Supported files have a header row and use UTF-8 or BOM-marked UTF-16. Comma, semicolon and tab separators are detected automatically; quoted fields, escaped quotes and multiline descriptions are supported. Limits are 2 MiB, 5,000 data rows, 64 columns and 8 KiB per field.

Dates use `yyyy-MM-dd`, `dd.MM.yyyy`, `dd/MM/yyyy` or `MM/dd/yyyy` in the device time zone. Amounts use explicit dot/comma decimal formats, with optional thousands separators. Currency symbols and ambiguous or unsupported numeric precision are rejected. Amounts and combined totals must fit exact `Decimal` arithmetic.

A negative sign describes money leaving the account; it does not classify the transaction. Without a type column or an explicit default, rows remain **Unknown** and do not affect overview totals. Supported type values are `expense`, `income`, `transfer`, `refund`, `adjustment` and `unknown`. Types and categories can be adjusted in the preview.

Duplicate hints compare transactions within the file and the selected account. Exact matches use dates, trimmed original descriptions, amounts, currencies and directions. Conservative similar matches require the same exact amount, currency and direction, compatible explicit types, and dates within three calendar days. Descriptions are compared without case, accent, punctuation or whitespace differences. Changed descriptions require the same known merchant and strong token overlap; tokens containing numbers must remain identical.

Up to three matches show their original description, date, source and matching reason. Possible duplicates start unchecked. **Skip this transaction** or **Keep both transactions** changes the preview selection; nothing is merged or deleted automatically. These are review hints: distinct payments may share the matching fields. Corrections to the current preview do not recompute duplicate hints; edit the mapping and rebuild the preview to rerun detection.

Known descriptions such as `REWE MARKT`, `AMZN` and `DB VERTRIEB` receive local merchant and category suggestions. Built-in aliases match the start of the description on word boundaries, with more specific aliases taking precedence. Unknown merchants retain their original name. Built-in categories follow the explicit transaction type: income and transfers use their corresponding categories; unknown and adjustment types default to Other. Review suggestions before saving: merchants and categories are editable, and changing the type resets its category suggestion.

Save an optional merchant rule from the preview to reuse a merchant and category for the same transaction type. Rules match full descriptions by default, or an explicitly selected whole-word prefix, ignoring case, punctuation and spacing. User rules run before the built-in catalog; exact matches take priority over prefixes, then the longest prefix wins. Manage rules from **Home → Accounts → Merchant rules**. Saved rules apply when a preview is built again; current corrections and saved transactions remain unchanged.

## PDF statement import

Choose **Import transactions → Choose CSV or PDF file**, select a complete original PDF and choose the destination account. Supported documents use the German Sparkasse layout headed **Datum / Erläuterung / Betrag EUR**, with selectable text, numbered pages, opening/closing balances and a Postanschrift footer. Other layouts, scanned pages and password-protected PDFs are not supported yet.

The parser joins multiline descriptions across pages, preserves booking dates and exact EUR amounts, and verifies that opening balance plus all signed entries equals closing balance. Fee appendices are excluded to avoid importing the same fees twice; zero-value accounting entries remain reviewable adjustments. Missing pages, malformed entries and failed reconciliation block the entire preview. Statement balances validate extraction; they are not saved as account balances.

Card purchases, direct debits and bank fees are suggested as expenses using their bank operation labels. Credits and transfers remain **Unknown** until reviewed; change them to income, refund or transfer as appropriate. Unknown transactions and adjustments are excluded from monthly spending/income summaries. Merchant rules, duplicate hints, editable categories, explicit confirmation and atomic persistence work as in CSV import. Original bank descriptions are preserved; the PDF itself is not stored.

Limits: 10 MiB per PDF, 100 pages, 2 MiB of extracted text and 5,000 entries. Statement row numbers are sequential import references, not physical PDF line numbers. Unsupported formats are rejected rather than guessed.

## Transaction search

Search is local, ignores case and accents, and matches merchant names or original descriptions. Filters apply together: choose all dates, this month, last month or an inclusive custom date range, plus an account, category, transaction type and currency. Results retain their original amounts and currencies.

Search and filters stay in place when switching tabs or refreshing. Reset clears them together; a successful import also clears them so newly imported transactions are visible. Filters are not saved between app launches.

## Spending analytics

Open **Home → Analytics** and browse calendar months, or return to **This month**. Each currency has its own comparison with the previous calendar month and a daily net-spending chart. At accessibility text sizes, expandable daily totals replace the chart to keep every amount readable. Expenses add to spending; refunds reduce it on their recorded date. Current-month data may be incomplete, and missing imports can affect any month.

Tap the selected-month total, a category or a merchant to see the contributing expenses and refunds. Open a transaction to inspect or correct it. These drilldowns preserve the search and filters on the Transactions tab. Calculations use exact Decimal amounts; currencies are never combined or converted.

## Financial assistant

Open **Home → Assistant** to explore this month, last month or the previous three full calendar months. Suggested questions work without Apple Intelligence.

Choose **How much did I earn this month?**, then **And last month?** and **And cash flow?**. Income includes only transactions classified as income. Net flow adds refunds to income and subtracts expenses. Each currency has its own breakdown and transaction list. Transfers, adjustments and unknown transactions are excluded. These figures describe saved activity and cannot establish the available balance.

Income and cash flow support period changes and switching between the two measures. Comparisons, category and merchant filters, and rent exclusions apply to spending only.

Try **How much did I spend in the previous three full months?** In December this covers September 1 through November 30. Choose **Filter by merchant → REWE**, then **View transactions** for a currency. With demo data only two of those three completed months contain records. Totals reflect saved transactions and may be incomplete.

You can also return to the question field and type “And at REWE?” or “Show transactions”. With multiple currencies or a comparison, choose the total to inspect. Switching periods keeps the current filters. **Without rent…** excludes every expense and refund at the saved merchant you select, including unrelated payments there. You can remove this exclusion.

Choose **Compare with the preceding three months** from a three-month answer to see what changed by category. In December, this compares September–November with June–August. Filters apply to both ranges. Open either total to see the records behind it. If one range has no matching records for a currency, as in the demo, the assistant flags the missing history and omits the change for that currency. Percentage changes require a positive baseline.

Supported short follow-ups in English, Ukrainian and Russian work locally, as do complete category phrases such as “How much did I spend on groceries?”. Income and cash flow use supported phrases on the device. Additional spending questions use Apple’s on-device Foundation Models when available. The model receives only the question. Swift validates the scope and calculates net spending as expenses minus refunds separately in each currency.

The last successful query provides context until you clear it, the data changes or the calendar month changes. Recurring payment results and forecasts also expire when the reporting day changes. Opening the payday calculator clears the previous query. Questions and answers remain in memory until the assistant closes. Rolling windows, arbitrary date ranges, account and currency filters, multiple categories, automatic rent detection, advice and data changes are unsupported.

## Regular payments

In **Home → Assistant**, choose **What recurring payments do I have?** and then **Only possible subscriptions**. You can also ask **What subscriptions do I have?** directly. Both questions work offline and use all saved history through the time of the request. Select **View transactions** to inspect the exact charges in a series. Asking how much you spent on subscriptions instead gives a category total for the selected period, including one-off expenses and refunds.

Open **Home → Analytics → Regular payments** to inspect possible repeating expenses. Detection requires at least three positive expenses with the same saved merchant, exact amount, currency and account. All payments in that group must follow consecutive weekly, monthly or yearly dates, anchored to the first payment. Posting tolerance is one day for weekly patterns and three days for monthly/yearly patterns. Same-day duplicates and irregular groups are omitted.

A possible subscription also requires every matching expense to have the Subscriptions category. These are suggestions, not confirmed contracts. The next date is estimated from the observed pattern; if it passes without a matching saved payment, the pattern is marked as potentially ended, changed or incomplete. Changed prices and missing periods may prevent detection. No data is modified, no reminders are scheduled, and currencies are never combined.

## Budgets

Open **Plan → Budgets** to create or edit a monthly category limit in one currency. A category can have one budget per currency. Limits repeat each calendar month across all accounts; they do not move money or change saved transactions.

Spending uses expenses minus refunds recorded in the current month and category. Transfers, income, adjustments and unknown transactions are excluded. Currencies are never converted or combined. Refunds can make net spending negative and the remaining amount larger than the limit. A negative remaining amount is shown alongside the amount over budget. Budgets are stored locally; edits require explicit saving and conflicting changes are rejected.

## Month-end forecast

In **Home → Assistant**, ask **How much more might I spend this month?** or type “What payments are coming up this month?”. The offline answer shows estimated expenses from tomorrow through month end separately from the whole month’s net spending. Expected recurring charges are already included in the remaining estimate. Tap a dated payment to inspect the past charges behind its pattern. Dates and amounts can change.

A recurring charge can still appear when the previous month lacks enough history for a full forecast, for example an annual renewal. In that case the assistant shows the known pattern and marks the overall estimate as unavailable.

Open **Plan → Month-end forecast** for an end-of-day estimate of net spending and net flow, separately for each original currency. Expand **How this is calculated** to see recorded expenses, refunds and income alongside assumed remaining amounts. **Assumptions and limits** explains the method.

Ordinary expenses from the previous calendar month are averaged over its calendar days and applied from tomorrow to month end. Active detected recurring expenses are excluded from that average and scheduled by their original cadence and expected dates, preserving month-end anchors. Already posted payments are counted once; stale patterns are not scheduled. Income is assumed to reach the previous month’s recorded total, or the current recorded total if higher. On the final day, only recorded amounts remain. Refunds are included only when recorded; transfers, adjustments, unknown entries and transactions dated after today are excluded.

The estimate requires expense or income history for that currency in the preceding month. Missing history produces an unavailable forecast rather than a zero estimate. Complete imports, stable habits and unchanged income are assumptions, not verified facts. Irregular income, missing payments and changed prices can make the result inaccurate. This is not an account balance, available money or an affordability assessment. Forecasting does not change saved records or use AI. Estimated ordinary expenses round once to the currency’s standard precision; recorded amounts retain their original precision.

## What-if scenarios

In **Home → Assistant**, try “What if rent increases by 200 EUR?” to see the effect of one additional expense on this month’s forecast. You can also ask “What if my income increases by 100 EUR?”, “What if my expenses decrease by 50 EUR?” or “What if my salary decreases by 100 EUR?”. Supported phrases work offline in English, Ukrainian and Russian. Use a positive amount without grouping separators, your regional decimal separator and an explicit currency code or €.

Open **What if?** from an assistant forecast to enter your own change. Both routes use the same editable calculator as Plan. A rent increase affects only the current scenario. It does not update a recurring payment or project future months. Closing the assistant’s calculator discards the scenario.

Open **Plan → Month-end forecast → What if?**. Choose one change, its original currency and a positive amount, then tap **Calculate scenario**. Compare baseline and scenario net spending and net flow, alongside the exact change in projected net flow.

A scenario applies one unrecorded change to this month’s forecast. Additional expenses or income increase the corresponding forecast total. Reductions can affect only estimated remaining expenses or assumed remaining income; they cannot erase recorded transactions. Each calculation starts from the baseline, so repeated calculations do not accumulate changes. Refunds retain their recorded treatment and currencies stay separate. A currency needs an available baseline forecast.

Scenarios are temporary: they never change transactions, budgets, goals or account balances. Reset clears the draft and result; closing the forecast discards them. Editing the input clears the old result. When the baseline changes, the result is cleared for recalculation. If its currency is no longer available, the draft amount is also cleared. This is a current-month comparison with the forecast’s existing assumptions; it does not assess affordability or predict goal completion.

## Budget until payday

Ask **“How much can I spend until payday?”** or choose the matching suggestion. Check the date (initially tomorrow), enter a currency code and the funds available now, then confirm unpaid bills due before payday and a safety buffer. The calculator uses only those inputs. Include each bill once, even if it also appears in the forecast.

For example, €300 available with €80 in bills and a €20 buffer leaves €200. With six days to cover, including today and excluding payday, that gives €33.33 per day rounded down. If the set-aside exceeds available funds, the result shows a shortfall. Closing the calculator discards the plan.

## Savings goals

Open **Plan → Savings goals** to create or edit a goal with a name, target amount, original currency, deadline and manually recorded savings. Saving a goal does not move money or change transactions or account balances. Each goal is calculated separately; currencies are never combined.

The remaining target is divided over calendar months including the current month and deadline month. Monthly contributions round upward to the currency's standard precision. A deadline today allows one contribution; a passed deadline with an outstanding target is marked overdue. Savings at or above the target mark the goal completed. This is a contribution schedule, not an assessment of affordability or a forecast of investment returns. Goals are stored locally and drafts require explicit saving.

## Tests

For fast feedback on financial logic, run `swift test` from the repository root on macOS 26 or later with Xcode 27. The local package builds the same domain sources and tests without launching a simulator.

Use **Product → Test** in Xcode, or select an installed simulator from `xcrun simctl list devices available` and run:

```sh
xcodebuild test \
  -project FinAI.xcodeproj \
  -scheme FinAI \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' \
  -skipMacroValidation \
  -onlyUsePackageVersionsFromResolvedFile \
  CODE_SIGNING_ALLOWED=NO
```

What-if tests cover exact changes, currency boundaries, recorded-amount floors, refunds, invalid input, overflow, independent recalculation, reset and stale-result invalidation. UI journeys exercise scenario calculation, reduction validation, reset, unchanged recorded transactions and accessibility text.

Forecast tests cover recurring-payment double counting, weekly/monthly/yearly dates, month-end anchors, separate accounts and currencies, missing history, future records, refunds, income assumptions, month/year/leap-year boundaries, daylight saving, rounding, overflow and refreshed data. UI journeys cover empty history, calculation details and accessibility text.

Budget tests cover category and currency boundaries, month boundaries, exact amounts, refunds, duplicate limits, migration from schema version 5, reopening storage, cancellation, stale edits, save failures and refreshed transactions. The budget UI journey creates, edits and reopens a budget and rejects a duplicate.

Goal tests cover exact localized input, currency precision, deadline and year boundaries, completion, migration from schema version 4, reopening storage, cancellation, stale edits and save failures. The goals UI journey creates, edits and reopens a saved goal.

Tests cover decimal arithmetic and validation, currency separation, transfers and refunds, date boundaries, demo integrity, persistence and repeated seeding, feature loading/error/cancellation flows, CSV parsing and locale validation, import confirmation, duplicate hints, migration and retry-safe persistence. Analytics tests cover category and merchant totals, month boundaries, refund-only periods, currencies missing from one month, percentage baselines and arithmetic overflow. Recurring-payment tests cover cadence, month ends, posting tolerance, daylight saving, stale patterns, ambiguous history and account/currency separation. Duplicate tests cover normalization, nearby dates, numeric references, semantic/account/currency boundaries, bounded match evidence and cancellation. UI journeys cover the demo, import preview/confirmation, explicit duplicate review, transaction search, analytics and regular payments. UI tests use an isolated in-memory store and a fixed reference date/calendar.

Run relevant checks locally before opening a pull request. Before a release, run `swift test`, the full simulator suite with `xcodebuild test` and a Release build.

GitHub Actions runs only on request. In **Actions → iOS CI → Run workflow**, select a branch. The workflow runs domain tests and simulator tests on a Mac. Clear **Include the full UI regression suite** to skip UI tests.

## Privacy

The app stores data locally, with no account, bank connection, remote AI service, analytics SDK or custom backend. SwiftData CloudKit integration is disabled. Free-text questions use the on-device language model; financial records are not supplied to it. Future remote processing will require explicit consent and a defined privacy boundary. The local database directory, database and SQLite journal files use iOS Complete Data Protection. The app applies and checks file protection when opening the store and before creating persistence contexts. Device locking and encryption behavior must be verified on a physical device; simulator runs verify data preservation and UI lifecycle behavior, while file-protection attributes require a physical device. Protection or locked-store failures follow the existing error/retry paths without replacing saved data.

A separate privacy window covers app-owned screens and presented sheets while the scene is inactive or in the background, including app-switcher previews. It does not authenticate app access or prevent screenshots taken while the app is active. System iPhone backups remain supported and can include financial data, depending on the user’s backup settings.

## Planned

1. Broader assistant tools and richer contextual follow-ups
2. Longer-term planning and richer goal tracking
3. Broader statement, document and receipt import
4. Investigation of connected banking

These capabilities are not yet implemented.
