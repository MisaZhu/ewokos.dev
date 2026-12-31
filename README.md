# EwokOS devtools — native GNU development toolchain

This submodule ports the GNU development toolchain so it runs **natively inside
EwokOS** (aarch64): compile C/C++ and drive builds from within the guest, against
the EwokOS SDK and EWOK_STL, with no host cross-compiler in the loop.

| Component | Version | Guest binaries |
|-----------|---------|----------------|
| GNU Make | 4.4.1 | `/bin/gmake`, `/bin/make` |
| GNU binutils | 2.43.1 | `/bin/ld`, `/bin/as`, `/bin/ar`, `/bin/aarch64-none-elf-*` |
| GCC / G++ | 14.2.0 | `/bin/gcc`, `/bin/g++`, `cc1`/`cc1plus` under `/libexec/gcc` |
| GMP / MPFR / MPC | MPFR 4.2.1, MPC 1.3.1 | host-side only (GCC math prerequisites) |

Upstream sources are vendored as-is under each component's `upstream/`
directory; all EwokOS-specific glue lives in `port/`, `build/`, `guest/` and the
Makefiles.

## Layout

```text
devtools/
├── Makefile            # top-level build: deps -> binutils -> gcc -> stage
├── make/               # GNU make port (curated config.h, links against the SDK)
├── binutils/upstream/  # binutils 2.43.1 sources
├── gcc/upstream/       # GCC 14.2.0 sources
├── gmp/ mpfr/ mpc/     # GCC math prerequisites (upstream/ + build glue)
├── port/ewokos/        # cross-cc.sh / cross-cxx.sh wrappers, compat.c, config.site
├── build/              # configure-*.sh, relink-toolchain.sh, stage helpers, probes
├── guest/              # files staged into the guest: specs, make.inc, test workspaces
└── stage-guest.sh      # stages toolchain + SDK + workspace into a rootfs dir
```

## Prerequisites

- macOS (Apple Silicon) or Linux host with the `aarch64-none-elf-` cross
  toolchain on `PATH` (see the EwokOS wiki setup page), plus `clang`/`clang++`
  for GCC's build-side generator programs.
- A built EwokOS system tree: the port compiles and links against the SDK
  headers/libraries staged in `system/build_<ARCH>/<HW>` (`make x` in the
  machine's `system/` directory first).
- The EwokOS source root is **never hardcoded**: Makefiles and scripts take it
  from the `ewokos` variable/environment (same idiom as `projects/make.inc`),
  defaulting to the parent of this checkout.

## Building

The usual entry point is the machine build menu:

```bash
cd porting.qemu/system
make dev          # build devtools, then overlay its rootfs via `final`
make clean dev    # clean only devtools (system build and SDK kept)
```

Standalone (from anywhere):

```bash
make -C /path/to/devtools                       # default ewokos root = parent dir
make -C /path/to/devtools ewokos=/path/to/ewokos
make -C /path/to/devtools relink                # relink all tools against refreshed SDK archives
make -C /path/to/devtools clean
```

`ARCH` (default `aarch64`) and `HW` (default `virt`) select the SDK. The port is
aarch64-only; other architectures skip gracefully.

The build is stamp-driven and incremental: gmp → mpfr → mpc are configured and
built in order (each needs the previous one staged in `build/<arch>/deps`),
then binutils and GCC (`all-gcc`), then every tool is relinked against the SDK
archives and staged into `system/build_<ARCH>/<HW>/rootfs`. `make dev` finishes
with the machine's `final` target, which overlays that rootfs into the finished
build directory.

## How the guest toolchain works

EwokOS has **no crt files**: `_start` lives in `libewoksys.a` (zeroes bss, sets
up TLS/libc, runs `.init_array`, calls `main`). The staged GCC `specs` file
(`guest/specs` → `/lib/gcc/aarch64-none-elf/14.2.0/specs`) therefore:

- empties `*startfile`/`*endfile` (no crti/crtbegin/crt0/crtend/crtn),
- links the EWOK library group (`-lewoksys -lc -lgloss -lopenlibm`) plus `-lgcc`,
- appends `-L/lib -Ttext=100` to every link (EwokOS user binaries load at 0x100),
- forces `-fno-use-cxa-atexit -fno-exceptions -fno-rtti` into `cc1plus`
  (EWOK_STL conventions; the SDK has no `__cxa_atexit`).

`g++` hardcodes `-lstdc++`, which is satisfied by a linker-script alias
`libstdc++.a` containing `GROUP(-lewokstl -lcxx)` — C++ builds use EWOK_STL.

Inside the guest:

```sh
gcc -o test test.c      # bare C, links against the SDK automatically
g++ -o test test.cc     # C++ with EWOK_STL
make                    # GNU make 4.4.1 (recipes need a hard TAB, as usual)
```

`guest/` also ships a self-host workspace (`selfhost/`, `bare/`) and smoke-test
scripts used by the serial probes in `build/`.

## Troubleshooting

- **`configure: error: unknown endianness`** — GCC's sub-configure runs
  `AC_C_BIGENDIAN` in C++ mode; its magic-array probe is a narrowing error under
  the default gnu++17. `port/ewokos/config.site` presets `ac_cv_c_bigendian=no`
  and the Makefile exports `CONFIG_SITE` so every configure level loads it.
  Do not pass it as a `VAR=VALUE` configure argument instead — GCC's top level
  strips those from the forwarded sub-configure arguments.
- **`SIZEOF_LONG`/`CHECKING_P` undefined, or `conftest.cpp: No such file`** —
  two makes ran in the same build tree concurrently and overwrote each other's
  `config.status`/`auto-host.h`. Keep a single writer per build tree; recover by
  removing `build/aarch64/gcc/gcc` and re-running the build.
- **`/bin/ld: cannot find crti.o ...`** — the staged `specs` file is missing;
  re-run `make dev` (it stages `guest/specs`).
- **`Makefile:5: *** missing separator`** — recipe lines must start with a hard
  TAB, not spaces (or set `.RECIPEPREFIX`).

## License

The port glue follows the EwokOS license (see `LICENSE`); vendored upstream
sources keep their own licenses (GPL/LGPL with the usual runtime exceptions).