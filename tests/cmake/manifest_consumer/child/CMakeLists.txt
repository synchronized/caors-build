# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

caors_export_dependency_manifest(OUTPUT preview.json DEPENDENCIES A B OUT_KEY preview_key)
if(NOT preview_key STREQUAL expected)
  message(FATAL_ERROR "未继承默认来源或 CACHE_NAME")
endif()
caors_cache_source(lib NAME A MARKER entry)
caors_cache_source(sdk NAME B LAYOUT AS_IS MARKER pkg/entry)
