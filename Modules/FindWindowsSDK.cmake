# FindWindowsSDK.cmake
#
# Locates the Windows SDK (headers + libraries) for reuse by FindWindowsDirectX,
# FindXInput and any other module that needs SDK headers or libraries.
#
#   find_package(WindowsSDK REQUIRED)
#
# Result variables:
#   WindowsSDK_FOUND
#   WindowsSDK_ROOT          SDK root directory (.../Windows Kits/10)
#   WindowsSDK_VERSION       selected version (e.g. 10.0.26100.0)
#   WindowsSDK_ARCH          x64 / x86
#   WindowsSDK_INCLUDE_DIR   version root (.../Include/<ver>)
#   WindowsSDK_INCLUDE_DIRS  header search list (um + shared)
#   WindowsSDK_LIB_DIR       library directory (.../Lib/<ver>/um/<arch>)
#
# Provided function:
#   windows_sdk_find_library(<output variable> <library name>...)
#       Searches WindowsSDK_LIB_DIR for <library name>.lib in the order given and
#       writes the absolute path into the output variable; writes an empty string
#       when nothing matches.
#
#       Deliberately avoids the find_library cache: after an SDK upgrade or removal
#       the stale absolute path left in the cache makes configure keep reporting
#       "found", and the failure only surfaces at link time as cannot open file.
#
# Version selection: requires Include/<ver> and Lib/<ver>/um/<arch> to exist
# together, and takes the highest version number; an SDK that has headers but no
# libraries is skipped.

if(NOT WindowsSDK_ROOT)
	set(_wsdk_candidates
		"$ENV{WindowsSdkDir}"
		"$ENV{ProgramFiles}/Windows Kits/10"
		"C:/Program Files (x86)/Windows Kits/10"
	)

	foreach(_c IN LISTS _wsdk_candidates)
		if(_c AND IS_DIRECTORY "${_c}/Include")
			set(WindowsSDK_ROOT "${_c}")
			break()
		endif()
	endforeach()
endif()

if(NOT WindowsSDK_ROOT)
	set(WindowsSDK_FOUND FALSE)
	if(WindowsSDK_FIND_REQUIRED)
		message(FATAL_ERROR "Windows SDK not found (WindowsSdkDir / ProgramFiles)")
	endif()
	return()
endif()

if(NOT WindowsSDK_ARCH)
	if(CMAKE_SIZEOF_VOID_P EQUAL 8)
		set(WindowsSDK_ARCH x64)
	else()
		set(WindowsSDK_ARCH x86)
	endif()
endif()

if(NOT WindowsSDK_VERSION)
	file(GLOB _wsdk_ver_dirs "${WindowsSDK_ROOT}/Include/*")
	list(SORT _wsdk_ver_dirs)
	list(REVERSE _wsdk_ver_dirs)

	foreach(_d IN LISTS _wsdk_ver_dirs)
		if(NOT IS_DIRECTORY "${_d}")
			continue()
		endif()
		get_filename_component(_v "${_d}" NAME)
		if(IS_DIRECTORY "${WindowsSDK_ROOT}/Lib/${_v}/um/${WindowsSDK_ARCH}")
			set(WindowsSDK_VERSION "${_v}")
			set(WindowsSDK_INCLUDE_DIR "${_d}")
			set(WindowsSDK_LIB_DIR "${WindowsSDK_ROOT}/Lib/${_v}/um/${WindowsSDK_ARCH}")
			break()
		endif()
	endforeach()
endif()

if(NOT WindowsSDK_VERSION)
	set(WindowsSDK_FOUND FALSE)
	if(WindowsSDK_FIND_REQUIRED)
		message(FATAL_ERROR "Windows SDK (Include + Lib/um/${WindowsSDK_ARCH}) not found under ${WindowsSDK_ROOT}")
	endif()
	return()
endif()

set(WindowsSDK_INCLUDE_DIRS "${WindowsSDK_INCLUDE_DIR}/um" "${WindowsSDK_INCLUDE_DIR}/shared")
set(WindowsSDK_FOUND TRUE)

if(NOT TARGET WindowsSDK::windowssdk)
	add_library(WindowsSDK::windowssdk INTERFACE IMPORTED)
endif()

# Searches for <library name>.lib inside the SDK library directory; writes the
# absolute path on a hit and an empty string on a miss. Bypasses the
# find_library cache so an SDK upgrade cannot leave a stale path behind.
function(windows_sdk_find_library OUT_VAR)
	foreach(_name IN LISTS ARGN)
		if(EXISTS "${WindowsSDK_LIB_DIR}/${_name}.lib")
			set(${OUT_VAR} "${WindowsSDK_LIB_DIR}/${_name}.lib" PARENT_SCOPE)
			return()
		endif()
	endforeach()
	set(${OUT_VAR} "" PARENT_SCOPE)
endfunction()
