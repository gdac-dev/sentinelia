# ============================================================
# SentinelIA — Lancement local des 3 services (Windows)
#
# Ouvre une fenêtre PowerShell par service :
#   1. Service IA  (FastAPI)  → http://localhost:8000
#   2. API         (Express)  → http://localhost:3001
#   3. Web         (Next.js)  → http://localhost:3000 (ou -WebPort)
#
# Usage :   .\start-local.ps1
#           .\start-local.ps1 -WebPort 3002
# Arrêt :   fermer les fenêtres (ou Ctrl+C dans chacune)
# ============================================================

param(
    [int]$WebPort = 3000
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot

$ai  = Join-Path $root "sentinelia-ai"
$api = Join-Path $root "sentinelia-api"
$web = Join-Path $root "sentinelia-web"

# ── Vérifications préalables ───────────────────────────────
$problems = @()
if (-not (Test-Path (Join-Path $ai "venv\Scripts\python.exe"))) {
    $problems += "sentinelia-ai\venv introuvable → voir README, section 'Installation'"
}
if (-not (Test-Path (Join-Path $ai ".env"))) {
    $problems += "sentinelia-ai\.env manquant → copier .env.example et renseigner les clés Sightengine"
}
if (-not (Test-Path (Join-Path $api "node_modules"))) {
    $problems += "sentinelia-api\node_modules manquant → cd sentinelia-api; npm install"
}
if (-not (Test-Path (Join-Path $api ".env"))) {
    $problems += "sentinelia-api\.env manquant → copier .env.example et renseigner DATABASE_URL"
}
if (-not (Test-Path (Join-Path $web "node_modules"))) {
    $problems += "sentinelia-web\node_modules manquant → cd sentinelia-web; npm install"
}
if ($problems.Count -gt 0) {
    Write-Host "Impossible de démarrer :" -ForegroundColor Red
    $problems | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    exit 1
}

foreach ($port in @(8000, 3001, $WebPort)) {
    if (Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) {
        Write-Host "Attention : le port $port est déjà utilisé (service déjà lancé ?)." -ForegroundColor Yellow
    }
}

# ── Lancement (une fenêtre par service) ────────────────────
function Start-ServiceWindow([string]$title, [string]$dir, [string]$command) {
    $script = "`$Host.UI.RawUI.WindowTitle = '$title'; Set-Location '$dir'; $command"
    Start-Process powershell -ArgumentList "-NoExit", "-Command", $script | Out-Null
    Write-Host "  ✓ $title" -ForegroundColor Green
}

Write-Host "Démarrage de SentinelIA..." -ForegroundColor Cyan
Start-ServiceWindow "SentinelIA - IA (8000)" $ai  "`$env:PYTHONIOENCODING='utf-8'; .\venv\Scripts\python.exe -m uvicorn main:app --port 8000"
Start-ServiceWindow "SentinelIA - API (3001)" $api "npm run dev"
Start-ServiceWindow "SentinelIA - Web ($WebPort)" $web "npx next dev -p $WebPort"

Write-Host ""
Write-Host "Application : http://localhost:$WebPort" -ForegroundColor Cyan
Write-Host "Le service IA est prêt quand sa fenêtre affiche '3/3 modèles locaux prêts'"
Write-Host "(1 à 2 min ; le tout premier lancement télécharge ~1,9 Go de modèles)."
