# Guía didáctica: SSH + Google Antigravity

Esta guía explica, paso a paso, qué es SSH, por qué sirve para trabajar con Google Antigravity en remoto y cómo usar los scripts de este repositorio.

---

## 1) Español (Castellano)

### ¿Qué es SSH?
SSH (Secure Shell) es un protocolo que permite conectarte de forma segura a otro ordenador por la red. La conexión va cifrada: lo que envías (comandos, contraseñas, archivos) no viaja en texto claro.

### ¿Qué es Google Antigravity?
Google Antigravity es un IDE agéntico (un entorno de desarrollo con asistencia de IA). Para trabajar sobre una máquina remota (por ejemplo, un servidor potente o un equipo en tu oficina) se usa acceso por SSH.

### ¿Qué hace el script?
1. Comprueba si Antigravity está instalado.
2. Comprueba si el cliente y el servidor SSH están instalados.
3. Instala lo que falta.
4. Activa el servicio `sshd` y abre el puerto 22 en el firewall.
5. Deja preparada la carpeta `~/.ssh` y un ejemplo de configuración.

### Paso a paso (Linux)
1. Abre una terminal en el equipo que quieres controlar remotamente.
2. Ejecuta la simulación:
   ```bash
   bash scripts/configure_antigravity_ssh_linux.sh --dry-run
   ```
3. Aplica los cambios:
   ```bash
   sudo bash scripts/configure_antigravity_ssh_linux.sh
   ```
4. Anota la IP que muestra el script.
5. Desde tu equipo cliente, conéctate:
   ```bash
   ssh tu_usuario@IP_DEL_SERVIDOR
   ```
6. En Antigravity (cliente): usa "Remote - SSH" y conecta al mismo host.

### Paso a paso (Windows)
1. Abre PowerShell como Administrador.
2. Simulación:
   ```powershell
   .\scripts\configure_antigravity_ssh_windows.ps1 -DryRun
   ```
3. Aplicar:
   ```powershell
   .\scripts\configure_antigravity_ssh_windows.ps1
   ```
4. Conéctate desde el cliente con `ssh usuario@IP`.

### Buenas prácticas
- Usa claves SSH (`ssh-keygen` + `ssh-copy-id`).
- No expongas el puerto 22 a Internet sin protección adicional.
- Desactiva la contraseña cuando ya uses claves.

---

## 2) English

### What is SSH?
SSH (Secure Shell) is a protocol that lets you securely connect to another computer over a network. The connection is encrypted, so commands and data are not sent in plain text.

### What is Google Antigravity?
Google Antigravity is an agentic IDE. To work on a remote machine (a server or another workstation), you connect over SSH.

### What the script does
1. Checks whether Antigravity is installed.
2. Checks whether SSH client and server are installed.
3. Installs missing components.
4. Enables the `sshd` service and opens port 22 in the firewall.
5. Prepares `~/.ssh` and a sample client config.

### Step by step (Linux)
1. Open a terminal on the machine you want to access remotely.
2. Dry run:
   ```bash
   bash scripts/configure_antigravity_ssh_linux.sh --dry-run
   ```
3. Apply:
   ```bash
   sudo bash scripts/configure_antigravity_ssh_linux.sh
   ```
4. Note the IP printed by the script.
5. From your client:
   ```bash
   ssh your_user@SERVER_IP
   ```
6. In Antigravity (client): use "Remote - SSH" and connect to the same host.

### Step by step (Windows)
1. Open PowerShell as Administrator.
2. Dry run:
   ```powershell
   .\scripts\configure_antigravity_ssh_windows.ps1 -DryRun
   ```
3. Apply:
   ```powershell
   .\scripts\configure_antigravity_ssh_windows.ps1
   ```

### Good practices
- Prefer SSH keys over passwords.
- Restrict port 22 access with a firewall.
- Disable password auth once keys work.

---

## 3) Bable / Asturianu

### ¿Qué ye SSH?
SSH (Secure Shell) ye un protocolu que te permite conectate de mou seguru a otru ordenador pela rede. La conexón va cifrada, asina que los comandos y los datos nun viaxen en testu claro.

### ¿Qué ye Google Antigravity?
Google Antigravity ye un IDE agénticu. Pa trabayar nuna máquina remota úsase accesu per SSH.

### Qué fai'l script
1. Comprueba si Antigravity ta instaláu.
2. Comprueba si tán instalaos el veceru y el sirvidor SSH.
3. Instala lo que falte.
4. Activa'l serviciu `sshd` y abre'l puertu 22 nel firewall.
5. Prepara `~/.ssh` y una configuración d'exemplu.

### Pasu a pasu (Linux)
1. Abri una terminal nel equipu remotu.
2. Simulación:
   ```bash
   bash scripts/configure_antigravity_ssh_linux.sh --dry-run
   ```
3. Aplicar:
   ```bash
   sudo bash scripts/configure_antigravity_ssh_linux.sh
   ```
4. Conéctate dende'l veceru:
   ```bash
   ssh usuariu@IP_DEL_SIRVIDOR
   ```

### Bones práutiques
- Usa claves SSH.
- Nun dexes el puertu 22 abiertu a tol mundu.
- Desactiva la contraseña cuando yá uses claves.

---

## 4) Català

### Què és SSH?
SSH (Secure Shell) és un protocol que permet connectar-se de manera segura a un altre ordinador a través de la xarxa. La connexió va xifrada.

### Què és Google Antigravity?
Google Antigravity és un IDE agèntic. Per treballar en una màquina remota s'utilitza accés per SSH.

### Què fa l'script?
1. Comprova si Antigravity està instal·lat.
2. Comprova si el client i el servidor SSH estan instal·lats.
3. Instal·la el que falti.
4. Activa el servei `sshd` i obre el port 22 al tallafoc.
5. Prepara `~/.ssh` i una configuració d'exemple.

### Pas a pas (Linux)
1. Obre un terminal a l'equip remot.
2. Simulació:
   ```bash
   bash scripts/configure_antigravity_ssh_linux.sh --dry-run
   ```
3. Aplica:
   ```bash
   sudo bash scripts/configure_antigravity_ssh_linux.sh
   ```
4. Connecta't des del client:
   ```bash
   ssh usuari@IP_DEL_SERVIDOR
   ```

### Bones pràctiques
- Fes servir claus SSH.
- Restringeix el port 22 amb el tallafoc.
- Desactiva l'accés per contrasenya quan tinguis claus.

---

## 5) Valencià

### Què és SSH?
SSH (Secure Shell) és un protocol que permet connectar-se de manera segura a un altre ordinador per la xarxa. La connexió va xifrada.

### Què és Google Antigravity?
Google Antigravity és un IDE agèntic. Per a treballar en una màquina remota s'utilitza accés per SSH.

### Què fa l'script?
1. Comprova si Antigravity està instal·lat.
2. Comprova si el client i el servidor SSH estan instal·lats.
3. Instal·la el que falte.
4. Activa el servici `sshd` i obri el port 22 en el tallafoc.
5. Prepara `~/.ssh` i una configuració d'exemple.

### Pas a pas (Linux)
1. Obri un terminal en l'equip remot.
2. Simulació:
   ```bash
   bash scripts/configure_antigravity_ssh_linux.sh --dry-run
   ```
3. Aplica:
   ```bash
   sudo bash scripts/configure_antigravity_ssh_linux.sh
   ```
4. Connecta't des del client:
   ```bash
   ssh usuari@IP_DEL_SERVIDOR
   ```

### Bones pràctiques
- Utilitza claus SSH.
- No exposes el port 22 a Internet sense protecció.
- Desactiva la contrasenya quan ja uses claus.

---

## 6) Euskara

### Zer da SSH?
SSH (Secure Shell) sare bidez beste ordenagailu batera modu seguruan konektatzeko protokoloa da. Konexioa zifratuta doa.

### Zer da Google Antigravity?
Google Antigravity IDE agentikoa da. Urruneko makina batean lan egiteko SSH sarbidea erabiltzen da.

### Zer egiten du scriptak?
1. Antigravity instalatuta dagoen egiaztatzen du.
2. SSH bezeroa eta zerbitzaria instalatuta dauden egiaztatzen ditu.
3. Falta dena instalatzen du.
4. `sshd` zerbitzua aktibatzen du eta 22 ataka irekitzen du suebakian.
5. `~/.ssh` prestatzen du eta adibidezko konfigurazioa sortzen du.

### Pausoz pauso (Linux)
1. Ireki terminala urruneko ekipoan.
2. Simulazioa:
   ```bash
   bash scripts/configure_antigravity_ssh_linux.sh --dry-run
   ```
3. Aplikatu:
   ```bash
   sudo bash scripts/configure_antigravity_ssh_linux.sh
   ```
4. Konektatu bezerotik:
   ```bash
   ssh erabiltzailea@ZERBITZARI_IP
   ```

### Praktika onak
- Erabili SSH gakoak.
- Ez utzi 22 ataka denentzat irekita.
- Desgaitu pasahitza gakoak funtzionatzean.

---

## 7) Andalûh (Andaluz)

### ¿Qué êh SSH?
SSH (Secure Shell) ê un protôcolô pa conêttarte de forma segura a otro ordenadô por la rêh. La conêçión ba çifrá, aî que ná biaha en têtto claro.

### ¿Qué êh Google Antigravity?
Google Antigravity ê un IDE agéntico. Pa trabahâ en una máquina remota se usa aççêso por SSH.

### ¿Qué haçe er çcrî?
1. Comprueba çi Antigravity êttá inttaláo.
2. Comprueba çi el cliente y er serbidô SSH êttán inttaláô.
3. Inttala lo que falte.
4. Âttiba er serbiçio `sshd` y abre er puerto 22 en er cortafuego.
5. Deha prepará la carpeta `~/.ssh` y una configuraçión de ehempplo.

### Paço a paço (Linux)
1. Abre una termynâ en er ekipo remoto.
2. Simulaçión:
   ```bash
   bash scripts/configure_antigravity_ssh_linux.sh --dry-run
   ```
3. Aplica:
   ```bash
   sudo bash scripts/configure_antigravity_ssh_linux.sh
   ```
4. Conêttate dêdde er cliente:
   ```bash
   ssh tu_usuario@IP_DER_SERBIDÔ
   ```

### Buenâ prátticâ
- Usa clabê SSH.
- No dehê er puerto 22 abierto a tó er mundo.
- Quita la contraseña cuando ya tirê con clabê.
