/* Complete C99 <inttypes.h> for building guest (EwokOS) tools.
 *
 * EwokOS's SDK <inttypes.h> only defines the PRI* macros for the exact-width
 * 8/16/32/64 types, omitting all SCN* (scanf) macros and the LEAST/FAST/MAX/
 * PTR families that GNU tools expect.  The toolchain's newlib <inttypes.h>
 * would work but is hidden by the SDK header, so provide the full set here,
 * reusing the __INT8/__LEAST8/__FAST8 length-modifier macros that newlib's
 * <stdint.h> (pulled in below) defines in <sys/_intsup.h>. */
#ifndef EWOKOS_PORT_INTTYPES_H
#define EWOKOS_PORT_INTTYPES_H

#include <stdint.h>

#define __EWOK_PRI(t, x) __EWOK_PRI_IMPL(t, x)
#define __EWOK_PRI_IMPL(t, x) __##t x
#define __EWOK_SCN(t, x) __EWOK_SCN_IMPL(t, x)
#define __EWOK_SCN_IMPL(t, x) __##t x

/* 8-bit */
#define PRId8 __INT8 "d"
#define PRIi8 __INT8 "i"
#define PRIo8 __INT8 "o"
#define PRIu8 __INT8 "u"
#define PRIx8 __INT8 "x"
#define PRIX8 __INT8 "X"
#define SCNd8 __INT8 "d"
#define SCNi8 __INT8 "i"
#define SCNo8 __INT8 "o"
#define SCNu8 __INT8 "u"
#define SCNx8 __INT8 "x"
#define PRIdLEAST8 __LEAST8 "d"
#define PRIiLEAST8 __LEAST8 "i"
#define PRIoLEAST8 __LEAST8 "o"
#define PRIuLEAST8 __LEAST8 "u"
#define PRIxLEAST8 __LEAST8 "x"
#define PRIXLEAST8 __LEAST8 "X"
#define SCNdLEAST8 __LEAST8 "d"
#define SCNiLEAST8 __LEAST8 "i"
#define SCNoLEAST8 __LEAST8 "o"
#define SCNuLEAST8 __LEAST8 "u"
#define SCNxLEAST8 __LEAST8 "x"
#define PRIdFAST8 __FAST8 "d"
#define PRIiFAST8 __FAST8 "i"
#define PRIoFAST8 __FAST8 "o"
#define PRIuFAST8 __FAST8 "u"
#define PRIxFAST8 __FAST8 "x"
#define PRIXFAST8 __FAST8 "X"
#define SCNdFAST8 __FAST8 "d"
#define SCNiFAST8 __FAST8 "i"
#define SCNoFAST8 __FAST8 "o"
#define SCNuFAST8 __FAST8 "u"
#define SCNxFAST8 __FAST8 "x"

/* 16-bit */
#define PRId16 __INT16 "d"
#define PRIi16 __INT16 "i"
#define PRIo16 __INT16 "o"
#define PRIu16 __INT16 "u"
#define PRIx16 __INT16 "x"
#define PRIX16 __INT16 "X"
#define SCNd16 __INT16 "d"
#define SCNi16 __INT16 "i"
#define SCNo16 __INT16 "o"
#define SCNu16 __INT16 "u"
#define SCNx16 __INT16 "x"
#define PRIdLEAST16 __LEAST16 "d"
#define PRIiLEAST16 __LEAST16 "i"
#define PRIoLEAST16 __LEAST16 "o"
#define PRIuLEAST16 __LEAST16 "u"
#define PRIxLEAST16 __LEAST16 "x"
#define PRIXLEAST16 __LEAST16 "X"
#define SCNdLEAST16 __LEAST16 "d"
#define SCNiLEAST16 __LEAST16 "i"
#define SCNoLEAST16 __LEAST16 "o"
#define SCNuLEAST16 __LEAST16 "u"
#define SCNxLEAST16 __LEAST16 "x"
#define PRIdFAST16 __FAST16 "d"
#define PRIiFAST16 __FAST16 "i"
#define PRIoFAST16 __FAST16 "o"
#define PRIuFAST16 __FAST16 "u"
#define PRIxFAST16 __FAST16 "x"
#define PRIXFAST16 __FAST16 "X"
#define SCNdFAST16 __FAST16 "d"
#define SCNiFAST16 __FAST16 "i"
#define SCNoFAST16 __FAST16 "o"
#define SCNuFAST16 __FAST16 "u"
#define SCNxFAST16 __FAST16 "x"

/* 32-bit */
#define PRId32 __INT32 "d"
#define PRIi32 __INT32 "i"
#define PRIo32 __INT32 "o"
#define PRIu32 __INT32 "u"
#define PRIx32 __INT32 "x"
#define PRIX32 __INT32 "X"
#define SCNd32 __INT32 "d"
#define SCNi32 __INT32 "i"
#define SCNo32 __INT32 "o"
#define SCNu32 __INT32 "u"
#define SCNx32 __INT32 "x"
#define PRIdLEAST32 __LEAST32 "d"
#define PRIiLEAST32 __LEAST32 "i"
#define PRIoLEAST32 __LEAST32 "o"
#define PRIuLEAST32 __LEAST32 "u"
#define PRIxLEAST32 __LEAST32 "x"
#define PRIXLEAST32 __LEAST32 "X"
#define SCNdLEAST32 __LEAST32 "d"
#define SCNiLEAST32 __LEAST32 "i"
#define SCNoLEAST32 __LEAST32 "o"
#define SCNuLEAST32 __LEAST32 "u"
#define SCNxLEAST32 __LEAST32 "x"
#define PRIdFAST32 __FAST32 "d"
#define PRIiFAST32 __FAST32 "i"
#define PRIoFAST32 __FAST32 "o"
#define PRIuFAST32 __FAST32 "u"
#define PRIxFAST32 __FAST32 "x"
#define PRIXFAST32 __FAST32 "X"
#define SCNdFAST32 __FAST32 "d"
#define SCNiFAST32 __FAST32 "i"
#define SCNoFAST32 __FAST32 "o"
#define SCNuFAST32 __FAST32 "u"
#define SCNxFAST32 __FAST32 "x"

/* 64-bit */
#define PRId64 __INT64 "d"
#define PRIi64 __INT64 "i"
#define PRIo64 __INT64 "o"
#define PRIu64 __INT64 "u"
#define PRIx64 __INT64 "x"
#define PRIX64 __INT64 "X"
#define SCNd64 __INT64 "d"
#define SCNi64 __INT64 "i"
#define SCNo64 __INT64 "o"
#define SCNu64 __INT64 "u"
#define SCNx64 __INT64 "x"
#define PRIdLEAST64 __LEAST64 "d"
#define PRIiLEAST64 __LEAST64 "i"
#define PRIoLEAST64 __LEAST64 "o"
#define PRIuLEAST64 __LEAST64 "u"
#define PRIxLEAST64 __LEAST64 "x"
#define PRIXLEAST64 __LEAST64 "X"
#define SCNdLEAST64 __LEAST64 "d"
#define SCNiLEAST64 __LEAST64 "i"
#define SCNoLEAST64 __LEAST64 "o"
#define SCNuLEAST64 __LEAST64 "u"
#define SCNxLEAST64 __LEAST64 "x"
#define PRIdFAST64 __FAST64 "d"
#define PRIiFAST64 __FAST64 "i"
#define PRIoFAST64 __FAST64 "o"
#define PRIuFAST64 __FAST64 "u"
#define PRIxFAST64 __FAST64 "x"
#define PRIXFAST64 __FAST64 "X"
#define SCNdFAST64 __FAST64 "d"
#define SCNiFAST64 __FAST64 "i"
#define SCNoFAST64 __FAST64 "o"
#define SCNuFAST64 __FAST64 "u"
#define SCNxFAST64 __FAST64 "x"

/* intmax_t and intptr_t are both long on aarch64 (LP64). */
#define PRIdMAX __INT64 "d"
#define PRIiMAX __INT64 "i"
#define PRIoMAX __INT64 "o"
#define PRIuMAX __INT64 "u"
#define PRIxMAX __INT64 "x"
#define PRIXMAX __INT64 "X"
#define SCNdMAX __INT64 "d"
#define SCNiMAX __INT64 "i"
#define SCNoMAX __INT64 "o"
#define SCNuMAX __INT64 "u"
#define SCNxMAX __INT64 "x"

#define PRIdPTR __INT64 "d"
#define PRIiPTR __INT64 "i"
#define PRIoPTR __INT64 "o"
#define PRIuPTR __INT64 "u"
#define PRIxPTR __INT64 "x"
#define PRIXPTR __INT64 "X"
#define SCNdPTR __INT64 "d"
#define SCNiPTR __INT64 "i"
#define SCNoPTR __INT64 "o"
#define SCNuPTR __INT64 "u"
#define SCNxPTR __INT64 "x"

typedef struct {
    intmax_t quot;
    intmax_t rem;
} imaxdiv_t;

#ifdef __cplusplus
extern "C" {
#endif

intmax_t imaxabs(intmax_t j);
imaxdiv_t imaxdiv(intmax_t numer, intmax_t denom);
intmax_t strtoimax(const char *nptr, char **endptr, int base);
uintmax_t strtoumax(const char *nptr, char **endptr, int base);

#ifdef __cplusplus
}
#endif

#endif
