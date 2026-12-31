.DEFAULT_GOAL := help
SIM          ?= vcs
UVM_VERSION  ?= uvm-1.2
UVM_SEED     ?= 1
UVM_TESTNAME ?= minisoc_test_simple_all
UVM_VERBOSITY ?= UVM_NONE
VERDI        ?= verdi
TB_DIR := $(CURDIR)
VERDI_CMD_DIR := $(TB_DIR)/../cmd
VERDI_CMD     ?= $(VERDI_CMD_DIR)/verdi.cmd
VERDI_SPI_CMD := $(VERDI_CMD_DIR)/verdi_spi.cmd
VERDI_MEM_CMD := $(VERDI_CMD_DIR)/verdi_mem.cmd
VERDI_CLK_CMD := $(VERDI_CMD_DIR)/verdi_clk.cmd
VERDI_RST_CMD := $(VERDI_CMD_DIR)/verdi_rst.cmd
FSDB_FILE    ?= $(shell find $(OUT_DIR)/runs -type f -name '*.fsdb' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n1 | cut -d' ' -f2-)

WORKSPACE ?= $(TB_DIR)/workspace
RTL_DIR := $(TB_DIR)/../../frontend/rtl
OUT_DIR := $(WORKSPACE)/build/vcs
SIMV    := $(OUT_DIR)/simv
RUN_DIR = $(abspath $(OUT_DIR))/runs/$(UVM_TESTNAME)/seed_$(UVM_SEED)
URG     ?= urg
COV_DIR = $(RUN_DIR)/coverage.vdb
COV_REPORT = $(RUN_DIR)/coverage_report
COV_TYPES ?= line+cond+fsm+tgl+branch+assert
COV_FLAGS = -cm $(COV_TYPES) -cm_dir $(COV_DIR)

# Order matters: dependencies first; minisoc_top is compiled last.
DUT_FILES := \
	$(RTL_DIR)/minisoc_aes/minisoc_aes_key_exp.sv \
	$(RTL_DIR)/minisoc_aes/minisoc_aes_dp.sv \
	$(RTL_DIR)/minisoc_aes/minisoc_aes_top.sv \
	$(RTL_DIR)/minisoc_mem/minisoc_memory.sv \
	$(RTL_DIR)/minisoc_pll/minisoc_pll_mock.sv \
	$(RTL_DIR)/minisoc_spi/minisoc_spi.sv \
	$(RTL_DIR)/minisoc_top.sv

IF_FILES := \
	$(TB_DIR)/agents/clk/clk_if.sv \
	$(TB_DIR)/agents/rst/rst_if.sv \
	$(TB_DIR)/agents/mem/mem_if.sv \
	$(TB_DIR)/agents/spi/spi_if.sv

ASSERTION_FILES := \
	$(TB_DIR)/top_assertions.sv

TOP_COVERAGE_FILES := \
	$(TB_DIR)/top_cov.sv

PKG_FILE := $(TB_DIR)/top_pkg.sv
TB_TOP   := $(TB_DIR)/top_tb.sv

# AES Reference Model
REFMOD_DIR := $(TB_DIR)/refmod/cpp

CRYPTOPP_PREFIX ?= $(HOME)/cryptopp_local

REFMOD_CPP_FILES := \
	$(REFMOD_DIR)/aes_dpi_wrapper.cpp \
	$(REFMOD_DIR)/aux_aes.cpp

REFMOD_CFLAGS := \
	-std=c++11 \
	-I$(CRYPTOPP_PREFIX)/include

REFMOD_LDFLAGS := \
	-Wl,--whole-archive,$(CRYPTOPP_PREFIX)/lib/libcryptopp.a,--no-whole-archive \
	-pthread

COMPILE_FLAGS := \
	-full64 \
	-sverilog \
	-ntb_opts $(UVM_VERSION) \
	-timescale=1ps/1ps \
	-kdb \
	-debug_access+all \
	-Mdir=$(OUT_DIR)/csrc \
	+incdir+$(TB_DIR) \
	-CFLAGS "$(REFMOD_CFLAGS)" \
	-LDFLAGS "$(REFMOD_LDFLAGS)" \
	-l $(RUN_DIR)/vcs_compile.log

RUN_FLAGS := \
	+UVM_TESTNAME=$(UVM_TESTNAME) \
	+ntb_random_seed=$(UVM_SEED) \
	+UVM_VERBOSITY=$(UVM_VERBOSITY) \
# 	+UVM_TR_RECORD \
# 	+UVM_LOG_RECORD \

.PHONY: all compile run coverage gui clean help coverage_verdi verdi_wf verdi_wf_easy

all: compile
	+$(MAKE) run

compile:
	@mkdir -p "$(RUN_DIR)"
	@echo "[VCS] Compiling $(UVM_TESTNAME)"
	cd $(OUT_DIR) && $(SIM) $(COMPILE_FLAGS) \
		$(DUT_FILES) \
		$(IF_FILES) \
		$(ASSERTION_FILES) \
		$(TOP_COVERAGE_FILES) \
		$(PKG_FILE) \
		$(TB_TOP) \
		$(REFMOD_CPP_FILES) \
		-top top_tb -o $(SIMV)
run:
	@mkdir -p "$(RUN_DIR)"
	@echo "[VCS] Running $(UVM_TESTNAME)"
	cd "$(RUN_DIR)" && "$(abspath $(SIMV))" $(RUN_FLAGS) -l sim.log

gui: compile
	@mkdir -p "$(RUN_DIR)"
	cd "$(RUN_DIR)" && "$(abspath $(SIMV))" -gui $(RUN_FLAGS) -l sim_gui.log

verdi_wf:
	@mkdir -p "$(RUN_DIR)"
	cd "$(RUN_DIR)" && $(VERDI) -nologo -play "$(VERDI_WAVE_CMD)" -ssf "$(FSDB_FILE)"

verdi_wf_easy:
	@test -n "$(FSDB_FILE)" && test -f "$(FSDB_FILE)" || { echo "[VERDI] No FSDB file found. Run 'make gui UVM_TESTNAME=<test>' and then 'make verdi_wf_easy'."; exit 1; }
	@echo "[VERDI] Opening FSDB: $(FSDB_FILE)"
	@echo "[VERDI] Loading layout: $(VERDI_WAVE_CMD)"
	@mkdir -p "$(RUN_DIR)"
	cd "$(RUN_DIR)" && $(VERDI) -nologo -play "$(VERDI_WAVE_CMD)" -ssf "$(FSDB_FILE)"

coverage: COMPILE_FLAGS += $(COV_FLAGS)
coverage: RUN_FLAGS += $(COV_FLAGS)
coverage: compile
	@echo "[VCS] Running $(UVM_TESTNAME) with coverage"
	cd "$(RUN_DIR)" && "$(abspath $(SIMV))" $(RUN_FLAGS) -l coverage.log
	cd $(OUT_DIR) && $(URG) -dir "$(COV_DIR)" -report "$(COV_REPORT)" -format text
	@echo "[URG] Coverage report: $(COV_REPORT)"

coverage_verdi:
	@test -d "$(COV_DIR)" || { echo "[VERDI] Coverage DB not found at $(COV_DIR). Run 'make coverage UVM_TESTNAME=<test>' first."; exit 1; }
	@echo "[VERDI] Opening coverage database: $(COV_DIR)"
	cd "$(RUN_DIR)" && $(VERDI) -cov -covdir "$(COV_DIR)"

cover: coverage coverage_verdi

clean: 
	rm -rf -- "$(OUT_DIR)"

help:
	@echo "Artifacts are written under $(WORKSPACE)"
	@echo "Manual run artifacts: <build>/runs/<test>/seed_<N>/"
	@echo "python3 -m pip install -r requirements.txt  Install regression runner dependency"
	@echo "make compile                 Compile the MiniSoC UVM testbench"
	@echo "make run UVM_TESTNAME=<test> Run a selected UVM test"
	@echo "make run UVM_VERBOSITY=UVM_NONE  Hide UVM_INFO reports"
	@echo "make coverage UVM_TESTNAME=<test> Run test and generate coverage report"
	@echo "make coverage_verdi          Open the generated Verdi coverage database"
	@echo "make all UVM_TESTNAME=<test> Compile and run"
	@echo "make gui UVM_TESTNAME=<test> Compile and open the GUI"
	@echo "make verdi_wf_easy            Open the latest VCS FSDB waveform"
	@echo "make verdi_wf_easy FSDB_FILE=/path/to/file.fsdb  Open an explicit waveform file"
	@echo "make reg_plan                 Show the planned tests and seeds"
	@echo "make regression REG_ID=r01 SUITE=smoke  Build once and run"
	@echo "make reg_compile REG_ID=r01   Build a new instrumented campaign"
	@echo "make reg_run REG_ID=r01 UVM_TESTNAME=minisoc_test_ecb UVM_SEED=1"
	@echo "make reg_suite REG_ID=r01 SUITE=directed  Reuse the campaign build"
	@echo "make reg_retry_failed REG_ID=r01 SUITE=full  Retry failed cases"
	@echo "make reg_merge REG_ID=r01     Report coverage for eligible runs"
	@echo "Campaign reports: summary.csv and summary.json under regression/<REG_ID>/"
	@echo "make clean only removes manual builds, not campaigns"

# Regression v0.1 - VCS only. Run from verif/tb. Use a new REG_ID after edits.
REG_ID ?= pilot01
SUITE ?= smoke
TESTLIST ?= $(TB_DIR)/testlist.yaml
REG_ROOT := $(abspath $(WORKSPACE))/regression/$(REG_ID)
REG_BUILD := $(REG_ROOT)/build
REG_RUNS := $(REG_ROOT)/runs
REG_ATTEMPT ?= 1
REG_CASE := $(REG_RUNS)/$(UVM_TESTNAME)/seed_$(UVM_SEED)/attempt_$(REG_ATTEMPT)
REG_VERBOSITY ?= UVM_LOW
REG_TIMEOUT ?= 30m
REG_EXTRA_ARGS ?=

.PHONY: reg_validate reg_compile reg_run reg_plan reg_suite reg_retry_failed regression reg_merge
reg_validate:
	@printf '%s\n' '$(REG_ID)' | grep -Eq '^[A-Za-z0-9][A-Za-z0-9_-]*$$' || { echo "Invalid REG_ID"; exit 2; }

reg_plan: reg_validate
	python3 regression.py --plan --suite "$(SUITE)" --testlist "$(TESTLIST)"

reg_compile: reg_validate
	@mkdir -p "$(dir $(REG_ROOT))"
	@mkdir "$(REG_ROOT)" || { echo "Choose a fresh REG_ID or reuse reg_run/reg_suite"; exit 2; }
	@mkdir -p "$(REG_BUILD)" "$(REG_RUNS)"
	@printf '%s\n' '$(COV_TYPES)' > "$(REG_BUILD)/metrics"
	@git rev-parse HEAD > "$(REG_ROOT)/revision.txt" 2>/dev/null || echo unknown > "$(REG_ROOT)/revision.txt"
	@cp Makefile "$(REG_ROOT)/Makefile.snapshot"
	@cp "$(TESTLIST)" "$(REG_ROOT)/testlist.yaml"
	@cp regression.py "$(REG_ROOT)/regression.py"
	+$(MAKE) --no-print-directory compile OUT_DIR="$(REG_BUILD)" REG_INSTRUMENT=1
	@test -x "$(REG_BUILD)/simv" && test -d "$(REG_BUILD)/base.vdb"
	@touch "$(REG_BUILD)/ready"

ifeq ($(REG_INSTRUMENT),1)
COMPILE_FLAGS += -cm $(COV_TYPES) -cm_dir $(OUT_DIR)/base.vdb
endif

reg_run: reg_validate
	@set -eu; \
	printf '%s\n' '$(UVM_TESTNAME)' | grep -Eq '^minisoc_[A-Za-z0-9_]+$$'; \
	printf '%s\n' '$(UVM_SEED)' | grep -Eq '^[1-9][0-9]*$$'; \
	printf '%s\n' '$(REG_ATTEMPT)' | grep -Eq '^[1-9][0-9]*$$'; \
	test -f "$(REG_BUILD)/ready" || { echo "Run reg_compile first"; exit 2; }; \
	test "$$(cat "$(REG_BUILD)/metrics")" = "$(COV_TYPES)" || { echo "Coverage metrics changed"; exit 2; }; \
	mkdir -p "$(dir $(REG_CASE))"; \
	mkdir "$(REG_CASE)" || { echo "Run exists. Choose a new attempt."; exit 2; }; \
	cd "$(REG_CASE)"; \
	cp -R "$(REG_BUILD)/base.vdb" coverage.vdb; \
	set -- "$(REG_BUILD)/simv" +UVM_TESTNAME=$(UVM_TESTNAME) +ntb_random_seed=$(UVM_SEED) \
	  +UVM_VERBOSITY=$(REG_VERBOSITY) -cm $(COV_TYPES) -cm_dir "$(REG_CASE)/coverage.vdb" \
	  -cm_name $(UVM_TESTNAME)_s$(UVM_SEED)_a$(REG_ATTEMPT) -l sim.log $(REG_EXTRA_ARGS); \
	printf '%s\n' "$$@" > arguments.txt; \
	rc=0; timeout -k 30s "$(REG_TIMEOUT)" "$$@" > console.log 2>&1 || rc=$$?; \
	echo "$$rc" > exit_code; \
	status=REVIEW; \
	if [ "$$rc" = 124 ] || [ "$$rc" = 137 ] || grep -Eq 'UVM_FATAL .*\[(AES_TIMEOUT|PH_TIMEOUT)\]' console.log; then status=TIMEOUT; \
	elif [ "$$rc" != 0 ] || grep -Eq 'UVM_(ERROR|FATAL)[[:space:]]*:[[:space:]]*[1-9]|\[ASSERT\]|^Error-\[|^Fatal-' console.log; then status=FAIL; \
	elif ! grep -Eq 'UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$$' console.log || \
	     ! grep -Eq 'UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$$' console.log; then status=INCONCLUSIVE; \
	fi; \
	echo "$$status" > status.txt; echo "$(UVM_TESTNAME) seed=$(UVM_SEED) $$status"; \
	test "$$status" = REVIEW

reg_suite: reg_validate
	python3 regression.py --suite "$(SUITE)" --reg-id "$(REG_ID)" \
		--testlist "$(TESTLIST)" --workspace "$(WORKSPACE)" --reuse-build

reg_retry_failed: reg_validate
	python3 regression.py --suite "$(SUITE)" --reg-id "$(REG_ID)" \
		--testlist "$(TESTLIST)" --workspace "$(WORKSPACE)" \
		--reuse-build --rerun-failed

regression: reg_validate
	python3 regression.py --suite "$(SUITE)" --reg-id "$(REG_ID)" \
		--testlist "$(TESTLIST)" --workspace "$(WORKSPACE)"

# REVIEW means clean basic checks only. This is a preliminary report.
# For a reviewed report, create approved.flag only in verified case folders.
MERGE_MODE ?= review
reg_merge: reg_validate
	@set -eu; test "$(MERGE_MODE)" = review || test "$(MERGE_MODE)" = approved; \
	set --; for f in "$(REG_RUNS)"/*/seed_*/attempt_*/status.txt; do \
	  test -f "$$f" || continue; test "$$(cat "$$f")" = REVIEW || continue; \
	  case_dir=$${f%/*}; \
	  if test "$(MERGE_MODE)" = approved && ! test -f "$$case_dir/approved.flag"; then continue; fi; \
	  test -d "$$case_dir/coverage.vdb" || exit 2; set -- "$$@" "$$case_dir/coverage.vdb"; \
	done; \
	test "$$#" -gt 0 || { echo "No eligible databases"; exit 2; }; \
	cd "$(REG_ROOT)"; printf '%s\n' "$$@" > inputs_$(MERGE_MODE).txt; \
	$(URG) -dir "$$@" -dbname merged_$(MERGE_MODE).vdb -report report_$(MERGE_MODE) -format both
