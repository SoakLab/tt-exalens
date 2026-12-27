// SPDX-License-Identifier: Apache-2.0
//
// Stand-in for the Itanium C++ ABI <cxxabi.h>, which MSVC does not have. It reports every name as
// "not a valid mangled name" (-2), so ElfSymbol::demangled_name stays empty and
// find_symbol_by_demangled_name() finds nothing.

#pragma once

#include <cstddef>

namespace abi {

inline char* __cxa_demangle(const char* /*mangled_name*/, char* /*output_buffer*/, size_t* /*length*/, int* status) {
    if (status != nullptr) {
        *status = -2;
    }
    return nullptr;
}

}  // namespace abi
