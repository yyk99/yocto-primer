# CMake toolchain file for the toolchain built in ../build (see ../xc-env.sh).
get_filename_component(_redboot "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
set(_xc "${_redboot}/build/xc")
set(_triple arm-poky-linux-musleabi)

# xc-env.sh creates build/xc (sysroot + tool symlinks) on first use
if(NOT EXISTS "${_xc}/sysroot")
  execute_process(
    COMMAND bash -c ". ./xc-env.sh"
    WORKING_DIRECTORY "${_redboot}"
    RESULT_VARIABLE _rc)
  if(NOT _rc EQUAL 0 OR NOT EXISTS "${_xc}/sysroot")
    message(FATAL_ERROR "cannot set up ${_xc}: build the image first")
  endif()
endif()

set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR arm)
set(CMAKE_C_COMPILER   "${_xc}/bin/${_triple}-gcc")
set(CMAKE_CXX_COMPILER "${_xc}/bin/${_triple}-g++")
set(CMAKE_ASM_COMPILER "${_xc}/bin/${_triple}-gcc")
set(CMAKE_SYSROOT "${_xc}/sysroot")
# gcc runs plain "as" and "ld", which are symlinks in build/xc/bin
set(CMAKE_C_FLAGS_INIT   "-march=armv4 -marm -B${_xc}/bin")
set(CMAKE_CXX_FLAGS_INIT "-march=armv4 -marm -B${_xc}/bin")
set(CMAKE_ASM_FLAGS_INIT "-march=armv4 -marm -B${_xc}/bin")

set(CMAKE_FIND_ROOT_PATH "${_xc}/sysroot")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)

# Let ctest and try_run use qemu-arm on the host
set(CMAKE_CROSSCOMPILING_EMULATOR qemu-arm)
