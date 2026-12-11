#!/usr/bin/env bash
set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fixture="$(mktemp -d "${TMPDIR:-/tmp}/indigo-services-test.XXXXXX")"
cleanup() {
    rm -rf -- "${fixture}"
}
trap cleanup EXIT
mkdir -p "${fixture}/bin"

cat > "${fixture}/bin/sleep" << 'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" != infinity ]]; then
    printf '%s\n' "$1" >> "${SLEEP_LOG}"
    /bin/sleep 0.05
fi
EOF
chmod 0755 "${fixture}/bin/sleep"

export PATH="${fixture}/bin:${PATH}"
export HOME="${fixture}/home"

service_dir="${repository_root}/rootfs/etc/services.d"
disabled_services=(inference-router mcp-filesystem mcp-rust-analyzer mcp-codegraph mcp-gortex pinokio)
disabled_flags=(INDIGO_ENABLE_INFERENCE INDIGO_ENABLE_FILESYSTEM INDIGO_ENABLE_RUST_ANALYZER INDIGO_ENABLE_CODEGRAPH INDIGO_ENABLE_GORTEX INDIGO_ENABLE_PINOKIO)
disabled_messages=(
    'Indigo inference is disabled'
    'Indigo Filesystem MCP is disabled'
    'Indigo Rust Analyzer MCP is disabled'
    'Indigo CodeGraph MCP is disabled'
    'Indigo Gortex MCP is disabled'
    'Indigo Pinokio is disabled'
)
for index in "${!disabled_services[@]}"; do
    env "${disabled_flags[${index}]}=0" bash "${service_dir}/${disabled_services[${index}]}/run" > "${fixture}/out"
    [[ "$(< "${fixture}/out")" == "${disabled_messages[${index}]}" ]]
done

echo 'service contracts passed'
