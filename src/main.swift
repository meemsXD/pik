// main.swift - консольный запуск учета расходов на Swift

import Foundation

func showValueCopyExample() {
    print("--- 1. Копирование структуры Expense (value type) ---")
    if let first = try? Expense(recordId: 100, category: .food, note: "Обед в столовой", amount: 320.0) {
        var second = first
        second.amount = 550.0
        print(String(format: "  Исходная запись: %.2f руб.", first.amount))
        print(String(format: "  Измененная копия: %.2f руб.", second.amount))
    }
    print()
}

func main() {
    print("Учет личных расходов и бюджета (Swift)\n")

    showValueCopyExample()

    let manager = BudgetManager()

    print("--- 2. Установка лимитов и добавление операций (throws) ---")
    do {
        try manager.setLimit(for: .food, amount: 2500.0)
        try manager.setLimit(for: .transport, amount: 1200.0)
        try manager.setLimit(for: .study, amount: 1500.0)

        try manager.addExpense(category: .food, note: "Продукты в магазине", amount: 1450.0, method: .card(last4: "4821"))
        try manager.addExpense(category: .food, note: "Кофе перед парой", amount: 240.0, method: .cash)
        try manager.addExpense(category: .transport, note: "Пополнение Тройки", amount: 900.0, method: .card(last4: "4821"))
        try manager.addExpense(category: .study, note: "Распечатка отчетов", amount: 350.0, method: .cash)
        try manager.addExpense(category: .leisure, note: "Билет в кино", amount: 650.0, method: .transfer(bank: "Т-Банк"))
        try manager.addExpense(category: .food, note: "Ужин в кафе", amount: 980.0, method: .card(last4: "4821"))

        print(String(format: "  Всего потрачено: %.2f руб.", manager.totalSpent()))

        // Проверка валидации отрицательной суммы
        try manager.addExpense(category: .other, note: "Тест ошибки", amount: -100.0)
    } catch let err as LedgerError {
        print("  Перехвачена ошибка: \(err)")
    } catch {
        print("  Неизвестная ошибка: \(error)")
    }
    print()

    print("--- 3. Проверка лимитов через Result<Double, LedgerError> ---")
    for cat in [Category.food, Category.transport, Category.study, Category.leisure] {
        switch manager.remainingBudget(for: cat) {
        case .success(let rest):
            let sign = rest >= 0 ? "остаток" : "перерасход"
            print(String(format: "  %@: %@ %.2f руб.", cat.rawValue, sign, abs(rest)))
        case .failure(let err):
            print("  \(cat.rawValue): \(err)")
        }
    }
    print()

    print("--- 4. Топ-3 самых крупных расхода ---")
    for item in manager.topExpenses(limit: 3) {
        print("  \(item.formattedRow(marker: ">"))")
    }
    print()

    print("--- 5. Сводка по категориям ---")
    for stat in manager.categorySummary() {
        print("  \(stat.formattedRow())")
    }

    let avgText = manager.averageCheck().map { String(format: "%.2f руб.", $0) } ?? "нет операций"
    print(String(format: "\n  Безналичные траты: %.2f руб.", manager.cashlessTotal()))
    print("  Средний чек: \(avgText)")
}

main()
