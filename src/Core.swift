// Core.swift - базовые протоколы, расширения и обобщенное хранилище

import Foundation

// Протокол для записей с уникальным номером
protocol Recordable {
    var recordId: Int { get }
}

// Протокол для объектов, у которых есть денежная сумма
protocol AmountBearing {
    var amount: Double { get }
}

// Протокол для вывода записи в текстовом виде
protocol Printable {
    var displayLine: String { get }
}

// Значение по умолчанию для всех Printable-объектов
extension Printable {
    func formattedRow(marker: String = "*") -> String {
        return "\(marker) \(displayLine)"
    }
}

// Расширение для любой коллекции объектов с суммой: подсчет итога и среднего
extension Collection where Element: AmountBearing {
    func totalAmount() -> Double {
        return self.reduce(0.0) { $0 + $1.amount }
    }

    func averageAmount() -> Double? {
        guard !self.isEmpty else { return nil }
        return totalAmount() / Double(self.count)
    }
}

// Обобщенное хранилище на базе структуры (value type)
struct LedgerStore<Item: Recordable> {
    private var records: [Item] = []

    var items: [Item] {
        return records
    }

    var count: Int {
        return records.count
    }

    // Доступ к записи по recordId через subscript (возвращает Optional)
    subscript(id: Int) -> Item? {
        return records.first { $0.recordId == id }
    }

    // Добавление записи с проверкой на дубликат id
    mutating func append(_ item: Item) throws {
        if records.contains(where: { $0.recordId == item.recordId }) {
            throw LedgerError.duplicateRecord(item.recordId)
        }
        records.append(item)
    }

    // Удаление записи по id
    @discardableResult
    mutating func delete(id: Int) throws -> Item {
        guard let idx = records.firstIndex(where: { $0.recordId == id }) else {
            throw LedgerError.recordNotFound(id)
        }
        return records.remove(at: idx)
    }

    // Выборка по замыканию
    func select(where match: (Item) -> Bool) -> [Item] {
        return records.filter(match)
    }
}
