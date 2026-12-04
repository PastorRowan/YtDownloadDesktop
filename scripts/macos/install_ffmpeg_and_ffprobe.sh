
#!/bin/bash

# Define project directories and file paths
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Load project root directory
echo
echo "Loading project root directory..."
if ! source "${SCRIPT_DIR}/PROJECT_ROOT_DIR.sh"; then
    echo "ERROR: Failed to load project root directory."
    exit 1
fi
if [[ -z "${PROJECT_ROOT_DIR:-}" ]]; then
    echo "ERROR: Failed to define project root directory."
    exit 1
fi
echo "Successfully loaded project root directory."

# Load project bin directory
if ! source "${SCRIPT_DIR}/PROJECT_BIN_DIR.sh"; then
    echo "ERROR: Failed to load project bin directory."
    exit 1
fi
if [[ -z "${PROJECT_BIN_DIR:-}" ]]; then
    echo "ERROR: Failed to define project bin directory."
    exit 1
fi

# Define output directories, temporary directories and executable locations
FFMPEG_ZIP_FILE_PATH="${PROJECT_BIN_DIR}/ffmpeg.zip"
FFPROBE_ZIP_FILE_PATH="${PROJECT_BIN_DIR}/ffprobe.zip"
EXTRACTION_DIR="${PROJECT_BIN_DIR}/ffmpeg_temp"
FINAL_FFMPEG_PATH="${PROJECT_BIN_DIR}/ffmpeg"
FINAL_FFPROBE_PATH="${PROJECT_BIN_DIR}/ffprobe"

# Define ffmpeg latest release zip file download urls for each combination of OS and architecture
FFMPEG_LATEST_RELEASE_MACOS_X86_64_ZIP_DOWNLOAD_URL="https://evermeet.cx/ffmpeg/ffmpeg-9.0.2.zip"
FFPROBE_LATEST_RELEASE_MACOS_X86_64_ZIP_DOWNLOAD_URL="https://evermeet.cx/ffmpeg/ffprobe-9.0.2.zip"
# WARNING these download urls have not been tested.
FFMPEG_LATEST_RELEASE_MACOS_ARM_64_ZIP_DOWNLOAD_URL="https://ffmpeg.martin-riedl.de/download/macos/arm64/1789931890_9.0.2/ffmpeg.zip"
FFPROBE_LATEST_RELEASE_MACOS_ARM_64_ZIP_DOWNLOAD_URL="https://ffmpeg.martin-riedl.de/download/macos/arm64/1789931890_9.0.2/ffprobe.zip"

# Define selected ffmpeg latest releasse download url
SELECTED_FFMPEG_LATEST_RELEASE_ZIP_DOWNLOAD_URL="Uninitialised"
SELECTED_FFPROBE_LATEST_RELEASE_ZIP_DOWNLOAD_URL="Uninitialised"

# Define processor architecture
PROCESSOR_ARCHITECTURE_DEFAULT="Uninitialised"
PROCESSOR_ARCHITECTURE="${PROCESSOR_ARCHITECTURE_DEFAULT}"

# Save original working directory
ORIGINAL_DIR="$(pwd)"

# Error handling
EXIT_CODE=0

# Cleanup function
cleanup() {

    local SHOULD_EXIT="$1"

    echo "Deleting downloaded ffmpeg zip at '${FFMPEG_ZIP_FILE_PATH}'."
    if ! rm -f "${FFMPEG_ZIP_FILE_PATH}"; then
        echo "Failed to delete ffmpeg zip."
        EXIT_CODE=1
    fi

    echo "Deleting downloaded ffprobe zip at '${FFPROBE_ZIP_FILE_PATH}'."
    if ! rm -f "${FFPROBE_ZIP_FILE_PATH}"; then
        echo "Failed to delete ffprobe zip."
        EXIT_CODE=1
    fi

    echo "Removing extraction directory at '${EXTRACTION_DIR}'..."
    if ! rm -f -r "${EXTRACTION_DIR}"; then
        echo "Failed to remove extraction directory."
        EXIT_CODE=1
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
    echo "ERROR: failed to install ffmpeg to '${FINAL_FFMPEG_PATH}' and ffprobe to '${FINAL_FFPROBE_PATH}'."
    EXIT_CODE=1
    cleanup true
}

# Detect native architecture as x86_64 or arm64
echo
echo Detecting processor architecture...
if ! PROCESSOR_ARCHITECTURE="$(uname -m)"; then
    handle_error "Failed to detect processor architecture."
fi
echo "Successfully found architecture '${PROCESSOR_ARCHITECTURE}'"

# Select the appropriate ffmpeg download url
echo
echo Selecting appropriate ffmpeg download url...
if [ "${PROCESSOR_ARCHITECTURE}" = "x86_64" ]; then
    SELECTED_FFMPEG_LATEST_RELEASE_ZIP_DOWNLOAD_URL="${FFMPEG_LATEST_RELEASE_MACOS_X86_64_ZIP_DOWNLOAD_URL}"
    SELECTED_FFPROBE_LATEST_RELEASE_ZIP_DOWNLOAD_URL="${FFPROBE_LATEST_RELEASE_MACOS_X86_64_ZIP_DOWNLOAD_URL}"
elif [ "${PROCESSOR_ARCHITECTURE}" = "arm64" ]; then
    SELECTED_FFMPEG_LATEST_RELEASE_ZIP_DOWNLOAD_URL="${FFMPEG_LATEST_RELEASE_MACOS_ARM_64_ZIP_DOWNLOAD_URL}"
    SELECTED_FFPROBE_LATEST_RELEASE_ZIP_DOWNLOAD_URL="${FFPROBE_LATEST_RELEASE_MACOS_ARM_64_ZIP_DOWNLOAD_URL}"
else
    handle_error "Unsupported mac architecture '${PROCESSOR_ARCHITECTURE}'."
fi
echo "Successfully selected appropriate ffmpeg download url '${SELECTED_FFMPEG_LATEST_RELEASE_ZIP_DOWNLOAD_URL}'."

HAS_DOWNLOAD_ERROR_RUN=false

handle_download_error() {
    # Show the prompt only once per run
    if [[ "${HAS_DOWNLOAD_ERROR_RUN}" != "true" ]]; then
        echo
        echo "Automatic download failed (this can happen on older macOS versions"
        echo "whose curl cannot negotiate the server's TLS version)."
        echo "Opening the download pages in your browser..."
        open "${SELECTED_FFMPEG_LATEST_RELEASE_ZIP_DOWNLOAD_URL}"
        open "${SELECTED_FFPROBE_LATEST_RELEASE_ZIP_DOWNLOAD_URL}"

        echo
        echo "Please download both zip files and place them here:"
        echo "  '${FFMPEG_ZIP_FILE_PATH}'"
        echo "  '${FFPROBE_ZIP_FILE_PATH}'"
        echo
        echo "NOTE: remember to rename the zip files to the corresponding names above."
        echo "(Remove the version numbers from the file names)"
        echo "Then press enter to complete the installation."
        read -r -p "Press Enter when the files are in place (or Ctrl+C to abort)..." _

        HAS_DOWNLOAD_ERROR_RUN=true
    fi

    # Verify the files are now present
    if [[ ! -f "${FFMPEG_ZIP_FILE_PATH}" ]]; then
        echo "ERROR: '${FFMPEG_ZIP_FILE_PATH}' not found."
        return 1
    fi
    if [[ ! -f "${FFPROBE_ZIP_FILE_PATH}" ]]; then
        echo "ERROR: '${FFPROBE_ZIP_FILE_PATH}' not found."
        return 1
    fi
    return 0
}

# Downloading the latest ffmpeg release zip file
echo
echo "Downloading the latest ffmpeg release zip file..."
if ! [ -f "${FFMPEG_ZIP_FILE_PATH}" ]; then
    if ! curl -f -L -o "${FFMPEG_ZIP_FILE_PATH}" "${SELECTED_FFMPEG_LATEST_RELEASE_ZIP_DOWNLOAD_URL}"; then
        if ! handle_download_error; then
            handle_error "Download failed and ffmpeg.zip was not provided."
        fi
    fi
fi
echo "Successfully downloaded the latest ffmpeg release zip file."

# Download the latest ffprobe release zip file
echo
echo "Downloading the latest ffprobe release zip file..."
if ! [ -f "${FFPROBE_ZIP_FILE_PATH}" ]; then
    if ! curl -f -L -o "${FFPROBE_ZIP_FILE_PATH}" "${SELECTED_FFPROBE_LATEST_RELEASE_ZIP_DOWNLOAD_URL}"; then
        if ! handle_download_error; then
            handle_error "Download failed and ffprobe.zip was not provided."
        fi
    fi
fi
echo "Successfully downloaded the latest ffprobe release zip file."

# Remove old extraction directory
echo
echo "Removing old extraction directory '${EXTRACTION_DIR}'..."
if [ -d "${EXTRACTION_DIR}" ]; then
    if ! rm -f -r "${EXTRACTION_DIR}"; then
        handle_error "Failed to remove old extraction directory."
    fi
fi
echo "Successfully removed old extraction directory."

# Create new extraction directory
echo
echo "Creating new extraction directory at '${EXTRACTION_DIR}'..."
if ! mkdir -p "${EXTRACTION_DIR}"; then
    handle_error "Failed to create new extraction directory."
fi
echo Successfully created new extraction directory.

# Extract the downloaded ffmpeg zip archive
echo
echo "Extracting ffmpeg zip archive..."
echo "from '${FFMPEG_ZIP_FILE_PATH}'"
echo "to '${EXTRACTION_DIR}'"
if ! unzip -o -q "${FFMPEG_ZIP_FILE_PATH}" -d "${EXTRACTION_DIR}"; then
    handle_error "Failed to extract ffmpeg zip archive."
fi
echo Successfully extracted the ffmpeg zip archive.

# Extract the downloaded ffprobe ZIP archive
echo
echo "Extracting ffprobe zip archive..."
echo "from '${FFPROBE_ZIP_FILE_PATH}'"
echo "to '${EXTRACTION_DIR}'"
if ! unzip -o -q "${FFPROBE_ZIP_FILE_PATH}" -d "${EXTRACTION_DIR}"; then
    handle_error "Failed to extract ffprobe zip archive."
fi
echo "Successfully extracted ffprobe archive."

# Find and extract ffmpeg
echo
echo "Locating ffmpeg executable within '${EXTRACTION_DIR}' and extracting it to '${FINAL_FFMPEG_PATH}'..."
while IFS= read -r -d '' ffmpeg_file; do
    # Match basename exactly == ffmpeg (on macOS binaries are not named .exe)
    if [[ "$(basename -- "$ffmpeg_file")" == "ffmpeg" ]]; then
        if [[ -f "$ffmpeg_file" ]]; then
            if [[ ! -e "$FINAL_FFMPEG_PATH" ]]; then
                echo "    Found ffmpeg at '$ffmpeg_file'"
                echo "    Copying '$ffmpeg_file' to '$FINAL_FFMPEG_PATH'..."
                if ! cp -f -- "$ffmpeg_file" "$FINAL_FFMPEG_PATH"; then
                    handle_error "Failed to copy ffmpeg"
                fi
                # Ensure it's executable (copy may not preserve perms with some tools)
                chmod +x "$FINAL_FFMPEG_PATH" || {
                    handle_error "Failed to give ffmpeg executable permissions"
                }
            fi
        fi
    fi
done < <(find "${EXTRACTION_DIR}" -type f -name ffmpeg -print0)
echo Successfully extracted ffmpeg.

# Test ffmpeg is installed and working
echo
echo "Testing if ffmpeg is installed and working at '${FINAL_FFMPEG_PATH}'..."
if ! "${FINAL_FFMPEG_PATH}" -version >/dev/null 2>&1; then
    handle_error "ffmpeg is not installed or is not working."
fi
echo "ffmpeg is installed and working."

# Find and extract ffprobe
echo
echo "Locating ffprobe executable within '${EXTRACTION_DIR}' and extracting it to '${FINAL_FFPROBE_PATH}'..."
while IFS= read -r -d '' ffprobe_file; do
    # Match basename exactly == ffprobe
    if [[ "$(basename -- "$ffprobe_file")" == "ffprobe" ]]; then
        if [[ -f "$ffprobe_file" ]]; then
            if [[ ! -e "$FINAL_FFPROBE_PATH" ]]; then
                echo "    Found ffprobe at '$ffprobe_file'"
                echo "    Copying '$ffprobe_file' to '$FINAL_FFPROBE_PATH'..."
                if ! cp -f -- "$ffprobe_file" "$FINAL_FFPROBE_PATH"; then
                    handle_error "Failed to copy ffprobe"
                fi
                # Ensure it's executable (copy may not preserve perms with some tools)
                chmod +x "$FINAL_FFPROBE_PATH" || {
                    handle_error "Failed to give ffprobe executable permissions"
                }
            fi
        fi
    fi
done < <(find "${EXTRACTION_DIR}" -type f -name ffprobe -print0)
echo Successfully extracted ffprobe.

# Test ffprobe is installed and working
echo
echo "Testing if ffprobe is installed and working at '${FINAL_FFPROBE_PATH}'..."
if ! "${FINAL_FFPROBE_PATH}" -version >/dev/null 2>&1; then
    handle_error "ffprobe is not installed or is not working."
fi
echo "ffprobe is installed and working."

# Installation completed
echo
echo "FFmpeg installed successfully!"
echo
echo "Architecture: '${PROCESSOR_ARCHITECTURE}'"
echo "ffmpeg:       '${FINAL_FFMPEG_PATH}'"
echo "ffprobe:      '${FINAL_FFPROBE_PATH}'"

cleanup false
