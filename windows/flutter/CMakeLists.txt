# This file controls Flutter-level build steps. It should not be edited.
cmake_minimum_required(VERSION 3.14)

set(EPHEMERAL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/ephemeral")

# Configuration provided via flutter tool.
include(${EPHEMERAL_DIR}/generated_config.cmake)

# TODO: Move the rest of this into files in ephemeral. See
# https://github.com/flutter/flutter/issues/57146.
set(WRAPPER_ROOT "${EPHEMERAL_DIR}/cpp_client_wrapper")

# Set fallback configurations for older versions of the flutter tool.
if (NOT DEFINED FLUTTER_TARGET_PLATFORM)
  set(FLUTTER_TARGET_PLATFORM "windows-x64")
endif()

# === Flutter Library ===
# System-level dependencies.
find_package(OpenGL REQUIRED)

add_library(flutter SHARED
  ${FLUTTER_ENGINE_LIBRARY}
)

# Apply the standard set of build settings. This can be removed for targets
# that need different build settings.
apply_standard_settings(flutter)
set_target_properties(flutter PROPERTIES
  WINDOWS_EXPORT_ALL_SYMBOLS ON)
target_link_libraries(flutter PUBLIC ${OPENGL_gl_LIBRARY})
target_include_directories(flutter
    INTERFACE
    "${EPHEMERAL_DIR}")

# === Wrapper ===
list(APPEND CPP_WRAPPER_SOURCES_CORE
  "core_implementations.cc"
  "flutter_engine.cc"
  "flutter_view_controller.cc"
)
list(TRANSFORM CPP_WRAPPER_SOURCES_CORE PREPEND "${WRAPPER_ROOT}/")
list(APPEND CPP_WRAPPER_SOURCES_PLUGIN
  "plugin_registrar.cc"
)
list(TRANSFORM CPP_WRAPPER_SOURCES_PLUGIN PREPEND "${WRAPPER_ROOT}/")
list(APPEND CPP_WRAPPER_SOURCES_APP
  "flutter_engine.cc"
  "flutter_view_controller.cc"
)
list(TRANSFORM CPP_WRAPPER_SOURCES_APP PREPEND "${WRAPPER_ROOT}/")

# Wrapper code shared between the app and plugin targets.
add_library(flutter_wrapper_app STATIC
  ${CPP_WRAPPER_SOURCES_CORE}
  ${CPP_WRAPPER_SOURCES_APP}
)
apply_standard_settings(flutter_wrapper_app)
target_link_libraries(flutter_wrapper_app PUBLIC flutter)
target_include_directories(flutter_wrapper_app PUBLIC
  "${WRAPPER_ROOT}/include"
)
add_dependencies(flutter_wrapper_app flutter_assemble)

# Wrapper code shared between the app and plugin targets.
add_library(flutter_wrapper_plugin STATIC
  ${CPP_WRAPPER_SOURCES_CORE}
  ${CPP_WRAPPER_SOURCES_PLUGIN}
)
apply_standard_settings(flutter_wrapper_plugin)
target_link_libraries(flutter_wrapper_plugin PUBLIC flutter)
target_include_directories(flutter_wrapper_plugin PUBLIC
  "${WRAPPER_ROOT}/include"
)
add_dependencies(flutter_wrapper_plugin flutter_assemble)

# === Flutter tool backend ===
# _phony_ is a non-existent file to force this command to always re-run.
add_custom_target(flutter_assemble SOURCES "phony_"
  COMMAND ${CMAKE_COMMAND} -E env
    ${FLUTTER_TOOL_ENVIRONMENT}
    "${FLUTTER_ROOT}/bin/flutter"
    assemble
    --no-version-check
    --output="${CMAKE_CURRENT_BINARY_DIR}/../runner/$<CONFIG>/"
    -dTargetPlatform=${FLUTTER_TARGET_PLATFORM}
    -dTrackWidgetCreation=true
    -dBuildMode=$<CONFIG>
    -dTargetFile="${CMAKE_SOURCE_DIR}/../lib/main.dart"
    -dBundleSkSLPath=
    -dCodeSizeDirectory=
    $<CONFIG>_bundle_windows_assets
  VERBATIM
)
