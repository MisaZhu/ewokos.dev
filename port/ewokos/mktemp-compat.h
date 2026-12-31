/* EwokOS libc has no mktemp().  libiberty's choose-temp.c calls it (only
 * there), and libiberty's mkstemps.c already supplies mkstemps itself.
 *
 * The definition is static inline so that forcing this header into every
 * compilation unit needs no extra object and cannot clash with a libc
 * declaration (EwokOS's <stdlib.h> declares mkstemp only).  Files that never
 * call mktemp just discard the unused static function. */
#ifndef EWOKOS_MKTEMP_COMPAT_H
#define EWOKOS_MKTEMP_COMPAT_H

#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static inline char *mktemp(char *tmpl) {
    static const char chars[] =
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
    size_t n = strlen(tmpl);
    if (n < 6)
        return NULL;
    size_t base = n - 6;
    for (size_t i = base; i < n; i++) {
        if (tmpl[i] != 'X')
            return NULL;
    }
    unsigned seed = (unsigned)time(NULL) ^ ((unsigned)getpid() << 16);
    for (int attempt = 0; attempt < 1000; attempt++) {
        unsigned v = seed + (unsigned)attempt * 2654435761u;
        for (int i = 0; i < 6; i++) {
            tmpl[base + i] = chars[v % (sizeof(chars) - 1)];
            v = v * 1103515245u + 12345u;
        }
        if (access(tmpl, F_OK) != 0)
            return tmpl;
    }
    return NULL;
}

#endif
