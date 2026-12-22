# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

cmake_minimum_required(VERSION 3.23)
project(manifest_consumer LANGUAGES NONE)
if(mode STREQUAL "installed")
  find_package(CaorsBuild 0.2.1 EXACT CONFIG REQUIRED PATHS "${modules}" NO_DEFAULT_PATH)
else()
  include("${modules}/CaorsBuild.cmake")
endif()
caors_configure_dependencies(ROOT "${root}" OFFLINE ON TIMEOUT 5)
caors_declare_dependency(A DEFAULTS VERSION 1 CACHE_NAME a URL "${url}/a.tar.gz" SHA256 "${a}")
caors_declare_dependency(B VERSION 1 URL "${url}/b.zip" SHA256 "${b}")
caors_cache_source(sdk NAME B LAYOUT AS_IS MARKER pkg/entry)
add_subdirectory(child)
caors_export_dependency_manifest(OUTPUT used.json CONSUMED OUT_KEY actual)
if(NOT actual STREQUAL expected)
  message(FATAL_ERROR "跨目录收集的归档键不符：${actual}")
endif()
