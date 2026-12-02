JAVA ?= java
KICKASS := kickass/KickAss.jar
VICE ?= x64sc
VICE_FLAGS ?=

SRC_DIR := src
BUILD_DIR := build
MAIN := $(SRC_DIR)/main.asm
SOURCES := $(wildcard $(SRC_DIR)/*.asm)

TARGETS := $(BUILD_DIR)/memview.prg $(BUILD_DIR)/mv49152.prg

.PHONY: all clean run run-c000

all: $(TARGETS)

$(BUILD_DIR)/memview.prg: $(SOURCES) | $(BUILD_DIR)
	$(JAVA) -jar $(KICKASS) $(MAIN) -o $@

$(BUILD_DIR)/mv49152.prg: $(SOURCES) | $(BUILD_DIR)
	$(JAVA) -jar $(KICKASS) $(MAIN) -o $@ -define C000

$(BUILD_DIR):
	mkdir -p $@

run: $(BUILD_DIR)/memview.prg
	$(VICE) $(VICE_FLAGS) -autostart $<

run-c000: $(BUILD_DIR)/mv49152.prg
	$(VICE) $(VICE_FLAGS) -autostartprgmode 1 -autoload $< -keybuf "sys 49152\n"

clean:
	rm -rf $(BUILD_DIR)
