JAVA ?= java
KICKASS := kickass/KickAss.jar
VICE ?= x64sc
VICE_FLAGS ?=
C1541 ?= c1541
VERSION ?=

SRC_DIR := src
BUILD_DIR := build
MAIN := $(SRC_DIR)/main.asm
SOURCES := $(wildcard $(SRC_DIR)/*.asm)

D64 := $(BUILD_DIR)/memview.d64

DISK_TITLE := memview$(if $(VERSION),-$(VERSION))

PRGS := $(BUILD_DIR)/memview.prg $(BUILD_DIR)/mv49152.prg
TARGETS := $(PRGS) $(D64)

.PHONY: all d64 clean run run-c000

all: $(TARGETS)

d64: $(D64)

$(BUILD_DIR)/memview.prg: $(SOURCES) | $(BUILD_DIR)
	$(JAVA) -jar $(KICKASS) $(MAIN) -o $@

$(BUILD_DIR)/mv49152.prg: $(SOURCES) | $(BUILD_DIR)
	$(JAVA) -jar $(KICKASS) $(MAIN) -o $@ -define C000

$(D64): $(PRGS) | $(BUILD_DIR)
	$(C1541) -format "$(DISK_TITLE),mv" d64 $@ \
		-write $(BUILD_DIR)/memview.prg memview \
		-write $(BUILD_DIR)/mv49152.prg mv49152

$(BUILD_DIR):
	mkdir -p $@

run: $(BUILD_DIR)/memview.prg
	$(VICE) $(VICE_FLAGS) -autostart $<

run-c000: $(BUILD_DIR)/mv49152.prg
	$(VICE) $(VICE_FLAGS) -autostartprgmode 1 -autoload $< -keybuf "sys 49152\n"

clean:
	rm -rf $(BUILD_DIR)
