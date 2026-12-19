# Ghast Bot - one-click build and install for Windows (Minecraft 1.21.11, Fabric)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-Location $PSScriptRoot

$McVersion = '1.21.11'
$McDir     = Join-Path $env:APPDATA '.minecraft'
$ModsDir   = Join-Path $McDir 'mods'

function Step($text) {
    Write-Host ''
    Write-Host "==> $text" -ForegroundColor Cyan
}

function Test-Java21 {
    $out = cmd /c "java -version 2>&1" | Out-String
    return ($out -match 'version "21[."]')
}

function Find-Jdk21 {
    $roots = @(
        (Join-Path $env:ProgramFiles 'Eclipse Adoptium'),
        (Join-Path $env:ProgramFiles 'Java'),
        (Join-Path $env:ProgramFiles 'Microsoft')
    )
    foreach ($root in $roots) {
        if (Test-Path $root) {
            $found = Get-ChildItem $root -Directory | Where-Object { $_.Name -match '^jdk-?21' } | Select-Object -First 1
            if ($found) { return $found.FullName }
        }
    }
    return $null
}

try {
    # ---------- 1. Java 21 ----------
    Step 'Checking for Java 21'
    $jdk = Find-Jdk21
    if (-not $jdk -and -not (Test-Java21)) {
        Write-Host 'Java 21 not found. Installing Temurin 21 with winget (click Yes if Windows asks)...'
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            throw 'winget is not available on this PC. Install Java 21 from https://adoptium.net and run this again.'
        }
        winget install -e --id EclipseAdoptium.Temurin.21.JDK --accept-package-agreements --accept-source-agreements
        $jdk = Find-Jdk21
    }
    if ($jdk) {
        $env:JAVA_HOME = $jdk
        $env:Path = "$jdk\bin;$env:Path"
    }
    if (-not (Test-Java21)) {
        throw 'Java 21 was not detected. Close this window, double-click INSTALL.bat again, or install Java 21 from https://adoptium.net'
    }
    Write-Host 'Java 21 OK.'

    # ---------- 2. Build the mod ----------
    Step 'Building the mod (the first time takes 5-15 minutes, please wait)'
    & "$PSScriptRoot\gradlew.bat" build
    if ($LASTEXITCODE -ne 0) {
        throw 'The build failed. Copy the error lines above and send them to Claude.'
    }
    $jar = Get-ChildItem (Join-Path $PSScriptRoot 'build\libs') -Filter 'ghastbot-*.jar' |
        Where-Object { $_.Name -notmatch 'sources|dev' } | Select-Object -First 1
    if (-not $jar) { throw 'The build finished but no jar was found in build\libs.' }
    Write-Host "Built $($jar.Name)"

    # ---------- 3. Fabric Loader ----------
    Step "Setting up Fabric Loader for Minecraft $McVersion"
    if (-not (Test-Path (Join-Path $McDir 'launcher_profiles.json'))) {
        throw 'Open the Minecraft Launcher once first (log in, press Play on any version, then close the game), then run this again.'
    }
    $versionsDir = Join-Path $McDir 'versions'
    $hasLoader = $false
    if (Test-Path $versionsDir) {
        $hasLoader = [bool](Get-ChildItem $versionsDir -Directory -Filter "fabric-loader-*-$McVersion" -ErrorAction SilentlyContinue)
    }
    if ($hasLoader) {
        Write-Host 'Fabric Loader is already installed.'
    } else {
        $installers = Invoke-RestMethod 'https://meta.fabricmc.net/v2/versions/installer'
        $installer = $installers | Where-Object { $_.stable } | Select-Object -First 1
        $installerJar = Join-Path $env:TEMP 'fabric-installer.jar'
        Invoke-WebRequest $installer.url -OutFile $installerJar
        & java -jar $installerJar client -dir $McDir -mcversion $McVersion
        if ($LASTEXITCODE -ne 0) {
            throw 'The Fabric installer failed. Install Fabric by hand from https://fabricmc.net/use and run this again.'
        }
    }

    # ---------- 4. Fabric API ----------
    Step 'Downloading Fabric API'
    New-Item -ItemType Directory -Force -Path $ModsDir | Out-Null
    $gv = [uri]::EscapeDataString('["' + $McVersion + '"]')
    $ld = [uri]::EscapeDataString('["fabric"]')
    $versions = Invoke-RestMethod -Uri "https://api.modrinth.com/v2/project/fabric-api/version?game_versions=$gv&loaders=$ld" -Headers @{ 'User-Agent' = 'ghastbot-installer' }
    $latest = $versions | Where-Object { $_.version_type -eq 'release' } | Select-Object -First 1
    if (-not $latest) { throw "Could not find Fabric API for $McVersion on Modrinth." }
    $file = $latest.files | Where-Object { $_.primary } | Select-Object -First 1
    if (-not $file) { $file = $latest.files | Select-Object -First 1 }
    $target = Join-Path $ModsDir $file.filename
    if (Test-Path $target) {
        Write-Host "Already have $($file.filename)"
    } else {
        Invoke-WebRequest $file.url -OutFile $target
        Write-Host "Downloaded $($file.filename)"
    }

    # ---------- 5. Install the mod ----------
    Step 'Installing the mod'
    Get-ChildItem $ModsDir -Filter 'ghastbot-*.jar' -ErrorAction SilentlyContinue | Remove-Item -Force
    Copy-Item $jar.FullName $ModsDir -Force

    Write-Host ''
    Write-Host 'DONE!' -ForegroundColor Green
    Write-Host 'Open the Minecraft Launcher, choose the "fabric-loader-1.21.11" profile and press Play.'
    Write-Host 'In game: have a sword in your hotbar, be able to fly, and press G to toggle Ghast Bot.'
    Invoke-Item $ModsDir
}
catch {
    Write-Host ''
    Write-Host "PROBLEM: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host ''
Read-Host 'Press Enter to close this window'
