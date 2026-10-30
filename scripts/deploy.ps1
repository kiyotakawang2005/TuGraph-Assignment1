# Reproduce on an already installed Docker Desktop. Does not overwrite an existing container.
$ErrorActionPreference = 'Stop'
$docker = 'D:\Development\Docker\App\resources\bin\docker.exe'
$taskRoot = Split-Path $PSScriptRoot -Parent
$existing = & $docker ps -a --filter 'name=^/tugraph-assignment1$' --format '{{.Names}}'
if ($existing) { throw 'Container already exists. Resume it; do not repeat deployment/import.' }
& $docker image inspect tugraph/tugraph-runtime-centos7:4.5.2 *> $null
if ($LASTEXITCODE -ne 0) { & $docker pull tugraph/tugraph-runtime-centos7:4.5.2 }
if ($LASTEXITCODE -ne 0) { throw 'Image unavailable' }
$mount = "type=bind,source=$taskRoot,target=/workspace"
& $docker run --rm --mount 'type=volume,source=tugraph-assignment1-data,target=/var/lib/lgraph/data' --mount $mount tugraph/tugraph-runtime-centos7:4.5.2 lgraph_import -c /workspace/data/import.json -d /var/lib/lgraph/data -g assignment1 --overwrite false --continue_on_error false
if ($LASTEXITCODE -ne 0) { throw 'Import failed; inspect output. Do not overwrite database.' }
& $docker run -d --name tugraph-assignment1 -p 127.0.0.1:7070:7070 -p 127.0.0.1:7687:7687 -p 127.0.0.1:9090:9090 --mount 'type=volume,source=tugraph-assignment1-data,target=/var/lib/lgraph/data' --mount $mount tugraph/tugraph-runtime-centos7:4.5.2
if ($LASTEXITCODE -ne 0) { throw 'Container start failed' }
