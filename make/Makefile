# EwokOS source root: inherited (exported) from the parent devtools make, or
# passed as ewokos=/abs/path; the default derives from this file's own
# location (devtools/make -> repo root), same idiom as projects/make.inc.
ifeq ($(ewokos),)
export ewokos := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/../..)
endif
override ewokos := $(abspath $(ewokos))
export ewokos

SYS_DIR = $(ewokos)/system
# Default ARCH/HW exactly like projects/make.inc so a bare `make` here works
# without a machine env (same idiom as projects/git).
ifeq ($(ARCH),)
ARCH=aarch64
endif
ifeq ($(HW),)
HW=virt
endif
include $(SYS_DIR)/platform/$(ARCH)/make.rule

BUILD_DIR = $(SYS_DIR)/build_$(ARCH)/$(HW)
TARGET_DIR = $(BUILD_DIR)/rootfs
UPSTREAM = upstream
PORT = port/ewokos
OBJ = $(ARCH)/obj

# GNU Make 4.4.1.  No configure: port/ewokos/config.h is the curated result of
# a cross configure against the EwokOS SDK; the source list mirrors
# Makefile.in's make_SRCS plus the two concatenation helpers from libgnu.
MAKE_VERSION = 4.4.1

LIBGCC_A := $(shell $(CC) -print-file-name=libgcc.a)

SRCS = \
	ar arscan commands default dir expand file function getopt getopt1 \
	guile hash implicit job load loadapi main misc output posixos read \
	remake remote-stub rule shuffle signame strcache variable version vpath
LIB_SRCS = concat-filename findprog-in fnmatch glob

OBJS = $(patsubst %,$(OBJ)/src/%.o,$(SRCS)) \
	$(patsubst %,$(OBJ)/lib/%.o,$(LIB_SRCS)) \
	$(OBJ)/port/compat.o

CFLAGS += -I$(PORT) -I$(BUILD_DIR)/include -I$(UPSTREAM)/src -I$(UPSTREAM)/lib \
	-DLIBDIR=\"/usr/lib\" -DLOCALEDIR=\"/usr/share/locale\" \
	-D_GNU_SOURCE -DHAVE_CONFIG_H

LDFLAGS = -L $(BUILD_DIR)/lib
TASK = $(TARGET_DIR)/bin/gmake

.DEFAULT_GOAL := all
all: $(TASK)

$(TASK): $(OBJS) $(BUILD_DIR)/lib/libewoksys.a $(BUILD_DIR)/lib/libc.a
	@mkdir -p $(TARGET_DIR)/bin
	$(LD) -Ttext=100 --allow-multiple-definition $(OBJS) -o $(TASK) $(LDFLAGS) $(EWOK_LIBC) $(LIBGCC_A)
	chmod 755 $(TASK)
	cp $(TASK) $(TARGET_DIR)/bin/make

$(OBJ)/src/%.o: $(UPSTREAM)/src/%.c $(PORT)/config.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c -o $@ $<

# main.c declares main(argc, argv, envp), but EwokOS's _start calls main(argc,
# argv) only and leaves x2 uninitialised.  Rename it and supply a 2-arg
# wrapper in compat.c that passes environ (make overwrites envp with environ
# anyway, so the wrapper is enough).
$(OBJ)/src/main.o: $(UPSTREAM)/src/main.c $(PORT)/config.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -Dmain=ewok_make_main -c -o $@ $<

$(OBJ)/lib/%.o: $(UPSTREAM)/lib/%.c $(PORT)/config.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c -o $@ $<

$(OBJ)/port/%.o: $(PORT)/%.c $(PORT)/config.h
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -rf $(ARCH)
	rm -f $(TARGET_DIR)/bin/gmake $(TARGET_DIR)/bin/make

.PHONY: all clean
