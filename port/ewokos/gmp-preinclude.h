/* GMP's gmp.h decides whether FILE is available by testing whether a
 * "FILE" macro is defined (<stdio.h> defines one on glibc, newlib, mingw,
 * ...).  EwokOS's <stdio.h> only typedefs FILE, so gmp.h concluded FILE was
 * unavailable and skipped the stdio prototypes.  Include <stdio.h> first and
 * set the macro GMP looks for. */
#include <stdio.h>
#ifndef _GMP_H_HAVE_FILE
#define _GMP_H_HAVE_FILE 1
#endif
