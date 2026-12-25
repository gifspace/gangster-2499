#!/usr/bin/env bash
set -euo pipefail

GODOT_VERSION="4.8"
GODOT_TAG="${GODOT_VERSION}-stable"
GODOT_TEMPLATE_DIR="${HOME}/.local/share/godot/export_templates/${GODOT_VERSION}.stable"

# Ensure ~/.bashrc works in non-interactive shells and includes ~/.local/bin
sed -i '/case \$- in/,/esac/d' "${HOME}/.bashrc" 2>/dev/null || true
grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "${HOME}/.bashrc" 2>/dev/null \
  || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "${HOME}/.bashrc"
export PATH="${HOME}/.local/bin:${PATH}"

mkdir -p "${HOME}/.local/bin" "${GODOT_TEMPLATE_DIR}"

# Install Godot 4.8 binary if missing or wrong version
CURRENT_GODOT="$("${HOME}/.local/bin/godot" --version 2>/dev/null || true)"
if [[ "${CURRENT_GODOT}" != ${GODOT_VERSION}.stable* ]]; then
  tmpdir="$(mktemp -d)"
  trap 'rm -rf "${tmpdir}"' EXIT
  echo "Installing Godot ${GODOT_TAG} (Linux x86_64)..."
  curl -fSL -o "${tmpdir}/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/${GODOT_TAG}/Godot_v${GODOT_TAG}_linux.x86_64.zip"
  unzip -q -o "${tmpdir}/godot.zip" -d "${tmpdir}"
  mv "${tmpdir}/Godot_v${GODOT_TAG}_linux.x86_64" "${HOME}/.local/bin/godot"
  chmod +x "${HOME}/.local/bin/godot"
  ln -sfn "${HOME}/.local/bin/godot" "${HOME}/.local/bin/godot4"
  rm -rf "${tmpdir}"
  trap - EXIT
fi

# Install Godot 4.8 export templates if missing
if [[ ! -f "${GODOT_TEMPLATE_DIR}/version.txt" ]]; then
  tmpdir="$(mktemp -d)"
  trap 'rm -rf "${tmpdir}"' EXIT
  echo "Installing Godot ${GODOT_TAG} export templates..."
  curl -fSL -o "${tmpdir}/templates.tpz" \
    "https://github.com/godotengine/godot/releases/download/${GODOT_TAG}/Godot_v${GODOT_TAG}_export_templates.tpz"
  unzip -q -o "${tmpdir}/templates.tpz" -d "${tmpdir}/templates"
  cp -f "${tmpdir}/templates/templates/"* "${GODOT_TEMPLATE_DIR}/"
  rm -rf "${tmpdir}"
  trap - EXIT
fi

# Install & build godot-mcp server if present
if [[ -f "tools/godot-mcp/server/package.json" ]]; then
  if [[ ! -d "tools/godot-mcp/server/node_modules" ]]; then
    npm --prefix tools/godot-mcp/server ci --no-audit --no-fund
  fi
  if [[ ! -f "tools/godot-mcp/server/dist/index.js" ]]; then
    npm --prefix tools/godot-mcp/server run build
  fi
fi

# Import Godot project resources if not yet imported
if [[ ! -d ".godot/imported" ]]; then
  godot --headless --path . --import
fi

echo "Environment setup complete: $(godot --version)"
