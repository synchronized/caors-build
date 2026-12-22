# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

# 第三方自己设置的默认目录、显式目录和同名目录。
add_custom_target(plain)
set(CMAKE_FOLDER Utilities)
add_custom_target(utility)
add_custom_target(overridden)
set_property(TARGET overridden PROPERTY FOLDER ThirdParty/Local)
add_subdirectory(tools)
