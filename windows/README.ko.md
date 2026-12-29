# 윈도우용 tt-exalens

tt-exalens는 Tenstorrent가 만든 카드 점검 도구입니다. 카드의 메모리와 레지스터(카드 안의 설정값을 담는 자리)를 읽고
쓰고, 카드 안의 작은 프로세서(RISC-V 코어)에 프로그램을 넣고, 원하는 자리에서 멈추게 할 수 있습니다.
[TT-LLK](https://github.com/SoakLab/tt-metal/tree/p150-windows/tt_metal/tt-llk)(카드의 계산 장치를 직접 다루는 코드)의
시험도 이 도구로 돌아갑니다.

이 브랜치는 **tt-exalens 0.4.6을 윈도우 11에서, [tt-wind](https://github.com/SoakLab/tt-wind) 드라이버로 돌아가게
옮긴 것**입니다. 개인이 만든 것이고, Tenstorrent가 만들거나 지원하는 것이 아닙니다. [English](README.md)

- [서로 맞는 버전](#서로-맞는-버전)
- [설치](#설치)
- [카드에 쓰기 전에](#카드에-쓰기-전에)
- [쓰는 법](#쓰는-법)
- [직접 빌드하기](#직접-빌드하기)
- [확인한 것](#확인한-것)
- [안 되는 것](#안-되는-것)
- [원본에서 바꾼 것](#원본에서-바꾼-것)
- [라이선스](#라이선스)

## 서로 맞는 버전

윈도우용 포트들이 서로 어떻게 이어지는지는 [무엇이 필요한가요](https://github.com/SoakLab/tt-wind/blob/p100-p150/docs/which.ko.md)에 있습니다.

각 라이브러리는 자기 아래에 있는 라이브러리의 버전을 정확히 정해 둡니다. 섞어 쓰면 알아채기 어려운 고장이 나므로,
원본이 정한 짝을 그대로 지켰고 `pip`이 이것을 검사합니다.

| 부품 | 버전 | 필요한 것 |
|---|---|---|
| 카드 | 블랙홀 p150a, 펌웨어 19.18 | |
| [tt-wind](https://github.com/SoakLab/tt-wind) (드라이버. 리눅스의 tt-kmd 자리) | 100.4.11.0 | 윈도우 11 |
| [tt-umd](https://github.com/SoakLab/tt-umd/tree/p100-p150) (드라이버와 이야기하는 라이브러리) | 0.9.20+windows1 | tt-wind |
| **tt-exalens** | **0.4.6+windows1** | **tt-umd == 0.9.20** |
| `tt-smi` (카드를 보고 다시 시작할 때만 씀) | tt-wind 설치 프로그램에 들어 있는 것 | 위의 것 중 드라이버만. 아래 설명 |
| 파이썬 | 3.13, 64비트 | |

`+windows1`은 윈도우로 옮긴 판이라는 표시입니다. `tt-umd==0.9.20`이라는 요구는 이 표시가 붙은 것도 맞는 버전으로
봅니다([파이썬 버전 규칙](https://peps.python.org/pep-0440/#version-matching)).

파이썬 환경에 PyPI의 `tt-smi`를 함께 깔지 마세요. 그것은 자기에게 맞는 tt-umd 버전을 따로 요구합니다. tt-wind의 설치
프로그램에 든 `tt-smi`는 따로 도는 프로그램이라 파이썬 꾸러미의 버전과 부딪치지 않습니다.

다른 버전의 tt-exalens는 다른 tt-umd를 요구합니다(0.4.4는 0.9.17, 0.4.5는 0.9.19). 윈도우용 0.4.4와 0.9.17의 짝도 릴리스에
그대로 있습니다.

## 설치

1. [tt-wind](https://github.com/SoakLab/tt-wind)의 설치 프로그램으로 드라이버를 설치합니다. `ttwind-info status`에
   카드가 보여야 합니다.
2. 설치 꾸러미 두 개, `tt_umd-0.9.20+windows1-cp313-cp313-win_amd64.whl`과
   `tt_exalens-0.4.6+windows1-cp313-cp313-win_amd64.whl`을 [릴리스](../../../releases)에서 받거나
   [직접 만듭니다](#직접-빌드하기).
3. 꾸러미가 있는 폴더에서 다음을 실행합니다.

   ```bat
   py -3.13 -m venv venv
   venv\Scripts\activate
   pip install --find-links . "tt-umd==0.9.20+windows1" "tt-exalens==0.4.6+windows1"
   pip check
   ```

   나머지는 `pip`이 PyPI에서 받습니다: docopt, fastnumbers, prompt-toolkit, PyYAML, Pyro5, rapidyaml, sortedcontainers,
   tabulate, rich. 버전은 `ttexalens/requirements.txt`에 적힌 그대로이고, 이 파일은 원본에서 바꾸지 않았습니다.

PC에 더 새 버전이 있어도 파이썬은 꼭 3.13이어야 합니다. tt-exalens가 요구하는 fastnumbers 5.1.1에 3.14와 3.15용 윈도우 꾸러미가 없습니다.
그냥 `python`이라고 치면 다른 버전이 실행될 수 있으니 `py -3.13`을 씁니다.

버전을 적지 않고 `pip install tt-exalens`라고 하지 마세요. PyPI에 있는 것은 리눅스 전용 원본입니다.

## 카드에 쓰기 전에

- **다른 프로그램이 카드를 쓰는 동안에는 쓰면 안 됩니다.** tt-metal과 ttnn은 카드를 열 때 "사용 중" 잠금을 잡지만,
  tt-exalens는 그 잠금을 보지 않습니다. 그대로 쓰면 다른 프로그램이 계산하던 코어를 멈춰 버립니다. 잠금을 직접
  잡으세요.

  ```python
  import tt_umd

  with tt_umd.RobustMutex("CHIP_IN_USE_0_PCIe"):   # tt-metal과 ttnn이 0번 카드를 닫을 때까지 기다립니다
      ...                                          # 여기서 ttexalens를 씁니다
  ```
- 시키는 자리에 그대로 씁니다. 주소가 틀리면 카드가 멈출 수 있습니다. `ttwind-info reset`이나 `tt-smi -r`이 PC를 다시
  켜지 않고 카드만 다시 시작합니다.
- 라이브러리의 `warm_reset`은 쓰지 마세요. 확인한 것은 tt-wind의 재시작입니다.

## 쓰는 법

```bat
tt-exalens --help
tt-exalens
```

파이썬에서 코어 하나의 메모리 16바이트를 읽는 예입니다.

```python
import tt_umd
from ttexalens.tt_exalens_init import init_ttexalens
from ttexalens.tt_exalens_lib import read_from_device

with tt_umd.RobustMutex("CHIP_IN_USE_0_PCIe"):
    init_ttexalens()
    print(read_from_device("0,0", 0x20000, num_bytes=16).hex())   # "0,0"은 왼쪽 위부터 센 코어의 자리
```

원본의 [따라 하기](../docs/ttexalens-app-tutorial.md)와 [설명서](../docs/ttexalens-lib-docs.md)는
[아래에 적은 것](#안-되는-것)을 빼면 윈도우에서도 그대로 맞습니다.

## 직접 빌드하기

Visual Studio 2022 Build Tools(C++ 작업 묶음. 그 안의 CMake와 Ninja를 씁니다), 파이썬 3.13, Git이 필요합니다.

```bat
git clone -b windows https://github.com/SoakLab/tt-exalens.git
cd tt-exalens
windows\build.cmd "C:\Program Files\Python313\python.exe"
"C:\Program Files\Python313\python.exe" windows\make_wheel.py wheels
```

CMake가 libdwarf 2.3.1, ELFIO 3.12, nanobind를 원본이 정한 버전으로 GitHub에서 받습니다. `build.cmd`가
`ttexalens\_native_ttexalens.pyd`를 만들고, `make_wheel.py`가 설치 꾸러미로 묶습니다. tt-umd의 꾸러미는
[tt-umd 포크](https://github.com/SoakLab/tt-umd/tree/p100-p150/windows)에서 같은 방법으로 만듭니다.

## 확인한 것

PC 한 대, p150a 한 장에서 확인했습니다(펌웨어 19.18, 코어 120개, tt-wind 100.4.11.0, 윈도우 11).

- 메모리 읽기와 쓰기, 프로그램 넣기, 코어 켜고 끄기: 이 위에서 도는 TT-LLK 시험 1,251개로 확인했습니다. 1,141개가 통과했고 108개는
  건너뛰었습니다. 실패한 2개(하나는 원본도 실패로 예상한 것)와 그 까닭은 [TT-LLK 안내](https://github.com/SoakLab/tt-metal/blob/p150-windows/windows/README.ko.md#시험한-것)에 있습니다.
  tt-exalens 때문에 실패한 것은 없습니다.
- RISC-V 프로그램 파일(ELF, DWARF) 읽기: 프로그램 9개의 이름표, 구역, 소스 줄 번호를 `nm`, `objdump`, `addr2line`의 답과 견주었고 모두
  같았습니다.
- 위의 예제와 `tt-exalens --help`.

확인하지 못한 것: 대화식 프로그램의 명령 하나하나, 중단점, p100, p300, 카드 여러 장.

## 안 되는 것

- **C++ 이름으로 찾기** (`find_symbol_by_demangled_name`): 마이크로소프트 컴파일러에는 RISC-V 프로그램 안의 줄여 적은
  이름을 원래 C++ 이름으로 되돌리는 함수가 없습니다. 줄여 적은 이름 그대로 찾으세요.
- **시뮬레이터**: 리눅스에서만 돌아갑니다.
- **GDB**: 해 보지 않았습니다. `riscv-tt-elf-gdb`가 필요한데, Tenstorrent 컴파일러(sfpi)의 윈도우판에는 넣지
  않았습니다.
- 코어에 명령을 직접 밀어 넣는 기능(TT-LLK 시험의 `EXALENS` 시작 방식)은 해 보지 않았습니다.

## 원본에서 바꾼 것

원본 파일은 세 개만 고쳤습니다.

| 파일 | 바꾼 것 |
|---|---|
| `ttexalens/cpp/elf/dwarf_die.hpp` | `class ElfSymbol;`을 정의와 같게 `struct ElfSymbol;`로. 마이크로소프트 링커는 둘을 다른 것으로 봅니다 |
| `ttexalens/umd_device.py` | `from __future__ import annotations`. 윈도우용 tt-umd에는 시뮬레이터 관련 이름이 없습니다 |
| `.gitignore` | 윈도우에서 만든 모듈과 빌드 폴더 |

새로 넣은 것은 모두 이 폴더에 있습니다. `ttexalens_windows.cmake`(마이크로소프트 컴파일러용 설정. 원본의 CMake 파일은
고치지 않습니다), `include/cxxabi.h`(이 컴파일러에 없는 헤더를 대신하는 것), `build.cmd`, `make_wheel.py`, 그리고 이
안내문입니다.

## 묻거나 알리기

이 저장소의 [이슈](https://github.com/SoakLab/tt-exalens/issues)에 한국어나 영어로 남겨 주세요. Tenstorrent는 이 윈도우판을 지원하지 않습니다. 실행한 명령, 오류 글 전체,
윈도우와 드라이버와 꾸러미의 버전을 함께 적어 주시면 도움이 됩니다.

## 라이선스

tt-exalens는 Tenstorrent의 것이고 [Apache License 2.0](../LICENSE)입니다. 바꾼 부분도 같은 라이선스입니다.
[LICENSE_understanding.txt](../LICENSE_understanding.txt)도 보세요.

설치 꾸러미에는 아래 라이브러리가 들어 있고, 각각의 라이선스는 꾸러미의 `dist-info/licenses` 폴더에 있습니다.

| 라이브러리 | 라이선스 |
|---|---|
| [libdwarf](https://github.com/davea42/libdwarf-code) 2.3.1 (고치지 않음) | LGPL 2.1 (일부 파일은 BSD) |
| [ELFIO](https://github.com/serge1/ELFIO) 3.12 | MIT |
| [nanobind](https://github.com/wjakob/nanobind) | BSD 3-Clause |
| [robin-map](https://github.com/Tessil/robin-map) (nanobind에 들어 있음) | MIT |

LGPL은 고친 libdwarf로 바꿔 쓸 권리를 줍니다. 소스가 모두 공개되어 있으므로 원하는 것으로 다시 빌드하면 됩니다:
`set EXALENS_CMAKE=-DCPM_libdwarf_SOURCE=C:/고친/libdwarf/폴더` 다음에 `windows\build.cmd`.

PyPI의 꾸러미들은 이 저장소에도 설치 꾸러미에도 들어 있지 않습니다. `pip`이 만든 사람들에게서 직접 받습니다.
