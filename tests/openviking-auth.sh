#!/usr/bin/env bash
set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 - "${repository_root}/rootfs/etc/services.d/openviking/run" << 'PY'
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

wrapper = sys.argv[1]
with tempfile.TemporaryDirectory(prefix="indigo-openviking-auth-") as temporary:
    directory = Path(temporary)
    config = directory / "ov.conf"
    marker = directory / "started"
    server = directory / "server"
    server.write_text(f"#!/bin/sh\ntouch '{marker}'\n", encoding="utf-8")
    server.chmod(0o700)
    environment = dict(os.environ, HOME=str(directory), INDIGO_ENABLE_OPENVIKING="1",
                       OPENVIKING_CONFIG_FILE=str(config), OPENVIKING_SERVER_BIN=str(server))

    def check(host, content, expected):
        marker.unlink(missing_ok=True)
        config.write_text(content, encoding="utf-8")
        environment["OPENVIKING_SERVER_HOST"] = host
        try:
            result = subprocess.run(["bash", wrapper], env=environment, capture_output=True,
                                    text=True, timeout=4, check=False)
            output = result.stdout + result.stderr
        except subprocess.TimeoutExpired as error:
            output = (error.stdout or b"").decode() + (error.stderr or b"").decode()
        assert marker.exists() == expected, (host, output)
        assert "test-root-secret" not in output, output

    check("127.0.0.1", '{"server":{"auth_mode":"dev"}}', True)
    check("0.0.0.0", '{"server":{"auth_mode":"dev"}}', False)
    check("0.0.0.0", '{"server":{"auth_mode":"api_key","root_api_key":""}}', False)
    check("0.0.0.0", '{"server":{"auth_mode":"api_key","root_api_key":"  "}}', False)
    check("0.0.0.0", 'not json', False)
    check("0.0.0.0", json.dumps({"server": {"auth_mode": "api_key",
                                                   "root_api_key": "test-root-secret"}}), True)

print("OpenViking listener authentication contract passed")
PY
