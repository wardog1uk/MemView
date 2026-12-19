JAVA ?= java
KICKASS := kickass/KickAss.jar
VICE ?= x64sc
VICE_FLAGS ?=
C1541 ?= c1541
VERSION ?=
V ?= 0

SRC_DIR := src
BUILD_DIR := build
MAIN := $(SRC_DIR)/main.asm
SOURCES := $(wildcard $(SRC_DIR)/*.asm)

D64 := $(BUILD_DIR)/memview.d64

DISK_TITLE := memview$(if $(VERSION),-$(VERSION))

PRGS := $(BUILD_DIR)/memview.prg $(BUILD_DIR)/mv49152.prg
TARGETS := $(PRGS) $(D64)

.DELETE_ON_ERROR:

.PHONY: all d64 clean run run-c000 help

define COLOR_DETECT
if [ -n "$(FORCE_COLOR)" ] || { [ -z "$(NO_COLOR)" ] && [ -t 1 ]; }; then color=1; else color=0; fi
endef

define ASM_FORMAT_AWK
function hex2dec(h,   i, n, c) {
    h = tolower(h); n = 0
    for (i = 1; i <= length(h); i++) {
        c = index("0123456789abcdef", substr(h, i, 1)) - 1
        n = n * 16 + c
    }
    return n
}
function commas(n,   s) {
    s = sprintf("%d", n)
    while (s ~ /[0-9][0-9][0-9][0-9]/) sub(/[0-9][0-9][0-9](,|$$)/, ",&", s)
    return s
}
BEGIN {
    if (color) {
        rst = "\033[0m"; bold = "\033[1m"; dim = "\033[2m"
        red = "\033[31m"; grn = "\033[32m"; yel = "\033[33m"; cyn = "\033[36m"
    }
    in_map = 0; nseg = 0; nextra = 0; nerr = 0
    min_a = -1; max_a = -1; total_seg = 0; total_ms = ""
}
{
    sub(/\r$$/, "")
    if (rc != 0) {
        if ($$0 ~ /^\/\// || $$0 ~ /^Output dir:/ || $$0 ~ /^parsing$$/ || $$0 ~ /^flex pass [0-9]+$$/ || $$0 ~ /^Output pass$$/) next
        err_lines[++nerr] = $$0
        next
    }
    if ($$0 ~ /^Memory Map$$/) { in_map = 1; next }
    if (in_map) {
        if ($$0 ~ /^[-]+$$/ || $$0 ~ /^[^[:space:]].*:$$/) next
        if ($$0 ~ /^[[:space:]]*\$$[0-9a-fA-F]+-\$$[0-9a-fA-F]+[[:space:]]+/) {
            line = $$0
            sub(/^[[:space:]]*/, "", line)
            split(line, parts, /[[:space:]]+/)
            split(parts[1], addrs, "-")
            sa = addrs[1]; ea = addrs[2]
            sub(/^\$$/, "", sa); sub(/^\$$/, "", ea)
            s = hex2dec(sa); e = hex2dec(ea)
            if (e >= s) {
                name = line
                sub(/^[^[:space:]]+[[:space:]]+/, "", name)
                nseg++
                seg_range[nseg] = tolower(addrs[1] "-" addrs[2])
                seg_size[nseg] = e - s + 1
                seg_name[nseg] = name
                total_seg += seg_size[nseg]
                if (min_a < 0 || s < min_a) { min_a = s; min_hex = tolower(addrs[1]) }
                if (e > max_a) { max_a = e; max_hex = tolower(addrs[2]) }
            }
            next
        }
        if ($$0 ~ /^[[:space:]]*$$/) { in_map = 0; next }
    }
    if ($$0 ~ /^Total assemble time *=/) {
        t = $$0; sub(/^.*=[[:space:]]*/, "", t); total_ms = t; next
    }
    if ($$0 ~ /^\/\// || $$0 ~ /^Output dir:/ || $$0 ~ /^parsing$$/ || $$0 ~ /^flex pass [0-9]+$$/ || $$0 ~ /^Output pass$$/ || $$0 ~ /^Writing prg file:/ || $$0 ~ /^(Parse|PrePass|Evaluations passes) time *=/ || $$0 ~ /^C64 output\(disk,files\) *=/ || $$0 ~ /^[[:space:]]*$$/) {
        next
    }
    extra[++nextra] = $$0
}
END {
    label = target
    if (flag != "") label = target " (" flag ")"
    pad_len = 34 - length(label)
    if (pad_len < 2) pad_len = 2
    pad = sprintf("%*s", pad_len, "")
    display_label = bold target rst (flag != "" ? " " dim "(" flag ")" rst : "")

    if (rc != 0) {
        printf "\n  %s✗ ASM  %s  %s\n", bold red, rst, display_label
        while (nerr > 0 && err_lines[1] ~ /^[[:space:]]*$$/) {
            for (i = 1; i < nerr; i++) err_lines[i] = err_lines[i + 1]
            nerr--
        }
        while (nerr > 0 && err_lines[nerr] ~ /^[[:space:]]*$$/) nerr--
        for (i = 1; i <= nerr; i++) {
            branch = (i == nerr) ? "└" : "│"
            line_col = (err_lines[i] ~ /^Error:/) ? (bold red) : ""
            printf "           %s%s%s %s%s%s\n", red, branch, rst, line_col, err_lines[i], (line_col != "" ? rst : "")
        }
        printf "\n"
        exit rc
    }

    range_str = (min_a >= 0) ? (min_hex "-" max_hex) : ""
    size_str = commas(fsize) " B"
    printf "\n  %s✓%s %sASM  %s  %s%s%s%-13s%s%10s%s%9s%s\n", \
        bold grn, rst, bold cyn, rst, display_label, pad, \
        cyn, range_str, rst, size_str, dim, total_ms, rst

    total_rows = nseg + nextra
    row = 0
    for (i = 1; i <= nseg; i++) {
        row++
        branch = (row == total_rows) ? "└" : "│"
        pct_val = (total_seg > 0) ? (seg_size[i] * 100.0 / total_seg) : 0
        if (seg_size[i] > 0 && pct_val < 0.5) pct_str = "<1%"
        else pct_str = sprintf("%.0f%%", pct_val)
        printf "           %s%s%s %s%-11s%s %5s B %s%4s%s  %s\n", \
            dim, branch, rst, cyn, seg_range[i], rst, commas(seg_size[i]), \
            dim, pct_str, rst, seg_name[i]
    }
    for (i = 1; i <= nextra; i++) {
        row++
        branch = (row == total_rows) ? "└" : "│"
        col = (extra[i] ~ /[Ww]arning/) ? (bold yel) : ""
        printf "           %s%s%s %s%s%s\n", dim, branch, rst, col, extra[i], (col != "" ? rst : "")
    }
    exit 0
}
endef
export ASM_FORMAT_AWK

define D64_FORMAT_AWK
function commas(n,   s) {
    s = sprintf("%d", n)
    while (s ~ /[0-9][0-9][0-9][0-9]/) sub(/[0-9][0-9][0-9](,|$$)/, ",&", s)
    return s
}
BEGIN {
    if (color) {
        rst = "\033[0m"; bold = "\033[1m"; dim = "\033[2m"
        red = "\033[31m"; grn = "\033[32m"; mag = "\033[35m"; cyn = "\033[36m"
    }
    ndir = 0; nfiles = 0; nerr = 0; nraw = 0
}
{
    sub(/\r$$/, "")
    sub(/[[:space:]]+$$/, "")
    raw[++nraw] = $$0
    if (rc != 0) {
        if ($$0 ~ /^OPENCBM:/ || $$0 ~ /^D64 disk image recognised:/ || $$0 ~ /^Unit [0-9]+ drive [0-9]+:/ || $$0 ~ /^formatting in unit/ || $$0 ~ /^Error - (failed to create user|archdep_mkdir_recursive)/ || $$0 == "") next
        err_lines[++nerr] = $$0
        next
    }
    if ($$0 ~ /^[0-9]+[[:space:]]+".*"[[:space:]]+[0-9a-zA-Z]{2}[[:space:]]+[0-9a-zA-Z]{2}$$/) {
        dir_lines[++ndir] = $$0; dir_kind[ndir] = "hdr"; next
    }
    if ($$0 ~ /^[0-9]+[[:space:]]+".*"[[:space:]]+(prg|seq|usr|rel|del)$$/) {
        dir_lines[++ndir] = $$0; dir_kind[ndir] = "file"; nfiles++; next
    }
    if ($$0 ~ /^[0-9]+ blocks free\.$$/) {
        dir_lines[++ndir] = $$0; dir_kind[ndir] = "free"; next
    }
}
END {
    pad_len = 34 - length(target)
    if (pad_len < 2) pad_len = 2
    pad = sprintf("%*s", pad_len, "")

    if (rc != 0) {
        printf "\n  %s✗ D64  %s  %s%s%s\n", bold red, rst, bold, target, rst
        if (nerr == 0) {
            for (i = 1; i <= nraw; i++) if (raw[i] != "") err_lines[++nerr] = raw[i]
        }
        for (i = 1; i <= nerr; i++) {
            branch = (i == nerr) ? "└" : "│"
            printf "           %s%s%s %s%s%s\n", red, branch, rst, bold red, err_lines[i], rst
        }
        printf "\n"
        exit rc
    }

    file_str = sprintf("%d %s", nfiles, (nfiles == 1 ? "file" : "files"))
    size_str = commas(fsize) " B"
    printf "\n  %s✓%s %sD64  %s  %s%s%s%s%s%-13s%s%10s\n", \
        bold grn, rst, bold mag, rst, bold, target, rst, pad, \
        mag, file_str, rst, size_str

    for (i = 1; i <= ndir; i++) {
        branch = (i == ndir) ? "└" : "│"
        if (dir_kind[i] == "hdr") col = cyn
        else if (dir_kind[i] == "free") col = dim
        else col = ""
        printf "           %s%s%s %s%s%s\n", dim, branch, rst, col, dir_lines[i], (col != "" ? rst : "")
    }
    printf "\n"
    exit 0
}
endef
export D64_FORMAT_AWK

define assemble
	$(if $(filter 1,$(V)),$(JAVA) -jar $(KICKASS) $(MAIN) -o $(1) $(2),@$(COLOR_DETECT); \
	out=$$($(JAVA) -jar $(KICKASS) $(MAIN) -o $(1) $(2) 2>&1); rc=$$?; \
	fsize=0; [ $$rc -eq 0 ] && [ -f "$(1)" ] && fsize=$$(wc -c < "$(1)" | tr -d ' '); \
	printf '%s\n' "$$out" | awk -v rc="$$rc" -v color="$$color" -v target="$(1)" -v flag="$(strip $(2))" -v fsize="$$fsize" "$$ASM_FORMAT_AWK")
endef

all: $(TARGETS)

d64: $(D64)

$(BUILD_DIR)/memview.prg: $(SOURCES) | $(BUILD_DIR)
	$(call assemble,$@,)

$(BUILD_DIR)/mv49152.prg: $(SOURCES) | $(BUILD_DIR)
	$(call assemble,$@,-define C000)

$(D64): $(PRGS) | $(BUILD_DIR)
ifeq ($(V),1)
	$(C1541) -format "$(DISK_TITLE),mv" d64 $@ \
		-write $(BUILD_DIR)/memview.prg memview \
		-write $(BUILD_DIR)/mv49152.prg mv49152
else
	@$(COLOR_DETECT); \
	out=$$($(C1541) -format "$(DISK_TITLE),mv" d64 $@ \
		-write $(BUILD_DIR)/memview.prg memview \
		-write $(BUILD_DIR)/mv49152.prg mv49152 \
		-list 2>&1); rc=$$?; \
	fsize=0; [ $$rc -eq 0 ] && [ -f "$@" ] && fsize=$$(wc -c < "$@" | tr -d ' '); \
	printf '%s\n' "$$out" | awk -v rc="$$rc" -v color="$$color" -v target="$@" -v fsize="$$fsize" "$$D64_FORMAT_AWK"
endif

$(BUILD_DIR):
	@mkdir -p $@

run: $(BUILD_DIR)/memview.prg
ifeq ($(V),1)
	$(VICE) $(VICE_FLAGS) -autostart $<
else
	@$(COLOR_DETECT); \
	awk -v color="$$color" -v target="$<" 'BEGIN { if (color) { r="\033[0m"; b="\033[1m"; g="\033[32m"; c="\033[36m" } printf "\n  %s▶%s %sRUN  %s  %s%s%s\n\n", b g, r, b c, r, b, target, r }'
	@$(VICE) $(VICE_FLAGS) -autostart $<
endif

run-c000: $(BUILD_DIR)/mv49152.prg
ifeq ($(V),1)
	$(VICE) $(VICE_FLAGS) -autostartprgmode 1 -autoload $< -keybuf "sys 49152\n"
else
	@$(COLOR_DETECT); \
	awk -v color="$$color" -v target="$<" 'BEGIN { if (color) { r="\033[0m"; b="\033[1m"; d="\033[2m"; g="\033[32m"; c="\033[36m" } printf "\n  %s▶%s %sRUN  %s  %s%s%s %s(SYS 49152)%s\n\n", b g, r, b c, r, b, target, r, d, r }'
	@$(VICE) $(VICE_FLAGS) -autostartprgmode 1 -autoload $< -keybuf "sys 49152\n"
endif

clean:
ifeq ($(V),1)
	rm -rf $(BUILD_DIR)
else
	@$(COLOR_DETECT); \
	if [ -d "$(BUILD_DIR)" ]; then \
		rm -rf "$(BUILD_DIR)"; \
		awk -v color="$$color" -v dir="$(BUILD_DIR)/" 'BEGIN { if (color) { r="\033[0m"; b="\033[1m"; g="\033[32m"; y="\033[33m" } printf "\n  %s✓%s %sCLEAN%s  %s%s%s\n", b g, r, b y, r, b, dir, r }'; \
	else \
		awk -v color="$$color" -v dir="$(BUILD_DIR)/" 'BEGIN { if (color) { r="\033[0m"; b="\033[1m"; d="\033[2m"; y="\033[33m" } printf "\n  %s·%s %sCLEAN%s  %s%s%s %s(already clean)%s\n", d, r, b y, r, b, dir, r, d, r }'; \
	fi
endif

help:
	@$(COLOR_DETECT); \
	awk -v color="$$color" 'BEGIN { \
		if (color) { r="\033[0m"; b="\033[1m"; d="\033[2m"; c="\033[36m"; y="\033[33m" } \
		printf "\n  %sMemView%s %s— Commodore 64 Memory Viewer & Editor%s\n\n", b, r, d, r; \
		printf "  %sTargets%s\n", b, r; \
		printf "    %s%-16s%s %s\n", c, "make", r, "Build all PRGs and the D64 disk image (default)"; \
		printf "    %s%-16s%s %s\n", c, "make d64", r, "Build the D64 disk image and required PRGs"; \
		printf "    %s%-16s%s %s\n", c, "make run", r, "Build and launch memview.prg in VICE"; \
		printf "    %s%-16s%s %s\n", c, "make run-c000", r, "Build and launch mv49152.prg in VICE (SYS 49152)"; \
		printf "    %s%-16s%s %s\n", c, "make clean", r, "Remove build artifacts"; \
		printf "    %s%-16s%s %s\n\n", c, "make help", r, "Show this help message"; \
		printf "  %sOptions%s\n", b, r; \
		printf "    %s%-16s%s %s\n", y, "V=1", r, "Show full raw KickAssembler and c1541 output"; \
		printf "    %s%-16s%s %s\n", y, "VERSION=<ver>", r, "Append version to D64 disk title (e.g. VERSION=1.2.1)"; \
		printf "    %s%-16s%s %s\n", y, "NO_COLOR=1", r, "Disable colored output"; \
		printf "    %s%-16s%s %s\n\n", y, "FORCE_COLOR=1", r, "Force colored output even when piped"; \
	}'
