# EwokOS devtools — 原生 GNU 开发工具链

本子模块把 GNU 开发工具链移植到 **EwokOS 内部原生运行**（aarch64）：在 guest
里直接编译 C/C++、驱动构建，链接 EwokOS SDK 与 EWOK_STL，全程无需宿主交叉编译器。

| 组件 | 版本 | Guest 内二进制 |
|------|------|----------------|
| GNU Make | 4.4.1 | `/bin/gmake`、`/bin/make` |
| GNU binutils | 2.43.1 | `/bin/ld`、`/bin/as`、`/bin/ar`、`/bin/aarch64-none-elf-*` |
| GCC / G++ | 14.2.0 | `/bin/gcc`、`/bin/g++`，`cc1`/`cc1plus` 位于 `/libexec/gcc` |
| GMP / MPFR / MPC | MPFR 4.2.1、MPC 1.3.1 | 仅宿主侧使用（GCC 的数学依赖） |

上游源码原样内置于各组件的 `upstream/` 目录；所有 EwokOS 适配代码集中在
`port/`、`build/`、`guest/` 与各 Makefile 中。

## 目录结构

```text
devtools/
├── Makefile            # 顶层构建：deps -> binutils -> gcc -> 暂存
├── make/               # GNU make 移植（精选 config.h，直接链接 SDK）
├── binutils/upstream/  # binutils 2.43.1 源码
├── gcc/upstream/       # GCC 14.2.0 源码
├── gmp/ mpfr/ mpc/     # GCC 数学依赖（upstream/ + 构建胶水）
├── port/ewokos/        # cross-cc.sh / cross-cxx.sh 包装器、compat.c、config.site
├── build/              # configure-*.sh、relink-toolchain.sh、暂存辅助脚本、串口探针
├── guest/              # 暂存进 guest 的文件：specs、make.inc、测试工作区
└── stage-guest.sh      # 把工具链 + SDK + 工作区暂存进 rootfs 目录
```

## 前置条件

- macOS（Apple Silicon）或 Linux 宿主，`PATH` 中有 `aarch64-none-elf-` 交叉
  工具链（见 EwokOS wiki 环境搭建页），以及供 GCC 构建侧生成器程序使用的
  `clang`/`clang++`。
- 已构建的 EwokOS 系统树：本移植依赖暂存在 `system/build_<ARCH>/<HW>` 的 SDK
  头文件/库（先在机器的 `system/` 目录执行 `make x`）。
- EwokOS 源码根目录**绝不写死**：Makefile 与脚本通过 `ewokos` 变量/环境变量
  获取（与 `projects/make.inc` 同一惯例），默认为本检出的上级目录。

## 构建

常规入口是机器构建菜单：

```bash
cd porting.qemu/system
make dev          # 构建 devtools，然后经 `final` 叠入最终 rootfs
make clean dev    # 只清理 devtools（保留系统构建与 SDK）
```

独立构建（任意目录）：

```bash
make -C /path/to/devtools                       # 默认 ewokos 根 = 上级目录
make -C /path/to/devtools ewokos=/path/to/ewokos
make -C /path/to/devtools relink                # SDK  archive 刷新后重链全部工具
make -C /path/to/devtools clean
```

`ARCH`（默认 `aarch64`）与 `HW`（默认 `virt`）选择 SDK。本移植仅支持
aarch64，其它架构会优雅跳过。

构建由 stamp 驱动、可增量：gmp → mpfr → mpc 依次配置并构建（后者需要前者已
暂存进 `build/<arch>/deps`），然后 binutils 与 GCC（`all-gcc`），最后所有工具
针对 SDK archive 重链并暂存进 `system/build_<ARCH>/<HW>/rootfs`。`make dev`
收尾执行机器的 `final` 目标，把该 rootfs 叠入最终构建目录。

## Guest 内工具链原理

EwokOS **没有 crt 文件**：`_start` 位于 `libewoksys.a`（清 bss、初始化
TLS/libc、执行 `.init_array`、调用 `main`）。因此暂存的 GCC `specs` 文件
（`guest/specs` → `/lib/gcc/aarch64-none-elf/14.2.0/specs`）：

- 清空 `*startfile`/`*endfile`（无 crti/crtbegin/crt0/crtend/crtn），
- 链接 EWOK 库组（`-lewoksys -lc -lgloss -lopenlibm`）加 `-lgcc`，
- 为每次链接追加 `-L/lib -Ttext=100`（EwokOS 用户二进制加载于 0x100），
- 向 `cc1plus` 强制 `-fno-use-cxa-atexit -fno-exceptions -fno-rtti`
  （EWOK_STL 约定；SDK 没有 `__cxa_atexit`）。

`g++` 硬编码 `-lstdc++`，由链接脚本别名 `libstdc++.a`（内容
`GROUP(-lewokstl -lcxx)`）满足——C++ 构建使用 EWOK_STL。

Guest 内用法：

```sh
gcc -o test test.c      # 裸 C，自动链接 SDK
g++ -o test test.cc     # C++，使用 EWOK_STL
make                    # GNU make 4.4.1（recipe 仍需硬 TAB 缩进）
```

`guest/` 还附带自举工作区（`selfhost/`、`bare/`）与冒烟测试脚本，供 `build/`
中的串口探针使用。

## 故障排查

- **`configure: error: unknown endianness`** — GCC 子 configure 在 C++ 模式下
  运行 `AC_C_BIGENDIAN`，其魔数数组探测在默认 gnu++17 下是缩窄转换错误。
  `port/ewokos/config.site` 预置 `ac_cv_c_bigendian=no`，Makefile 导出
  `CONFIG_SITE` 使每层 configure 都会加载。不要改用 `VAR=VALUE` configure
  参数——GCC 顶层会把它从转发给子 configure 的参数中剥掉。
- **`SIZEOF_LONG`/`CHECKING_P` 未定义，或 `conftest.cpp: No such file`** —
  两个 make 同时在同一构建树运行，互相覆盖了 `config.status`/`auto-host.h`。
  同一构建树同一时间只允许一个 make；恢复方法：删除 `build/aarch64/gcc/gcc`
  后重新构建。
- **`/bin/ld: cannot find crti.o ...`** — 暂存的 `specs` 文件缺失；重跑
  `make dev`（会暂存 `guest/specs`）。
- **`Makefile:5: *** missing separator`** — recipe 行必须以硬 TAB 开头，
  不能用空格（或设置 `.RECIPEPREFIX`）。

## 许可证

移植胶水代码遵循 EwokOS 许可证（见 `LICENSE`）；内置上游源码保留其各自许可证
（GPL/LGPL 及通常的运行时例外）。