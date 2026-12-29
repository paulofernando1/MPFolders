<#
.SYNOPSIS
Script de Build para o MPFolders Card (Edição Portable: Copia do Cartão + Comparar Pastas)
Evita locks de arquivo do Google Drive / Cloud Sync compilando em uma pasta temporária externa.
#>

$projectName = "MPFolders_Card"
$entryFile = "mpfolders_card.py"
$coreFile = "gerenciador_projetos_backup.py"
$iconFile = "icon.ico"
$pngIconFile = "icon.png"

# Diretórios
$workspaceDir = Get-Location
$tempBuildDir = Join-Path $env:TEMP "$projectName`_Build"

Write-Host "Iniciando compilação segura do $projectName (Fora do Google Drive / Cloud Sync)..." -ForegroundColor Cyan

# 1. Preparar Pasta Temporária
if (Test-Path $tempBuildDir) {
    Remove-Item -Path $tempBuildDir -Recurse -Force
}
New-Item -ItemType Directory -Path $tempBuildDir | Out-Null

# 2. Copiar arquivos para a pasta temporária
Write-Host "Copiando arquivos fonte para $tempBuildDir..."
Copy-Item -Path (Join-Path $workspaceDir $entryFile) -Destination $tempBuildDir
Copy-Item -Path (Join-Path $workspaceDir $coreFile) -Destination $tempBuildDir

if (Test-Path (Join-Path $workspaceDir $iconFile)) {
    Copy-Item -Path (Join-Path $workspaceDir $iconFile) -Destination $tempBuildDir
    $hasIcon = $true
    Write-Host "Ícone .ico encontrado e copiado."
} else {
    $hasIcon = $false
    Write-Host "AVISO: Arquivo icon.ico não encontrado na pasta raiz." -ForegroundColor Yellow
}

$hasPngIcon = $false
if (Test-Path (Join-Path $workspaceDir $pngIconFile)) {
    Copy-Item -Path (Join-Path $workspaceDir $pngIconFile) -Destination $tempBuildDir
    $hasPngIcon = $true
}

# 3. Executar PyInstaller
Write-Host "Iniciando PyInstaller para $projectName..." -ForegroundColor Cyan
Set-Location $tempBuildDir

$pyinstallerArgs = @(
    "--noconfirm",
    "--onefile",
    "--windowed",
    "--name=$projectName",
    "--paths=$tempBuildDir"
)

if ($hasIcon) {
    $pyinstallerArgs += "--icon=$iconFile"
    $pyinstallerArgs += "--add-data=$iconFile;."
}
if ($hasPngIcon) {
    $pyinstallerArgs += "--add-data=$pngIconFile;."
}

python -m PyInstaller $pyinstallerArgs $entryFile

# 4. Retornar executável para o workspace
Write-Host "Movendo executável gerado de volta para o workspace..." -ForegroundColor Cyan
Set-Location $workspaceDir

$distDir = Join-Path $workspaceDir "dist"
if (-not (Test-Path $distDir)) {
    New-Item -ItemType Directory -Path $distDir | Out-Null
}

$exePath = Join-Path $tempBuildDir "dist\$projectName.exe"
$targetExe = Join-Path $distDir "$projectName.exe"
$oldExe = Join-Path $distDir "$projectName.exe.old"

if (Test-Path $oldExe) {
    Remove-Item -Path $oldExe -Force -ErrorAction SilentlyContinue
}

if (Test-Path $exePath) {
    $copied = $false
    for ($i = 1; $i -le 3; $i++) {
        try {
            Copy-Item -Path $exePath -Destination $targetExe -Force -ErrorAction Stop
            $copied = $true
            break
        } catch {
            if (Test-Path $targetExe) {
                try {
                    Move-Item -Path $targetExe -Destination $oldExe -Force -ErrorAction Stop
                    Copy-Item -Path $exePath -Destination $targetExe -Force -ErrorAction Stop
                    Remove-Item -Path $oldExe -Force -ErrorAction SilentlyContinue
                    $copied = $true
                    break
                } catch {
                    Start-Sleep -Seconds 1
                }
            } else {
                Start-Sleep -Seconds 1
            }
        }
    }
    if ($copied) {
        Write-Host "Sucesso! Executável Portable gerado: $targetExe" -ForegroundColor Green
    } else {
        Write-Host "ERRO: Não foi possível substituir $targetExe (arquivo em uso)." -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "ERRO: O executável $projectName.exe não foi encontrado. Falha no PyInstaller." -ForegroundColor Red
    exit 1
}

# 5. Limpeza
Write-Host "Limpando diretório temporário..."
Remove-Item -Path $tempBuildDir -Recurse -Force
Write-Host "Build Portable finalizado." -ForegroundColor Cyan
