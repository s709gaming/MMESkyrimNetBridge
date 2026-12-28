cmake_minimum_required(VERSION 3.25)

project(
    MMEExtensions
    VERSION 0.6.0
    DESCRIPTION "Native lifecycle bridge for MME Extensions"
    LANGUAGES C CXX
)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Universal builds remain the release default. Presets may turn off the
# desktop ABIs to produce a VR-only validation/development build.
option(ENABLE_SKYRIM_SE "Enable Skyrim SE support" ON)
option(ENABLE_SKYRIM_AE "Enable Skyrim AE support" ON)
option(ENABLE_SKYRIM_VR "Enable Skyrim VR support" ON)
set(BUILD_TESTS OFF CACHE BOOL "" FORCE)

# Pin the maintained alandtse lineage.  FetchContent makes clean builds
# reproducible instead of silently using the ignored, legacy 3.7.0 checkout
# that may happen to exist under extern/.
include(FetchContent)
FetchContent_Declare(
    CommonLibSSE
    GIT_REPOSITORY https://github.com/alandtse/CommonLibSSE-NG.git
    GIT_TAG v8.3.0
    GIT_SHALLOW TRUE
)
FetchContent_MakeAvailable(CommonLibSSE)
find_package(nlohmann_json CONFIG REQUIRED)
# Use the same pinned MinHook sources as CommonLib's instruction decoder.
FetchContent_Declare(hde64
    GIT_REPOSITORY https://github.com/TsudaKageyu/minhook.git
    GIT_TAG v1.3.4 GIT_SHALLOW TRUE SOURCE_SUBDIR src/hde)
FetchContent_MakeAvailable(hde64)
add_subdirectory("${hde64_SOURCE_DIR}" "${CMAKE_BINARY_DIR}/minhook" EXCLUDE_FROM_ALL)

# A source add_subdirectory does not currently expose the plugin helper.
if(NOT COMMAND add_commonlibsse_plugin)
    include(${commonlibsse_SOURCE_DIR}/cmake/CommonLibSSE.cmake)
endif()

# Address Library-based NG builds can support SE, AE, and VR in one DLL, while
# the VR preset below proves that no desktop-only compile dependency leaked in.
add_commonlibsse_plugin(
    MMEExtensions
    NAME "MMEExtensions"
    AUTHOR "MMEAlert contributors"
    VERSION ${PROJECT_VERSION}
    USE_ADDRESS_LIBRARY
    SOURCES src/Diagnostics.cpp src/NativeRegression.cpp src/MilkMagicRoom.cpp src/MilkSpray.cpp src/MilkCover.cpp src/MilkCombat.cpp src/MilkFXObserver.cpp src/FollowerTrade.cpp src/FittingReply.cpp src/FeedingEvidence.cpp src/ActorPreparation.cpp src/PatronEncounters.cpp src/MilkSurvival.cpp src/MilkFullnessState.cpp src/PlayerMilkBar.cpp src/MilkIdleConditions.cpp src/OARConditionAPI.cpp src/MovementSoundPlayback.cpp src/Plugin.cpp src/ToolBridge.cpp src/NarrationStore.cpp src/LockProtection.cpp src/DwemerAttachmentRegistry.cpp
)

target_compile_features(MMEExtensions PRIVATE cxx_std_23)
target_link_libraries(MMEExtensions PRIVATE nlohmann_json::nlohmann_json bcrypt minhook)
target_precompile_headers(MMEExtensions PRIVATE include/PCH.h)

if(MSVC)
    target_compile_options(MMEExtensions PRIVATE /permissive- /Zc:preprocessor /W4 /WX)
endif()

# Put the finished DLL directly in a Skyrim/Vortex-compatible folder tree.
set_target_properties(
    MMEExtensions
    PROPERTIES
        OUTPUT_NAME "MMEExtensions"
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/package/SKSE/Plugins"
)

# OAR's unmodified API instantiates CommonLib's string_view -> BSString bridge.
# The API descriptions are bounded literals; limit this upstream narrowing warning
# exception to these two interface consumers, preserving /W4 /WX elsewhere.
if(MSVC)
    set_source_files_properties(src/OARConditionAPI.cpp src/MilkIdleConditions.cpp PROPERTIES COMPILE_OPTIONS "/wd4267")
endif()
