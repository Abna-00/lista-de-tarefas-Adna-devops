$ErrorActionPreference = "Stop"

Set-Location (Join-Path $PSScriptRoot "..")

Write-Host "Encerrando a aplicacao..." -ForegroundColor Cyan

docker compose down

if ($LASTEXITCODE -ne 0) {
    throw "Falha ao encerrar a aplicacao."
}

Write-Host "Aplicacao encerrada com sucesso!" -ForegroundColor Green
