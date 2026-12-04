
#!/bin/bash

# Define project directories and file paths
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Load project root directory
if ! source "${SCRIPT_DIR}/PROJECT_ROOT_DIR.sh"; then
    echo "ERROR: Failed to load project root directory."
    exit 1
fi
if [[ -z "${PROJECT_ROOT_DIR:-}" ]]; then
    echo "ERROR: Failed to define project root directory."
    exit 1
fi

# Load project bin directory
if ! source "${SCRIPT_DIR}/PROJECT_BIN_DIR.sh"; then
    echo "ERROR: Failed to load project bin directory."
    exit 1
fi
if [[ -z "${PROJECT_BIN_DIR:-}" ]]; then
    echo "ERROR: Failed to define project bin directory."
    exit 1
fi

# Defines where qjs bin file is supposed to be
QJS_BIN_FILE="$PROJECT_BIN_DIR/qjs"

# Specifies the directory where the QuickJS build files will be stored
BUILD_DIR="$PROJECT_ROOT_DIR/qjs_build"

# Defines the supported QuickJS source versions.
declare -a SUPPORTED_QJS_VERSIONS=(
    "quickjs-2026-06-04"
    "quickjs-2025-09-13"
    "quickjs-2025-04-26"
    "quickjs-2024-01-13"
    "quickjs-2023-12-09"
    "quickjs-2021-03-27"
    "quickjs-2020-11-08"
)

# Specifies the QuickJS source version to download and compile.
QJS_VERSION="${SUPPORTED_QJS_VERSIONS[0]}"

# Specifies the filename of the downloaded QuickJS source archive.
QJS_TAR_SOURCE_FILE_NAME="${QJS_VERSION}.tar.xz"

# Defines the official QuickJS source archive URL.
QJS_TAR_SOURCE_URL="https://bellard.org/quickjs/$QJS_TAR_SOURCE_FILE_NAME"

# Defines where the QuickJS tar source file be downloaded to
QJS_TAR_DOWNLOAD_FILE_PATH="$BUILD_DIR/$QJS_TAR_SOURCE_FILE_NAME"

# Defines the directory containing the extracted QuickJS source code.
QJS_SOURCE_DIR="${BUILD_DIR}/${QJS_VERSION}"

# Defines the qjs output executable path
QJS_OUTPUT_EXECUTABLE_PATH="${QJS_SOURCE_DIR}/qjs"

# Save original working directory
ORIGINAL_DIR="$(pwd)"

# Error handling
EXIT_CODE=0

# Cleanup function
cleanup() {

    local SHOULD_EXIT="$1"

    echo
    echo "Checking if build artifacts need to be deleted..."
    if [[ "${EXIT_CODE}" -ne 0 ]]; then
	    echo "Deleting build artifacts at '$BUILD_DIR'."
	    if ! rm -rf "$BUILD_DIR"; then
        	echo "ERROR: failed to delete build artifacts."
        	EXIT_CODE=1
        fi
    else
        echo "Skipping build artifacts deletion because setup was successful."
    fi

    # Restore original working directory
    echo
    echo "Restoring the original working directory..."
    if ! cd -- "${ORIGINAL_DIR}"; then
        echo "ERROR: Failed to restore the original working directory."
        EXIT_CODE=1
    else
        echo "Successfully restored the original working directory."
    fi

    echo

    if [[ "$SHOULD_EXIT" == "true" ]]; then
        exit "${EXIT_CODE}"
    fi

}

# Error handler
handle_error() {
    echo
    echo "ERROR: $1"
    echo
    echo "ERROR: failed to install qjs from '$' to '$'."
    EXIT_CODE=1
    cleanup
}

# Checks whether the Xcode Command Line Tools are installed on macOS.
# If they are not installed, macOS will prompt the user to install them.
# These tools provide essential development utilities, including compilers.
echo
echo "Checking if xcode SDK is installed..."
if ! xcode-select -p >/dev/null 2>&1; then
	echo "xcode SDK is not installed."
	echo "Installing xcode SDK."
	echo "This will install:"
	echo "- clang"
	echo "- GNU make"
	echo "- autoconf whatever"
	echo "Rerun the script after successful installation of xcode SDK."
	xcode-select --install
	handle_error "Exiting early to install xcode SDK."
else
	echo "xcode SDK is already installed."
	echo "Skipping xcode SDK installation."
fi
echo "Successfully installed xcode SDK."

# Displays the installed version of the Clang compiler.
# Clang is the compiler used to compile the QuickJS source code.
# This command helps verify that the compiler is available.
echo
echo "Checking clang was installed successfully..."
if ! clang --version; then
	handle_error "clang is unavailable."
fi
echo "Successfully installed clang."

# Displays the installed version of GNU Make.
# Make is a build automation tool that reads instructions from a Makefile
# and executes the commands required to compile the QuickJS project.
echo
echo "Checking GNU make was installed successfully..."
if ! make --version; then
	handle_error "GNU make is unavailable."
fi
echo "Successfully installed GNU make."

# Creates the directory specified by BUILD_DIR.
# This directory will be used to store the downloaded QuickJS source files
# and related build resources.
echo
echo "Creating build directory at '$BUILD_DIR'..."
if ! mkdir -p "$BUILD_DIR"; then
	handle_error "Failed to create build directory."
fi
echo "Successfully created build directory."

# Changes the current working directory to the directory named BUILD_DIR.
# This allows subsequent commands to execute within the build directory.
# NOTE: The variable should be referenced as "$BUILD_DIR".
echo
echo "Navigating to build directory at '$BUILD_DIR'..."
if ! cd "$BUILD_DIR"; then
	handle_error "Failed to navigate to build directory."
fi
echo "Successfully navigated to build directory."

# Downloads the official QuickJS source-code archive from Bellard's website.
# The -L option follows HTTP redirects if the download URL redirects.
# The -O option saves the downloaded file using its original filename.
# The archive contains the QuickJS source code and build instructions.
echo
echo "Downloading QuickJS source code from '$QJS_TAR_SOURCE_URL' to '$QJS_TAR_DOWNLOAD_FILE_PATH'..."
if ! curl -fL -o "$QJS_TAR_DOWNLOAD_FILE_PATH" "$QJS_TAR_SOURCE_URL"; then
	handle_error "Failed to download QuickJS source code."
fi
echo "Successfully downloaded QuickJS source code."

# Extracts the contents of the downloaded .tar.xz archive.
# The x option extracts files.
# The f option specifies the archive filename.
# The extracted files are placed in a directory named quickjs-2025-04-26.
echo
echo "Extracting source code from '$QJS_TAR_DOWNLOAD_FILE_PATH' to '$QJS_SOURCE_DIR'"
if ! tar -C "$BUILD_DIR" -xf "$QJS_TAR_DOWNLOAD_FILE_PATH"; then
	handle_error "Failed to extract source code."
fi
echo "Successfully extracted source code."

# Changes the current working directory to the extracted QuickJS source directory.
# This is necessary because the Makefile required to compile QuickJS
# is located inside this directory.
echo
echo "Navigating to QuickJS source directory at '$QJS_SOURCE_DIR'..."
if ! cd "$QJS_SOURCE_DIR"; then
	handle_error "Failed to navigate to QuickJS source directory."
fi
echo "Successfully navigated to QuickJS source directory."

# Removes previously compiled files and temporary build artifacts.
# This ensures that the next compilation starts with a clean build environment.
echo
echo "Cleaning build artifacts at '$QJS_SOURCE_DIR'..."
if ! make clean; then
	handle_error "Failed to clean build artifacts."
fi
echo "Successfully cleaned build artifacts."

# Builds QuickJS
echo
echo "Building QuickJS at '$QJS_SOURCE_DIR'..."
if ! make; then
	handle_error "Failed to build QuickJS."
fi
echo "Successfully built QuickJS."

# Executes the newly compiled QuickJS interpreter.
# The -e option instructs QuickJS to execute the supplied JavaScript code.
# The JavaScript console.log() function prints the specified message.
# This acts as a basic test to verify that QuickJS compiled successfully
# and that the interpreter can execute JavaScript code.
echo
echo "Testing QuickJS executable at '$QJS_OUTPUT_EXECUTABLE_PATH'..."
if ! ./qjs -e "console.log('QuickJS is working!')"; then
	handle_error "QuickJS failed testing."
fi
echo "Successfully tested QuickJS."

# Copies qjs file to project bin directory
echo
echo "Copying qjs from '$QJS_OUTPUT_EXECUTABLE_PATH' to '$QJS_BIN_FILE'."
if ! cp "$QJS_OUTPUT_EXECUTABLE_PATH" "$QJS_BIN_FILE"; then
    handle_error "Failed to install qjs binary."
fi
echo "Successfully copied qjs."

# Success
echo
echo "Successfully built and installed qjs:"
echo "version '$QJS_VERSION'"
echo "from '$QJS_TAR_SOURCE_URL'"
echo "at '$QJS_BIN_FILE'"
echo

cleanup false
