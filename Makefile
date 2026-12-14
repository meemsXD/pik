SWIFTC = swiftc
LIB_SOURCES = src/Core.swift src/Expense.swift src/BudgetManager.swift
OUT_DIR = .build

.PHONY: all build run test clean

all: build test

build:
	@mkdir -p $(OUT_DIR)
	$(SWIFTC) $(LIB_SOURCES) src/main.swift -o $(OUT_DIR)/expense_ledger

run: build
	./$(OUT_DIR)/expense_ledger

test:
	@mkdir -p $(OUT_DIR)
	$(SWIFTC) $(LIB_SOURCES) tests/LedgerTests.swift -o $(OUT_DIR)/ledger_tests
	./$(OUT_DIR)/ledger_tests

clean:
	rm -rf $(OUT_DIR)
