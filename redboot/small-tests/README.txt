To build it:

cmake -S . -B build-arm
cmake --build build-arm

To run:

qemu-arm -L ../build/xc/sysroot ./build-arm/test_hello
