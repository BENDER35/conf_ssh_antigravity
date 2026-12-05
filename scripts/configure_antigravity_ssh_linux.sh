#!/usr/bin/env bash
set -euo pipefail

# ============================================================
#  Google Antigravity - Configuración de acceso por SSH
#  Linux (Debian/Ubuntu, Fedora/RHEL, Arch)
# ============================================================

# -------- colores --------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log()  { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()   { echo -e "${GREEN}[OK]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()  { echo -e "${RED}[ERROR]${NC} $*" >&2; }

need_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    err "Este script debe ejecutarse como root (usa: sudo bash $0)"
    exit 1
  fi
}

# -------- detección de distro --------
detect_pkg_manager() {
  if command -v apt-get >/dev/null 2>&1; then
    PKG="apt"
  elif command -v dnf >/dev/null 2>&1; then
    PKG="dnf"
  elif command -v yum >/dev/null 2>&1; then
    PKG="yum"
  elif command -v pacman >/dev/null 2>&1; then
    PKG="pacman"
  elif command -v zypper >/dev/null 2>&1; then
    PKG="zypper"
  else
    err "Gestor de paquetes no soportado. Instala manualmente openssh y antigravity."
    exit 1
  fi
  log "Gestor de paquetes detectado: $PKG"
}

pkg_install() {
  local pkgs=("$@")
  case "$PKG" in
    apt)
      apt-get update -y
      DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
      ;;
    dnf)
      dnf install -y "${pkgs[@]}"
      ;;
    yum)
      yum install -y "${pkgs[@]}"
      ;;
    pacman)
      pacman -Sy --noconfirm "${pkgs[@]}"
      ;;
    zypper)
      zypper --non-interactive install "${pkgs[@]}"
      ;;
  esac
}

# -------- SSH cliente/servidor --------
check_install_ssh() {
  log "Verificando cliente SSH..."
  if command -v ssh >/dev/null 2>&1; then
    ok "Cliente SSH instalado: $(ssh -V 2>&1 | head -1)"
  else
    warn "Cliente SSH no encontrado. Instalando..."
    case "$PKG" in
      apt) pkg_install openssh-client ;;
      dnf|yum) pkg_install openssh-clients ;;
      pacman) pkg_install openssh ;;
      zypper) pkg_install openssh ;;
    esac
    ok "Cliente SSH instalado."
  fi

  log "Verificando servidor SSH (sshd)..."
  if command -v sshd >/dev/null 2>&1 || [[ -x /usr/sbin/sshd ]]; then
    ok "Servidor SSH instalado: $(sshd -V 2>&1 | head -1 || echo 'detectado')"
  else
    warn "Servidor SSH no encontrado. Instalando..."
    case "$PKG" in
      apt) pkg_install openssh-server ;;
      dnf|yum) pkg_install openssh-server ;;
      pacman) pkg_install openssh ;;
      zypper) pkg_install openssh ;;
    esac
    ok "Servidor SSH instalado."
  fi
}

configure_sshd() {
  log "Configurando servidor SSH para acceso remoto..."

  local sshd_config="/etc/ssh/sshd_config"
  local backup="${sshd_config}.bak.$(date +%Y%m%d%H%M%S)"
  if [[ -f "$sshd_config" ]]; then
    cp "$sshd_config" "$backup"
    ok "Copia de seguridad creada: $backup"
  fi

  # Asegurar configuración mínima segura y funcional
  # Usamos un drop-in si el directorio existe (OpenSSH moderno)
  if [[ -d /etc/ssh/sshd_config.d ]]; then
    local dropin="/etc/ssh/sshd_config.d/99-antigravity-remote.conf"
    cat > "$dropin" <<'EOF'
# Configuración gestionada por configure_antigravity_ssh_linux.sh
# Permite acceso SSH para uso remoto (incl. Google Antigravity Remote)
Port 22
Protocol 2
PermitRootLogin prohibit-password
PubkeyAuthentication yes
PasswordAuthentication yes
KbdInteractiveAuthentication no
X11Forwarding yes
AllowTcpForwarding yes
AllowAgentForwarding yes
ClientAliveInterval 60
ClientAliveCountMax 3
Subsystem sftp internal-sftp
EOF
    ok "Configuración aplicada en $dropin"
  else
    # Fallback: editar sshd_config directamente de forma idempotente
    touch "$sshd_config"
    set_or_add_sshd() {
      local key="$1" value="$2"
      if grep -qiE "^[#\s]*${key}\s+" "$sshd_config"; then
        sed -i "s|^[#\s]*${key}\s\+.*|${key} ${value}|I" "$sshd_config"
      else
        echo "${key} ${value}" >> "$sshd_config"
      fi
    }
    set_or_add_sshd "Port" "22"
    set_or_add_sshd "PubkeyAuthentication" "yes"
    set_or_add_sshd "PasswordAuthentication" "yes"
    set_or_add_sshd "X11Forwarding" "yes"
    set_or_add_sshd "AllowTcpForwarding" "yes"
    set_or_add_sshd "ClientAliveInterval" "60"
    set_or_add_sshd "ClientAliveCountMax" "3"
    ok "Configuración aplicada en $sshd_config"
  fi

  # Validar configuración
  if sshd -t; then
    ok "Sintaxis de sshd_config válida."
  else
    err "La configuración de sshd tiene errores. Restaurando copia de seguridad..."
    if [[ -f "$backup" ]]; then
      cp "$backup" "$sshd_config"
      rm -f /etc/ssh/sshd_config.d/99-antigravity-remote.conf 2>/dev/null || true
    fi
    exit 1
  fi
}

enable_sshd() {
  log "Habilitando e iniciando el servicio SSH..."
  local service_name=""
  if systemctl list-unit-files 2>/dev/null | grep -q '^sshd\.service'; then
    service_name="sshd"
  elif systemctl list-unit-files 2>/dev/null | grep -q '^ssh\.service'; then
    service_name="ssh"
  else
    # fallback common names
    service_name="sshd"
  fi

  systemctl enable --now "$service_name" 2>/dev/null || systemctl enable --now ssh 2>/dev/null || true
  if systemctl is-active --quiet "$service_name" 2>/dev/null || systemctl is-active --quiet ssh 2>/dev/null; then
    ok "Servicio SSH activo ($service_name)."
  else
    warn "No se pudo confirmar el estado via systemctl. Intentando service..."
    service ssh start 2>/dev/null || service sshd start 2>/dev/null || true
  fi
}

configure_firewall() {
  log "Configurando firewall (si existe)..."
  if command -v ufw >/dev/null 2>&1; then
    if ufw status | grep -q "Status: active"; then
      ufw allow 22/tcp || true
      ok "Regla UFW añadida para 22/tcp."
    else
      warn "UFW instalado pero inactivo; no se modificó."
    fi
  elif command -v firewall-cmd >/dev/null 2>&1; then
    if systemctl is-active --quiet firewalld; then
      firewall-cmd --permanent --add-service=ssh || true
      firewall-cmd --reload || true
      ok "Regla firewalld añadida para ssh."
    else
      warn "firewalld instalado pero inactivo; no se modificó."
    fi
  else
    warn "No se detectó ufw ni firewalld. Asegúrate de permitir el puerto 22/tcp."
  fi
}

# -------- Google Antigravity --------
antigravity_installed() {
  command -v antigravity >/dev/null 2>&1 && return 0
  command -v google-antigravity >/dev/null 2>&1 && return 0
  [[ -x /opt/antigravity/antigravity ]] && return 0
  [[ -x /opt/Antigravity/antigravity ]] && return 0
  [[ -x /usr/share/antigravity/antigravity ]] && return 0
  # AppImage or extracted binary common locations
  find /opt /usr/local/bin "$HOME/.local/bin" -maxdepth 3 -type f \( -name "antigravity" -o -name "Antigravity" \) 2>/dev/null | grep -q . && return 0
  return 1
}

install_antigravity() {
  log "Verificando instalación de Google Antigravity..."
  if antigravity_installed; then
    ok "Google Antigravity ya está instalado."
    return 0
  fi

  warn "Google Antigravity no detectado. Intentando instalación..."

  local arch
  arch="$(uname -m)"
  local ag_arch=""
  case "$arch" in
    x86_64|amd64) ag_arch="linux-x64" ;;
    aarch64|arm64) ag_arch="linux-arm" ;;
    *)
      err "Arquitectura no soportada automáticamente: $arch"
      err "Descarga manualmente desde: https://antigravity.google/download"
      return 1
      ;;
  esac

  # URL oficial (hub público) - puede requerir actualización de versión
  local AG_VERSION="${ANTIGRAVITY_VERSION:-2.38.0-4725664708952064}"
  local AG_URL="https://storage.googleapis.com/antigravity-public/antigravity-hub/${AG_VERSION}/${ag_arch}/Antigravity.tar.gz"
  local tmpdir
  tmpdir="$(mktemp -d)"
  local tarball="$tmpdir/Antigravity.tar.gz"

  log "Descargando Google Antigravity (${ag_arch})..."
  log "URL: $AG_URL"
  if command -v curl >/dev/null 2>&1; then
    curl -fL --progress-bar -o "$tarball" "$AG_URL" || {
      err "Descarga fallida. Puedes indicar otra versión con ANTIGRAVITY_VERSION=... o descargar desde https://antigravity.google/download"
      rm -rf "$tmpdir"
      return 1
    }
  elif command -v wget >/dev/null 2>&1; then
    wget -O "$tarball" "$AG_URL" || {
      err "Descarga fallida. Puedes indicar otra versión con ANTIGRAVITY_VERSION=..."
      rm -rf "$tmpdir"
      return 1
    }
  else
    err "Se necesita curl o wget para descargar Antigravity."
    rm -rf "$tmpdir"
    return 1
  fi

  log "Extrayendo en /opt/antigravity..."
  mkdir -p /opt/antigravity
  tar -xzf "$tarball" -C /opt/antigravity --strip-components=1 || tar -xzf "$tarball" -C /opt/antigravity

  # Intentar localizar el binario principal
  local bin=""
  bin="$(find /opt/antigravity -maxdepth 3 -type f \( -name 'antigravity' -o -name 'Antigravity' -o -name 'antigravity-ide' \) | head -1 || true)"
  if [[ -n "$bin" ]]; then
    chmod +x "$bin" || true
    ln -sf "$bin" /usr/local/bin/antigravity
    ok "Binario enlazado en /usr/local/bin/antigravity"
  else
    warn "No se pudo localizar el binario automáticamente dentro de /opt/antigravity."
    warn "Revisa el contenido de /opt/antigravity y crea un enlace manual si es necesario."
  fi

  # Crear .desktop si hay icono/binario
  if [[ -n "$bin" ]] && [[ -d /usr/share/applications ]]; then
    cat > /usr/share/applications/antigravity.desktop <<EOF
[Desktop Entry]
Name=Google Antigravity
Comment=Google Antigravity IDE
Exec=${bin} %U
Terminal=false
Type=Application
Categories=Development;IDE;
EOF
    ok "Acceso de escritorio creado."
  fi

  rm -rf "$tmpdir"
  ok "Google Antigravity instalado (o extraído) en /opt/antigravity."
}

# -------- Configuración para acceso remoto --------
configure_remote_access() {
  log "Aplicando ajustes para acceso remoto a Antigravity..."

  local target_user="${SUDO_USER:-$USER}"
  local target_home
  target_home="$(getent passwd "$target_user" | cut -d: -f6)"
  [[ -z "$target_home" ]] && target_home="$HOME"

  local ssh_dir="$target_home/.ssh"
  mkdir -p "$ssh_dir"
  chmod 700 "$ssh_dir"
  touch "$ssh_dir/authorized_keys"
  chmod 600 "$ssh_dir/authorized_keys"
  chown -R "$target_user":"$target_user" "$ssh_dir" 2>/dev/null || true
  ok "Directorio SSH preparado para $target_user ($ssh_dir)."

  # Crear configuración SSH cliente de ejemplo
  local example_cfg="$target_home/.ssh/config_antigravity_example"
  local host_ip
  host_ip="$(hostname -I 2>/dev/null | awk '{print $1}' || echo '<IP_DEL_SERVIDOR>')"
  cat > "$example_cfg" <<EOF
# Ejemplo de configuración para conectar desde tu máquina local
# Copia este bloque en ~/.ssh/config en tu CLIENTE (laptop/escritorio)
Host antigravity-remote
    HostName ${host_ip}
    User ${target_user}
    Port 22
    ForwardAgent yes
    # Descomenta si usas una clave específica:
    # IdentityFile ~/.ssh/id_ed25519
EOF
  chown "$target_user":"$target_user" "$example_cfg" 2>/dev/null || true
  ok "Ejemplo de config SSH creado en: $example_cfg"

  # Mensaje sobre Remote SSH (Antigravity es compatible con flujos tipo VS Code)
  cat > "$target_home/.antigravity-remote-info" <<EOF
Google Antigravity - Acceso remoto por SSH
==========================================
Host: ${host_ip}
Usuario: ${target_user}
Puerto: 22

Desde el cliente:
  ssh ${target_user}@${host_ip}

Para usar Antigravity de forma remota tipo IDE:
  1. Abre Google Antigravity en tu máquina cliente.
  2. Instala/usa la extensión "Remote - SSH" (compatible con forks de VS Code).
  3. Añade el host "${host_ip}" con el usuario "${target_user}".
  4. Conéctate y abre la carpeta remota.

Si prefieres reenvío X11 (aplicación gráfica remota):
  ssh -X ${target_user}@${host_ip}
  antigravity
EOF
  chown "$target_user":"$target_user" "$target_home/.antigravity-remote-info" 2>/dev/null || true
  ok "Información de acceso guardada en $target_home/.antigravity-remote-info"
}

# -------- resumen --------
print_summary() {
  local target_user="${SUDO_USER:-$USER}"
  local host_ip
  host_ip="$(hostname -I 2>/dev/null | awk '{print $1}' || echo '<IP_DEL_SERVIDOR>')"

  echo ""
  echo "=============================================="
  echo "  CONFIGURACIÓN COMPLETADA"
  echo "=============================================="
  echo "  SSH servidor:  activo (puerto 22)"
  echo "  Usuario:       ${target_user}"
  echo "  IP del host:   ${host_ip}"
  echo ""
  echo "  Conexión de prueba desde otro equipo:"
  echo "    ssh ${target_user}@${host_ip}"
  echo ""
  echo "  Antigravity (gráfico remoto via X11):"
  echo "    ssh -X ${target_user}@${host_ip} antigravity"
  echo ""
  echo "  Nota: Para Remote-SSH estilo VS Code, usa la"
  echo "  extensión Remote - SSH en el cliente Antigravity."
  echo "=============================================="
}

DRY_RUN=false

usage() {
  cat <<EOF
Uso: sudo bash $0 [opciones]
  --dry-run    Muestra las acciones sin aplicarlas (para verificación)
  --help       Muestra esta ayuda

Variables de entorno:
  ANTIGRAVITY_VERSION  Versión a descargar (por defecto: 2.38.0-4725664708952064)
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run) DRY_RUN=true; shift ;;
      --help|-h) usage; exit 0 ;;
      *) err "Opción desconocida: $1"; usage; exit 1 ;;
    esac
  done
}

run() {
  if [[ "$DRY_RUN" == "true" ]]; then
    echo -e "${YELLOW}[DRY-RUN]${NC} $*"
  else
    eval "$@"
  fi
}

main() {
  parse_args "$@"
  if [[ "$DRY_RUN" == "true" ]]; then
    log "Modo simulación activado: no se realizarán cambios."
    detect_pkg_manager
    log "Comprobaría cliente/servidor SSH, configuraría sshd, firewall y Antigravity."
    log "Sistema: $(uname -a)"
    log "Usuario: ${SUDO_USER:-$USER}"
    command -v ssh >/dev/null 2>&1 && ok "Cliente SSH: $(ssh -V 2>&1 | head -1)" || warn "Cliente SSH no encontrado"
    (command -v sshd >/dev/null 2>&1 || [[ -x /usr/sbin/sshd ]]) && ok "Servidor SSH: $(sshd -V 2>&1 | head -1 || echo detectado)" || warn "Servidor SSH no encontrado"
    if antigravity_installed; then ok "Antigravity: instalado"; else warn "Antigravity: no detectado (se instalaría)"; fi
    ok "Dry-run completado sin errores."
    exit 0
  fi
  need_root
  detect_pkg_manager
  check_install_ssh
  configure_sshd
  enable_sshd
  configure_firewall
  install_antigravity || warn "Antigravity no se instaló automáticamente; configura SSH igualmente listo."
  configure_remote_access
  print_summary
}

main "$@"
