# FindXInput.cmake
#
# Gamepad input library. Unrelated to the graphics API, so it is a separate
# module rather than part of FindWindowsDirectX.
#
# Target:
#   XInput::xinput        xinput.lib (falls back to xinput1_4.lib)
#
# Usage:
#   find_package(XInput REQUIRED)
#   target_link_libraries(foo PRIVATE XInput::xinput)
#
# Result variables:
#   XInput_FOUND
#   XInput_XINPUT_FOUND
#   XInput_LIBRARY
#
# See also FindWindowsSDK.cmake (SDK location) and
# FindWindowsDirectX.cmake (graphics capabilities).

include(FindWindowsSDK)

if(NOT WindowsSDK_FOUND)
	set(XInput_FOUND FALSE)
	if(XInput_FIND_REQUIRED)
		message(FATAL_ERROR "XInput: Windows SDK not found")
	endif()
	return()
endif()

windows_sdk_find_library(_xin_lib xinput xinput1_4)

if(NOT _xin_lib)
	set(XInput_XINPUT_FOUND FALSE)
	set(XInput_LIBRARY "")
	set(XInput_FOUND FALSE)
	set(XInput_NOT_FOUND_MESSAGE "xinput.lib not found in ${WindowsSDK_LIB_DIR}")
	if(XInput_FIND_REQUIRED)
		message(FATAL_ERROR "XInput: xinput.lib not found (SDK ${WindowsSDK_VERSION} ${WindowsSDK_ARCH}, library directory ${WindowsSDK_LIB_DIR})")
	endif()
	return()
endif()

set(XInput_XINPUT_FOUND TRUE)
set(XInput_LIBRARY "${_xin_lib}")

if(NOT TARGET XInput::xinput)
	add_library(XInput::xinput UNKNOWN IMPORTED)
	set_target_properties(XInput::xinput PROPERTIES
		IMPORTED_LOCATION "${XInput_LIBRARY}"
		INTERFACE_INCLUDE_DIRECTORIES "${WindowsSDK_INCLUDE_DIRS}"
	)
endif()

set(XInput_FOUND TRUE)
