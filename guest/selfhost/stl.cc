#include <algorithm>
#include <string>
#include <vector>

extern "C" int stl_check(void) {
    std::vector<int> v;
    v.push_back(3);
    v.push_back(1);
    v.push_back(2);
    std::sort(v.begin(), v.end());

    std::string s;
    s.push_back('o');
    s.push_back('k');

    if (s.size() != 2 || v[0] != 1 || v[1] != 2 || v[2] != 3)
        return 1;
    return 42;
}
