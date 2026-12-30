# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(IM LANGUAGES CXX)

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "IM")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)
add_definitions(-D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS)

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  # Suppress upstream plugin warnings that fail builds under /WX on Windows.
  target_compile_options(${TARGET} PRIVATE
    /W4 /WX
    /FS # serialize access to PDB to avoid C1041 in parallel builds
    /wd"4100" # unreferenced formal parameter
    /wd"4244" # narrowing conversion
    /wd"4267" # size_t to int truncation
    /wd"4458" # local hides class member
    /wd"4505" # unreferenced function removed
    /wd"4701" # potentially uninitialized local
    /wd"4101" # unreferenced local variable
    /wd"4996" # deprecated std::codecvt/_wgetenv
  )
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# Application build; see runner/CMakeLists.txt.
add_subdirectory("runner")


# Pre-seed media_kit ANGLE/libmpv before plugin CMake runs.
# media_kit_libs downloads archives at configure time but only extracts them via
# ALL custom targets during the first build after flutter clean. media_kit_video
# compiles those headers with no dependency on the extract targets, so parallel
# MSBuild races and fails with C1083 (EGL/egl.h, client.h). Seeding complete
# trees here makes media_kit_libs skip the racing extract targets entirely.
set(_MK_PLUGIN_SYMLINK
  "${FLUTTER_MANAGED_DIR}/ephemeral/.plugin_symlinks/media_kit_libs_windows_video")
if(EXISTS "${_MK_PLUGIN_SYMLINK}")
  set(_MK_LIBMPV_SRC "${CMAKE_BINARY_DIR}/libmpv")
  set(_MK_ANGLE_SRC "${CMAKE_BINARY_DIR}/ANGLE")
  set(_MK_LIBMPV_ARCHIVE
    "${CMAKE_BINARY_DIR}/mpv-dev-x86_64-20230924-git-652a1dd.7z")
  set(_MK_ANGLE_ARCHIVE "${CMAKE_BINARY_DIR}/ANGLE.7z")
  set(_MK_LIBMPV_URL
    "https://github.com/media-kit/libmpv-win32-video-build/releases/download/2023-09-24/mpv-dev-x86_64-20230924-git-652a1dd.7z")
  set(_MK_ANGLE_URL
    "https://github.com/alexmercerind/flutter-windows-ANGLE-OpenGL-ES/releases/download/v1.0.1/ANGLE.7z")

  if(NOT EXISTS "${_MK_ANGLE_ARCHIVE}")
    message(STATUS "media_kit: downloading ANGLE...")
    file(DOWNLOAD "${_MK_ANGLE_URL}" "${_MK_ANGLE_ARCHIVE}" SHOW_PROGRESS)
  endif()
  if(NOT EXISTS "${_MK_LIBMPV_ARCHIVE}")
    message(STATUS "media_kit: downloading libmpv...")
    file(DOWNLOAD "${_MK_LIBMPV_URL}" "${_MK_LIBMPV_ARCHIVE}" SHOW_PROGRESS)
  endif()

  if(EXISTS "${_MK_ANGLE_ARCHIVE}" AND NOT EXISTS "${_MK_ANGLE_SRC}/include/EGL/egl.h")
    message(STATUS "media_kit: extracting ANGLE...")
    file(REMOVE_RECURSE "${_MK_ANGLE_SRC}")
    file(MAKE_DIRECTORY "${_MK_ANGLE_SRC}")
    execute_process(
      COMMAND "${CMAKE_COMMAND}" -E tar xzf "${_MK_ANGLE_ARCHIVE}"
      WORKING_DIRECTORY "${_MK_ANGLE_SRC}"
      RESULT_VARIABLE _mk_angle_extract_result)
    if(NOT _mk_angle_extract_result EQUAL 0)
      message(WARNING "media_kit: failed to extract ANGLE (${_mk_angle_extract_result})")
    endif()
  endif()

  if(EXISTS "${_MK_LIBMPV_ARCHIVE}" AND NOT EXISTS "${_MK_LIBMPV_SRC}/include/client.h")
    message(STATUS "media_kit: extracting libmpv...")
    file(REMOVE_RECURSE "${_MK_LIBMPV_SRC}")
    file(MAKE_DIRECTORY "${_MK_LIBMPV_SRC}")
    execute_process(
      COMMAND "${CMAKE_COMMAND}" -E tar xzf "${_MK_LIBMPV_ARCHIVE}"
      WORKING_DIRECTORY "${_MK_LIBMPV_SRC}"
      RESULT_VARIABLE _mk_libmpv_extract_result)
    if(_mk_libmpv_extract_result EQUAL 0)
      # Match media_kit_libs layout: promote include/mpv/* to include/.
      if(EXISTS "${_MK_LIBMPV_SRC}/include/mpv/client.h")
        file(GLOB _mk_mpv_headers "${_MK_LIBMPV_SRC}/include/mpv/*")
        file(COPY ${_mk_mpv_headers} DESTINATION "${_MK_LIBMPV_SRC}/include")
        file(REMOVE_RECURSE "${_MK_LIBMPV_SRC}/include/mpv")
      endif()
    else()
      message(WARNING "media_kit: failed to extract libmpv (${_mk_libmpv_extract_result})")
    endif()
  endif()
endif()

# nim_core_v2_windows 10.10.10: setAddApplicationReadEx passes EncodableMap by
# value into getFriendAddApplication(const EncodableMap*), which MSVC rejects
# with C2664. Re-apply the pointer fix after pub get restores the package.
set(_NIM_FRIEND_CPP
    "${CMAKE_CURRENT_SOURCE_DIR}/flutter/ephemeral/.plugin_symlinks/nim_core_v2_windows/windows/src/common/services/FLTFriendService.cpp")
if(EXISTS "${_NIM_FRIEND_CPP}")
  file(READ "${_NIM_FRIEND_CPP}" _nim_friend_cpp)
  set(_nim_friend_bad
      "    application = getFriendAddApplication(\n        std::get<flutter::EncodableMap>(iter->second));")
  set(_nim_friend_good
      "    auto params = std::get<flutter::EncodableMap>(iter->second);\n    application = getFriendAddApplication(&params);")
  string(FIND "${_nim_friend_cpp}" "${_nim_friend_bad}" _nim_friend_bad_pos)
  if(NOT _nim_friend_bad_pos EQUAL -1)
    string(REPLACE "${_nim_friend_bad}" "${_nim_friend_good}"
                   _nim_friend_cpp "${_nim_friend_cpp}")
    file(WRITE "${_NIM_FRIEND_CPP}" "${_nim_friend_cpp}")
    message(STATUS "Patched nim_core_v2_windows FLTFriendService.cpp C2664")
  endif()
endif()

# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)

# flutter_sound 9.30.0 的 Windows 目标名为 taudio_plugin，与生成脚本引用的
# flutter_sound_plugin 不一致，通过别名保持兼容，避免生成阶段的
# $<TARGET_FILE:flutter_sound_plugin> 解析失败。
if(TARGET taudio_plugin AND NOT TARGET flutter_sound_plugin)
  add_library(flutter_sound_plugin ALIAS taudio_plugin)
endif()

# Backup: if extract targets still exist (partial seed), wait on them.
if(TARGET media_kit_video_plugin)
  foreach(_mk_extract IN ITEMS
      media_kit_libs_windows_video_ANGLE_EXTRACT
      media_kit_libs_windows_video_LIBMPV_EXTRACT)
    if(TARGET ${_mk_extract})
      add_dependencies(media_kit_video_plugin ${_mk_extract})
    endif()
  endforeach()
endif()

# webview_windows (and similar) rely on linking NuGet `.targets` files to inject
# WebView2/WIL include paths. That Import path is unreliable with newer VS/CMake
# (C1083: WebView2.h). Ensure packages exist at configure time and wire includes
# + loader libs explicitly.
set(WINDOWS_NUGET_PACKAGES_DIR "${CMAKE_BINARY_DIR}/packages")
set(WEBVIEW2_PACKAGE_DIR "${WINDOWS_NUGET_PACKAGES_DIR}/Microsoft.Web.WebView2")
set(WIL_PACKAGE_DIR "${WINDOWS_NUGET_PACKAGES_DIR}/Microsoft.Windows.ImplementationLibrary")
if(NOT EXISTS "${WEBVIEW2_PACKAGE_DIR}/build/native/include/WebView2.h")
  find_program(NUGET_EXE nuget)
  if(NOT NUGET_EXE)
    set(NUGET_EXE "${CMAKE_BINARY_DIR}/nuget.exe")
  endif()
  if(NOT EXISTS "${NUGET_EXE}")
    file(DOWNLOAD
      "https://dist.nuget.org/win-x86-commandline/v5.10.0/nuget.exe"
      "${NUGET_EXE}"
      STATUS _nuget_download_status)
  endif()
  if(EXISTS "${NUGET_EXE}")
    execute_process(
      COMMAND "${NUGET_EXE}" install Microsoft.Web.WebView2
              -Version 1.0.1210.39 -ExcludeVersion
              -OutputDirectory "${WINDOWS_NUGET_PACKAGES_DIR}"
      RESULT_VARIABLE _nuget_wv2_result)
    execute_process(
      COMMAND "${NUGET_EXE}" install Microsoft.Windows.ImplementationLibrary
              -Version 1.0.220914.1 -ExcludeVersion
              -OutputDirectory "${WINDOWS_NUGET_PACKAGES_DIR}"
      RESULT_VARIABLE _nuget_wil_result)
  endif()
endif()
set(NLOHMANN_JSON_PACKAGE_DIR "${WINDOWS_NUGET_PACKAGES_DIR}/nlohmann.json")
function(apply_webview2_native_deps TARGET_NAME)
  if(NOT TARGET ${TARGET_NAME})
    return()
  endif()
  if(EXISTS "${WEBVIEW2_PACKAGE_DIR}/build/native/include")
    target_include_directories(${TARGET_NAME} PRIVATE
      "${WEBVIEW2_PACKAGE_DIR}/build/native/include")
  endif()
  if(EXISTS "${WIL_PACKAGE_DIR}/include")
    target_include_directories(${TARGET_NAME} PRIVATE
      "${WIL_PACKAGE_DIR}/include")
  endif()
  if(EXISTS "${NLOHMANN_JSON_PACKAGE_DIR}/include")
    target_include_directories(${TARGET_NAME} PRIVATE
      "${NLOHMANN_JSON_PACKAGE_DIR}/include")
  endif()
  if(EXISTS "${WEBVIEW2_PACKAGE_DIR}/build/native/x64/WebView2Loader.dll.lib")
    target_link_libraries(${TARGET_NAME} PRIVATE
      "${WEBVIEW2_PACKAGE_DIR}/build/native/x64/WebView2Loader.dll.lib")
  endif()
  foreach(_dep_target
      webview_windows_DEPENDENCIES_DOWNLOAD
      flutter_inappwebview_windows_DEPENDENCIES_DOWNLOAD)
    if(TARGET ${_dep_target})
      add_dependencies(${TARGET_NAME} ${_dep_target})
    endif()
  endforeach()
endfunction()
apply_webview2_native_deps(webview_windows_plugin)
apply_webview2_native_deps(flutter_inappwebview_windows_plugin)
apply_webview2_native_deps(audioplayers_windows_plugin)

# nim_core_v2_windows 依赖的原生 SDK 以 DLL/Node 文件形式存在于 nim_sdk/bin
# 目录，默认不会被 Flutter 安装规则复制到可执行文件旁。显式将这些
# 文件追加到 PLUGIN_BUNDLED_LIBRARIES，确保安装步骤把它们一起拷贝，
# 避免运行期 LoadLibrary 失败导致 abort。
set(NIM_CORE_V2_SDK_BIN_DIR
    "${CMAKE_CURRENT_SOURCE_DIR}/flutter/ephemeral/.plugin_symlinks/nim_core_v2_windows/nim_sdk/bin")
if(EXISTS "${NIM_CORE_V2_SDK_BIN_DIR}")
  file(GLOB NIM_CORE_V2_RUNTIME_ARTIFACTS
       "${NIM_CORE_V2_SDK_BIN_DIR}/*.dll"
       "${NIM_CORE_V2_SDK_BIN_DIR}/*.node")
  if(NIM_CORE_V2_RUNTIME_ARTIFACTS)
    list(APPEND PLUGIN_BUNDLED_LIBRARIES ${NIM_CORE_V2_RUNTIME_ARTIFACTS})
  endif()
endif()


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
set(CMAKE_INSTALL_PREFIX "$<TARGET_FILE_DIR:${BINARY_NAME}>" CACHE PATH "Install path" FORCE)

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES ${PLUGIN_BUNDLED_LIBRARIES}
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# Copy the native assets provided by the build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)

# Ship the user-facing cache cleaner next to the executable so support can
# ask customers to run it when local prefs / SDK data go bad.
set(CLEAR_CACHE_BAT "${CMAKE_CURRENT_SOURCE_DIR}/程序异常点我.bat")
if(EXISTS "${CLEAR_CACHE_BAT}")
  install(FILES "${CLEAR_CACHE_BAT}"
    DESTINATION "${CMAKE_INSTALL_PREFIX}"
    COMPONENT Runtime)
endif()
