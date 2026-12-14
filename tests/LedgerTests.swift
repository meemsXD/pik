// LedgerTests.swift - модульные тесты проекта учета расходов

import Foundation

struct TestFail: Error {
    let message: String
}

func checkEqual<T: Equatable>(_ actual: T, _ expected: T, _ info: String = "") throws {
    if actual != expected {
        throw TestFail(message: "ожидалось \(expected), получено \(actual) \(info)")
    }
}

func check(_ condition: Bool, _ info: String) throws {
    if !condition {
        throw TestFail(message: info)
    }
}

@main
enum LedgerTestSuite {
    static var okCount = 0
    static var failCount = 0

    static func runCase(_ name: String, _ body: () throws -> Void) {
        do {
            try body()
            okCount += 1
            print("  [PASS] \(name)")
        } catch let err as TestFail {
            failCount += 1
            print("  [FAIL] \(name): \(err.message)")
        } catch {
            failCount += 1
            print("  [FAIL] \(name): неожиданная ошибка \(error)")
        }
    }

    static func main() {
        print("Запуск модульных тестов Swift (ДЗ Смыков В. А.)...")

        runCase("testStructValueCopy") {
            let orig = try Expense(recordId: 1, category: .food, note: "Чай", amount: 120.0)
            var copy = orig
            copy.amount = 300.0
            try checkEqual(orig.amount, 120.0)
            try checkEqual(copy.amount, 300.0)
        }

        runCase("testExpenseValidationErrors") {
            var emptyCaught = false
            do {
                _ = try Expense(recordId: 1, category: .food, note: "   ", amount: 100.0)
            } catch LedgerError.emptyNote {
                emptyCaught = true
            }
            try check(emptyCaught, "должна быть ошибка emptyNote")

            var badSumCaught = false
            do {
                _ = try Expense(recordId: 2, category: .food, note: "Обед", amount: 0.0)
            } catch LedgerError.nonPositiveAmount(0.0) {
                badSumCaught = true
            }
            try check(badSumCaught, "должна быть ошибка nonPositiveAmount")
        }

        runCase("testLedgerStoreCrudAndSubscript") {
            var store = LedgerStore<Expense>()
            let e1 = try Expense(recordId: 7, category: .study, note: "Книга", amount: 450.0)
            try store.append(e1)
            try checkEqual(store.count, 1)
            try checkEqual(store[7]?.note, "Книга")

            var dupCaught = false
            do {
                try store.append(e1)
            } catch LedgerError.duplicateRecord(7) {
                dupCaught = true
            }
            try check(dupCaught, "ожидалась ошибка duplicateRecord")

            try store.delete(id: 7)
            try checkEqual(store.count, 0)
            try check(store[7] == nil, "запись должна быть удалена")
        }

        runCase("testRemainingBudgetResult") {
            let mgr = BudgetManager()
            try mgr.setLimit(for: .food, amount: 1000.0)
            try mgr.addExpense(category: .food, note: "Обед", amount: 400.0)

            try checkEqual(mgr.remainingBudget(for: .food), .success(600.0))
            try checkEqual(mgr.remainingBudget(for: .leisure), .failure(.limitNotSet(.leisure)))
        }

        runCase("testProtocolExtensionTotalsAndAverage") {
            let mgr = BudgetManager()
            try check(mgr.averageCheck() == nil, "при пустом списке среднее равно nil")

            try mgr.addExpense(category: .food, note: "Кофе", amount: 200.0, method: .cash)
            try mgr.addExpense(category: .transport, note: "Метро", amount: 600.0, method: .card(last4: "1234"))

            try checkEqual(mgr.totalSpent(), 800.0)
            try checkEqual(mgr.averageCheck(), 400.0)
            try checkEqual(mgr.cashlessTotal(), 600.0)
        }

        runCase("testTopExpensesSorting") {
            let mgr = BudgetManager()
            try mgr.addExpense(category: .other, note: "Мелочь", amount: 100.0)
            try mgr.addExpense(category: .leisure, note: "Концерт", amount: 2500.0)
            try mgr.addExpense(category: .study, note: "Курс", amount: 900.0)

            let top2 = mgr.topExpenses(limit: 2).map { $0.note }
            try checkEqual(top2, ["Концерт", "Курс"])
        }

        runCase("testCategorySummaryAggregation") {
            let mgr = BudgetManager()
            try mgr.setLimit(for: .food, amount: 500.0)
            try mgr.addExpense(category: .food, note: "Булочка", amount: 150.0)
            try mgr.addExpense(category: .food, note: "Обед", amount: 450.0)
            try mgr.addExpense(category: .transport, note: "Автобус", amount: 70.0)

            let stats = mgr.categorySummary()
            try checkEqual(stats.count, 2)
            try checkEqual(stats[0].category, .food)
            try checkEqual(stats[0].spent, 600.0)
            try checkEqual(stats[0].limit, 500.0)
            try checkEqual(stats[1].category, .transport)
            try check(stats[1].limit == nil, "для транспорта лимит не задавался")
        }

        print("----------------------------------------------------------")
        print("Итого: пройдено \(okCount), провалено \(failCount)")
        if failCount > 0 {
            exit(1)
        }
    }
}
