# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

caors_configure_dependencies(DEFAULTS ROOT "${local_root}/nested")
caors_cache_source(prepared NAME "${scope}" URL invalid://scope SHA256 "${sha}" MARKER fixture.txt)
if(NOT prepared STREQUAL "${local_root}/sources/${scope}/${sha}")
  message(FATAL_ERROR "未继承独立的目录默认值：${prepared}")
endif()
