# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

cmake_minimum_required(VERSION 3.23)
set(configure "${CMAKE_COMMAND}" -S "${CMAKE_CURRENT_LIST_DIR}/providers" ${generator} "${origin}")
execute_process(COMMAND ${configure} -B "${out}/ok" COMMAND_ERROR_IS_FATAL ANY)
set(partial TARGETS)
set(missing PACKAGE)
set(wrong VERSION)
set(incomplete TARGETS)
set(conflict PROVIDER)
set(bad_path SOURCE_DIR)
set(changed OPTIONS)
set(local_version PROJECT_VERSION)
set(package_version VERSION)
foreach(case IN ITEMS partial missing wrong incomplete conflict bad_path changed local_version package_version)
  execute_process(COMMAND ${configure} -B "${out}/${case}" "-DCASE=${case}"
    RESULT_VARIABLE result ERROR_VARIABLE log ENCODING UTF-8)
  if(result EQUAL 0 OR NOT log MATCHES "${${case}}")
    message(FATAL_ERROR "${case} 未按预期拒绝：${log}")
  endif()
endforeach()
