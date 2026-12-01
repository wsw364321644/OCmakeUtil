# Creates a link at <LinkPath> that points at <SourceDir>.
#
# A symbolic link is preferred, but on Windows it needs
# SeCreateSymbolicLinkPrivilege (administrator, or Developer Mode enabled) and
# fails with "the client does not have the required privilege" without it. A
# directory junction needs no privilege and behaves the same for file access,
# so it is the Windows fallback; a plain copy is the last resort.
#
# <SourceDir> must exist. An existing <LinkPath> is removed first; CMake does
# not follow a junction when removing recursively, so <SourceDir> is safe.
FUNCTION(CreateDirectoryLink SourceDir LinkPath)
    if(NOT IS_DIRECTORY "${SourceDir}")
        message(FATAL_ERROR "CreateDirectoryLink: source directory does not exist: ${SourceDir}")
    endif()

    get_filename_component(LinkParent "${LinkPath}" DIRECTORY)
    file(MAKE_DIRECTORY "${LinkParent}")
    file(REMOVE_RECURSE "${LinkPath}")

    file(CREATE_LINK "${SourceDir}" "${LinkPath}" SYMBOLIC RESULT LinkResult)
    if(LinkResult STREQUAL "0")
        message(STATUS "CreateDirectoryLink: symbolic link at ${LinkPath}")
        return()
    endif()

    if(WIN32)
        # cmd.exe treats a forward slash as a switch prefix, so the paths have
        # to be native before they are handed over. mklink is a cmd built-in,
        # not a standalone executable.
        file(TO_NATIVE_PATH "${LinkPath}" LinkPathNative)
        file(TO_NATIVE_PATH "${SourceDir}" SourceDirNative)
        execute_process(
            COMMAND cmd.exe /c mklink /J "${LinkPathNative}" "${SourceDirNative}"
            RESULT_VARIABLE JunctionResult
            OUTPUT_QUIET ERROR_QUIET)
        if(JunctionResult EQUAL 0)
            message(STATUS "CreateDirectoryLink: directory junction at ${LinkPath}")
            return()
        endif()
    endif()

    file(MAKE_DIRECTORY "${LinkPath}")
    file(COPY "${SourceDir}/" DESTINATION "${LinkPath}")
    message(STATUS "CreateDirectoryLink: copied to ${LinkPath}")
ENDFUNCTION(CreateDirectoryLink)
