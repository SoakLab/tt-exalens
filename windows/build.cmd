@echo off
rem Builds ttexalens\_native_ttexalens.pyd. Usage: windows\build.cmd <python.exe> [more cmake -D options]
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
cd /d %~dp0..
set "PY=%~1"
shift
cmake -S . -B .build\win -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_PYTHON_WHEEL=ON "-DPython3_EXECUTABLE=%PY%" -DCMAKE_PROJECT_ttexalens_INCLUDE=%CD:\=/%/windows/ttexalens_windows.cmake %EXALENS_CMAKE% || exit /b 1
cmake --build .build\win -- -k 0
