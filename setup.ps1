# setup.ps1 — Configura el entorno de desarrollo para Huella Sonora
# Ejecutar desde PowerShell en la carpeta raiz del proyecto:
#   .\setup.ps1
#
# Requiere: Internet, Git (ya instalado), Android Studio o VS Code + extension Flutter

$ErrorActionPreference = "Stop"
$projectRoot = $PSScriptRoot

Write-Host ""
Write-Host "=== Huella Sonora — Setup inicial ===" -ForegroundColor Cyan
Write-Host ""

# ── 1. Descargar gradle-wrapper.jar ──────────────────────────────────────────
$gradleWrapperJar = "$projectRoot\android\gradle\wrapper\gradle-wrapper.jar"
if (-not (Test-Path $gradleWrapperJar)) {
    Write-Host "[1/4] Descargando gradle-wrapper.jar..." -ForegroundColor Yellow
    $jarUrl = "https://github.com/gradle/gradle/raw/v8.3.0/gradle/wrapper/gradle-wrapper.jar"
    try {
        Invoke-WebRequest -Uri $jarUrl -OutFile $gradleWrapperJar -UseBasicParsing
        Write-Host "      OK: gradle-wrapper.jar descargado." -ForegroundColor Green
    } catch {
        Write-Host "      AVISO: No se pudo descargar gradle-wrapper.jar automaticamente." -ForegroundColor Red
        Write-Host "      Descargalo manualmente de: https://github.com/gradle/gradle/raw/v8.3.0/gradle/wrapper/gradle-wrapper.jar" -ForegroundColor Red
        Write-Host "      y colócalo en: android\gradle\wrapper\" -ForegroundColor Red
    }
} else {
    Write-Host "[1/4] gradle-wrapper.jar ya existe. OK." -ForegroundColor Green
}

# ── 2. Verificar / Instalar Flutter SDK ───────────────────────────────────────
Write-Host ""
Write-Host "[2/4] Verificando Flutter SDK..." -ForegroundColor Yellow
$flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue

if (-not $flutterCmd) {
    Write-Host "      Flutter no está en PATH." -ForegroundColor Red
    Write-Host "      Clonando Flutter SDK estable en C:\flutter ..." -ForegroundColor Yellow
    Write-Host "      (esto puede tardar unos minutos)" -ForegroundColor Gray

    if (-not (Test-Path "C:\flutter")) {
        git clone https://github.com/flutter/flutter.git -b stable --depth 1 C:\flutter
    } else {
        Write-Host "      C:\flutter ya existe, actualizando..." -ForegroundColor Gray
        git -C C:\flutter pull
    }

    # Agregar al PATH de sesión actual
    $env:PATH = "C:\flutter\bin;" + $env:PATH

    # Agregar al PATH permanente del usuario
    $userPath = [System.Environment]::GetEnvironmentVariable("PATH", "User")
    if ($userPath -notlike "*C:\flutter\bin*") {
        [System.Environment]::SetEnvironmentVariable(
            "PATH",
            "C:\flutter\bin;" + $userPath,
            "User"
        )
        Write-Host "      Flutter agregado al PATH del usuario." -ForegroundColor Green
        Write-Host "      IMPORTANTE: Reinicia la terminal para que el PATH surta efecto." -ForegroundColor Cyan
    }
} else {
    Write-Host "      Flutter encontrado: $($flutterCmd.Source)" -ForegroundColor Green
}

# ── 3. flutter create . (rellena binarios faltantes sin sobreescribir lib/) ──
Write-Host ""
Write-Host "[3/4] Completando estructura del proyecto con 'flutter create .'..." -ForegroundColor Yellow
try {
    Set-Location $projectRoot
    flutter create --project-name huella_sonora --org com.example . 2>&1
    Write-Host "      OK." -ForegroundColor Green
} catch {
    Write-Host "      AVISO: flutter create falló. Instala Flutter y vuelve a ejecutar este script." -ForegroundColor Red
}

# ── 4. flutter pub get ────────────────────────────────────────────────────────
Write-Host ""
Write-Host "[4/4] Instalando dependencias (flutter pub get)..." -ForegroundColor Yellow
try {
    flutter pub get
    Write-Host "      OK." -ForegroundColor Green
} catch {
    Write-Host "      AVISO: flutter pub get falló. Ejecuta 'flutter pub get' manualmente." -ForegroundColor Red
}

# ── Resumen ───────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "=== Listo! ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Para correr la app:" -ForegroundColor White
Write-Host "  flutter run              # elige el dispositivo interactivamente" -ForegroundColor Gray
Write-Host "  flutter run -d windows   # escritorio Windows" -ForegroundColor Gray
Write-Host "  flutter run -d chrome    # navegador web" -ForegroundColor Gray
Write-Host ""
Write-Host "Si todavia ves errores, ejecuta 'flutter doctor' para diagnosticar el entorno." -ForegroundColor Yellow
Write-Host ""
