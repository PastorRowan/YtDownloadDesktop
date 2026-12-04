
#!/usr/bin/env bash

# Defines the absolute, normalized path to the project root directory.
PROJECT_ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"

mkdir -p "${PROJECT_ROOT_DIR}"
