# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

add_library(nested_api INTERFACE)
caors_set_target_folder(nested_api Components)
add_library(nested_alias ALIAS nested_api)
add_library(external_sdk INTERFACE IMPORTED GLOBAL)
set_property(TARGET external_sdk PROPERTY FOLDER External)
