# Build configuration

# List all C or C++ files here. Wildcards, relative and absolute paths are allowed
SOURCE_FILES = [
    "*.cpp",
    "*.c",
	]

# List any extra include directories for clang. Relative and absolute paths are allowed
INCLUDE_DIRS = [
    #"\"C:/Program Files/Microsoft Visual Studio 10.0/VC/include\""
	]

# Path to the Jukebox SDK directory. A relative or an absolute path is allowed
JUKEBOX_SDK_DIR = "../../SDK"

# Other compiler flags, for example warning flags like -Wconversion, or preprocessor defines like -DDEBUG=1
OTHER_COMPILER_FLAGS = "-O3"

# End of build configuration


# Add the build directory to the python path to be able to find the imports below
import os
import sys
importPath = os.path.abspath(os.path.join(JUKEBOX_SDK_DIR, "Tools", "Build"))
sys.path.append(importPath)

# Propagate variables to the main build script
import buildconfig
buildconfig.SOURCE_FILES = SOURCE_FILES
buildconfig.JUKEBOX_SDK_DIR = os.path.normpath(JUKEBOX_SDK_DIR)
buildconfig.INCLUDE_DIRS = INCLUDE_DIRS
buildconfig.OTHER_COMPILER_FLAGS = OTHER_COMPILER_FLAGS

# Start the main build script
import build
build.doBuild(sys.argv)
