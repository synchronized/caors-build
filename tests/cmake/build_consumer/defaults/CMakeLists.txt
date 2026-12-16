# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

set(local_root "${CMAKE_CURRENT_BINARY_DIR}/cache")
caors_configure_dependencies(DEFAULTS ROOT "${local_root}" OFFLINE ON)
caors_configure_dependencies(DEFAULTS ROOT "${local_root}/ignored" OFFLINE OFF TIMEOUT 0)
file(MAKE_DIRECTORY "${local_root}/archives")
file(COPY_FILE "${root}/local.tar.gz" "${local_root}/archives/${scope}-${sha}.tar.gz")
caors_declare_dependency("${scope}" DEFAULTS VERSION 1.0 URL invalid://scope SHA256 "${sha}")
add_subdirectory(nested)
