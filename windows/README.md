# tt-exalens on Windows

tt-exalens is Tenstorrent's low-level debugger: it reads and writes the memory and registers of a card, loads programs
into its RISC-V cores and stops them at breakpoints. The tests of [TT-LLK](https://github.com/SoakLab/tt-metal/tree/p150-windows/tt_metal/tt-llk)
are built on it.

This branch is the port of **tt-exalens 0.4.6 to Windows 11, for the [tt-wind](https://github.com/SoakLab/tt-wind)
driver**. A community project, not made or supported by Tenstorrent. [한국어](README.ko.md)

- [Versions that belong together](#versions-that-belong-together)
- [Install](#install)
- [Before you use it on a card](#before-you-use-it-on-a-card)
- [Use](#use)
- [Build](#build)
- [What has been tested](#what-has-been-tested)
- [What does not work](#what-does-not-work)
- [What was changed](#what-was-changed)
- [Licences](#licences)

## Versions that belong together

[Which parts you need](https://github.com/SoakLab/tt-wind/blob/p100-p150/docs/which.md) shows how all the Windows ports fit together.

Each library names the exact version of the one below it. Mixing them breaks in ways that are hard to see, so the port
keeps upstream's pairs, and `pip` checks them.

| Part | Version | Needs |
|---|---|---|
| Card | Blackhole p150a, firmware 19.18 | |
| [tt-wind](https://github.com/SoakLab/tt-wind) (the driver, in place of Linux's tt-kmd) | 100.4.11.0 | Windows 11 |
| [tt-umd](https://github.com/SoakLab/tt-umd/tree/p100-p150) (talks to the driver) | 0.9.20+windows1 | tt-wind |
| **tt-exalens** | **0.4.6+windows1** | **tt-umd == 0.9.20** |
| `tt-smi`, only to look at the card and restart it | from the setup program of tt-wind | nothing of the above but the driver, see below |
| Python | 3.13, 64 bit | |

`+windows1` marks the port. A requirement such as `tt-umd==0.9.20` accepts it ([PEP 440](https://peps.python.org/pep-0440/#version-matching)).

Leave the `tt-smi` of PyPI out of the Python environment: it asks for a tt-umd of its own. The one that the setup program
of tt-wind installs is a program by itself and cannot clash with the Python packages.

Other releases of tt-exalens need another tt-umd (0.4.4 needs 0.9.17, 0.4.5 needs 0.9.19). The pair of 0.4.4 and 0.9.17 for
Windows is still in the releases.

## Install

1. Install the driver with the setup program of [tt-wind](https://github.com/SoakLab/tt-wind). `ttwind-info status` must
   show the card.
2. Get the two wheels, `tt_umd-0.9.20+windows1-cp313-cp313-win_amd64.whl` and
   `tt_exalens-0.4.6+windows1-cp313-cp313-win_amd64.whl`, from the [releases](../../../releases), or [build](#build) them.
3. In the folder with the wheels:

   ```bat
   py -3.13 -m venv venv
   venv\Scripts\activate
   pip install --find-links . "tt-umd==0.9.20+windows1" "tt-exalens==0.4.6+windows1"
   pip check
   ```

   `pip` takes the other packages from PyPI: docopt, fastnumbers, prompt-toolkit, PyYAML, Pyro5, rapidyaml, sortedcontainers,
   tabulate and rich, in the versions that `ttexalens/requirements.txt` names. That file is upstream's, unchanged.

Python must be 3.13, also when newer versions are on the PC: fastnumbers 5.1.1, which tt-exalens asks for, has no Windows
package for 3.14 and 3.15. `python` alone may start another version, `py -3.13` does not.

Do not run `pip install tt-exalens` without the version: PyPI has upstream's packages, which are for Linux only.

## Before you use it on a card

- **Nothing else may use the card at the same time.** tt-metal and ttnn take a lock when they open a card, but
  tt-exalens does not look at it. It would stop cores that another program is calculating with. Take the lock yourself:

  ```python
  import tt_umd

  with tt_umd.RobustMutex("CHIP_IN_USE_0_PCIe"):   # waits until tt-metal and ttnn have closed card 0
      ...                                          # use ttexalens here
  ```
- It writes wherever you tell it to. A wrong address can hang the card. `ttwind-info reset` or `tt-smi -r` starts the card
  again without restarting the PC.
- Leave out `warm_reset` of the library. The reset of tt-wind is the one that was tested.

## Use

```bat
tt-exalens --help
tt-exalens
```

As a library, reading 16 bytes of the memory of one core:

```python
import tt_umd
from ttexalens.tt_exalens_init import init_ttexalens
from ttexalens.tt_exalens_lib import read_from_device

with tt_umd.RobustMutex("CHIP_IN_USE_0_PCIe"):
    init_ttexalens()
    print(read_from_device("0,0", 0x20000, num_bytes=16).hex())   # "0,0" is a core, counted from the top left
```

Upstream's [tutorial](../docs/ttexalens-app-tutorial.md) and [documentation](../docs/ttexalens-lib-docs.md) hold for
Windows too, except for what is listed [below](#what-does-not-work).

## Build

Needs Visual Studio 2022 Build Tools with the C++ workload (its CMake and Ninja are used), Python 3.13 and Git.

```bat
git clone -b windows https://github.com/SoakLab/tt-exalens.git
cd tt-exalens
windows\build.cmd "C:\Program Files\Python313\python.exe"
"C:\Program Files\Python313\python.exe" windows\make_wheel.py wheels
```

CMake downloads libdwarf 2.3.1, ELFIO 3.12 and nanobind from GitHub, in the versions that upstream names. The first
command makes `ttexalens\_native_ttexalens.pyd`, the second packs the wheel. The wheel of tt-umd is made in the same way
in the [fork of tt-umd](https://github.com/SoakLab/tt-umd/tree/p100-p150/windows).

## What has been tested

On one PC with one p150a (firmware 19.18, 120 cores, tt-wind 100.4.11.0, Windows 11):

- Reading and writing of memory, loading of programs, starting and stopping of cores: through 1,251 tests of TT-LLK that ran
  on it. 1,141 passed, 108 were skipped. The 2 that failed, one of them as upstream expects, and why are in the
  [guide of TT-LLK](https://github.com/SoakLab/tt-metal/tree/p150-windows/windows#what-has-been-tested). Neither is a
  fault of tt-exalens.
- Reading of RISC-V programs (ELF and DWARF): symbols, sections and source lines of 9 programs, compared with the output of `nm`,
  `objdump` and `addr2line`. All equal.
- The example above, and `tt-exalens --help`.

Not tested: the interactive program command by command, breakpoints, p100, p300, several cards.

## What does not work

- **Finding a symbol by its C++ name** (`find_symbol_by_demangled_name`): Microsoft's compiler has no function that turns
  the names inside a RISC-V program back into C++ names. Look for the mangled name instead.
- **Simulators.** They run on Linux only.
- **GDB.** It was not tried. It needs `riscv-tt-elf-gdb`, which the Windows build of Tenstorrent's compiler (sfpi) leaves
  out.
- Injecting instructions into a core (the `EXALENS` boot mode of the tests of TT-LLK) was not tried.

## What was changed

Upstream's files stay as they are, apart from three:

| File | Change |
|---|---|
| `ttexalens/cpp/elf/dwarf_die.hpp` | `class ElfSymbol;` is now `struct ElfSymbol;`, as in its definition. Microsoft's linker tells the two apart |
| `ttexalens/umd_device.py` | `from __future__ import annotations`, because tt-umd for Windows has no simulator types to name |
| `.gitignore` | the module and the build folder of Windows |

New, all in this folder: `ttexalens_windows.cmake` (settings for Microsoft's compiler, read by CMake without a change to
upstream's CMake files), `include/cxxabi.h` (a stand-in for a header that this compiler lacks), `build.cmd`,
`make_wheel.py`, and these pages.

## Questions and problems

Please [open an issue](https://github.com/SoakLab/tt-exalens/issues) in this repository, in English or Korean. Tenstorrent does not support this port. It helps to give
the command, the whole error text and the versions of Windows, of the driver and of the packages.

## Licences

tt-exalens is Tenstorrent's, under the [Apache License 2.0](../LICENSE), and so are the changes. See also
[LICENSE_understanding.txt](../LICENSE_understanding.txt).

The wheel contains these libraries, with their licences in its `dist-info/licenses` folder:

| Library | Licence |
|---|---|
| [libdwarf](https://github.com/davea42/libdwarf-code) 2.3.1, unchanged | LGPL 2.1 (some files BSD) |
| [ELFIO](https://github.com/serge1/ELFIO) 3.12 | MIT |
| [nanobind](https://github.com/wjakob/nanobind) | BSD 3-Clause |
| [robin-map](https://github.com/Tessil/robin-map) (part of nanobind) | MIT |

The LGPL gives you the right to use a changed libdwarf in this program. All sources are public, so build it with yours:
`set EXALENS_CMAKE=-DCPM_libdwarf_SOURCE=C:/path/to/your/libdwarf`, then `windows\build.cmd`.

The packages from PyPI are not part of this repository or of the wheel. `pip` gets them from their authors.
