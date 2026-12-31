#include <stdio.h>
#include <string>
#include <vector>

int main(int argc, char** argv) {
    std::vector<int> v;
    v.push_back(2);
    v.push_back(1);
    std::string s = "ok";
    printf("bare g++ ok, v0=%d s=%s argc=%d\n", v[1], s.c_str(), argc);
    return v[1] == 1 ? 0 : 1;
}