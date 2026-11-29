$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$webRoot = Join-Path $repoRoot 'web'
$indexPath = Join-Path $webRoot 'index.html'
$flutterIndexPath = Join-Path $PSScriptRoot 'flutter_web_index.html'
$reactIndexBytes = [System.IO.File]::ReadAllBytes($indexPath)
$locationPushed = $false

try {
    [System.IO.File]::Copy($flutterIndexPath, $indexPath, $true)
    Push-Location $repoRoot
    $locationPushed = $true

    flutter build web --base-href /mountain/
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter web build failed with exit code $LASTEXITCODE."
    }

    Pop-Location
    $locationPushed = $false

    $buildOutput = Join-Path $repoRoot 'build\web'
    $mountainWebRoot = Join-Path $webRoot 'public\mountain'
    if (Test-Path $mountainWebRoot) {
        Remove-Item -LiteralPath $mountainWebRoot -Recurse -Force
    }
    New-Item -ItemType Directory -Force $mountainWebRoot | Out-Null

    $generatedEntries = @(
        'assets',
        'canvaskit',
        'icons',
        'favicon.png',
        'flutter.js',
        'flutter_bootstrap.js',
        'flutter_service_worker.js',
        'index.html',
        'main.dart.js',
        'manifest.json',
        'version.json'
    )
    foreach ($entry in $generatedEntries) {
        $source = Join-Path $buildOutput $entry
        if (Test-Path $source) {
            Copy-Item -LiteralPath $source -Destination $mountainWebRoot -Recurse -Force
        }
    }
}
finally {
    if ($locationPushed) {
        Pop-Location
    }
    [System.IO.File]::WriteAllBytes($indexPath, $reactIndexBytes)
}
