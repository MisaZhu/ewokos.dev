/* Out-of-line compatibility symbols for EwokOS-hosted GNU tools.
 *
 * Functions that GNU code links against but EwokOS libc does not provide at
 * all (as opposed to merely missing a header declaration, which
 * ewokos-compat.h handles) live here and are linked automatically by
 * port/ewokos/cross-cc.sh from build/$ARCH/deps/lib/libewokcompat.a.
 *
 * Kept to plain C with minimal EwokOS headers so the archive can be reused by
 * binutils, gcc and their subconfigured libraries. */
#include <dirent.h>
#include <ftw.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <wchar.h>

/* ---- <wctype.h> -------------------------------------------------------- */

wint_t towlower(wint_t c) {
    if (c >= 'A' && c <= 'Z')
        return c + ('a' - 'A');
    return c;
}

wint_t towupper(wint_t c) {
    if (c >= 'a' && c <= 'z')
        return c - ('a' - 'A');
    return c;
}

int iswalpha(wint_t c) {
    return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
}

int iswalnum(wint_t c) { return iswalpha(c) || (c >= '0' && c <= '9'); }

int iswblank(wint_t c) { return c == ' ' || c == '\t'; }

int iswcntrl(wint_t c) { return c < 0x20 || c == 0x7f; }

int iswdigit(wint_t c) { return c >= '0' && c <= '9'; }

int iswgraph(wint_t c) { return c > 0x20 && c < 0x7f; }

int iswlower(wint_t c) { return c >= 'a' && c <= 'z'; }

int iswprint(wint_t c) { return c >= 0x20 && c < 0x7f; }

int iswpunct(wint_t c) {
    return iswgraph(c) && !iswalnum(c);
}

int iswspace(wint_t c) {
    return c == ' ' || c == '\t' || c == '\n' || c == '\r' || c == '\f' ||
           c == '\v';
}

int iswupper(wint_t c) { return c >= 'A' && c <= 'Z'; }

int iswxdigit(wint_t c) {
    return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') ||
           (c >= 'A' && c <= 'F');
}

/* ---- <inttypes.h> ------------------------------------------------------ */

intmax_t imaxabs(intmax_t j) { return j < 0 ? -j : j; }

imaxdiv_t imaxdiv(intmax_t numer, intmax_t denom) {
    imaxdiv_t r;
    r.quot = numer / denom;
    r.rem = numer % denom;
    return r;
}

intmax_t strtoimax(const char *nptr, char **endptr, int base) {
    return (intmax_t)strtoll(nptr, endptr, base);
}

uintmax_t strtoumax(const char *nptr, char **endptr, int base) {
    return (uintmax_t)strtoull(nptr, endptr, base);
}

/* ---- <ftw.h> ----------------------------------------------------------- */

/* EwokOS libc has no ftw()/nftw().  gcov-tool uses nftw() to find .gcda files;
 * implement a straightforward recursive walk over opendir()/readdir()/stat(). */
typedef int (*ewok_walk_fn)(const char *, const struct stat *, int,
                           struct FTW *, void *);

static int ewok_ftw_walk(const char *path, ewok_walk_fn fn, void *ctx,
                         int flags, int level) {
    struct stat st;
    struct FTW info;
    info.level = level;
    info.base = 0;
    if (stat(path, &st) != 0)
        return fn(path, &st, FTW_NS, &info, ctx);

    if (S_ISDIR(st.st_mode)) {
        const char *slash = strrchr(path, '/');
        info.base = slash ? (int)(slash - path) + 1 : 0;
        if (!(flags & FTW_DEPTH)) {
            int r = fn(path, &st, FTW_D, &info, ctx);
            if (r != 0)
                return r;
        }
        DIR *d = opendir(path);
        if (!d)
            return fn(path, &st, FTW_DNR, &info, ctx);
        int ret = 0;
        struct dirent *ent;
        while ((ent = readdir(d)) != NULL) {
            if (strcmp(ent->d_name, ".") == 0 ||
                strcmp(ent->d_name, "..") == 0)
                continue;
            char child[1024];
            size_t plen = strlen(path);
            size_t nlen = strlen(ent->d_name);
            if (plen + 1 + nlen + 1 > sizeof(child))
                continue;
            memcpy(child, path, plen);
            if (plen == 0 || path[plen - 1] != '/')
                child[plen++] = '/';
            memcpy(child + plen, ent->d_name, nlen + 1);
            int r = ewok_ftw_walk(child, fn, ctx, flags, level + 1);
            if (r != 0) {
                ret = r;
                break;
            }
        }
        closedir(d);
        if (ret != 0)
            return ret;
        if (flags & FTW_DEPTH) {
            int r = fn(path, &st, FTW_D, &info, ctx);
            if (r != 0)
                return r;
        }
        return 0;
    }

    return fn(path, &st, FTW_F, &info, ctx);
}

struct ewok_ftw_ctx {
    int (*fn)(const char *, const struct stat *, int);
};

static int ewok_ftw_cb(const char *p, const struct stat *st, int flag,
                       struct FTW *info, void *ctx) {
    (void)info;
    return ((struct ewok_ftw_ctx *)ctx)->fn(p, st, flag);
}

int ftw(const char *dirpath, int (*fn)(const char *, const struct stat *, int),
        int nopenfd) {
    struct ewok_ftw_ctx ctx;
    ctx.fn = fn;
    (void)nopenfd;
    return ewok_ftw_walk(dirpath, ewok_ftw_cb, &ctx, 0, 0);
}

struct ewok_nftw_ctx {
    int (*fn)(const char *, const struct stat *, int, struct FTW *);
};

static int ewok_nftw_cb(const char *p, const struct stat *st, int flag,
                        struct FTW *info, void *ctx) {
    return ((struct ewok_nftw_ctx *)ctx)->fn(p, st, flag, info);
}

int nftw(const char *dirpath,
         int (*fn)(const char *, const struct stat *, int, struct FTW *),
         int nopenfd, int flags) {
    struct ewok_nftw_ctx ctx;
    ctx.fn = fn;
    (void)nopenfd;
    return ewok_ftw_walk(dirpath, ewok_nftw_cb, &ctx, flags, 0);
}
