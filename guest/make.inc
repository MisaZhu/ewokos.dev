# Guest EwokOS self-host build config.
#
# Unlike projects/make.inc in the source tree, this copy targets a running
# EwokOS rootfs where the SDK headers and archives are staged at /include and
# /lib, so SDK_DIR is deliberately empty (making $(SDK_DIR)/include ->
# /include, $(SDK_DIR)/lib -> /lib and APP_DIR -> /rootfs/apps/<task>).
ifeq ($(ewokos),)
export ewokos := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)
endif

ifeq ($(ARCH),)
export ARCH=aarch64
endif

ifeq ($(HW),)
export HW=virt
endif

EWOKOS_ROOT_DIR = $(ewokos)
EWOKOS_SYS_DIR = $(EWOKOS_ROOT_DIR)/system

SDK_DIR =

include $(EWOKOS_SYS_DIR)/platform/$(ARCH)/make.rule

LDFLAGS = -L $(SDK_DIR)/lib
CFLAGS += -I include -I $(SDK_DIR)/include $(CFLAGS_EXTRA)
CXXFLAGS += -I include -I $(SDK_DIR)/include $(CXXFLAGS_EXTRA)
