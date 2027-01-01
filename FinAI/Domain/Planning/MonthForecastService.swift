//
//  MonthForecastService.swift
//  FinAI
//
//  Created by Tommy on 23.10.26.
//

import Foundation

struct MonthForecastService: Sendable {
    /// An end-of-day scenario based on recorded history, never a balance or affordability estimate.
    func forecast(_ transactions: [Transaction], on date: Date, calendar: Calendar) throws -> MonthForecast {
        guard date.timeIntervalSinceReferenceDate.isFinite,
              let month = calendar.dateInterval(of: .month, for: date),
              let previous = calendar.date(byAdding: .month, value: -1, to: month.start),
              let basisStart = calendar.dateInterval(of: .month, for: previous)?.start,
              let tomorrow = calendar.dateInterval(of: .day, for: date)?.end,
              let remainingDays = calendar.dateComponents([.day], from: tomorrow, to: month.end).day,
              let basisDays = calendar.dateComponents([.day], from: basisStart, to: month.start).day,
              remainingDays >= 0, basisDays > 0 else { throw ValidationError.invalidSnapshot }
        let observed = transactions.filter { $0.date < tomorrow }
        let relevant = observed.filter { [.expense, .income, .refund].contains($0.kind) }
        let recorded = try FinanceSummaryService().summarize(relevant, from: month.start, to: tomorrow)
        let baseline = relevant.filter { $0.date >= basisStart && $0.date < month.start }
        var currencies = Set((baseline + relevant.filter { $0.date >= month.start }).map { $0.money.currency })
        let detectionDate = max(date, observed.map(\.date).max() ?? date)
        let recurring = RecurringPaymentService().detect(observed, date: detectionDate, calendar: calendar)
            .filter { !$0.isStale }
        let recurringIDs = Set(recurring.flatMap(\.transactionIDs))
        let schedule = try occurrences(recurring, from: tomorrow, before: month.end, calendar: calendar)
        let byCurrency = Dictionary(grouping: schedule) { $0.payment.money.currency }
        currencies.formUnion(byCurrency.keys)
        let results = try currencies.sorted { $0.code < $1.code }.map { currency in
            let upcoming = byCurrency[currency] ?? []
            let remainingRecurring = try upcoming.reduce(Money.zero(currency)) { try $0.adding($1.payment.money) }
            let actual = recorded.first { $0.currency == currency } ?? emptySummary(currency)
            let history = baseline.filter { $0.money.currency == currency }
            guard history.contains(where: { $0.kind == .expense || $0.kind == .income }) else {
                return MonthForecast.CurrencyForecast(recorded: actual, projection: nil,
                                                      upcoming: upcoming, recurringTotal: remainingRecurring)
            }
            let variable = try sum(history.filter { $0.kind == .expense && !recurringIDs.contains($0.id) }, currency: currency)
            let remainingVariable = try prorate(variable, days: remainingDays, basisDays: basisDays)
            let remainingExpenses = try remainingVariable.adding(remainingRecurring)
            let historicalIncome = try sum(history.filter { $0.kind == .income }, currency: currency)
            let incomeGap = try historicalIncome.subtracting(actual.income)
            let remainingIncome = try Money(amount: remainingDays == 0 ? 0 : max(0, incomeGap.amount), currency: currency)
            let expenses = try actual.expenses.adding(remainingExpenses)
            let income = try actual.income.adding(remainingIncome)
            let netSpending = try expenses.subtracting(actual.refunds)
            let projection = try MonthForecast.Projection(
                remainingExpenses: remainingExpenses,
                remainingVariableExpenses: remainingVariable, remainingRecurringExpenses: remainingRecurring,
                remainingIncome: remainingIncome, expenses: expenses, income: income,
                netSpending: netSpending, netFlow: income.subtracting(netSpending)
            )
            return MonthForecast.CurrencyForecast(recorded: actual, projection: projection,
                                                  upcoming: upcoming, recurringTotal: remainingRecurring)
        }
        return MonthForecast(month: month.start, basisMonth: basisStart,
                             throughDay: calendar.startOfDay(for: date), remainingDays: remainingDays, currencies: results)
    }

    private func occurrences(
        _ payments: [RecurringPayment], from start: Date, before end: Date, calendar: Calendar
    ) throws -> [MonthForecast.Occurrence] {
        let service = RecurringPaymentService()
        var result: [MonthForecast.Occurrence] = []
        for payment in payments {
            try Task.checkCancellation()
            var index = payment.transactionIDs.count
            let anchor = calendar.startOfDay(for: payment.firstDate)
            // Always step from the original anchor so short months cannot shift later charges.
            while true {
                guard let day = service.expectedDay(after: index, from: anchor, cadence: payment.cadence,
                                                    calendar: calendar) else { throw ValidationError.invalidSnapshot }
                guard day < end else { break }
                if day >= start { result.append(.init(payment: payment, date: day)) }
                index += 1
            }
        }
        // The detector already supplies a stable order for payments due on the same day.
        return result.sorted { $0.date < $1.date }
    }

    private func sum(_ rows: [Transaction], currency: Currency) throws -> Money {
        try rows.reduce(.zero(currency)) { try $0.adding($1.money) }
    }

    private func emptySummary(_ currency: Currency) -> CurrencySummary {
        CurrencySummary(currency: currency, income: .zero(currency), expenses: .zero(currency),
                        refunds: .zero(currency), netSpending: .zero(currency), netFlow: .zero(currency))
    }

    private func prorate(_ money: Money, days: Int, basisDays: Int) throws -> Money {
        var amount = money.amount
        var multiplier = Decimal(days)
        var product = Decimal.zero
        guard NSDecimalMultiply(&product, &amount, &multiplier, .plain) == .noError else {
            throw ValidationError.arithmeticFailure
        }
        var divisor = Decimal(basisDays)
        var quotient = Decimal.zero
        let error = NSDecimalDivide(&quotient, &product, &divisor, .plain)
        guard error == .noError || error == .lossOfPrecision else { throw ValidationError.arithmeticFailure }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .currency
        formatter.currencyCode = money.currency.code
        var rounded = Decimal.zero
        NSDecimalRound(&rounded, &quotient, formatter.maximumFractionDigits, .plain)
        return try Money(amount: rounded, currency: money.currency)
    }
}
