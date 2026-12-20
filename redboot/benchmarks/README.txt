benchmarks/ - code size baselines and QEMU results for ARM vs Thumb, plus a
CMake project that builds the same benchmark.c on the host for comparison.

Build and run on the host (options and details: see CMakeLists.txt):

  # native only (ARM and Thumb are skipped if no usable compiler is found)
  cmake -S . -B /tmp/bench-build && cmake --build /tmp/bench-build
  /tmp/bench-build/benchmark-native

  # native, ARM and Thumb on an aarch64 host with arm-linux-gnueabihf-gcc
  cmake -S . -B /tmp/bench-build -DBENCH_ARCH=armv7-a+fp
  cmake --build /tmp/bench-build
  ctest --test-dir /tmp/bench-build -V

  # one binary, longer run
  /tmp/bench-build/cross/benchmark-thumb 200000

Sample results (silvana: Raspberry Pi 5, aarch64, 20000 iterations,
-DBENCH_ARCH=armv7-a+fp):

  benchmark-native (aarch64)   ~156 M ops/sec
  benchmark-arm                ~188 M ops/sec
  benchmark-thumb (Thumb-2)    ~143-150 M ops/sec
