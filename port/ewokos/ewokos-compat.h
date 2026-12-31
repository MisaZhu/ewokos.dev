/* Force-included in every compilation of guest (EwokOS-hosted) tools.
 *
 * EwokOS's libc is a small subset of POSIX; GNU sources occasionally call
 * functions that are simply absent.  Those are supplied here as static inline
 * wrappers so no extra library/object is needed and no extra link flags are
 * required for individual autotools packages.
 *
 * IMPORTANT: this header deliberately does NOT include any libc header.
 * Autoconf's AC_CHECK_FUNCS probes work by defining a macro such as
 * "#define putenv innocuous_putenv" *before* including <stdlib.h> so the
 * probe's "char putenv();" does not clash with the real prototype.  A
 * force-included header that had already pulled in <stdlib.h> would defeat
 * that trick and make configure think functions are missing.  Hence minimal
 * manual declarations only. */
#ifndef EWOKOS_COMPAT_PREINCLUDE_H
#define EWOKOS_COMPAT_PREINCLUDE_H

/* gmp.h decides whether FILE is available by testing whether a "FILE" macro
 * is defined (<stdio.h> defines one on glibc, newlib, mingw, ...).  EwokOS's
 * <stdio.h> only typedefs FILE, so gmp.h concluded FILE was unavailable and
 * skipped the stdio prototypes.  Set the macro GMP looks for; including
 * <stdio.h> first is not needed since gmp.h just uses FILE* in prototypes
 * after seeing the macro. */
#ifndef _GMP_H_HAVE_FILE
#define _GMP_H_HAVE_FILE 1
#endif

#ifndef EWOKOS_LIBC_STDIO_H
struct FILE;
typedef struct FILE FILE;
#endif

#ifdef __cplusplus
/* GCC headers such as attribs.h and aarch64-protos.h mention std::string in
 * declarations relying on libstdc++'s <memory> pulling in <bits/stringfwd.h>.
 * EWOK_STL's <memory> does not, so forward-declare it here; TUs that need the
 * complete type still include <string> themselves. */
namespace std {
class string;
}
extern "C" {
#endif
extern FILE *fopen(const char *path, const char *mode);
extern int fclose(FILE *stream);
extern int access(const char *pathname, int mode);

/* GNU sources expect strcasecmp()/strncasecmp() from <string.h> without
 * necessarily including <strings.h>; EwokOS declares them only in <strings.h>.
 * libc provides both symbols. */
extern int strcasecmp(const char *s1, const char *s2);
extern int strncasecmp(const char *s1, const char *s2, unsigned long n);

/* EwokOS declares ffs()/ffsl()/ffsll() in <strings.h> only; glibc's
 * <string.h> also exposes the ffs() family.  libc provides the symbols. */
extern int ffs(int i);
extern int ffsl(long i);
extern int ffsll(long long i);
#ifdef __cplusplus
}
#endif

/* EwokOS libc has no mktemp().  libiberty's choose-temp.c calls it (only
 * there), and libiberty's mkstemps.c already supplies mkstemps itself. */
static inline char *mktemp(char *tmpl) {
    static const char chars[] =
        "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
    static unsigned long counter;
    unsigned long n = 0;
    while (tmpl[n])
        n++;
    if (n < 6)
        return (char *)0;
    unsigned long base = n - 6;
    for (unsigned long i = base; i < n; i++) {
        if (tmpl[i] != 'X')
            return (char *)0;
    }
    unsigned long seed = (unsigned long)(unsigned long)tmpl ^
                         (++counter * 2654435761UL);
    for (int attempt = 0; attempt < 1000; attempt++) {
        unsigned long v = seed + (unsigned long)attempt * 2654435761UL;
        for (int i = 0; i < 6; i++) {
            tmpl[base + i] = chars[v % (sizeof(chars) - 1)];
            v = v * 1103515245UL + 12345UL;
        }
        /* F_OK is 0 on POSIX and EwokOS. */
        if (access(tmpl, 0) != 0)
            return tmpl;
    }
    return (char *)0;
}

/* EwokOS libc has no freopen().  Reopening an existing stream is emulated by
 * closing it and opening the new file; the returned FILE* is what callers are
 * expected to use (POSIX allows freopen to return a different pointer). */
static inline FILE *freopen(const char *path, const char *mode, FILE *stream) {
    if (stream)
        fclose(stream);
    return fopen(path, mode);
}

#endif
