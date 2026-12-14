// Expense.swift - категории, способы оплаты, ошибки и структуры данных

import Foundation

// Категории расходов с поддержкой обхода всех значений (CaseIterable)
enum Category: String, CaseIterable, Comparable {
    case food = "Еда"
    case transport = "Транспорт"
    case study = "Учеба"
    case leisure = "Досуг"
    case other = "Прочее"

    static func < (lhs: Category, rhs: Category) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}

// Способ оплаты: enum с ассоциативными значениями
enum PaymentMethod: Equatable, CustomStringConvertible {
    case cash
    case card(last4: String)
    case transfer(bank: String)

    var description: String {
        switch self {
        case .cash:
            return "Наличные"
        case .card(let last4):
            return "Карта *\(last4)"
        case .transfer(let bank):
            return "Перевод (\(bank))"
        }
    }

    var isCashless: Bool {
        if case .cash = self {
            return false
        }
        return true
    }
}

// Ошибки, возникающие при работе с расходами и лимитами
enum LedgerError: Error, Equatable, CustomStringConvertible {
    case emptyNote
    case nonPositiveAmount(Double)
    case invalidLimit(Double)
    case duplicateRecord(Int)
    case recordNotFound(Int)
    case limitNotSet(Category)

    var description: String {
        switch self {
        case .emptyNote:
            return "Описание операции не может быть пустым."
        case .nonPositiveAmount(let value):
            return "Сумма должна быть больше нуля (передано: \(value))."
        case .invalidLimit(let value):
            return "Лимит категории должен быть больше нуля (передано: \(value))."
        case .duplicateRecord(let id):
            return "Операция с id #\(id) уже существует."
        case .recordNotFound(let id):
            return "Операция с id #\(id) не найдена."
        case .limitNotSet(let cat):
            return "Для категории «\(cat.rawValue)» лимит не задан."
        }
    }
}

// Структура одной операции расхода (тип-значение, передается копированием)
struct Expense: Recordable, AmountBearing, Printable, Equatable {
    let recordId: Int
    let category: Category
    let note: String
    var amount: Double
    let method: PaymentMethod

    // Проверка корректности суммы и описания при создании
    init(
        recordId: Int,
        category: Category,
        note: String,
        amount: Double,
        method: PaymentMethod = .cash
    ) throws {
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanNote.isEmpty else {
            throw LedgerError.emptyNote
        }
        guard amount > 0 else {
            throw LedgerError.nonPositiveAmount(amount)
        }
        self.recordId = recordId
        self.category = category
        self.note = cleanNote
        self.amount = amount
        self.method = method
    }

    var displayLine: String {
        let sumStr = String(format: "%.2f", amount)
        return "[#\(recordId)] \(category.rawValue) | \(note) | \(sumStr) руб. | \(method)"
    }
}

// Итоговая сводка по одной категории расходов
struct CategoryStats: Printable {
    let category: Category
    let operationsCount: Int
    let spent: Double
    let limit: Double?

    var displayLine: String {
        let spentStr = String(format: "%.2f", spent)
        let limitInfo = limit.map { lim in
            let diff = lim - spent
            let status = diff >= 0
                ? String(format: "остаток %.2f", diff)
                : String(format: "перерасход %.2f", -diff)
            return String(format: "лимит %.2f (%@)", lim, status)
        } ?? "лимит не задан"
        return "\(category.rawValue): \(operationsCount) оп., потрачено \(spentStr) руб., \(limitInfo)"
    }
}
