#include <stdio.h>

extern int stl_check(void);

int main(int argc, char** argv) {
    int v = stl_check();
    printf("selfhost C ok, stl=%d argc=%d\n", v, argc);
    return v == 42 ? 0 : 1;
}
