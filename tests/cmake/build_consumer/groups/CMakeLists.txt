# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

project(nested LANGUAGES NONE)
add_custom_target(runtime)
caors_set_target_folder(runtime Runtime)
add_subdirectory(internal)
caors_add_subdirectory(vendor FOLDER ThirdParty/Local)
caors_add_subdirectory(shared FOLDER ThirdParty/Shared FOLDER_SCOPE ROOT BINARY_DIR shared-build)
caors_add_dependency(demo URL invalid://offline SHA256 "${sha}"
  FOLDER Dependencies/Demo OPTIONS DEMO_TESTS OFF DEMO_MODE "local value")
caors_add_dependency(demo URL invalid://offline SHA256 "${sha}"
  FOLDER Dependencies/Demo FOLDER_SCOPE ROOT OPTIONS DEMO_TESTS OFF DEMO_MODE "local value")
