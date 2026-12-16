# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

cmake_minimum_required(VERSION 3.23)
include("${CAORS_BUILD_SOURCE}/cmake/CaorsBuild.cmake")
caors_configure_dependencies(DEFAULTS ROOT "${CAORS_BUILD_CACHE_DIR}/defaults" OFFLINE OFF TIMEOUT 120)
caors_configure_dependencies(ROOT "${CAORS_BUILD_CACHE_DIR}/global" OFFLINE OFF TIMEOUT 30)
# 查询合并后的字段，避免用实际等待时间推断锁超时。
_caors_cache_policy(probe "" "" "")
if(NOT probe_ROOT STREQUAL CAORS_BUILD_CACHE_DIR OR NOT probe_OFFLINE OR NOT probe_TIMEOUT STREQUAL "0")
  message(FATAL_ERROR "命令行未覆盖父工程配置")
endif()
set(local_ROOT "${CAORS_BUILD_CACHE_DIR}/override")
set(local_OFFLINE OFF)
set(local_TIMEOUT 8)
_caors_cache_policy(local "" "" "")
if(NOT local_ROOT STREQUAL "${CAORS_BUILD_CACHE_DIR}/override" OR NOT local_OFFLINE OR
   NOT local_TIMEOUT STREQUAL "8")
  message(FATAL_ERROR "显式调用参数或强制离线策略未生效")
endif()
