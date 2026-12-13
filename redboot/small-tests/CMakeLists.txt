set(CMAKE_BUILD_TYPE Debug CACHE STRING "")
cmake_minimum_required(VERSION 3.16)

# Use the toolchain from ../build unless one is given on the command line
if(NOT CMAKE_TOOLCHAIN_FILE)
  set(CMAKE_TOOLCHAIN_FILE "${CMAKE_CURRENT_SOURCE_DIR}/arm-toolchain.cmake")
endif()

project(test_hello C ASM)

set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/lib)
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/bin)

add_executable(test_hello test_hello.c)

add_executable(test_hello_thumb test_hello_thumb.c)
target_compile_options(test_hello_thumb PRIVATE -march=armv4t -mthumb-interwork)

# ARM main() calling a Thumb helper that makes no libc calls
add_executable(test_hello_option2_thumb test_hello_option2_thumb.c)
target_compile_options(test_hello_option2_thumb PRIVATE -march=armv4t -mthumb-interwork)

# Assembly only: exit(65) with a raw system call, no libc
add_executable(prog3a prog3a.s)
target_link_options(prog3a PRIVATE -nostdlib -static)

# Assembly only:
add_executable(prog6a prog6a.s)
target_link_options(prog6a PRIVATE -nostdlib -static)
