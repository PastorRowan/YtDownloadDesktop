
#!/usr/bin/env bash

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

PYTHON3_VENV_REQUIREMENTS_TXT_PATH="${PROJECT_ROOT_DIR}/requirements.txt"
PYTHON3_VENV_DIR="${PROJECT_ROOT_DIR}/venv"
VENV_ACTIVATION_SCRIPT_FILE="${PYTHON3_VENV_DIR}/bin/activate"

# Save original working directory
ORIGINAL_DIR="$(pwd)"

# Error handling
EXIT_CODE=0

# Cleanup function
cleanup() {

    local SHOULD_EXIT="$1"

    echo
    echo "Checking whether virtual environment deactivation is required..."

    if [[ "${EXIT_CODE}" -ne 0 ]]; then
        if [[ -n "${VIRTUAL_ENV:-}" ]]; then
            echo "Deactivating virtual environment due to setup failure."

            if deactivate; then
                echo "Successfully deactivated virtual environment."
            else
                echo "WARNING: Failed to deactivate virtual environment."
            fi
        else
            echo "Skipping deactivation because virtual environment is not activated."
        fi
    else
        echo "Skipping deactivation because setup was successful."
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

    if [[ "$SHOULD_EXIT" == "true" ]]; then
        exit "${EXIT_CODE}"
    fi
}

# Error handler
handle_error() {
    echo
    echo "ERROR: $1"
    echo
    echo "ERROR: Python3 virtual environment setup failed."

    EXIT_CODE=1
    cleanup
}

# Navigate to project root directory
echo
echo "Navigating to the project root directory '${PROJECT_ROOT_DIR}'..."
if ! cd -- "${PROJECT_ROOT_DIR}"; then
    handle_error "Failed to navigate to the project root directory."
fi
echo "Successfully navigated to the project root directory."

# Check if python3 exists
echo
echo "Checking if python3 is available in PATH..."
if ! command -v python3 >/dev/null 2>&1; then
    handle_error "python3 is unavailable in PATH."
fi
python3 --version
echo "Successfully checked if python3 is available in PATH."

# Check if venv is installed in python3
echo
echo "Checking if python3 venv is available..."
if ! python3 -m venv --help >/dev/null 2>&1; then
    handle_error "python3 venv is unavailable."
fi
echo "Successfully checked if python3 venv is available."

# Check if requirements.txt exists
echo
echo "Checking if requirements.txt exists at '${PYTHON3_VENV_REQUIREMENTS_TXT_PATH}'..."
if [[ ! -f "${PYTHON3_VENV_REQUIREMENTS_TXT_PATH}" ]]; then
    handle_error "requirements.txt does not exist."
fi
echo "Successfully checked if requirements.txt exists."

# Create python3 virtual environment
echo
echo "Creating python3 virtual environment at '${PYTHON3_VENV_DIR}'..."
if [[ ! -d "${PYTHON3_VENV_DIR}" ]]; then
    if ! python3 -m venv "${PYTHON3_VENV_DIR}"; then
        handle_error "Failed to create python3 virtual environment."
    fi
fi
echo "Successfully created python3 virtual environment."

# Activate virtual enviroment
echo
echo "Activating virtual environment at '${PYTHON3_VENV_DIR}'..."
echo "Checking if virtual environment activation script exists at '${VENV_ACTIVATION_SCRIPT_FILE}'."

if [[ -f "${VENV_ACTIVATION_SCRIPT_FILE}" ]]; then
    echo "Found activation script, activating virtual environment."

    if ! source "${VENV_ACTIVATION_SCRIPT_FILE}"; then
        handle_error "Failed to run activation script."
    fi
else
    handle_error "Failed to find activation script."
fi
echo "Successfully activated virtual environment."REM Activate virtual enviroment

# Check if python3 pip is installed
echo
echo "Checking if python3 pip is installed..."
if ! python -m pip --version >/dev/null 2>&1; then
    handle_error "python3 pip is not installed."
fi
echo "Successfully checked if python3 pip is installed."

# Install required python3 packages
echo
echo "Installing required python3 packages into venv listed in '${PYTHON3_VENV_REQUIREMENTS_TXT_PATH}'..."
if ! python -m pip install --requirement "${PYTHON3_VENV_REQUIREMENTS_TXT_PATH}"; then
    handle_error "Failed to install required python3 packages into venv."
fi
echo "Successfully installed required python3 packages into venv."

# Success
echo
echo "Successfully installed and activated python3 venv."
echo "Virtual environment: '${PYTHON3_VENV_DIR}'."
echo "Requirements file:   '${PYTHON3_VENV_REQUIREMENTS_TXT_PATH}'."

cleanup false
