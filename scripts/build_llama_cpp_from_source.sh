#! /bin/bash
set -euo pipefail

backend="${INDIGO_LLAMA_BACKEND:-cuda}"
build_jobs="${INDIGO_LLAMA_BUILD_JOBS:-2}"
llama_cpp_commit="${LLAMA_CPP_COMMIT:-}"
if [[ ! "${llama_cpp_commit}" =~ ^[0-9a-f]{40}$ ]]; then
    echo "error: LLAMA_CPP_COMMIT must be a full lowercase 40-character commit SHA" >&2
    exit 1
fi
requires \
    cmake \
    git \
    ldconfig \
    ldd
if [[ ! "${build_jobs}" =~ ^[1-9][0-9]*$ ]]; then
    echo "error: INDIGO_LLAMA_BUILD_JOBS must be a positive integer" >&2
    exit 1
fi
if [[ "${backend}" == cuda ]]; then
    requires nvcc
elif [[ "${backend}" != cpu ]]; then
    echo "error: unsupported llama backend: ${backend}" >&2
    exit 1
fi
# The llama.cpp executables are dynamically linked against libllama, libggml, and the CUDA backend, so the shared objects are installed next to the binaries.
# Removing the build tree without them leaves llama-server unable to load, which only fails when a model is served.
install_shared_objects() {
    local -a objects=()
    mapfile -t objects < <(find "${BUILD_DIRECTORY}" -type f -name '*.so*')
    if [[ ${#objects[@]} -eq 0 ]]; then
        echo "error: no shared objects found under ${BUILD_DIRECTORY}" >&2
        exit 1
    fi
    install -d -m 0755 "${LIB_DIRECTORY}"
    install -m 0755 "${objects[@]}" "${LIB_DIRECTORY}/"
    # Installed files can have versioned SONAMEs (for example .so.0); create
    # loader links before removing the build tree that supplied them.
    ldconfig
    # GGML_BACKEND_DL builds discover their backends in the directory holding the executable, so the backend objects belong beside the binaries as well as on the library path.
    # Without them llama-server still starts but fails the first model load with "no backends are loaded".
    install -m 0755 "${LIB_DIRECTORY}"/libggml-*.so /usr/local/bin/
}
# A build that silently drops its libraries still produces an image that looks healthy, so fail here instead of at first model load.
verify_binaries() {
    local binary
    for binary in llama-cli llama-server; do
        if ldd "/usr/local/bin/${binary}" | grep -q 'not found'; then
            echo "error: ${binary} has unresolved shared libraries" >&2
            ldd "/usr/local/bin/${binary}" | grep 'not found' >&2
            exit 1
        fi
    done
    if [[ ! -f "${LIB_DIRECTORY}/libggml-${backend}.so" ]]; then
        echo "error: ${backend} backend was not built; expected ${LIB_DIRECTORY}/libggml-${backend}.so" >&2
        exit 1
    fi
    if ! compgen -G '/usr/local/bin/libggml-*.so' > /dev/null; then
        echo "error: no ggml backends beside the binaries; model loads will fail" >&2
        exit 1
    fi
    if ! /usr/local/bin/llama-server --version > /dev/null 2>&1; then
        echo "error: llama-server cannot report its version" >&2
        exit 1
    fi
}
main() {
    local -a CMAKE_ARGS_ARRAY=()
    local checked_out_commit
    local SRC_DIRECTORY="${HOME}/llamacpp"
    local BUILD_DIRECTORY="${SRC_DIRECTORY}/build"
    local LIB_DIRECTORY=/usr/local/lib
    local -a BACKEND_ARGS=()
    local -a BUILD_TARGET_ARGS=(--target llama-cli llama-server)
    if [[ "${backend}" == cuda ]]; then
        BACKEND_ARGS=(-DGGML_NATIVE=OFF -DGGML_CUDA=ON -DGGML_CPU_ALL_VARIANTS=ON -DCMAKE_CUDA_COMPILER="$(command -v nvcc)")
    else
        # Dynamic CPU backends on x86 require a portable build rather than GGML_NATIVE.
        BACKEND_ARGS=(-DGGML_NATIVE=OFF -DGGML_CUDA=OFF -DGGML_CPU_ALL_VARIANTS=OFF)
    fi
    if [[ -n "${CMAKE_ARGS:-}" ]]; then
        # Split optional CMAKE_ARGS into an array so arguments are passed safely.
        read -r -a CMAKE_ARGS_ARRAY <<< "${CMAKE_ARGS}"
    fi
    install -d -m 0755 "${SRC_DIRECTORY}"
    git -C "${SRC_DIRECTORY}" init
    git -C "${SRC_DIRECTORY}" remote add origin https://github.com/ggml-org/llama.cpp.git
    git -C "${SRC_DIRECTORY}" fetch --depth 1 origin "${llama_cpp_commit}"
    git -C "${SRC_DIRECTORY}" checkout --detach FETCH_HEAD
    pushd "${SRC_DIRECTORY}" > /dev/null || exit
    checked_out_commit="$(git rev-parse HEAD)"
    if [[ "${checked_out_commit}" != "${llama_cpp_commit}" ]]; then
        echo "error: checked out llama.cpp revision ${checked_out_commit}, expected ${llama_cpp_commit}" >&2
        exit 1
    fi
    # The routed API does not use llama.cpp's embedded UI, whose prebuilt
    # asset download can be incomplete even when the source build succeeds.
    cmake -B build \
        "${BACKEND_ARGS[@]}" \
        -DGGML_BACKEND_DL=ON \
        -DLLAMA_BUILD_TESTS=OFF \
        -DLLAMA_USE_PREBUILT_UI=OFF \
        "${CMAKE_ARGS_ARRAY[@]}" \
        -DCMAKE_EXE_LINKER_FLAGS=-Wl,--allow-shlib-undefined \
        -DCMAKE_BUILD_TYPE=Release \
        .
    cmake --build build --config Release "${BUILD_TARGET_ARGS[@]}" --parallel "${build_jobs}"
    popd > /dev/null || exit

    install_shared_objects
    install -m 0755 "${BUILD_DIRECTORY}/bin/llama-cli" /usr/local/bin/llama-cli
    install -m 0755 "${BUILD_DIRECTORY}/bin/llama-server" /usr/local/bin/llama-server
    rm -rf "${SRC_DIRECTORY}"
    verify_binaries
}
main "$@"
