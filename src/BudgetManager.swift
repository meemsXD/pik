// BudgetManager.swift - менеджер расходов, лимитов и аналитики

import Foundation

// Ссылочный класс для хранения общего состояния бюджета
final class BudgetManager {
    private var store = LedgerStore<Expense>()
    private var limits: [Category: Double] = [:]
    private var seqId: Int = 1

    // Задание месячного лимита для категории
    func setLimit(for category: Category, amount: Double) throws {
        guard amount > 0 else {
            throw LedgerError.invalidLimit(amount)
        }
        limits[category] = amount
    }

    // Добавление нового расхода с проверкой через throws
    @discardableResult
    func addExpense(
        category: Category,
        note: String,
        amount: Double,
        method: PaymentMethod = .cash
    ) throws -> Expense {
        let item = try Expense(
            recordId: seqId,
            category: category,
            note: note,
            amount: amount,
            method: method
        )
        try store.append(item)
        seqId += 1
        return item
    }

    // Удаление расхода по id
    @discardableResult
    func removeExpense(id: Int) throws -> Expense {
        return try store.delete(id: id)
    }

    // Поиск расхода через subscript хранилища
    func findExpense(id: Int) -> Expense? {
        return store[id]
    }

    // Проверка остатка по лимиту категории через Result вместо throws
    func remainingBudget(for category: Category) -> Result<Double, LedgerError> {
        guard let limit = limits[category] else {
            return .failure(.limitNotSet(category))
        }
        let spent = store.select { $0.category == category }.totalAmount()
        return .success(limit - spent)
    }

    // Общая сумма всех расходов (метод из расширения протокола Collection)
    func totalSpent() -> Double {
        return store.items.totalAmount()
    }

    // Средний чек (nil, если операций еще нет)
    func averageCheck() -> Double? {
        return store.items.averageAmount()
    }

    // Сумма безналичных операций
    func cashlessTotal() -> Double {
        return store.select { $0.method.isCashless }.totalAmount()
    }

    // Топ-N самых крупных трат по убыванию суммы
    func topExpenses(limit: Int) -> [Expense] {
        return Array(store.items.sorted { $0.amount > $1.amount }.prefix(limit))
    }

    // Группировка расходов по категориям с учетом заданных лимитов
    func categorySummary() -> [CategoryStats] {
        let grouped = Dictionary(grouping: store.items, by: { $0.category })
        return grouped.keys.sorted().map { cat in
            let list = grouped[cat] ?? []
            return CategoryStats(
                category: cat,
                operationsCount: list.count,
                spent: list.totalAmount(),
                limit: limits[cat]
            )
        }
    }
}
