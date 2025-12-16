# Install script for directory: E:/projects/nim-flutter/im_demo/windows

# Set the install prefix
if(NOT DEFINED CMAKE_INSTALL_PREFIX)
  set(CMAKE_INSTALL_PREFIX "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug")
endif()
string(REGEX REPLACE "/$" "" CMAKE_INSTALL_PREFIX "${CMAKE_INSTALL_PREFIX}")

# Set the install configuration name.
if(NOT DEFINED CMAKE_INSTALL_CONFIG_NAME)
  if(BUILD_TYPE)
    string(REGEX REPLACE "^[^A-Za-z0-9_]+" ""
           CMAKE_INSTALL_CONFIG_NAME "${BUILD_TYPE}")
  else()
    set(CMAKE_INSTALL_CONFIG_NAME "Debug")
  endif()
  message(STATUS "Install configuration: \"${CMAKE_INSTALL_CONFIG_NAME}\"")
endif()

# Set the component getting installed.
if(NOT CMAKE_INSTALL_COMPONENT)
  if(COMPONENT)
    message(STATUS "Install component: \"${COMPONENT}\"")
    set(CMAKE_INSTALL_COMPONENT "${COMPONENT}")
  else()
    set(CMAKE_INSTALL_COMPONENT)
  endif()
endif()

# Is this installation the result of a crosscompile?
if(NOT DEFINED CMAKE_CROSSCOMPILING)
  set(CMAKE_CROSSCOMPILING "FALSE")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/flutter/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/runner/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/alog_windows/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/audioplayers_windows/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/bitsdojo_window_windows/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/connectivity_plus/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/desktop_multi_window/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/file_selector_windows/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/flutter_sound/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/nim_core_v2_windows/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/permission_handler_windows/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/tray_manager/cmake_install.cmake")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  # Include the install script for the subdirectory.
  include("E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/url_launcher_windows/cmake_install.cmake")
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  list(APPEND CMAKE_ABSOLUTE_DESTINATION_FILES
   "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/im_demo.exe")
  if(CMAKE_WARN_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(WARNING "ABSOLUTE path INSTALL DESTINATION : ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  if(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(FATAL_ERROR "ABSOLUTE path INSTALL DESTINATION forbidden (by caller): ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  file(INSTALL DESTINATION "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug" TYPE EXECUTABLE FILES "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/runner/im_demo.exe")
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  list(APPEND CMAKE_ABSOLUTE_DESTINATION_FILES
   "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/data/icudtl.dat")
  if(CMAKE_WARN_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(WARNING "ABSOLUTE path INSTALL DESTINATION : ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  if(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(FATAL_ERROR "ABSOLUTE path INSTALL DESTINATION forbidden (by caller): ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  file(INSTALL DESTINATION "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/data" TYPE FILE FILES "E:/projects/nim-flutter/im_demo/windows/flutter/ephemeral/icudtl.dat")
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  list(APPEND CMAKE_ABSOLUTE_DESTINATION_FILES
   "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/flutter_windows.dll")
  if(CMAKE_WARN_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(WARNING "ABSOLUTE path INSTALL DESTINATION : ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  if(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(FATAL_ERROR "ABSOLUTE path INSTALL DESTINATION forbidden (by caller): ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  file(INSTALL DESTINATION "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug" TYPE FILE FILES "E:/projects/nim-flutter/im_demo/windows/flutter/ephemeral/flutter_windows.dll")
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  list(APPEND CMAKE_ABSOLUTE_DESTINATION_FILES
   "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/alog_windows_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/audioplayers_windows_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/bitsdojo_window_windows_plugin.lib;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/connectivity_plus_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/desktop_multi_window_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/file_selector_windows_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/taudio_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/nim_core_v2_windows_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/permission_handler_windows_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/tray_manager_plugin.dll;E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/url_launcher_windows_plugin.dll")
  if(CMAKE_WARN_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(WARNING "ABSOLUTE path INSTALL DESTINATION : ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  if(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(FATAL_ERROR "ABSOLUTE path INSTALL DESTINATION forbidden (by caller): ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  file(INSTALL DESTINATION "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug" TYPE FILE FILES
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/alog_windows/alog_windows_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/flutter/ephemeral/.plugin_symlinks/alog_windows/windows/bin/"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/audioplayers_windows/audioplayers_windows_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/bitsdojo_window_windows/bitsdojo_window_windows_plugin.lib"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/connectivity_plus/connectivity_plus_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/desktop_multi_window/desktop_multi_window_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/file_selector_windows/file_selector_windows_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/flutter_sound/taudio_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/nim_core_v2_windows/nim_core_v2_windows_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/permission_handler_windows/permission_handler_windows_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/tray_manager/tray_manager_plugin.dll"
    "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/plugins/url_launcher_windows/url_launcher_windows_plugin.dll"
    )
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  list(APPEND CMAKE_ABSOLUTE_DESTINATION_FILES
   "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/")
  if(CMAKE_WARN_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(WARNING "ABSOLUTE path INSTALL DESTINATION : ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  if(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(FATAL_ERROR "ABSOLUTE path INSTALL DESTINATION forbidden (by caller): ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  file(INSTALL DESTINATION "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug" TYPE DIRECTORY FILES "E:/projects/nim-flutter/im_demo/build/native_assets/windows/")
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  
  file(REMOVE_RECURSE "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/data/flutter_assets")
  
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  list(APPEND CMAKE_ABSOLUTE_DESTINATION_FILES
   "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/data/flutter_assets")
  if(CMAKE_WARN_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(WARNING "ABSOLUTE path INSTALL DESTINATION : ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  if(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION)
    message(FATAL_ERROR "ABSOLUTE path INSTALL DESTINATION forbidden (by caller): ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
  endif()
  file(INSTALL DESTINATION "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/data" TYPE DIRECTORY FILES "E:/projects/nim-flutter/im_demo/build//flutter_assets")
endif()

if(CMAKE_INSTALL_COMPONENT STREQUAL "Runtime" OR NOT CMAKE_INSTALL_COMPONENT)
  if(CMAKE_INSTALL_CONFIG_NAME MATCHES "^([Pp][Rr][Oo][Ff][Ii][Ll][Ee]|[Rr][Ee][Ll][Ee][Aa][Ss][Ee])$")
    list(APPEND CMAKE_ABSOLUTE_DESTINATION_FILES
     "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/data/app.so")
    if(CMAKE_WARN_ON_ABSOLUTE_INSTALL_DESTINATION)
      message(WARNING "ABSOLUTE path INSTALL DESTINATION : ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
    endif()
    if(CMAKE_ERROR_ON_ABSOLUTE_INSTALL_DESTINATION)
      message(FATAL_ERROR "ABSOLUTE path INSTALL DESTINATION forbidden (by caller): ${CMAKE_ABSOLUTE_DESTINATION_FILES}")
    endif()
    file(INSTALL DESTINATION "E:/projects/nim-flutter/im_demo/windows/out/install/x64-Debug/data" TYPE FILE FILES "E:/projects/nim-flutter/im_demo/build/windows/app.so")
  endif()
endif()

if(CMAKE_INSTALL_COMPONENT)
  if(CMAKE_INSTALL_COMPONENT MATCHES "^[a-zA-Z0-9_.+-]+$")
    set(CMAKE_INSTALL_MANIFEST "install_manifest_${CMAKE_INSTALL_COMPONENT}.txt")
  else()
    string(MD5 CMAKE_INST_COMP_HASH "${CMAKE_INSTALL_COMPONENT}")
    set(CMAKE_INSTALL_MANIFEST "install_manifest_${CMAKE_INST_COMP_HASH}.txt")
    unset(CMAKE_INST_COMP_HASH)
  endif()
else()
  set(CMAKE_INSTALL_MANIFEST "install_manifest.txt")
endif()

if(NOT CMAKE_INSTALL_LOCAL_ONLY)
  string(REPLACE ";" "\n" CMAKE_INSTALL_MANIFEST_CONTENT
       "${CMAKE_INSTALL_MANIFEST_FILES}")
  file(WRITE "E:/projects/nim-flutter/im_demo/windows/out/build/x64-Debug/${CMAKE_INSTALL_MANIFEST}"
     "${CMAKE_INSTALL_MANIFEST_CONTENT}")
endif()
