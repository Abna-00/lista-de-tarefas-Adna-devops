param(
    [string]$Image = ""
)

$ErrorActionPreference = "Stop"

Set-Location (Join-Path $PSScriptRoot "..")

Write-Host "Iniciando deploy da API..." -ForegroundColor Cyan

if ($Image) {
    $env:APP_IMAGE = $Image
} else {
    $env:APP_IMAGE = "todo-devops:1.0"
}

docker compose config --quiet

if ($LASTEXITCODE -ne 0) {
    throw "Configuracao Docker Compose invalida."
}

if ($Image) {
    docker compose pull api

    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao baixar a imagem."
    }

    docker compose up -d --no-build --wait
} else {
    docker compose up -d --build --wait
}

if ($LASTEXITCODE -ne 0) {
    throw "Falha no deploy da aplicacao."
}

$response = Invoke-RestMethod `
    -Uri "http://localhost:5000/health" `
    -TimeoutSec 10

if ($response.status -ne "ok") {
    throw "Health Check falhou."
}

docker compose ps

Write-Host "Deploy realizado com sucesso!" -ForegroundColor Green
Write-Host "API disponivel em http://localhost:5000"
