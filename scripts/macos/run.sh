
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

# Define main.py file path
MAIN_PY_FILE_PATH="${PROJECT_ROOT_DIR}/main.py"

# Save original working directory
ORIGINAL_DIR="$(pwd)"

# Error handling
EXIT_CODE=0

# Cleanup function
cleanup() {

    local SHOULD_EXIT="$1"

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
    echo "ERROR: failed to run main app at '${MAIN_PY_FILE_PATH}'."
    EXIT_CODE=1
    cleanup true
}

# Navigate to the project root directory.
echo
echo "Navigating to the project root directory at '${PROJECT_ROOT_DIR}'..."
if ! cd "${PROJECT_ROOT_DIR}"; then
    handle_error "Failed to navigate to the project root directory."
fi
echo "Successfully navigated to the project root directory."

# Running app
echo
echo "Starting application at '${MAIN_PY_FILE_PATH}'..."
python3 "${MAIN_PY_FILE_PATH}"
EXIT_CODE=$?

if [ "${EXIT_CODE}" != "0" ]; then
    handle_error "ERROR: Application exited with code '${EXIT_CODE}'."
else
    echo "Successfully executed application."
fi

cleanup false
