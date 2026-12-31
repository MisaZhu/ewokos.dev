/* EwokOS-compatible <stdio_ext.h>.
 *
 * The arm-none-elf toolchain ships a newlib <stdio_ext.h> which reaches into
 * newlib's own struct __sFILE fields (_flags, _bf, __SRD, ...).  EwokOS's
 * <stdio.h> defines a completely different FILE, so picking that header up
 * breaks the build.  EwokOS has no stdio locking or internal buffer access;
 * provide the Solaris/glibc surface as harmless no-ops so sources that include
 * <stdio_ext.h> (libiberty's fopen_unlocked.c) compile and link. */
#ifndef EWOKOS_STDIO_EXT_H
#define EWOKOS_STDIO_EXT_H

#include <stdio.h>

#define FSETLOCKING_QUERY 0
#define FSETLOCKING_INTERNAL 1
#define FSETLOCKING_BYCALLER 2

static inline void __fpurge(FILE *fp) { (void)fp; }

static inline int __fsetlocking(FILE *fp, int type) {
    (void)fp;
    (void)type;
    return FSETLOCKING_INTERNAL;
}

static inline size_t __fbufsize(FILE *fp) {
    (void)fp;
    return 0;
}

static inline int __freading(FILE *fp) {
    (void)fp;
    return 0;
}

static inline int __fwriting(FILE *fp) {
    (void)fp;
    return 0;
}

static inline int __freadable(FILE *fp) {
    (void)fp;
    return 1;
}

static inline int __fwritable(FILE *fp) {
    (void)fp;
    return 1;
}

static inline int __flbf(FILE *fp) {
    (void)fp;
    return 0;
}

static inline size_t __fpending(FILE *fp) {
    (void)fp;
    return 0;
}

#endif
