/* EwokOS libc gap-fillers needed by GNU Make.
 *
 * Kept in the port directory so the system libc stays untouched; each
 * symbol is linked from the tool's own objects ahead of libewoksys.a, so
 * only the missing pieces are provided here.
 */
#include <stddef.h>
#include <stdio.h>
#include <unistd.h>

/* Not implemented by EwokOS libc. */
void setlinebuf(FILE *stream) {
    setvbuf(stream, NULL, _IOLBF, 0);
}

/* job.c's SIGCHLD handler is inert on EwokOS (the kernel only delivers
 * STOP/KILL), so local job waits must poll when a blocking wait would
 * otherwise never be interrupted. */

/* EwokOS waitpid() reports the raw exit code in the low byte and defines
 * WIFEXITED() as constant 1; make's status macros rely on the standard
 * layout only through WIFEXITED/WEXITSTATUS, which match. */

/* gnulib findprog-in calls eaccess(); EwokOS only has access(). */
int eaccess(const char *path, int mode);
int eaccess(const char *path, int mode) {
    return access(path, mode);
}

/* Load average is not tracked; job.c treats a non-1 result as "unsupported". */
int getloadavg(double loadavg[], int nelem);
int getloadavg(double loadavg[], int nelem) {
    (void)loadavg;
    (void)nelem;
    return -1;
}

/* gnulib glob uses getlogin() for ~ expansion; EwokOS has no utmp. */
char *getlogin(void);
char *getlogin(void) {
    return (char *)"root";
}

/* EwokOS _start invokes main(argc, argv); GNU make's main takes a third
 * envp argument, so rename it (see Makefile) and hand it environ here. */
extern char **environ;
int ewok_make_main(int argc, char **argv, char **envp);
int main(int argc, char **argv) {
    return ewok_make_main(argc, argv, environ);
}
