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
FSDB_FILE    ?= $(shell find $(TB_DIR) $(OUT_DIR) -maxdepth 1 -type f -name '*.fsdb' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n1 | cut -d' ' -f2-)

VERDI_WAVE_CMD := $(VERDI_CMD)
ifneq (,$(findstring minisoc_test_spi,$(UVM_TESTNAME)))
VERDI_WAVE_CMD := $(VERDI_SPI_CMD)
else ifneq (,$(findstring minisoc_test_mem,$(UVM_TESTNAME)))
VERDI_WAVE_CMD := $(VERDI_MEM_CMD)
else ifneq (,$(findstring minisoc_test_clk,$(UVM_TESTNAME)))
VERDI_WAVE_CMD := $(VERDI_CLK_CMD)
else ifneq (,$(findstring minisoc_test_clock,$(UVM_TESTNAME)))
VERDI_WAVE_CMD := $(VERDI_CLK_CMD)
else ifneq (,$(findstring minisoc_reset_test,$(UVM_TESTNAME)))
VERDI_WAVE_CMD := $(VERDI_RST_CMD)
else ifneq (,$(findstring reset,$(UVM_TESTNAME)))
VERDI_WAVE_CMD := $(VERDI_RST_CMD)
endif

WORKSPACE ?= $(TB_DIR)/workspace
RTL_DIR := $(TB_DIR)/../../frontend/rtl
OUT_DIR := $(WORKSPACE)/build/vcs
LOG_DIR := $(OUT_DIR)/logs
SIMV    := $(OUT_DIR)/simv
URG     ?= urg
COV_DIR := $(OUT_DIR)/coverage.vdb
COV_REPORT := $(OUT_DIR)/coverage_report
COV_TYPES ?= line+cond+fsm+tgl+branch+assert
COV_FLAGS := -cm $(COV_TYPES) -cm_dir $(COV_DIR)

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

PARAMS_PKG_FILES := \
    $(TB_DIR)/agents/clk/clk_params_pkg.sv \
    $(TB_DIR)/agents/rst/rst_params_pkg.sv \
    $(TB_DIR)/agents/mem/mem_params_pkg.sv \
    $(TB_DIR)/agents/spi/spi_params_pkg.sv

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
	-l $(LOG_DIR)/vcs_compile.log

RUN_FLAGS := \
	+UVM_TESTNAME=$(UVM_TESTNAME) \
	+ntb_random_seed=$(UVM_SEED) \
	+UVM_VERBOSITY=$(UVM_VERBOSITY) \
# 	+UVM_TR_RECORD \
# 	+UVM_LOG_RECORD \

SIM_CDS      ?= xrun
OUT_DIR_CDS  := $(WORKSPACE)/build/cadence
LOG_DIR_CDS  := $(OUT_DIR_CDS)/logs
SIMV_CDS     := $(OUT_DIR_CDS)/xrun

COMPILE_FLAGS_CDS := \
	-64bit \
	-sv \
	-elaborate \
	-ntb_opts uvm-1.2 \
	-timescale 1ps/1ps \
	-access +rwc \
	+incdir+$(TB_DIR) \
	-l $(LOG_DIR_CDS)/xrun_compile.log

RUN_FLAGS_CDS := \
	+UVM_TESTNAME=$(UVM_TESTNAME) \
	+ntb_random_seed=$(UVM_SEED) \
	+UVM_VERBOSITY=$(UVM_VERBOSITY) \
	+UVM_TR_RECORD \
	+UVM_LOG_RECORD

COV_FLAGS_CDS := $(COV_FLAGS)

.PHONY: all compile run coverage gui clean help coverage_verdi compile_cds run_cds gui_cds verdi_wf verdi_wf_easy

all: clean compile run gui

compile:
	@mkdir -p $(LOG_DIR)
	@echo "[VCS] Compiling $(UVM_TESTNAME)"
	cd $(OUT_DIR) && $(SIM) $(COMPILE_FLAGS) \
		$(DUT_FILES) \
		$(IF_FILES) \
		$(PARAMS_PKG_FILES) \
		$(PKG_FILE) \
		$(TB_TOP) \
		$(REFMOD_CPP_FILES) \
		-top top_tb -o $(SIMV)
run:
	@mkdir -p $(LOG_DIR)
	@echo "[VCS] Running $(UVM_TESTNAME)"
	cd $(OUT_DIR) && $(SIMV) $(RUN_FLAGS) -l $(LOG_DIR)/sim.log

compile_cds:
	@mkdir -p $(LOG_DIR_CDS)
	@echo "[Cadence] Compiling $(UVM_TESTNAME)"
	cd $(OUT_DIR_CDS) && $(SIM_CDS) $(COMPILE_FLAGS_CDS) $(DUT_FILES) $(IF_FILES) $(PKG_FILE) $(TB_TOP) -top top_tb -o $(SIMV_CDS)

run_cds:
	@mkdir -p $(LOG_DIR_CDS)
	@echo "[Cadence] Running $(UVM_TESTNAME)"
	cd $(OUT_DIR_CDS) && $(SIMV_CDS) $(RUN_FLAGS_CDS) -l $(LOG_DIR_CDS)/sim.log

gui: compile
	cd $(OUT_DIR) && $(SIMV) -gui $(RUN_FLAGS) -l $(LOG_DIR)/sim_gui.log

verdi_wf:
	$(VERDI) -nologo -play "$(VERDI_WAVE_CMD)" -ssf "$(FSDB_FILE)"

verdi_wf_easy:
	@test -n "$(FSDB_FILE)" && test -f "$(FSDB_FILE)" || { echo "[VERDI] No FSDB file found. Run 'make gui UVM_TESTNAME=<test>' and then 'make verdi_wf_easy'."; exit 1; }
	@echo "[VERDI] Opening FSDB: $(FSDB_FILE)"
	@echo "[VERDI] Loading layout: $(VERDI_WAVE_CMD)"
	$(VERDI) -nologo -play "$(VERDI_WAVE_CMD)" -ssf "$(FSDB_FILE)"

gui_cds: compile_cds
	cd $(OUT_DIR_CDS) && $(SIMV_CDS) -gui $(RUN_FLAGS_CDS) -l $(LOG_DIR_CDS)/sim_gui.log

coverage: COMPILE_FLAGS += $(COV_FLAGS)
coverage: RUN_FLAGS += $(COV_FLAGS)
coverage: compile
	@echo "[VCS] Running $(UVM_TESTNAME) with coverage"
	cd $(OUT_DIR) && $(SIMV) $(RUN_FLAGS) -l $(LOG_DIR)/coverage.log
	cd $(OUT_DIR) && $(URG) -dir $(COV_DIR) -report $(COV_REPORT) -format text
	@echo "[URG] Coverage report: $(COV_REPORT)"

coverage_verdi:
	@test -d "$(COV_DIR)" || { echo "[VERDI] Coverage DB not found at $(COV_DIR). Run 'make coverage UVM_TESTNAME=<test>' first."; exit 1; }
	@echo "[VERDI] Opening coverage database: $(COV_DIR)"
	cd $(OUT_DIR) && $(VERDI) -cov -covdir $(COV_DIR)

cover: coverage coverage_verdi

clean:
	rm -rf $(WORKSPACE)

help:
	@echo "Artifacts are written under $(WORKSPACE)"
	@echo "make compile                 Compile the MiniSoC UVM testbench"
	@echo "make run UVM_TESTNAME=<test> Run a selected UVM test"
	@echo "make run UVM_VERBOSITY=UVM_NONE  Hide UVM_INFO reports"
	@echo "make compile_cds             Compile the MiniSoC UVM testbench with Cadence"
	@echo "make run_cds UVM_TESTNAME=<test> Run a selected UVM test with Cadence"
	@echo "make coverage UVM_TESTNAME=<test> Run test and generate coverage report"
	@echo "make coverage_verdi          Open the generated Verdi coverage database"
	@echo "make all UVM_TESTNAME=<test> Compile and run"
	@echo "make gui UVM_TESTNAME=<test> Compile and open the GUI"
	@echo "make gui_cds UVM_TESTNAME=<test> Compile and open the Cadence GUI"
	@echo "make verdi_wf_easy            Open the latest VCS FSDB waveform"
	@echo "make verdi_wf_easy FSDB_FILE=/path/to/file.fsdb  Open an explicit waveform file"
