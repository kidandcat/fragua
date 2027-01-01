KERN ?= ../qtt-lang/build/kern
CC ?= clang
CFLAGS ?= -std=c99 -O2 -Wall -Wextra -Wconversion -Wsign-conversion -Wstrict-prototypes -Wold-style-definition -pedantic -Werror

BUILD_DIR ?= build
CLI_C := $(BUILD_DIR)/fragua.c
CLI_BIN := $(BUILD_DIR)/fragua

TEST_C := $(BUILD_DIR)/fragua_test.c
TEST_BIN := $(BUILD_DIR)/fragua_test

SRC_KN := $(wildcard src/*.kn)

.PHONY: all cli test cases verify-kicad check fmt clean

all: cli

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

cli: $(CLI_BIN)

$(CLI_C): $(SRC_KN) kern.mod | $(BUILD_DIR)
	$(KERN) build src/main.kn -o $(CLI_C)

$(CLI_BIN): $(CLI_C)
	$(CC) $(CFLAGS) $(CLI_C) -lm -o $(CLI_BIN)

test: $(TEST_BIN) $(CLI_BIN)
	$(TEST_BIN)
	tests/run_cases.sh $(CLI_BIN)

# Rewrites the expected output of the command tests: read the diff before committing it.
cases: $(CLI_BIN)
	tests/run_cases.sh $(CLI_BIN) --update

$(TEST_C): tests/fragua_test.kn $(SRC_KN) kern.mod | $(BUILD_DIR)
	$(KERN) test tests/fragua_test.kn -o $(TEST_C)

$(TEST_BIN): $(TEST_C)
	$(CC) $(CFLAGS) $(TEST_C) -lm -o $(TEST_BIN)

check:
	$(KERN) check src/main.kn
	$(KERN) check tests/fragua_test.kn
	$(KERN) fmt --check src/*.kn tests/*.kn

fmt:
	$(KERN) fmt -w src/*.kn tests/*.kn

clean:
	rm -rf $(BUILD_DIR)

verify-kicad: $(CLI_BIN)
	tests/verify_kicad.sh $(CLI_BIN)
