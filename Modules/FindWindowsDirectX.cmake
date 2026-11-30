# FindWindowsDirectX.cmake
#
# Probes the Direct3D-related libraries independently, per capability, and
# creates namespaced imported targets for the ones that are available.
#
# Targets:
#   D3D12::d3d12            d3d12.lib       needs d3d12 + dxgi + dxguid
#   D3D11::d3d11            d3d11.lib       needs d3d11 + dxgi + dxguid
#   DXGI::dxgi              dxgi.lib
#   DXGUID::dxguid          dxguid.lib
#   D3DCompiler::d3dcompiler d3dcompiler.lib
#
# Usage:
#   find_package(WindowsDirectX REQUIRED COMPONENTS D3D12 D3DCompiler)
#   target_link_libraries(foo PRIVATE D3D12::d3d12)
#
# Component semantics:
#   - A capability not named in COMPONENTS: create the target when found, skip
#     it silently when missing (no error).
#   - A capability named in COMPONENTS: FATAL_ERROR when missing, naming the
#     capability that is missing.
#   - Empty COMPONENTS: only requires the SDK, forces no graphics API.
#
# Why this grouping:
#   - dxgi / dxguid are shared by DX11 and DX12, and the defaultlib directives
#     in d3d12.lib point at dxgi.lib / dxguid.lib, so "d3d12 + dxgi + dxguid"
#     has to be satisfied as a group.
#   - d3dcompiler only serves runtime shader compilation and is independent of
#     the graphics API version, so it must not drag the whole package down.
#   - d3d11 and d3d12 are mutually independent paths: environments that have
#     DX11 but no DX12 do exist (Windows 7 with the DirectX 11 Feature Pack, or
#     only the Windows SDK 8.1), so the two must be probed and reported on
#     independently.
#
# Result variables:
#   WindowsDirectX_FOUND
#   WindowsDirectX_D3D12_FOUND        DX12 usable (d3d12 + dxgi + dxguid all present)
#   WindowsDirectX_D3D11_FOUND        DX11 usable (d3d11 + dxgi + dxguid all present)
#   WindowsDirectX_DXGI_FOUND         true when dxgi.lib alone exists
#   WindowsDirectX_DXGUID_FOUND       true when dxguid.lib alone exists
#   WindowsDirectX_D3DCompiler_FOUND  true when d3dcompiler.lib alone exists
#   WindowsDirectX_<COMPONENT>_FOUND  component state, spelled as the caller wrote it
#   WindowsDirectX_D3D12_LIBRARY / _D3D11_LIBRARY / _DXGI_LIBRARY /
#   _DXGUID_LIBRARY / _D3DCompiler_LIBRARY
#
# See also FindWindowsSDK.cmake (SDK location) and FindXInput.cmake
# (gamepad input, a separate module).

include(FindWindowsSDK)

if(NOT WindowsSDK_FOUND)
	set(WindowsDirectX_FOUND FALSE)
	if(WindowsDirectX_FIND_REQUIRED)
		message(FATAL_ERROR "WindowsDirectX: Windows SDK not found")
	endif()
	return()
endif()

windows_sdk_find_library(_wdx_dxgi_lib        dxgi)
windows_sdk_find_library(_wdx_dxguid_lib      dxguid)
windows_sdk_find_library(_wdx_d3d12_lib       d3d12)
windows_sdk_find_library(_wdx_d3d11_lib       d3d11)
windows_sdk_find_library(_wdx_d3dcompiler_lib d3dcompiler)

# --- Probe each capability ---
set(WindowsDirectX_DXGI_FOUND FALSE)
set(WindowsDirectX_DXGUID_FOUND FALSE)
set(WindowsDirectX_D3D12_FOUND FALSE)
set(WindowsDirectX_D3D11_FOUND FALSE)
set(WindowsDirectX_D3DCompiler_FOUND FALSE)
set(WindowsDirectX_DXGI_LIBRARY "")
set(WindowsDirectX_DXGUID_LIBRARY "")
set(WindowsDirectX_D3D12_LIBRARY "")
set(WindowsDirectX_D3D11_LIBRARY "")
set(WindowsDirectX_D3DCompiler_LIBRARY "")

if(_wdx_dxgi_lib)
	set(WindowsDirectX_DXGI_FOUND TRUE)
	set(WindowsDirectX_DXGI_LIBRARY "${_wdx_dxgi_lib}")
endif()

if(_wdx_dxguid_lib)
	set(WindowsDirectX_DXGUID_FOUND TRUE)
	set(WindowsDirectX_DXGUID_LIBRARY "${_wdx_dxguid_lib}")
endif()

# DX12 / DX11 each need dxgi + dxguid; one missing makes the capability unusable
if(_wdx_d3d12_lib AND _wdx_dxgi_lib AND _wdx_dxguid_lib)
	set(WindowsDirectX_D3D12_FOUND TRUE)
	set(WindowsDirectX_D3D12_LIBRARY "${_wdx_d3d12_lib}")
endif()

if(_wdx_d3d11_lib AND _wdx_dxgi_lib AND _wdx_dxguid_lib)
	set(WindowsDirectX_D3D11_FOUND TRUE)
	set(WindowsDirectX_D3D11_LIBRARY "${_wdx_d3d11_lib}")
endif()

if(_wdx_d3dcompiler_lib)
	set(WindowsDirectX_D3DCompiler_FOUND TRUE)
	set(WindowsDirectX_D3DCompiler_LIBRARY "${_wdx_d3dcompiler_lib}")
endif()

# --- Create imported targets (only for the capabilities that are available) ---
if(WindowsDirectX_DXGI_FOUND AND NOT TARGET DXGI::dxgi)
	add_library(DXGI::dxgi UNKNOWN IMPORTED)
	set_target_properties(DXGI::dxgi PROPERTIES
		IMPORTED_LOCATION "${WindowsDirectX_DXGI_LIBRARY}"
		INTERFACE_INCLUDE_DIRECTORIES "${WindowsSDK_INCLUDE_DIRS}"
	)
endif()

if(WindowsDirectX_DXGUID_FOUND AND NOT TARGET DXGUID::dxguid)
	add_library(DXGUID::dxguid UNKNOWN IMPORTED)
	set_target_properties(DXGUID::dxguid PROPERTIES
		IMPORTED_LOCATION "${WindowsDirectX_DXGUID_LIBRARY}"
		INTERFACE_INCLUDE_DIRECTORIES "${WindowsSDK_INCLUDE_DIRS}"
	)
endif()

if(WindowsDirectX_D3D12_FOUND AND NOT TARGET D3D12::d3d12)
	add_library(D3D12::d3d12 UNKNOWN IMPORTED)
	set_target_properties(D3D12::d3d12 PROPERTIES
		IMPORTED_LOCATION "${WindowsDirectX_D3D12_LIBRARY}"
		INTERFACE_INCLUDE_DIRECTORIES "${WindowsSDK_INCLUDE_DIRS}"
	)
	# The defaultlib directives in d3d12.lib point at dxgi.lib / dxguid.lib
	target_link_libraries(D3D12::d3d12 INTERFACE DXGI::dxgi DXGUID::dxguid)
endif()

if(WindowsDirectX_D3D11_FOUND AND NOT TARGET D3D11::d3d11)
	add_library(D3D11::d3d11 UNKNOWN IMPORTED)
	set_target_properties(D3D11::d3d11 PROPERTIES
		IMPORTED_LOCATION "${WindowsDirectX_D3D11_LIBRARY}"
		INTERFACE_INCLUDE_DIRECTORIES "${WindowsSDK_INCLUDE_DIRS}"
	)
	# The defaultlib directives in d3d11.lib point at dxgi.lib / dxguid.lib as well
	target_link_libraries(D3D11::d3d11 INTERFACE DXGI::dxgi DXGUID::dxguid)
endif()

if(WindowsDirectX_D3DCompiler_FOUND AND NOT TARGET D3DCompiler::d3dcompiler)
	add_library(D3DCompiler::d3dcompiler UNKNOWN IMPORTED)
	set_target_properties(D3DCompiler::d3dcompiler PROPERTIES
		IMPORTED_LOCATION "${WindowsDirectX_D3DCompiler_LIBRARY}"
		INTERFACE_INCLUDE_DIRECTORIES "${WindowsSDK_INCLUDE_DIRS}"
	)
endif()

# --- Validate the requested components ---
if(WindowsDirectX_FIND_COMPONENTS)
	foreach(_comp IN LISTS WindowsDirectX_FIND_COMPONENTS)
		string(TOUPPER "${_comp}" _comp_upper)
		if(_comp_upper STREQUAL "D3DCOMPILER")
			set(_comp_state_var "WindowsDirectX_D3DCompiler_FOUND")
		else()
			set(_comp_state_var "WindowsDirectX_${_comp_upper}_FOUND")
		endif()

		if(NOT ${_comp_state_var})
			set(WindowsDirectX_FOUND FALSE)
			set(WindowsDirectX_NOT_FOUND_MESSAGE "component '${_comp}' not available in ${WindowsSDK_LIB_DIR}")
			if(WindowsDirectX_FIND_REQUIRED)
				message(FATAL_ERROR "WindowsDirectX: component ${_comp} is missing (SDK ${WindowsSDK_VERSION} ${WindowsSDK_ARCH}, library directory ${WindowsSDK_LIB_DIR})")
			endif()
			return()
		endif()

		# Fill the variable back under the caller's spelling, per CMake component semantics
		set(WindowsDirectX_${_comp}_FOUND TRUE)
	endforeach()
endif()

set(WindowsDirectX_FOUND TRUE)
