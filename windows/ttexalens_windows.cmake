# SPDX-License-Identifier: Apache-2.0
#
# Windows (MSVC) overlay. CMake includes it right after project(ttexalens) when the configure line has
#   -DCMAKE_PROJECT_ttexalens_INCLUDE=<repo>/windows/ttexalens_windows.cmake
# so no upstream CMake file changes. Pass CPM_FILE to use a CPM.cmake that is already on disk.

if(CPM_FILE)
    include("${CPM_FILE}")
endif()

add_compile_options(/utf-8 /bigobj /permissive- /Zc:__cplusplus /Zc:preprocessor /EHsc)
add_compile_definitions(NOMINMAX WIN32_LEAN_AND_MEAN _CRT_SECURE_NO_WARNINGS)
# <cxxabi.h>: MSVC has none, and the ELF files read here carry Itanium-mangled names.
include_directories("${CMAKE_CURRENT_LIST_DIR}/include")

# On Windows an extension module links the Python import library through Python::Module, which nanobind
# expects from find_package(Python); cmake/nanobind.cmake only looks for Python3.
set(Python_EXECUTABLE "${Python3_EXECUTABLE}")
find_package(Python REQUIRED COMPONENTS Interpreter Development.Module OPTIONAL_COMPONENTS Development.SABIModule)
