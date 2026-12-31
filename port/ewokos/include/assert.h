/* Standard-conforming <assert.h> for building guest tools.
 *
 * EwokOS's SDK <assert.h> defines assert() as a do { ... } while (0) statement.
 * C99 requires assert() to be an expression of type void, and GNU sources use
 * it in expression context (e.g. libsframe's `sframe_assert(expr)` expands to
 * `(assert (expr))`), which a statement macro cannot satisfy.  Use the
 * expression form that libc's __assert_func() already supports. */
#ifndef EWOKOS_ASSERT_H
#define EWOKOS_ASSERT_H

#ifdef __cplusplus
extern "C" {
#endif

void __assert_func(const char *file, int line, const char *func,
                   const char *expr);
void __assert_fail(const char *expr, const char *file, int line,
                   const char *func);

#ifdef __cplusplus
}
#endif

#ifdef NDEBUG
#define assert(expr) ((void)0)
#else
#define assert(expr) \
    ((expr) ? (void)0 \
            : __assert_func(__FILE__, __LINE__, __func__, #expr))
#endif

#endif
