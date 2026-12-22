# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

caors_export_dependency_manifest(OUTPUT preview.json DEPENDENCIES A B OUT_KEY preview_key)
if(NOT preview_key STREQUAL expected)
  message(FATAL_ERROR "未继承默认来源或 CACHE_NAME")
endif()
caors_cache_source(lib NAME A MARKER entry)
caors_cache_source(sdk NAME B LAYOUT AS_IS MARKER pkg/entry)

# 子工程首次选源后，父目录也应取得相同的物理缓存名。
caors_declare_dependency(ChildOnly DEFAULTS CACHE_NAME a VERSION 1 URL "${url}/a.tar.gz" SHA256 "${a}")
caors_cache_source(child_lib NAME ChildOnly MARKER entry)
