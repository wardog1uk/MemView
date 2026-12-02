JAVA ?= java
KICKASS := kickass/KickAss.jar

SRC_DIR := src
BUILD_DIR := build
MAIN := $(SRC_DIR)/main.asm
SOURCES := $(wildcard $(SRC_DIR)/*.asm)

TARGETS := $(BUILD_DIR)/memview.prg $(BUILD_DIR)/mv49152.prg

.PHONY: all clean

all: $(TARGETS)

$(BUILD_DIR)/memview.prg: $(SOURCES) | $(BUILD_DIR)
	$(JAVA) -jar $(KICKASS) $(MAIN) -o $@

$(BUILD_DIR)/mv49152.prg: $(SOURCES) | $(BUILD_DIR)
	$(JAVA) -jar $(KICKASS) $(MAIN) -o $@ -define C000

$(BUILD_DIR):
	mkdir -p $@

clean:
	rm -rf $(BUILD_DIR)
