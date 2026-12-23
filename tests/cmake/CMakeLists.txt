# SPDX-License-Identifier: MIT
# Copyright (c) 2026 CAORS contributors

# 子工程复用当前生成器，避免无语言测试在只有 Ninja 的环境里回退到 Make。
set(CAORS_TEST_GENERATOR_ARGS -G "${CMAKE_GENERATOR}")
if(CMAKE_GENERATOR_PLATFORM)
  list(APPEND CAORS_TEST_GENERATOR_ARGS -A "${CMAKE_GENERATOR_PLATFORM}")
endif()
if(CMAKE_GENERATOR_TOOLSET)
  list(APPEND CAORS_TEST_GENERATOR_ARGS -T "${CMAKE_GENERATOR_TOOLSET}")
endif()

add_test(NAME caors.cmake.dependency_cache
  COMMAND "${CMAKE_COMMAND}"
    "-DCAORS_BUILD_SOURCE=${PROJECT_SOURCE_DIR}"
    "-DCAORS_TEST_BINARY_DIR=${CMAKE_CURRENT_BINARY_DIR}/dependency-cache-contract"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/dependency_cache_test.cmake")
include("${PROJECT_SOURCE_DIR}/cmake/caors_testing.cmake")
caors_configure_test(caors.cmake.dependency_cache TIMEOUT 90 LABELS cmake)

add_test(NAME caors.cmake.build_consumer
  COMMAND ${CMAKE_COMMAND} -S "${CMAKE_CURRENT_SOURCE_DIR}/build_consumer"
    -B "${CMAKE_CURRENT_BINARY_DIR}/build_consumer/${CMAKE_GENERATOR}"
    ${CAORS_TEST_GENERATOR_ARGS}
    "-DCAORS_BUILD_SOURCE=${PROJECT_SOURCE_DIR}")
caors_configure_test(caors.cmake.build_consumer TIMEOUT 90 LABELS cmake)

# 仅安装构建模块，不要求 Runtime 或目标工具链。安装和消费使用隔离目录。
set(build_prefix "${CMAKE_CURRENT_BINARY_DIR}/build-only-prefix")
add_test(NAME caors.cmake.install_build
  COMMAND "${CMAKE_COMMAND}" --install "${PROJECT_BINARY_DIR}" --component CaorsBuild
    --config "$<CONFIG>" --prefix "${build_prefix}")
set_tests_properties(caors.cmake.install_build PROPERTIES FIXTURES_SETUP caors_build_only)
add_test(NAME caors.cmake.installed_build_consumer
  COMMAND ${CMAKE_COMMAND} -S "${CMAKE_CURRENT_SOURCE_DIR}/build_consumer"
    -B "${CMAKE_CURRENT_BINARY_DIR}/installed_build_consumer"
    ${CAORS_TEST_GENERATOR_ARGS}
    "-DCaorsBuild_DIR=${build_prefix}/${CAORS_BUILD_INSTALL_LIBDIR}/cmake/CaorsBuild"
    "-DCMAKE_FIND_USE_PACKAGE_REGISTRY=FALSE")
set_tests_properties(caors.cmake.installed_build_consumer PROPERTIES FIXTURES_REQUIRED caors_build_only)

foreach(mode IN ITEMS source installed)
  set(origin "-DCAORS_BUILD_SOURCE=${PROJECT_SOURCE_DIR}")
  if(mode STREQUAL "installed")
    set(origin "-DCaorsBuild_DIR=${build_prefix}/${CAORS_BUILD_INSTALL_LIBDIR}/cmake/CaorsBuild")
  endif()
  add_test(NAME caors.cmake.labels_${mode}
    COMMAND "${CMAKE_COMMAND}" "-Dorigin=${origin}" "-Dgenerator=${CAORS_TEST_GENERATOR_ARGS}"
      "-Dout=${CMAKE_CURRENT_BINARY_DIR}/labels_${mode}" -P "${CMAKE_CURRENT_SOURCE_DIR}/check_labels.cmake")
  caors_configure_test(caors.cmake.labels_${mode} MODULES cmake TYPE contract TIMEOUT 90)
  add_test(NAME caors.cmake.providers_${mode}
    COMMAND "${CMAKE_COMMAND}" "-Dorigin=${origin}" "-Dgenerator=${CAORS_TEST_GENERATOR_ARGS}"
      "-Dout=${CMAKE_CURRENT_BINARY_DIR}/providers_${mode}" -P "${CMAKE_CURRENT_SOURCE_DIR}/check_providers.cmake")
  caors_configure_test(caors.cmake.providers_${mode} MODULES cmake TYPE contract TIMEOUT 90)
endforeach()
set_tests_properties(caors.cmake.labels_installed PROPERTIES FIXTURES_REQUIRED caors_build_only)
set_tests_properties(caors.cmake.providers_installed PROPERTIES FIXTURES_REQUIRED caors_build_only)

foreach(mode IN ITEMS source installed)
  set(modules "${PROJECT_SOURCE_DIR}/cmake")
  if(mode STREQUAL "installed")
    set(modules "${build_prefix}/${CAORS_BUILD_INSTALL_LIBDIR}/cmake/CaorsBuild")
  endif()
  add_test(NAME caors.cmake.manifest_${mode}
    COMMAND "${CMAKE_COMMAND}" "-Dmodules=${modules}" "-Dmode=${mode}" "-Dgenerator=${CAORS_TEST_GENERATOR_ARGS}"
      "-Dbase=${CMAKE_CURRENT_BINARY_DIR}/manifest_${mode}" -P "${CMAKE_CURRENT_SOURCE_DIR}/manifest_test.cmake")
  caors_configure_test(caors.cmake.manifest_${mode} MODULES cmake TYPE contract TIMEOUT 90)
  add_test(NAME caors.cmake.maintenance_${mode}
    COMMAND "${CMAKE_COMMAND}" "-Dmodules=${modules}" "-Dbase=${CMAKE_CURRENT_BINARY_DIR}/maintenance_${mode}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/maintenance_test.cmake")
  caors_configure_test(caors.cmake.maintenance_${mode} MODULES cmake TYPE contract TIMEOUT 90)
endforeach()
set_tests_properties(caors.cmake.manifest_installed PROPERTIES FIXTURES_REQUIRED caors_build_only)
set_tests_properties(caors.cmake.maintenance_installed PROPERTIES FIXTURES_REQUIRED caors_build_only)

add_test(NAME caors.cmake.cache_cli
  COMMAND "${CMAKE_COMMAND}" "-DCAORS_BUILD_SOURCE=${PROJECT_SOURCE_DIR}"
    "-DCAORS_BUILD_CACHE_DIR=${CMAKE_CURRENT_BINARY_DIR}/cli-cache"
    -DCAORS_BUILD_OFFLINE=ON -DCAORS_BUILD_LOCK_TIMEOUT=0
    -P "${CMAKE_CURRENT_SOURCE_DIR}/check_cli.cmake")

foreach(case IN ITEMS web_shared unknown_target mixed_sources
                      dependency_sha dependency_options dependency_odd dependency_duplicate
                      dependency_folder dependency_scope
                      fallback_exact fallback_range fallback_digest
                      policy_defaults_only policy_relative policy_boolean policy_timeout policy_empty policy_offline policy_raw
                      range_upper range_lower version_exact version_digest version_late version_missing)
  add_test(NAME caors.cmake.reject_${case}
    COMMAND "${CMAKE_COMMAND}"
      "-DCAORS_BUILD_SOURCE=${PROJECT_SOURCE_DIR}"
      "-DGENERATOR_ARGS=${CAORS_TEST_GENERATOR_ARGS}"
      "-DCASE=${case}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/check_build_rejection.cmake")
  caors_configure_test(caors.cmake.reject_${case} TIMEOUT 90 LABELS cmake)
endforeach()
