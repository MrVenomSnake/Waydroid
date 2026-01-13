cat > install_waydroid.sh <<'EOS'
#!/usr/bin/env bash
#=====================================================================
#   install_waydroid.sh
#   Instala Waydroid (Bullseye) siguiendo los pasos que indicaste.
#   Requiere sudo (se pedirá la contraseña una sola vez).
#=====================================================================

set -euo pipefail
IFS=$'\n\t'

#------ Funciones auxiliares -------------------------------------------------
log()    { echo -e "\e[32m[+] $*\e[0m"; }          # texto verde
warn()   { echo -e "\e[33m[!] $*\e[0m"; }          # texto amarillo
error()  { echo -e "\e[31m[-] $*\e[0m" >&2; }    # texto rojo

#------ Parámetros ------------------------------------------------------------
# Puedes sobrescribirlos al lanzar el script:
#   DISTRO=bookworm ./install_waydroid.sh
#   BUILD_CHANGELOG_URL=https://… ./install_waydroid.sh
DISTRO=${DISTRO:-$(source /etc/os-release && echo "$VERSION_CODENAME")}
[[ -z "$DISTRO" ]] && DISTRO="bullseye"   # fallback

# URL oficial del script “build_changelog”.  
# Si alguna vez deja de funcionar, sustitúyela por la tuya.
BUILD_CHANGELOG_URL=${BUILD_CHANGELOG_URL:-\
"https://raw.githubusercontent.com/MrC0de/waydroid-builder/master/build_changelog"}

GBINDER_REPO="https://github.com/waydroid/gbinder-python.git"
HOME_BUILD_DIR="${HOME}/build-packages"
BUILD_CHLOG_BIN="/usr/local/bin/build_changelog"

#------ Pre‑flight ------------------------------------------------------------
log "Comprobando que el script se ejecuta con privilegios sudo..."
# Pedimos la password una sola vez; después usamos `sudo` donde corresponde.
if ! sudo -v; then
    error "No se pudo obtener privilegios sudo. Abortando."
    exit 1
fi

#------ Paso 1 – actualización del sistema ------------------------------------
log "STEP 1 – actualizando repositorios y el sistema (apt update && apt full-upgrade)…"
sudo apt-get update -qq
sudo apt-get full-upgrade -y -qq

#------ Paso 2 – variable de distribución ------------------------------------
log "STEP 2 – usando la distribución: $DISTRO"
export distro="$DISTRO"

#------ Paso 3 – añadir clave GPG y repositorio Waydroid -----------------------
if [[ -f /usr/share/keyrings/waydroid.gpg ]]; then
    log "La clave GPG de Waydroid ya está instalada, se omite la descarga."
else
    log "STEP 3 – descargando la clave GPG de Waydroid..."
    sudo curl -fsSL https://repo.waydro.id/waydroid.gpg \
        -o /usr/share/keyrings/waydroid.gpg
fi

if grep -qx "deb \[signed-by=/usr/share/keyrings/waydroid.gpg\] https://repo.waydro.id/ ${distro} main" \
        /etc/apt/sources.list.d/waydroid.list 2>/dev/null; then
    log "El repositorio ya está presente en /etc/apt/sources.list.d/waydroid.list"
else
    log "Añadiendo el repositorio a sources.list.d…"
    echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] https://repo.waydro.id/ ${distro} main" | \
        sudo tee /etc/apt/sources.list.d/waydroid.list > /dev/null
fi

#------ Paso 4 – actualización del índice tras añadir el repo ---------------
log "STEP 4 – apt update tras añadir el repositorio Waydroid"
sudo apt-get update -qq

#------ Paso 5 – instalar dependencias de compilación -------------------------
log "STEP 5 – instalando dependencias de compilación"
sudo apt-get install -y -qq build-essential cdbs devscripts equivs fakeroot \
    git git-buildpackage git-lfs libgbinder-dev wget

#------ Paso 6 – descargar script build_changelog ----------------------------
log "STEP 6 – descargando el script build_changelog"
if [[ -f "$BUILD_CHLOG_BIN" ]]; then
    log "El script build_changelog ya existe en $BUILD_CHLOG_BIN"
else
    sudo wget -q --show-progress "$BUILD_CHANGELOG_URL" -O "$BUILD_CHLOG_BIN"
fi

#------ Paso 7 – hacerlo ejecutable -------------------------------------------
log "STEP 7 – estableciendo permisos de ejecución"
sudo chmod +x "$BUILD_CHLOG_BIN"

#------ Paso 8 – crear directorio de compilación -----------------------------
log "STEP 8 – creando directorio de trabajo en $HOME_BUILD_DIR"
mkdir -p "$HOME_BUILD_DIR"

#------ Paso 9 – entrar en el directorio de trabajo -------------------------
log "STEP 9 – cambiando al directorio $HOME_BUILD_DIR"
cd "$HOME_BUILD_DIR"

#------ Paso 10 – clonar el repositorio gbinder‑python -----------------------
if [[ -d "gbinder-python" ]]; then
    log "El repositorio gbinder-python ya está clonado, actualizando..."
    (cd gbinder-python && git pull --ff-only)
else
    log "Clonando gbinder‑python"
    git clone "$GBINDER_REPO"
fi

#------ Paso 11 – entrar en el árbol fuente -----------------------------------
log "STEP 11 – entrando en el árbol fuente"
cd gbinder-python

#------ Paso 12 – generar changelog con build_changelog ----------------------
log "STEP 12 – ejecutando build_changelog"
"$BUILD_CHLOG_BIN"

#------ Paso 13 – instalar dependencias de construcción (mk‑build‑deps) -----
log "STEP 13 – instalando dependencias de construcción con mk-build-deps"
sudo mk-build-deps -ir -t "apt -o Debug::pkgProblemResolver=yes -y --no-install-recommends"

#------ Paso 14 – compilar el paquete .deb (debuild) -----------------------
log "STEP 14 – compilando el paquete .deb con debuild"
# `debuild` se ejecuta como usuario normal (no sudo) – ya que el entorno es seguro.
# Optimizar compilación paralela para usar todos los núcleos
export DEB_BUILD_OPTIONS="parallel=$(nproc)"
debuild -b -uc -us

#------ Paso 15 – instalar los paquetes .deb generados -----------------------
log "STEP 15 – instalando los .deb resultantes"
# La expresión ../*.deb captura los paquetes creados en la capa superior.
sudo apt-get install -f -y -qq ../*.deb

#------ Paso 16 – instalar el paquete 'waydroid' ----------------------------
log "STEP 16 – instalando Waydroid desde el repositorio oficial"
sudo apt-get install -y -qq waydroid

#------ Paso 17 – volver al home del usuario ---------------------------------
log "STEP 17 – regresando a $HOME"
cd "$HOME"

#------ Paso 18 – (opcional) instalar Plasma‑Wayland -----------------------
read -rp $'\n¿Quieres instalar el entorno de escritorio plasma‑wayland (recomendado para Waydroid)? [S/n] ' resp
resp=${resp:-S}
if [[ "$resp" =~ ^[Ss]$ ]]; then
    log "Instalando plasma‑workspace‑wayland (puede tardar varios minutos)…"
    sudo apt-get install -y -qq plasma-workspace-wayland
else
    log "Se omitió la instalación de plasma‑wayland."
fi

#------ Paso 19 – inicializar Waydroid (solo la primera vez) ---------------
log "Inicializando la instalación interna de Waydroid (solo la 1ª vez)…"
# `waydroid init` crea la partición y descarga la imagen Android.
# Se ejecuta sin sudo (el binario se encarga de usar los privilegios necesarios).
if [[ ! -d "$HOME/.local/share/waydroid" && ! -d "/var/lib/waydroid" ]]; then
    waydroid init
else
    log "Waydroid ya parece inicializado, se salta `waydroid init`."
fi

#------ Paso 20 – habilitar y arrancar el service ---------------------------
log "Habilitando y arrancando el service systemd de Waydroid"
# Dependiendo de la versión, el service puede llamarse waydroid-container.service
if systemctl list-unit-files | grep -q '^waydroid-container\.service'; then
    sudo systemctl enable --now waydroid-container.service
else
    sudo systemctl enable --now waydroid.service
fi

#------ Mensaje final ---------------------------------------------------------
cat <<'EOF'

=============================================================
✅  ¡Todo listo! Waydroid está instalado y en ejecución.

⚡️  Para lanzar la sesión Android:
    waydroid show        # abre la ventana de la UI Android
    waydroid app launch com.android.settings   # ejemplo: abrir Ajustes

🔧  Si quieres que Waydroid se inicie automáticamente en
    cada arranque, el service ya está habilitado.

🖥️  Si instalaste plasma‑wayland, ya dispones de un entorno
    de escritorio completo con soporte Wayland.

💡  En caso de que necesites volver a crear la imagen:
    sudo waydroid reset
    sudo waydroid init

¡Disfruta de Android en tu Linux! 🚀
=============================================================
EOF

exit 0

EOS

chmod +x install_waydroid.sh
