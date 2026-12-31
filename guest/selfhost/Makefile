PROJS_ROOT_DIR=..
include $(PROJS_ROOT_DIR)/make.inc

TASK = selfhost
TASK_OBJS = $(ARCH)/main.o $(ARCH)/stl.o

APP_DIR = $(SDK_DIR)/rootfs/apps/$(TASK)

all: $(TASK)

$(TASK): $(TASK_OBJS) \
		$(SDK_DIR)/lib/libewoksys.a \
		$(SDK_DIR)/lib/libewokstl.a \
		$(SDK_DIR)/lib/libcxx.a \
		$(SDK_DIR)/lib/libc.a
	mkdir -p $(APP_DIR)
	$(LD) -Ttext=100 $(TASK_OBJS) -o $(APP_DIR)/$(TASK) $(LDFLAGS) $(EWOK_LIB_X) $(EWOK_LIBC) -lcxx

clean:
	rm -f $(TASK_OBJS)
