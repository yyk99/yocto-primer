set(CMAKE_BUILD_TYPE Debug CACHE STRING "")
cmake_minimum_required(VERSION 3.16)

# Use the toolchain from ../build unless one is given on the command line
if(NOT CMAKE_TOOLCHAIN_FILE)
  set(CMAKE_TOOLCHAIN_FILE "${CMAKE_CURRENT_SOURCE_DIR}/arm-toolchain.cmake")
endif()

project(test_hello C)

add_executable(test_hello test_hello.c)
