# conf_ssh_antigravity

Scripts para configurar **Google Antigravity** con acceso remoto por **SSH** en Linux y Windows.

> Este repositorio incluye una guía didáctica multilingüe en `docs/GUIA_DIDACTICA.md` (español, English, bable/asturianu, català, valencià, euskara, andaluz).

## ¿Qué hace?

- Verifica si **Google Antigravity** está instalado (y ofrece instalación/descarga asistida).
- Verifica si el **cliente SSH** y el **servidor SSH** están instalados (y los instala si faltan).
- Configura el servidor SSH (`sshd`) para permitir acceso remoto seguro.
- Abre el puerto 22 en el firewall cuando aplica (UFW/firewalld/Windows Firewall).
- Deja listo el equipo para conectarse desde un cliente Antigravity usando Remote-SSH.

## Estructura

```
.
├── README.md
├── docs/
│   └── GUIA_DIDACTICA.md
├── scripts/
│   ├── configure_antigravity_ssh_linux.sh
│   └── configure_antigravity_ssh_windows.ps1
└── .github/workflows/
    └── mirror-to-gitlab.yml
```

## Requisitos

### Linux
- Una distro con `apt`, `dnf`, `yum`, `pacman` o `zypper`.
- Permisos de administrador (`sudo`).
- Conexión a internet (para instalar paquetes/descargar Antigravity si falta).

### Windows
- Windows 10/11.
- PowerShell ejecutado como **Administrador**.
- Conexión a internet.

## Uso

### Linux

```bash
# 1) Verificación (simulación, no hace cambios)
bash scripts/configure_antigravity_ssh_linux.sh --dry-run

# 2) Aplicar configuración real
sudo bash scripts/configure_antigravity_ssh_linux.sh
```

Variables opcionales:

```bash
# Especificar una versión concreta de Antigravity
sudo ANTIGRAVITY_VERSION="2.38.0-4725664708952064" bash scripts/configure_antigravity_ssh_linux.sh
```

### Windows (PowerShell como Administrador)

```powershell
# 1) Verificación (simulación, no hace cambios)
.\scripts\configure_antigravity_ssh_windows.ps1 -DryRun

# 2) Aplicar configuración real
.\scripts\configure_antigravity_ssh_windows.ps1
```

Parámetros opcionales:

```powershell
# Omitir instalación de Antigravity
.\scripts\configure_antigravity_ssh_windows.ps1 -SkipAntigravityInstall

# Indicar versión
.\scripts\configure_antigravity_ssh_windows.ps1 -AntigravityVersion "2.38.0-4725664708952064"
```

## Conectarse por SSH

Desde el equipo cliente:

```bash
ssh <usuario>@<IP_DEL_SERVIDOR>
```

### Usar Antigravity en modo remoto (estilo Remote-SSH)

1. Abre **Google Antigravity** en tu máquina cliente.
2. Usa la extensión/función **Remote - SSH** (compatible con el ecosistema de extensiones tipo VS Code).
3. Añade un host nuevo:
   - Host: `<IP_DEL_SERVIDOR>`
   - User: `<usuario>`
   - Port: `22`
4. Conéctate y abre la carpeta de trabajo en el servidor.

### (Opcional) Reenvío X11 en Linux

```bash
ssh -X <usuario>@<IP_DEL_SERVIDOR> antigravity
```

> Nota: X11 forwarding depende de tener entorno gráfico en el servidor y configuración X11 adecuada.

## Verificación rápida

### Linux
```bash
# Estado del servicio
systemctl status ssh --no-pager || systemctl status sshd --no-pager

# Prueba local
ssh localhost
```

### Windows
```powershell
Get-Service sshd
ssh localhost
```

## Seguridad (recomendaciones)

- Prefiere autenticación por **clave pública** frente a contraseña.
- Desactiva `PasswordAuthentication` cuando ya tengas claves funcionando.
- Limita el acceso por firewall a IPs de confianza.
- Cambia el puerto 22 solo si tu política lo requiere (y actualiza firewall/cliente).

## Notas sobre "Google Antigravity"

Google Antigravity es el IDE agéntico de Google. Las URLs de descarga pueden cambiar con nuevas versiones. Si la descarga automática falla, descarga manualmente desde:

- https://antigravity.google/download

Y vuelve a ejecutar el script (detectará la instalación).

## Espejo (mirror) GitHub ↔ GitLab

Espejo bidireccional configurado:

- **Primario (automático)**: `.github/workflows/mirror-to-gitlab.yml`
  - Se ejecuta en `push`, manualmente (`workflow_dispatch`) y cada 30 min (`schedule`).
  - Sincroniza **GitHub → GitLab** y también **GitLab → GitHub** (trae ramas/tags de GitLab y las publica en GitHub).
- **Secundario (manual)**: `.gitlab-ci.yml`
  - Job manual para empujar desde GitLab a GitHub cuando se desee (útil si no hay minutos de CI, se lanza a mano).

### Secretos / variables necesarias

En GitHub (Settings → Secrets and variables → Actions):
- `GITLAB_MIRROR_URL`: URL HTTPS del repo en GitLab (ej. `https://gitlab.com/<grupo>/<repo>.git`)
- `GITLAB_MIRROR_TOKEN`: token de GitLab con permiso `write_repository`

En GitLab (Settings → CI/CD → Variables) — solo si usarás el job manual:
- `GH_MIRROR_URL`: URL HTTPS del repo en GitHub (ej. `https://github.com/<user>/<repo>.git`)
- `GH_MIRROR_TOKEN`: token de GitHub con permiso `repo` (o fine-grained con Contents: Read/Write)

El flujo de GitHub evita bucles y solo empuja cuando detecta diferencias (fast-forward).

## Licencia

MIT (puedes cambiarla según tus necesidades).


## Uso en Windows

- **WSL2 (recomendado):** `wsl --install`, después abre Ubuntu y ejecuta los scripts `.sh` como en Linux.
- **PowerShell nativo:** los scripts de espejo tienen versión `.ps1` en `scripts/`:

```powershell
$env:GITLAB_TOKEN = "tu-token-de-gitlab"
.\scripts\mirror-to-gitlab.ps1
$env:GH_TOKEN = "tu-token-de-github"
.\scripts\mirror-to-github.ps1
```

- Si el script principal solo existe en Bash, ejecútalo desde WSL o Git Bash.


## Uso en Android

- **Termux (recomendado):** instala Termux desde F-Droid y ejecuta `pkg update && pkg install git openssh`; después clona el repositorio con `git clone <url>`.
- **Scripts de espejo para Termux:** están en `scripts/` con el sufijo `.termux.sh`:

```bash
export GITLAB_TOKEN="tu-token-de-gitlab"
./scripts/mirror-to-gitlab.termux.sh
export GH_TOKEN="tu-token-de-github"
./scripts/mirror-to-github.termux.sh
```

- Los scripts `.sh` originales también funcionan en Termux. Si alguna herramienta requiere escritorio, usa `proot-distro install ubuntu`.


## Versión Windows (.NET)

El espejo también está implementado en C#/.NET 10 en `dotnet/MirrorNet`:

```powershell
cd dotnet\MirrorNet
dotnet publish -c Release -r win-x64 --self-contained false
$env:GITLAB_TOKEN = "tu-token-de-gitlab"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=gitlab
$env:GH_TOKEN = "tu-token-de-github"
.\bin\Release\net10.0\win-x64\publish\MirrorNet.exe --to=github
```

Los repositorios de destino ya vienen configurados en `mirror.json`; también puedes indicarlos con `--repo=owner/name.git`.

<!-- PLATAFORMAS:INICIO -->
## Plataformas: Windows · Android (APK) · Termux y espejo GitHub <-> GitLab

| Plataforma | Versión en este repo | Uso |
|---|---|---|
| Linux | Programa principal del repo (`ver README`) | Ejecuta el programa como indica el README principal |
| Windows | `windows/conf-ssh-antigravity.cmd` / `windows/conf-ssh-antigravity.ps1` | `powershell -ExecutionPolicy Bypass -File windows\conf-ssh-antigravity.ps1 --list` · `windows\conf-ssh-antigravity.cmd` |
| Android (APK) | `android/conf-ssh-antigravity.apk` (WebView + puente a Termux) | Instala el APK y pulsa «Ejecutar en Termux» (requiere Termux de F-Droid) |
| Termux | `termux/conf-ssh-antigravity.sh` | `bash termux/conf-ssh-antigravity.sh --install` · `bash termux/conf-ssh-antigravity.sh --list` · `bash termux/conf-ssh-antigravity.sh --run 1` |

- **Espejo bidireccional automático:** GitHub: https://github.com/BENDER35/conf_ssh_antigravity · GitLab: https://gitlab.com/BENDER_5000/conf_ssh_antigravity
- GitLab → GitHub: *push mirror* nativo de GitLab (Settings → Repository → Mirroring) + respaldo `mirror-pull-gitlab.yml`.
- GitHub → GitLab: workflow `mirror-to-gitlab.yml` + `scripts/mirror.sh --to gitlab` (sin `--force`; si diverge, avisa).
- Verificar sin escribir: `bash scripts/mirror.sh --to gitlab --verify` y `bash scripts/mirror.sh --to github --verify`.
- Detalle completo y comandos de compilación: [`PLATAFORMAS.md`](PLATAFORMAS.md).
<!-- PLATAFORMAS:FIN -->
