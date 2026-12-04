
#!/usr/bin/env bash

# Load project root directory
source "$(dirname -- "${BASH_SOURCE[0]}")/PROJECT_ROOT_DIR.sh"

# Define project binary directory
PROJECT_BIN_DIR="${PROJECT_ROOT_DIR}/bin/macos"

mkdir -p "${PROJECT_BIN_DIR}"
