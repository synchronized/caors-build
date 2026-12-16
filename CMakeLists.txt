# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

cmake_minimum_required(VERSION 3.23)
include(cmake/caors_build_version.cmake)
project(CaorsBuild VERSION "${CAORS_BUILD_VERSION}" LANGUAGES NONE)

# 作为子工程时，宿主在自己的目录作用域显式加载入口。
if(PROJECT_IS_TOP_LEVEL)
  include(cmake/CaorsBuild.cmake)
  set(CAORS_BUILD_INSTALL_LIBDIR "lib" CACHE STRING "纯 CMake 包的安装目录")
  caors_install_build("${CAORS_BUILD_INSTALL_LIBDIR}/cmake/CaorsBuild")
  install(FILES LICENSE DESTINATION share/doc/CaorsBuild COMPONENT CaorsBuild)
  option(CAORS_BUILD_TESTING "验证纯 CMake 模块" ON)
  if(CAORS_BUILD_TESTING)
    enable_testing()
    add_subdirectory(tests/cmake)
  endif()
endif()
