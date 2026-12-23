# caors-build

面向 CMake 3.23 及以上的纯 CMake 工具包。可独立管理项目依赖、探测工具链和平台、配置目标警告、消毒器和测试。
无需 CAORS Runtime、GLM 或预装 C/C++ 编译器。版本见[版本文件](cmake/caors_build_version.cmake)，采用 [MIT 许可](LICENSE)。

## 快速开始

```sh
cmake -S . -B build/test -G Ninja
ctest --test-dir build/test --output-on-failure
cmake --install build/test --prefix build/tools
```

宿主通过 `CMAKE_PREFIX_PATH` 提供安装前缀，或从固定版本源码直接加载。两者选其一。
同一 CMake 配置中重复加载须使用同一来源和版本。

```cmake
find_package(CaorsBuild 0.3 CONFIG REQUIRED)
caors_detect_platform(PREFIX target)
# 启用 CXX 后
caors_detect_compiler(PREFIX compiler LANGUAGE CXX)
caors_resolve_linkage(OUT_VAR mode REQUEST AUTO)
```

平台输出为 `target_SYSTEM`、`target_ARCH`、`target_HOST_SYSTEM` 和 `target_HOST_ARCH`。
编译器输出为 `compiler_ID`、`compiler_VERSION`、`compiler_FRONTEND_VARIANT` 和 `compiler_SIMULATE_ID`。
`FRONTEND_VARIANT` 表示命令行风格，`SIMULATE_ID` 表示 CMake 检测到的模拟编译器 ABI，未检测到时为空。
例如，面向 MSVC ABI 的 Clang 可以同时返回 `FRONTEND_VARIANT=GNU` 和 `SIMULATE_ID=MSVC`。
[工具链测试](tests/cmake/toolchain_consumer/CMakeLists.txt)演示目标警告和插桩。
测试属性助手通过 `include("${CaorsBuild_DIR}/caors_testing.cmake")` 按需加载。

## IDE 目标目录（0.2 起）

从旧次版本迁移时更新 `find_package` 的次版本要求、锁定版本和归档摘要。安装包使用
`SameMinorVersion`。宿主决定是否设置全局 `USE_FOLDERS`，工具不会更改该开关。

```cmake
# 父工程已声明依赖来源
caors_add_dependency(caors FOLDER Dependencies/Caors)
caors_add_subdirectory(external/vendor FOLDER ThirdParty/Vendor FOLDER_SCOPE ROOT)

# 子工程在定义目标的目录中调用
caors_set_target_folder(runtime Runtime)
caors_set_target_folder(memory_tests Tests/Memory)
caors_check_target_folders(TARGETS runtime memory_tests MODE ERROR)
```

独立构建的 `Runtime` 嵌入后为 `Dependencies/Caors/Runtime`。普通 `add_subdirectory`
继承前缀。两个引入接口均支持 `FOLDER <路径> [FOLDER_SCOPE RELATIVE|ROOT]`。
默认逐层追加，`ROOT` 从解决方案根开始，和缓存参数 `ROOT <绝对路径>` 独立。
目录名称由调用方决定，用 / 分层，不接受绝对路径或 . 和 .. 路径段。
`caors_add_subdirectory(source FOLDER ... [BINARY_DIR dir] [EXCLUDE_FROM_ALL])`
用于新增前缀，源码树外的目录需指定构建目录。它在函数内调用子工程，子工程通过
`PARENT_SCOPE` 返回的普通变量不会传到宿主。需要原生变量传播时沿用原生命令。

显式分组隔离宿主的 `CMAKE_FOLDER`。子树配置返回时，未接入的目标自动归入前缀，
保留第三方自身的默认或显式目录。已处理的嵌套目标、导入目标和别名跳过。
目录只影响 IDE 展示，纯接口库、被排除且未引用的工程可能不出现在解决方案中。
不传 `FOLDER` 的依赖保持原有引入方式。复用时首次引入决定归属，后续显式请求不同
完整前缀会告警。SHA256 与 OPTIONS 的冲突检查不变。
漏分组检查只读取给定目标当时的属性，默认 `MODE WARNING`，可设为 `ERROR`。

## CTest 标签（0.2 起）

宿主负责开启测试、发现和注册。在注册测试的同一目录调用设置函数。源码消费时
直接加载源码中的 `cmake/caors_testing.cmake`，安装后可按下例加载。

```cmake
include("${CaorsBuild_DIR}/caors_testing.cmake")
caors_configure_test(caors.integration.events_async
  PROJECT caors MODULES events async TYPE integration
  RISKS concurrency lifetime TIMEOUT 30 LABELS nightly)
caors_configure_test(caors.integration.events_async RISKS allocation)
```

分类参数放在 `LABELS` 前。只传旧参数时不自动分类，旧 `LABELS` 中的
`PROJECT`、`MODULES`、`TYPE` 和 `RISKS` 仍按普通标签处理。
首次分类默认采用当前 `PROJECT_NAME`，独立消费工程可显式指定所属工程。
类型可选 `unit`、`integration`、`consumer`、`contract` 之一。
同一测试后续调用沿用工程和类型，显式冲突报错。模块和风险可多次追加，按值去重。
推荐风险包括 `allocation`、`lifetime`、`abi`、`concurrency`，可自行扩展。
按需传入 `TIMEOUT` 和 `WORKING_DIRECTORY`，分类不会移动目标或改变其他测试。

每个分类值同时生成原始标签和带维度的标签。分类测试为工具保留
`project.`、`module.`、`type.`、`risk.` 前缀。原始标签可能重名，
例如 Gneiss 测试也可能有 `caors` 标签，按工程筛选推荐用 `project.caors`。
多次 `-L` 取交集，单个正则可用 | 取并集，CTest 仍会自动加入所需夹具。

```sh
ctest -L '^concurrency$' --no-tests=error
ctest -L '^project[.]caors$' -L '^module[.]memory$' --no-tests=error
ctest -L '^events$' -L '^async$' --no-tests=error
ctest -L '^(memory|containers)$' --no-tests=error
```

## 首次构建

父工程先用 CMake 自带的 FetchContent 获取本工具。下例的 URL 和 SHA-256 来自宿主固定的源码清单。
离线时将 URL 指向已准备好的本地归档，并保留同一摘要。入口须在宿主目录作用域加载。
后续依赖全部使用本工具，包括支持外部 CaorsBuild 的 caors-core。

```cmake
include(FetchContent)
FetchContent_Declare(caors_build URL "${build_url}" URL_HASH "SHA256=${build_sha256}")
FetchContent_MakeAvailable(caors_build)
include("${caors_build_SOURCE_DIR}/cmake/CaorsBuild.cmake")

caors_configure_dependencies(ROOT "${CMAKE_SOURCE_DIR}/vendor/cache" OFFLINE OFF TIMEOUT 300)
caors_declare_dependency(caors VERSION "${core_version}" URL "${core_url}" SHA256 "${core_sha256}")
caors_add_dependency(caors OPTIONS CAORS_BUILD_TESTING OFF CAORS_BUILD_EXAMPLES OFF)
```

宿主应启用被引入工程需要的语言。需要安装子工程时，使用 `caors_cache_source` 后自行调用
`add_subdirectory`，因为 `caors_add_dependency` 默认使用 `EXCLUDE_FROM_ALL`。
`caors_add_dependency` 要求归档只有一个顶层目录。锁定依赖必须来自可信来源，解压后的共享目录按只读使用。

## 离线归档清单（0.2.1 起）

从已有的 `caors_declare_dependency()` 声明导出 JSON。只需加载 CaorsBuild 和声明，
不必先调用 `caors_cache_source()` 或启用编译器。也可在带
`cmake_minimum_required(VERSION 3.23)` 的 `cmake -P` 脚本中使用。
安装后可用 `find_package(CaorsBuild 0.3 CONFIG REQUIRED)`。

```cmake
# 在原声明里指定实际缓存名。消费时只传逻辑名称 Catch2。
caors_declare_dependency(Catch2 DEFAULTS CACHE_NAME catch2
  VERSION "${CAORS_CATCH2_VERSION}" VERSION_RANGE "${CAORS_CATCH2_VERSION_RANGE}"
  URL "${CAORS_CATCH2_URL}" SHA256 "${CAORS_CATCH2_SHA256}")
# 假设 glm 和 ctrack 也已声明，本例全部使用源码供应方式。
set(required glm Catch2)
if(CAORS_BUILD_BENCHMARKS)
  list(APPEND required ctrack)
endif()
set(manifest "${CMAKE_CURRENT_BINARY_DIR}/dependencies.json")
caors_export_dependency_manifest(OUTPUT "${manifest}" OUT_KEY key DEPENDENCIES ${required})
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/archive-key.txt" "${key}\n")
```

- `DEPENDENCIES` 按当前目录可见的声明和父工程锁定预览，只检查列出的依赖。
  导出不会锁定尚未使用的默认版本。应在父工程声明完成后调用，由宿主选择实际需要的包。
  缓存名由声明决定，默认与逻辑名称大小写完全一致。父工程与子工程应约定相同的缓存名。
- 也可在配置结束前调用
  `caors_export_dependency_manifest(OUTPUT "${manifest}" OUT_KEY key CONSUMED)`，
  收集本次 CMake 进程中所有子工程的归档请求，包括命中源码缓存的请求。
  两种模式互斥，`OUT_KEY` 可省略。共享内容键只写一条，消费模式保留首个来源。
  跨多个缓存根时，清单表示要集中准备的并集。
- 系统包、外部下载和 CaorsBuild 自身的自举不会自动被收集。离线机器应预装构建工具，
  或用相同的自举锁定信息显式声明并列入 `DEPENDENCIES`。

### 准备与核验

在 CI 恢复归档缓存后执行下列步骤。准备和核验只需加载工具并读取清单，无需重复执行依赖声明。

```cmake
caors_prepare_archives(MANIFEST "${manifest}" ROOT "${cache_root}" TIMEOUT 300)
caors_verify_archives(MANIFEST "${manifest}" ROOT "${cache_root}")
```

准备接口按内容键加锁，默认允许下载缺失项，损坏时失败并保留原件。
支持 `OFFLINE ON`，遵守 `CAORS_BUILD_OFFLINE` 强制禁网。两者都可从缓存配置继承绝对
`ROOT`。核验接口不写锁、不写缓存、不联网，按项报告 OK、MISSING 或 MISMATCH，
汇总异常后返回失败。它检查清单所需的归档，忽略额外文件，不检查解包内容。

离线交付只需清单和 `archives/` 中所需文件。另备自举工具和系统依赖，在干净缓存中
以 `-DCAORS_BUILD_OFFLINE=ON` 配置，按需生成 `sources/` 或 `unpacked/`。
源码已就绪时普通构建可以跳过归档，无法代替独立核验。不要分发 `locks/` 和 `staging/`。

### 稳定缓存标识

JSON schema 1 包含 `archive_key` 和 `archives` 数组，每项记录 `name`、`cache_name`、
`version`、`url`、`sha256`、`archive`（首选文件名，仍接受已有另一后缀）。
使用可信清单。集合标识校验不验证清单来源。URL 应为公开 HTTP(S) 或本地测试用
`file:///` 地址，不能携带用户信息、查询参数或片段，空格应编码。跨机器交付避免本机 URL。

按 `<cache_name>-<sha256>` 区分大小写排序去重。对首行 `caors-archives-v1`
及后续每行 `<cache_name>|<sha256>` 求 SHA256，每行含末尾 LF，输出
`caors-archives-v1-<摘要>`。CI 用此标识缓存 `archives/`，不要散列整个 JSON 或声明文件。
注释、顺序、镜像、版本文字、未选项、解压布局和构建参数不影响标识。
如需额外平台隔离，可在 CI 键前添加平台名。恢复旧归档集合后仍应准备并核验。

## 缓存维护（0.3 起）

不在配置、构建或安装时自动清理。在更新依赖后或定期维护时先查看候选列表。
实际删除前停止共享此缓存的配置、编译和测试进程。内容锁只保护下载和解包期间，
编译器读取源码时没有持锁。适用于可信、独占维护的本地目录。

在 PowerShell 中从仓库根目录运行，安装后将工具路径换成安装包目录下的同名脚本。

```powershell
$tool = "cmake/caors_cache_tool.cmake"
$cache = (Resolve-Path "vendor/cache").Path
cmake "-DROOT=$cache" -DACTION=STATUS -P $tool

# 默认仅预览至少 7 天未修改的 staging 条目
cmake "-DROOT=$cache" -DACTION=PRUNE -P $tool

# 传入要保留的多份清单，预览超过 30 天的解包缓存和归档
$options = @("-DROOT=$cache", "-DACTION=PRUNE", "-DTYPES=SOURCES;ARCHIVES",
  "-DMANIFESTS=build/debug.json;build/release.json", "-DMIN_AGE_DAYS=30")
cmake @options -P $tool
# 核对清单覆盖所有共用工程、分支、平台、可选依赖和自举包后，再单独执行
# cmake @options -DAPPLY=ON -P $tool
```

在已加载 CaorsBuild 的维护脚本中也可以调用公共函数。

```cmake
caors_cache_status(ROOT "${cache_root}")
caors_prune_cache(ROOT "${cache_root}" TYPES STAGING MIN_AGE_DAYS 7 DRY_RUN)
caors_prune_cache(ROOT "${cache_root}" MANIFESTS "${debug}" "${release}"
  TYPES SOURCES MIN_AGE_DAYS 30 DRY_RUN)
```

- `ROOT` 必须显式传入已存在的绝对目录。默认 `DRY_RUN`，替换为 `APPLY` 才执行。
  `MIN_AGE_DAYS` 按条目和内部文件的最近修改时间计算，0 表示不保留整天的缓冲期。
  修改时间无法说明最后使用时间，活跃依赖务必列入保留清单。
- `STAGING` 只匹配能唯一关联到已有锁的临时目录，可单独清理。清理 `SOURCES`
  或 `ARCHIVES` 必须提供合计非空的有效清单，按所有清单的并集保留，匹配时忽略大小写。
  `SOURCES` 包括 `sources/` 和 `unpacked/` 中完成标记相符的条目。
  `ARCHIVES` 只识别规范的摘要文件名，不会自动保护未列入清单的自举包。
- 统计按可识别条目的逻辑字节数计，不代表磁盘实际释放空间。预览不获取写锁，
  实际执行会尝试逐项加锁，忙时跳过。锁文件保留，未知项、异常源码、含链接条目不删除。
  遇到非法根路径、链接形式的缓存分区或无效清单时拒绝操作。删除不可撤销。

## 独立构建模块

宿主可通过源码入口 `cmake/CaorsBuild.cmake` 或 `find_package(CaorsBuild CONFIG REQUIRED)`
加载 `caors_cache_source`。加载本身不会启用编译器。
底层入口要求绝对缓存根、离线策略和非负整数锁超时均有明确值，可通过下文的全局配置提供。输出变量接收只读源码目录。

```cmake
caors_cache_source(dependency_source
  NAME "${name}" URL "${url}" SHA256 "${sha256}" MARKER "${entry}"
  ROOT "${cache_root}" OFFLINE ON TIMEOUT 30)
```

### 缓存名迁移（0.2.2 起）

已声明依赖在消费时自动继承缓存名。若要复用已有的 `catch2-<sha256>.tar.gz`，
将 `CACHE_NAME catch2` 移到上面的 `caors_declare_dependency(Catch2 ...)` 声明，
保留逻辑包名和目标名的大小写。配置好缓存策略后直接调用

```cmake
caors_cache_source(catch_source NAME Catch2 MARKER extras/catch_amalgamated.cpp)
```

消费时重复相同的缓存名仍可用。若声明省略别名，单独在消费时把 `Catch2` 改成
`catch2` 会在访问缓存前报错，即使文件系统忽略大小写。目录默认声明首次选源时，
缓存名与版本一起锁定。未经过声明、直接提供 URL 和 SHA256 的底层调用仍可指定
`CACHE_NAME`。缓存文件格式和集合标识算法保持不变。

缓存命中时核对完成标记和入口文件。严格验收如需重新解包，应另选干净缓存根并提供已校验的归档。

`caors_cache_source` 的 `LAYOUT` 控制返回目录，`MARKER` 始终相对返回目录指定，且必须指向文件。

| 布局 | 返回内容 | 缓存路径（相对 ROOT） |
|---|---|---|
| `SINGLE_ROOT`（默认） | 去掉唯一的顶层目录，存在其他顶层条目时报错 | `sources/<name>/<sha256>` |
| `AS_IS` | 保留全部顶层目录和文件，即使只有一个目录也不去掉 | `unpacked/<name>/<sha256>` |

两种布局共用归档和锁。URL 路径以 `.zip` 结尾时，新归档写入
`archives/<name>-<sha256>.zip`，其余沿用 `.tar.gz` 后缀。首选文件不存在时也会查找另一种后缀。
解包时由 CMake 按内容识别格式。预先声明依赖并配置缓存后，可直接获取多目录 SDK。

```cmake
caors_cache_source(sdk_root NAME example-sdk LAYOUT AS_IS MARKER include/example.h)
```

选择宿主工具包时，使用 `caors_detect_platform(PREFIX target)` 返回的
`target_HOST_SYSTEM` 和 `target_HOST_ARCH`。交叉编译时目标平台可能与宿主不同。
可参考[独立消费测试](tests/cmake/build_consumer/CMakeLists.txt)。

## 子工程默认值和命令行选项

```cmake
caors_configure_dependencies(DEFAULTS
  ROOT "${CMAKE_CURRENT_SOURCE_DIR}/vendor/cache"
  OFFLINE OFF TIMEOUT 300)
```

`DEFAULTS` 只补充当前目录树尚未提供的默认字段。后代继承，兄弟目录互不影响。
不带 `DEFAULTS` 的配置对整个构建生效。每个字段依次采用单次调用参数、命令行、全局配置、
目录默认值、入口内置值。底层 `caors_cache_source` 仍要求三个字段都有明确值。

| 命令行参数 | 对应字段 |
| --- | --- |
| `-DCAORS_BUILD_CACHE_DIR=/absolute/path` | `ROOT` |
| `-DCAORS_BUILD_OFFLINE=ON` | `OFFLINE` |
| `-DCAORS_BUILD_LOCK_TIMEOUT=0` | `TIMEOUT` |

`CAORS_BUILD_OFFLINE=ON` 是强制禁网约束，单次调用的 `OFFLINE OFF` 也不能解除。
此限制只约束本工具获取依赖源码的操作。它不控制上游工程自己的网络访问。

## 父工程统一缓存策略

加载 CaorsBuild 后，在使用依赖和进入子目录之前配置一次。以下示例假定宿主已提供 libuv 的来源和摘要。

```cmake
caors_configure_dependencies(
  ROOT "${CMAKE_SOURCE_DIR}/vendor/cache"
  OFFLINE ON
  TIMEOUT 300)

caors_declare_dependency(libuv VERSION 1.52.1
  URL "${libuv_url}" SHA256 "${libuv_sha256}")

# 子目录中无需重复指定缓存选项
caors_add_dependency(libuv OPTIONS LIBUV_BUILD_SHARED OFF LIBUV_BUILD_TESTS OFF)
# 仅本次取源码不等待锁，仍使用全局缓存和离线策略
caors_cache_source(src NAME libuv MARKER CMakeLists.txt TIMEOUT 0)
```

- 设置保存在本次 CMake 配置的全局属性中。子目录和同一构建中的其他目录均可使用。
  重复配置只更新给出的字段，对后续调用生效。配置本身不写宿主的 CMake 缓存、不建目录、不下载。
  独立运行的 CMake 进程须各自配置。
- `ROOT` 为绝对路径，`OFFLINE` 为布尔值，`TIMEOUT` 为等待缓存锁的非负整数秒数。
  `OFFLINE ON` 要求预填缓存，缺失时直接失败。它只控制 CAORS 的源码获取，无法限制第三方工程自己的网络访问。
- 参数优先级见[子工程默认值和命令行选项](#子工程默认值和命令行选项)。
  已加入的同名目标仍按[版本规则](#父子工程统一版本)复用。

## 父子工程统一版本

在顶层加载 CaorsBuild 后、进入子目录前，按依赖名称声明本次配置使用的版本。
名称区分大小写。下面的示例用变量表示宿主已固定的地址和小写 SHA-256。

```cmake
find_package(CaorsBuild CONFIG REQUIRED)
caors_declare_dependency(example
  VERSION 2.1.0 URL "${parent_url}" SHA256 "${parent_sha256}")
add_subdirectory(child)
```

声明只记录来源，不下载或构建。子工程可提供独立构建时的默认来源，并声明兼容范围。

```cmake
caors_declare_dependency(example DEFAULTS
  VERSION 2.0.0 VERSION_RANGE "2.0...<3.0"
  URL "${child_url}" SHA256 "${child_sha256}")
caors_add_dependency(example
  OPTIONS EXAMPLE_TESTS OFF)
caors_resolve_dependency(example PREFIX chosen)
message(STATUS "example ${chosen_VERSION} from ${chosen_URL} (${chosen_SHA256})")
```

独立构建选 2.0.0。嵌入上述父工程选 2.1.0，归档地址和摘要一同切换。
只依赖父工程时，可省略默认版本、地址和摘要。若不需要子工程目标，也可仅取源码。

```cmake
caors_cache_source(src NAME example VERSION_RANGE "2.0...<3.0"
  ROOT "${cache_root}" OFFLINE ON TIMEOUT 30 MARKER include/example.h)
```

- 普通精确声明锁定全局来源。`DEFAULTS` 或带 `VERSION_RANGE` 的声明仅在目录树内提供默认来源，
  先检查自身语法和摘要，实际解析时才与全局锁定版本比对。未启用的工具不会锁定版本。
  精确默认值可写成 `caors_declare_dependency(example DEFAULTS VERSION 2.0 URL ... SHA256 ...)`。
- `caors_resolve_dependency`、`caors_cache_source`、`caors_add_dependency` 使用同一选择规则。
  首次全局锁定或带版本的解析固定来源，直至本次 CMake 配置结束。没有可用来源时需提供 URL 和 SHA256。
- 版本由一至四段数字组成。单独指定 `VERSION` 默认精确匹配，可显式写 `EXACT`。
  `VERSION_RANGE` 与 `EXACT` 互斥。`2.0...2.1` 包含两端，`2.0...<2.1` 不含上限。
  默认版本与选中版本都须满足范围。范围不能用来自动搜索或下载最高版本。
- 同版本不同摘要、版本不兼容或尝试改锁均在配置时失败。相同内容保留首次选定的地址。
  离线策略、缓存根、锁超时与构建选项由使用方指定。
- 未参与版本声明的旧缓存调用仍按摘要独立缓存。一旦有锁定来源，未提供版本的显式摘要也必须与其匹配。
  仅对使用这些函数的源码请求生效。既有外部目标与已编译安装包仍需各自校验兼容性。

## 引入 CMake 子工程

### 选择依赖来源（0.3 起）

`caors_add_dependency` 默认沿用锁定源码模式。使用新的参数时，将 `PROVIDER`、
`TARGETS` 和 `SOURCE_DIR` 写在 `OPTIONS` 之前。无需引入 CPM.cmake。

| PROVIDER | 选择顺序 |
|---|---|
| `SOURCE`（默认） | 使用声明的归档或调用中给出的 URL 和 SHA256 |
| `AUTO` | 先复用全部已有目标，再查找配置包，未找到时回退到锁定源码 |
| `PACKAGE` | 只通过 `find_package(... CONFIG)` 查找，缺失时报错 |
| `LOCAL` | 直接引入 `SOURCE_DIR` 指向的可信源码，允许相对当前源码目录的路径 |

```cmake
# 已声明 Catch2 的版本、URL 和 SHA256
caors_add_dependency(Catch2 PROVIDER AUTO
  TARGETS Catch2::Catch2 Catch2::Catch2WithMain
  FOLDER ThirdParty/Catch2 FOLDER_SCOPE ROOT
  OPTIONS CATCH_BUILD_TESTING OFF)

# 联合开发时显式选择本地检出
caors_add_dependency(example PROVIDER LOCAL SOURCE_DIR ../example
  TARGETS example::core FOLDER Dependencies/Example)
```

- `AUTO` 和 `PACKAGE` 必须提供 `TARGETS`，其余模式可选。列出的目标必须全部可见。
  已有目标不完整或配置包缺少目标时直接报错，避免将不同来源混合。
  宿主已通过 CPM 等方式创建目标时用 `AUTO`。导入目标遵循 CMake 的目录可见性。
- 已声明来源时先执行原有版本解析，版本范围用于检查选定的锁定版本。
  安装包按选定版本精确查找，已有目标由宿主提供 `<包名>_VERSION`，
  本地工程读取其根目录的 `PROJECT_VERSION`。要求版本但无法核实会失败。
  未声明时可用 `VERSION` 指定精确版本，但 `AUTO` 回退下载仍需锁定来源。
- 同名依赖不能中途切换来源。`OPTIONS` 和 `FOLDER` 只作用于实际引入的源码子工程。
  本地源码可修改，不做归档摘要校验。只有实际调用归档缓存的依赖会进入
  `CONSUMED` 清单。离线开关限制 CaorsBuild 的下载，外部包和子工程的网络行为由宿主管理。

### 使用锁定归档

宿主已启用第三方库所需语言，且归档的唯一顶层目录含有 `CMakeLists.txt` 时，可用
`caors_add_dependency`。下面假定宿主已固定 libuv 的下载地址和小写 SHA-256，且已创建 `app`。

```cmake
find_package(CaorsBuild CONFIG REQUIRED)
caors_add_dependency(libuv
  URL "${libuv_url}" SHA256 "${libuv_sha256}"
  ROOT "${PROJECT_SOURCE_DIR}/vendor/cache" OFFLINE OFF TIMEOUT 300
  OPTIONS LIBUV_BUILD_SHARED OFF LIBUV_BUILD_TESTS OFF LIBUV_BUILD_BENCH OFF)
target_link_libraries(app PRIVATE uv_a)
```

- 仅名称、`URL`、`SHA256` 必填。名称使用字母、数字、下划线或连字符。
  默认缓存根为 `${CMAKE_BINARY_DIR}/_deps/caors-cache`，允许下载，锁等待 300 秒。
  传入绝对 `ROOT` 可跨构建目录复用源码。离线构建显式传 `OFFLINE ON` 并预填缓存。
- 通过 `add_subdirectory(... EXCLUDE_FROM_ALL)` 引入上游目标，构建目录为首次调用处的
  `${CMAKE_CURRENT_BINARY_DIR}/_deps/<名称>-build`。宿主负责链接上游目标和安排安装。
- `OPTIONS` 按变量名、值成对传入。使用子工程普通变量并默认启用 CMP0077，封装本身不写宿主缓存。
  选项名使用普通标识符，避开 CMake 参数变量、`CMAKE_` 与 `_caors_` 前缀和接口关键字。
  上游显式改写缓存、强制覆盖选项或写入源码的项目需单独适配。
- 同一次配置中，首次调用决定来源与构建目录。同名且摘要和显式选项相同的请求复用已有目标，
  选项顺序无关。摘要或显式选项冲突会终止配置。调用方应统一从父工程指定影响构建的其他变量。
- 仅需源码、需要自定义入口或手工组装目标时，继续使用 `caors_cache_source`。
