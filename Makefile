KERN ?= ../qtt-lang/build/kern
CC ?= clang
CFLAGS ?= -std=c99 -O2 -Wall -Wextra -Wconversion -Wsign-conversion -Wstrict-prototypes -Wold-style-definition -pedantic -Werror
OBJCFLAGS ?= -fobjc-arc -O2
LDFLAGS_METAL ?= -framework Cocoa -framework QuartzCore -framework Metal -framework MetalKit

BUILD_DIR ?= build
CLI_C := $(BUILD_DIR)/fragua.c
CLI_BIN := $(BUILD_DIR)/fragua

UI_C := $(BUILD_DIR)/fragua_ui_kn.c
UI_SOKOL_OBJ := $(BUILD_DIR)/fragua_sokol.o
UI_ADAPTER_OBJ := $(BUILD_DIR)/fragua_adapter.o
UI_BIN := $(BUILD_DIR)/fragua-ui

TEST_C := $(BUILD_DIR)/fragua_test.c
TEST_BIN := $(BUILD_DIR)/fragua_test

SRC_KN := $(wildcard src/*.kn)

.PHONY: all cli ui test check fmt render-ui clean

all: cli ui

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

cli: $(CLI_BIN)

$(CLI_C): $(SRC_KN) kern.mod | $(BUILD_DIR)
	$(KERN) build src/main.kn -o $(CLI_C)

$(CLI_BIN): $(CLI_C)
	$(CC) $(CFLAGS) $(CLI_C) -lm -o $(CLI_BIN)

ui: $(UI_BIN)

$(UI_C): ui_metal/fragua_ui_entry.kn $(SRC_KN) kern.mod | $(BUILD_DIR)
	$(KERN) build ui_metal/fragua_ui_entry.kn -o $(UI_C)

$(UI_SOKOL_OBJ): ui_metal/sokol_impl.m | $(BUILD_DIR)
	$(CC) $(OBJCFLAGS) -c ui_metal/sokol_impl.m -o $(UI_SOKOL_OBJ)

$(UI_ADAPTER_OBJ): ui_metal/sokol_fragua_adapter.c $(UI_C)
	$(CC) $(CFLAGS) -I$(BUILD_DIR) -c ui_metal/sokol_fragua_adapter.c -o $(UI_ADAPTER_OBJ)

$(UI_BIN): $(UI_ADAPTER_OBJ) $(UI_SOKOL_OBJ)
	$(CC) $(UI_ADAPTER_OBJ) $(UI_SOKOL_OBJ) $(LDFLAGS_METAL) -lm -o $(UI_BIN)

test: $(TEST_BIN)
	$(TEST_BIN)

$(TEST_C): tests/fragua_test.kn $(SRC_KN) kern.mod | $(BUILD_DIR)
	$(KERN) test tests/fragua_test.kn -o $(TEST_C)

$(TEST_BIN): $(TEST_C)
	$(CC) $(CFLAGS) $(TEST_C) -lm -o $(TEST_BIN)

check:
	$(KERN) check src/main.kn
	$(KERN) check ui_metal/fragua_ui_entry.kn
	$(KERN) check tests/fragua_test.kn
	$(KERN) fmt --check src/*.kn ui_metal/*.kn tests/*.kn

fmt:
	$(KERN) fmt -w src/*.kn ui_metal/*.kn tests/*.kn

render-ui: $(CLI_BIN)
	$(CLI_BIN) render-png demo /tmp/fragua-kernite-ui.png

clean:
	rm -rf $(BUILD_DIR)
