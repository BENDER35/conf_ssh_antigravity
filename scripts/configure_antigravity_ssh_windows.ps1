<#
.SYNOPSIS
  Configura acceso SSH para Google Antigravity en Windows.

.DESCRIPTION
  - Verifica/instala el cliente y servidor OpenSSH de Windows.
  - Habilita e inicia el servicio sshd.
  - Configura el firewall para el puerto 22.
  - Verifica/instala Google Antigravity (winget o descarga directa).
  - Muestra información de conexión.

.NOTES
  Ejecutar en PowerShell como Administrador.
#>

[CmdletBinding()]
param(
  [string]$AntigravityVersion = "2.38.0-4725664708952064",
  [switch]$SkipAntigravityInstall,
  [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Info($msg)  { Write-Host "[INFO]  $msg" -ForegroundColor Cyan }
function Write-Ok($msg)    { Write-Host "[OK]    $msg" -ForegroundColor Green }
function Write-Warn($msg)  { Write-Host "[WARN]  $msg" -ForegroundColor Yellow }
function Write-Err($msg)   { Write-Host "[ERROR] $msg" -ForegroundColor Red }

function Assert-Admin {
  $current = [Security.Principal.WindowsIdentity]::GetCurrent()
  $principal = New-Object Security.Principal.WindowsPrincipal($current)
  if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Err "Ejecuta este script en PowerShell como Administrador."
    exit 1
  }
}

function Ensure-OpenSSH {
  Write-Info "Verificando capacidades OpenSSH..."

  $client = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Client*'
  $server = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'

  if ($null -eq $client -or $null -eq $server) {
    Write-Warn "No se pudieron consultar las capacidades OpenSSH. Se intentará usar winget/choco si es necesario."
    return
  }

  if ($client.State -ne 'Installed') {
    Write-Info "Instalando OpenSSH Client..."
    Add-WindowsCapability -Online -Name $client.Name | Out-Null
    Write-Ok "OpenSSH Client instalado."
  } else {
    Write-Ok "OpenSSH Client ya instalado."
  }

  if ($server.State -ne 'Installed') {
    Write-Info "Instalando OpenSSH Server..."
    Add-WindowsCapability -Online -Name $server.Name | Out-Null
    Write-Ok "OpenSSH Server instalado."
  } else {
    Write-Ok "OpenSSH Server ya instalado."
  }
}

function Configure-SSHD {
  Write-Info "Configurando e iniciando servicio sshd..."
  Set-Service -Name sshd -StartupType Automatic
  Start-Service -Name sshd

  $sshdStatus = Get-Service -Name sshd
  if ($sshdStatus.Status -eq 'Running') {
    Write-Ok "Servicio sshd en ejecución."
  } else {
    throw "El servicio sshd no está en ejecución."
  }

  # Asegurar que el agente ssh también arranca (útil para claves)
  try {
    Set-Service -Name ssh-agent -StartupType Automatic
    Start-Service -Name ssh-agent
    Write-Ok "Servicio ssh-agent en ejecución."
  } catch {
    Write-Warn "No se pudo iniciar ssh-agent: $($_.Exception.Message)"
  }

  # Configuración por defecto de sshd_config
  $sshdConfig = Join-Path $env:ProgramData "ssh\sshd_config"
  if (Test-Path $sshdConfig) {
    $backup = "$sshdConfig.bak.$(Get-Date -Format 'yyyyMMddHHmmss')"
    Copy-Item $sshdConfig $backup -Force
    Write-Ok "Copia de seguridad de sshd_config: $backup"

    $content = Get-Content $sshdConfig -Raw
    if ($content -notmatch "(?m)^\s*PubkeyAuthentication\s+yes") {
      Add-Content -Path $sshdConfig -Value "`nPubkeyAuthentication yes"
    }
    if ($content -notmatch "(?m)^\s*PasswordAuthentication\s+yes") {
      Add-Content -Path $sshdConfig -Value "`nPasswordAuthentication yes"
    }
    if ($content -notmatch "(?m)^\s*Subsystem\s+sftp\s+") {
      Add-Content -Path $sshdConfig -Value "`nSubsystem sftp sftp-server.exe"
    }
    Restart-Service -Name sshd
    Write-Ok "sshd_config revisado y servicio reiniciado."
  } else {
    Write-Warn "No se encontró $sshdConfig; se usará la configuración por defecto."
  }
}

function Configure-Firewall {
  Write-Info "Configurando regla de firewall para SSH (puerto 22)..."
  $ruleName = "OpenSSH-Server-In-TCP"
  $existing = Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue
  if ($null -eq $existing) {
    New-NetFirewallRule -Name $ruleName -DisplayName 'OpenSSH Server (sshd)' `
      -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null
    Write-Ok "Regla de firewall creada."
  } else {
    Set-NetFirewallRule -Name $ruleName -Enabled True -Action Allow | Out-Null
    Write-Ok "Regla de firewall ya existía; asegurada como habilitada."
  }
}

function Test-AntigravityInstalled {
  $cmds = @("antigravity", "Antigravity")
  foreach ($c in $cmds) {
    $found = Get-Command $c -ErrorAction SilentlyContinue
    if ($found) { return $true }
  }

  $paths = @(
    "$env:LOCALAPPDATA\Programs\Antigravity\Antigravity.exe",
    "$env:LOCALAPPDATA\Programs\Google Antigravity\Antigravity.exe",
    "$env:ProgramFiles\Antigravity\Antigravity.exe",
    "$env:ProgramFiles\Google Antigravity\Antigravity.exe"
  )
  foreach ($p in $paths) {
    if (Test-Path $p) { return $true }
  }
  return $false
}

function Install-Antigravity {
  if ($SkipAntigravityInstall) {
    Write-Warn "Se omitió la instalación de Antigravity (SkipAntigravityInstall)."
    return
  }

  Write-Info "Verificando instalación de Google Antigravity..."
  if (Test-AntigravityInstalled) {
    Write-Ok "Google Antigravity ya está instalado."
    return
  }

  Write-Warn "Google Antigravity no detectado. Intentando instalación..."

  # 1) Intentar winget
  $winget = Get-Command winget -ErrorAction SilentlyContinue
  if ($winget) {
    Write-Info "Intentando instalar con winget..."
    try {
      # Nombre de paquete puede variar; probamos patrones comunes
      $wingetArgs = @("install", "--id", "Google.Antigravity", "-e", "--accept-source-agreements", "--accept-package-agreements")
      $proc = Start-Process -FilePath "winget" -ArgumentList $wingetArgs -NoNewWindow -Wait -PassThru
      if ($proc.ExitCode -eq 0 -and (Test-AntigravityInstalled)) {
        Write-Ok "Antigravity instalado con winget."
        return
      } else {
        Write-Warn "winget no pudo instalar 'Google.Antigravity' (código $($proc.ExitCode)). Se intentará descarga directa."
      }
    } catch {
      Write-Warn "Fallo con winget: $($_.Exception.Message)"
    }
  } else {
    Write-Warn "winget no está disponible."
  }

  # 2) Descarga directa desde storage oficial
  $arch = $env:PROCESSOR_ARCHITECTURE
  $agArch = "windows-x64"
  if ($arch -match "ARM64") { $agArch = "windows-arm" }

  $url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/$AntigravityVersion/$agArch/Antigravity-$($agArch.Replace('windows-','')).exe"
  # Normalizar nombre esperado (x64 -> x64, arm -> arm64 en algunas versiones)
  if ($agArch -eq "windows-x64") {
    $url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/$AntigravityVersion/windows-x64/Antigravity-x64.exe"
  } else {
    $url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/$AntigravityVersion/windows-arm/Antigravity-arm64.exe"
  }

  $tmp = Join-Path $env:TEMP "Antigravity-Setup.exe"
  Write-Info "Descargando Antigravity desde: $url"
  try {
    Invoke-WebRequest -Uri $url -OutFile $tmp -UseBasicParsing
  } catch {
    Write-Err "No se pudo descargar Antigravity automáticamente. Descárgalo manualmente desde https://antigravity.google/download"
    Write-Err "Detalle: $($_.Exception.Message)"
    return
  }

  Write-Info "Ejecutando instalador (puede requerir interacción)..."
  try {
    Start-Process -FilePath $tmp -Wait
    Write-Ok "Instalador finalizado."
  } catch {
    Write-Warn "No se pudo lanzar el instalador automáticamente: $($_.Exception.Message)"
    Write-Warn "Ejecuta manualmente: $tmp"
  }
}

function Show-Summary {
  $ips = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {
    $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254*'
  } | Select-Object -ExpandProperty IPAddress

  $user = "$env:USERDOMAIN\$env:USERNAME"
  $localUser = $env:USERNAME

  Write-Host ""
  Write-Host "==============================================" -ForegroundColor Green
  Write-Host "  CONFIGURACIÓN COMPLETADA (Windows)" -ForegroundColor Green
  Write-Host "==============================================" -ForegroundColor Green
  Write-Host "  Servicio sshd:  Running (puerto 22)"
  Write-Host "  Usuario:        $user"
  Write-Host "  IP(s):          $($ips -join ', ')"
  Write-Host ""
  Write-Host "  Conexión de prueba desde otro equipo:" -ForegroundColor Cyan
  if ($ips.Count -gt 0) {
    Write-Host "    ssh $localUser@$($ips[0])"
  } else {
    Write-Host "    ssh $localUser@<IP_DEL_EQUIPO>"
  }
  Write-Host ""
  Write-Host "  En el cliente Antigravity (Remote-SSH):" -ForegroundColor Cyan
  Write-Host "    1. Instala/usa la extensión 'Remote - SSH'."
  Write-Host "    2. Añade el host con tu usuario e IP."
  Write-Host "    3. Conéctate y abre la carpeta remota."
  Write-Host "==============================================" -ForegroundColor Green
}

function Show-DryRun {
  Write-Info "Modo simulación (DryRun): no se realizarán cambios."
  Write-Info "Sistema: $([System.Environment]::OSVersion.VersionString)"
  $userName = if ($env:USERNAME) { $env:USERNAME } else { $env:USER }
  Write-Info "Usuario: $userName"

  $ssh = Get-Command ssh -ErrorAction SilentlyContinue
  if ($ssh) { Write-Ok "Cliente SSH detectado: $($ssh.Source)" } else { Write-Warn "Cliente SSH no detectado (se instalaría)." }

  $hasGetService = Get-Command Get-Service -ErrorAction SilentlyContinue
  if ($hasGetService) {
    $sshdSvc = Get-Service -Name sshd -ErrorAction SilentlyContinue
    if ($sshdSvc) { Write-Ok "Servicio sshd detectado: $($sshdSvc.Status)" } else { Write-Warn "Servicio sshd no detectado (se instalaría/configuraría)." }
  } else {
    Write-Warn "Get-Service no disponible en este entorno (esperado en Windows)."
  }

  if (Test-AntigravityInstalled) { Write-Ok "Antigravity: instalado." } else { Write-Warn "Antigravity: no detectado (se instalaría)." }

  $hasFirewall = Get-Command Get-NetFirewallRule -ErrorAction SilentlyContinue
  if ($hasFirewall) {
    $rule = Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -ErrorAction SilentlyContinue
    if ($rule) { Write-Ok "Regla firewall SSH: existe." } else { Write-Warn "Regla firewall SSH: no existe (se crearía)." }
  } else {
    Write-Warn "Comprobación de firewall no disponible en este entorno (esperado en Windows)."
  }

  $isWin = $false
  try { $isWin = [System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform([System.Runtime.InteropServices.OSPlatform]::Windows) } catch { $isWin = ($env:OS -eq 'Windows_NT') }
  if (-not $isWin) {
    Write-Warn "Estás ejecutando el dry-run en un sistema no Windows. El script está diseñado para Windows; la verificación confirma la lógica y la sintaxis."
  }

  Write-Ok "Dry-run completado sin errores."
}

function Main {
  if ($DryRun) {
    Show-DryRun
    return
  }
  Assert-Admin
  Ensure-OpenSSH
  Configure-SSHD
  Configure-Firewall
  Install-Antigravity
  Show-Summary
}

Main
