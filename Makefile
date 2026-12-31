# Native EwokOS toolchain: GNU make + binutils + GCC (gcc/g++).
#
# Unlike ordinary projects this is an autotools cross-build driven by the
# scripts under build/ (configure-*.sh); stamp files below keep the expensive
# configure steps from re-running on incremental builds.  `all` builds the
# toolchain and stages it plus the SDK headers/libs into the machine's SDK
# rootfs ($(TARGET_DIR)) via stage-guest.sh, so the machine's `final` target
# ships it like any other project.  The in-guest self-host test workspace is
# staged too (STAGE_WORKSPACE=0 installs only the toolchain + SDK).
#
# After an SDK ABI refresh (libc/libgloss change) run `make relink` to force
# the toolchain binaries to relink against the new archives, then re-stage.
# EwokOS source root: pass ewokos=/abs/path (command line or environment) to
# build against a checkout elsewhere; the default is the parent of this
# submodule, derived from this Makefile's own location -- same idiom as
# projects/make.inc.  ':=' captures $(lastword $(MAKEFILE_LIST)) at parse
# time, before any include below re-expands it.
ifeq ($(ewokos),)
export ewokos := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)
endif
# Normalize a caller-supplied relative ewokos= too: sub-makes and scripts run
# with different cwds, so the root must be absolute.  'override' so a
# command-line ewokos= is normalized as well.
override ewokos := $(abspath $(ewokos))
export ewokos

SYS_DIR = $(ewokos)/system
ifeq ($(ARCH),)
ARCH=aarch64
endif
ifeq ($(HW),)
HW=virt
endif
include $(SYS_DIR)/platform/$(ARCH)/make.rule

BUILD_DIR = $(SYS_DIR)/build_$(ARCH)/$(HW)
TARGET_DIR = $(BUILD_DIR)/rootfs
B = build/$(ARCH)
PORT = port/ewokos
export ARCH HW
# Cross-compile cache presets (e.g. ac_cv_c_bigendian=no) for every autoconf
# configure, including the sub-configures GCC's Makefile launches at build
# time -- those do not inherit the configure script's environment.
export CONFIG_SITE := $(CURDIR)/$(PORT)/config.site

# The upstream autotools Makefiles (gcc/binutils/gmp/...) need GNU make >= 4;
# macOS ships 3.81 as /usr/bin/make.  Prefer Homebrew gmake when present so a
# plain `make dev` from Apple make still builds the toolchain correctly.
GMAKE4 := $(shell command -v gmake 2>/dev/null)
ifneq ($(GMAKE4),)
MAKE := $(GMAKE4)
endif

.DEFAULT_GOAL := all

# The port is aarch64-only (configure triplets, EWOK_STL flags); skip
# gracefully on other architectures like nshdesk does.
ifneq ($(ARCH),aarch64)
all clean relink:
	@echo "[devtools] skipping: native toolchain port is aarch64-only (ARCH=$(ARCH))"
else

# --- configure/build stamps ------------------------------------------------
# The prerequisite libraries must be configured AND built in order: mpfr's
# configure needs gmp's header/lib staged in deps/, mpc needs both, and GCC's
# configure needs all three.  Each component therefore gets its own
# configure/build/deps-stamp chain instead of one shared .cfg-deps.
$(B)/.cfg-gmp: build/configure-deps.sh
	@mkdir -p $(B)
	sh build/configure-deps.sh gmp
	touch $@

$(B)/.built-gmp: $(B)/.cfg-gmp
	$(MAKE) -C $(B)/gmp
	touch $@

$(B)/.dep-gmp: $(B)/.built-gmp
	mkdir -p $(B)/deps/lib $(B)/deps/include
	cp $(B)/gmp/.libs/libgmp.a $(B)/deps/lib/
	cp $(B)/gmp/gmp.h $(B)/deps/include/
	touch $@

$(B)/.cfg-mpfr: build/configure-deps.sh $(B)/.dep-gmp
	sh build/configure-deps.sh mpfr
	touch $@

$(B)/.built-mpfr: $(B)/.cfg-mpfr
	$(MAKE) -C $(B)/mpfr
	touch $@

$(B)/.dep-mpfr: $(B)/.built-mpfr
	cp $(B)/mpfr/src/.libs/libmpfr.a $(B)/deps/lib/
	cp mpfr/upstream/src/mpfr.h $(B)/deps/include/
	touch $@

$(B)/.cfg-mpc: build/configure-deps.sh $(B)/.dep-gmp $(B)/.dep-mpfr
	sh build/configure-deps.sh mpc
	touch $@

$(B)/.built-mpc: $(B)/.cfg-mpc
	$(MAKE) -C $(B)/mpc
	touch $@

# Finish the --with-gmp/mpfr/mpc tree the GCC configure expects, plus
# libewokcompat.a (port/ewokos/compat.c: ftw/nftw and friends the SDK lacks),
# which cross-cc.sh links into every configure test program.
$(B)/.deps: $(B)/.built-mpc
	cp $(B)/mpc/src/.libs/libmpc.a $(B)/deps/lib/
	cp mpc/upstream/src/mpc.h $(B)/deps/include/
	mkdir -p $(B)/deps/obj
	$(CC) $(CFLAGS) -I$(PORT)/include -I$(BUILD_DIR)/include -c $(PORT)/compat.c -o $(B)/deps/obj/compat.o
	$(AR) rcs $(B)/deps/lib/libewokcompat.a $(B)/deps/obj/compat.o
	touch $@

$(B)/.cfg-binutils: build/configure-binutils.sh
	@mkdir -p $(B)
	sh build/configure-binutils.sh
	touch $@

$(B)/.built-binutils: $(B)/.cfg-binutils $(B)/.deps
	$(MAKE) -C $(B)/binutils MAKEINFO=true
	touch $@

# GCC configure itself probes gmp.h/libgmp, so it must wait for .deps too --
# otherwise a parallel clean build runs it before the math libs exist.
$(B)/.cfg-gcc: build/configure-gcc.sh $(B)/.deps
	sh build/configure-gcc.sh
	touch $@

$(B)/.built-gcc: $(B)/.cfg-gcc
	$(MAKE) -C $(B)/gcc all-gcc MAKEINFO=true
	$(MAKE) -C $(B)/gcc install-gcc MAKEINFO=true DESTDIR=$(CURDIR)/$(B)/gcc/stage
	touch $@

$(B)/.toolchain: $(B)/.built-binutils $(B)/.built-gcc
	sh build/relink-toolchain.sh
	touch $@

# --- install ---------------------------------------------------------------
# GNU make installs straight into the SDK rootfs via its own Makefile (which
# tracks its own objects, so this is a no-op relink when nothing changed).
.PHONY: make-port
make-port:
	$(MAKE) -C make

all: $(B)/.toolchain make-port
	ARCH=$(ARCH) HW=$(HW) sh stage-guest.sh $(TARGET_DIR)
	@echo "[devtools] toolchain staged into $(TARGET_DIR)"

# Force a relink of every toolchain binary against the refreshed SDK archives
# (objects are reused), then re-stage.  Needed after a kernel/userspace ABI
# change; a plain `all` only relinks GNU make automatically.
relink:
	sh build/relink-toolchain.sh
	ARCH=$(ARCH) HW=$(HW) sh stage-guest.sh $(TARGET_DIR)

clean:
	rm -rf $(B)/gmp $(B)/mpfr $(B)/mpc $(B)/binutils $(B)/gcc $(B)/deps
	rm -f $(B)/.cfg-* $(B)/.built-* $(B)/.dep-* $(B)/.deps $(B)/.toolchain
	$(MAKE) -C make clean
	rm -rf $(TARGET_DIR)/libexec/gcc $(TARGET_DIR)/lib/gcc
	rm -f $(TARGET_DIR)/bin/sh $(TARGET_DIR)/bin/gmake $(TARGET_DIR)/bin/make
	rm -f $(TARGET_DIR)/bin/gcc $(TARGET_DIR)/bin/g++ $(TARGET_DIR)/bin/cc1*
	rm -f $(TARGET_DIR)/bin/as $(TARGET_DIR)/bin/ld $(TARGET_DIR)/bin/ar
	rm -f $(TARGET_DIR)/bin/aarch64-none-elf-*
	rm -f $(TARGET_DIR)/lib/libstdc++.a

endif

.PHONY: all clean relink