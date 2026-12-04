
#!/usr/bin/env bash

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

find "$SCRIPT_DIR" -maxdepth 1 -type f -name "*.sh" -exec chmod +x {} +
