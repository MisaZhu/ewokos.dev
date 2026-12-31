#include <stdio.h>
#include <string>
#include <vector>
#include <map>

int main() {
    std::string s = "hello";
    s += " world";
    std::vector<int> v;
    for (int i = 0; i < 5; i++)
        v.push_back(i * i);
    std::map<std::string, int> m;
    m["x"] = 42;
    printf("%s %d %d %d\n", s.c_str(), (int)v.size(), v[4], m["x"]);
    return 0;
}
