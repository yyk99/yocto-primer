# Build the QEMU benchmark (meta-ep930x/recipes-benchmark/.../benchmark.c) on
# the host, to compare with the QEMU results.
#
#   cmake -S . -B /tmp/bench-build && cmake --build /tmp/bench-build
#   ctest --test-dir /tmp/bench-build -V     # runs each variant
#
# Variants (binaries in the build directory):
#   benchmark-native  always built: the host compiler's defaults, -O2 (as Yocto)
#   benchmark-arm     -marm   -march=${BENCH_ARCH}
#   benchmark-thumb   -mthumb -march=${BENCH_ARCH}
# ARM and Thumb are built with the host compiler if it accepts the flags (a
# 32-bit ARM host). Otherwise a 32-bit ARM cross compiler is used (binaries in
# <build>/cross/): BENCH_CROSS_CC, or the first of arm-linux-gnueabi-gcc,
# arm-linux-gnueabihf-gcc, arm-none-linux-gnueabihf-gcc on PATH. If neither
# works the variant is skipped with a message.
#
# Options (-D<name>=<value>):
#   BENCH_ARCH        -march of the ARM/Thumb variants; default armv4t, "" for
#                     the compiler default
#   BENCH_ITERATIONS  iterations that ctest passes to each binary; default 20000
#   BENCH_CROSS_CC    the cross compiler to use
#   BENCH_SRC         another benchmark.c
#
# Notes:
# - A hard-float compiler (arm-linux-gnueabihf-gcc) rejects armv4t ("selected
#   architecture lacks an FPU"). Install gcc-arm-linux-gnueabi (soft float,
#   matches the FPU-less ARM920T), or pass -DBENCH_ARCH=armv7-a+fp.
# - armv7-a gives Thumb-2. The EP9302 (ARM920T, ARMv4T) has only Thumb-1, so
#   such results are not comparable with the QEMU Thumb results.
# - Running the 32-bit binaries needs a CPU and kernel with AArch32 user space
#   (a Raspberry Pi 5 has it). Cross builds are linked statically (no 32-bit
#   libc needed) with -z max-page-size=16384: a static 32-bit binary segfaults
#   on a kernel with 16 KiB pages, as on the Pi 5.
# - Every variant prints the same final state (0x886967FB with the default
#   seed): a check that the builds compute the same thing.
# - The host-compiler check is cached (HOST_CAN_ARM, HOST_CAN_THUMB): after
#   changing the compiler or BENCH_ARCH on a host that can build ARM code
#   itself, use a fresh build directory.
cmake_minimum_required(VERSION 3.16)
project(ep930x_benchmark C)

set(BENCH_SRC
    "${CMAKE_CURRENT_SOURCE_DIR}/../meta-ep930x/recipes-benchmark/ep930x-benchmark/files/benchmark.c"
    CACHE FILEPATH "benchmark.c, shared with the Yocto recipes")
set(BENCH_ARCH "armv4t" CACHE STRING "-march for the ARM and Thumb variants")
set(BENCH_ITERATIONS "20000" CACHE STRING "iterations used by ctest")

# Yocto builds with -O2 and no LTO; do the same whatever CMAKE_BUILD_TYPE is.
set(BENCH_OPT -O2)

include(CheckCSourceCompiles)
set(_probe "int main(void) { return 0; }")

function(add_bench name)
  add_executable(${name} "${BENCH_SRC}")
  target_compile_options(${name} PRIVATE ${BENCH_OPT} ${ARGN})
  target_link_options(${name} PRIVATE ${ARGN})
  add_test(NAME ${name} COMMAND ${name} ${BENCH_ITERATIONS})
endfunction()

enable_testing()
add_bench(benchmark-native)

set(_arch_flag "")
if(BENCH_ARCH)
  set(_arch_flag "-march=${BENCH_ARCH}")
endif()

# Fallback: a 32-bit ARM cross compiler (arm-linux-gnueabi-gcc, or the hard
# float arm-linux-gnueabihf-gcc), used when the host compiler cannot build
# the variant, e.g. on an aarch64 host. Set -DBENCH_CROSS_CC=... to pick one.
# Linked statically (no 32-bit libc needed to run it), with 16 KiB segment
# alignment (a static 32-bit binary segfaults on a 16 KiB-page kernel, as on
# the Raspberry Pi 5). Running it needs a CPU/kernel with AArch32 user space.
set(BENCH_CROSS_CC "" CACHE FILEPATH "32-bit ARM cross gcc (default: search PATH)")
set(_cross_cc "${BENCH_CROSS_CC}")
if(NOT _cross_cc)
  file(GLOB _cands "/usr/bin/arm-linux-gnueabi*-gcc")
  find_program(_cross_cc NAMES arm-linux-gnueabi-gcc arm-linux-gnueabihf-gcc
               arm-none-linux-gnueabihf-gcc)
  if(NOT _cross_cc)
    foreach(c IN LISTS _cands)
      if(c MATCHES "arm-linux-gnueabi[a-z]*-gcc$")
        set(_cross_cc "${c}")
        break()
      endif()
    endforeach()
  endif()
endif()

set(_cross_ld -static -Wl,-z,max-page-size=16384)

function(add_bench_cross mode flags)
  set(out "${CMAKE_CURRENT_BINARY_DIR}/cross/benchmark-${mode}")
  add_custom_command(
    OUTPUT "${out}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${CMAKE_CURRENT_BINARY_DIR}/cross"
    COMMAND "${_cross_cc}" ${BENCH_OPT} ${flags} ${_cross_ld} "${BENCH_SRC}" -o "${out}"
    DEPENDS "${BENCH_SRC}"
    COMMENT "Cross-compiling benchmark-${mode} with ${_cross_cc}"
    VERBATIM)
  add_custom_target(benchmark-${mode} ALL DEPENDS "${out}")
  add_test(NAME benchmark-${mode} COMMAND "${out}" ${BENCH_ITERATIONS})
endfunction()

foreach(mode arm thumb)
  set(_flags "-m${mode}" ${_arch_flag})
  list(JOIN _flags " " _flag_str)
  set(CMAKE_REQUIRED_FLAGS "${_flag_str}")
  string(TOUPPER "${mode}" _up)
  check_c_source_compiles("${_probe}" HOST_CAN_${_up})
  unset(CMAKE_REQUIRED_FLAGS)
  if(HOST_CAN_${_up})
    add_bench(benchmark-${mode} ${_flags})
    continue()
  endif()

  set(_ok FALSE)
  if(_cross_cc)
    file(WRITE "${CMAKE_BINARY_DIR}/probe.c" "${_probe}\n")
    execute_process(
      COMMAND "${_cross_cc}" ${_flags} ${_cross_ld} "${CMAKE_BINARY_DIR}/probe.c"
              -o "${CMAKE_BINARY_DIR}/probe-${mode}"
      RESULT_VARIABLE _rc OUTPUT_QUIET ERROR_VARIABLE _err)
    if(_rc EQUAL 0)
      set(_ok TRUE)
    endif()
  endif()
  if(_ok)
    message(STATUS "Host compiler cannot build ${mode} code; using ${_cross_cc}")
    add_bench_cross(${mode} "${_flags}")
  else()
    message(STATUS "Cannot build ${mode} code (${_flag_str}) with the host compiler or a cross compiler ${_cross_cc}: skipping benchmark-${mode}")
    if(_cross_cc MATCHES "gnueabihf")
      message(STATUS "  (a hard-float compiler rejects armv4t; try -DBENCH_ARCH=armv7-a+fp, or install arm-linux-gnueabi-gcc)")
    endif()
  endif()
endforeach()
