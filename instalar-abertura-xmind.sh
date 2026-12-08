#!/bin/bash
# Instala a correcao para abrir arquivos .xmind direto no XMind 8 (Flatpak)
# com duplo-clique no gerenciador de arquivos.
#
# O que faz:
#   1. Cria um wrapper que repassa os argumentos ao XMind (o launcher
#      oficial do Flatpak descarta o arquivo: termina com `exec ./XMind`
#      sem "$@").
#   2. Cria uma entrada .desktop de usuario (tem precedencia sobre a do
#      Flatpak) com Exec via wrapper + --file-forwarding, para o portal
#      de documentos alcancar arquivos fora dos diretorios permitidos
#      ao sandbox (ex.: ~/pCloudDrive, area de trabalho etc.).
#   3. Registra o tipo MIME application/vnd.xmind.workbook (*.xmind),
#      atualiza os bancos de dados e define o XMind 8 como padrao.
#
# Uso:  ./instalar-abertura-xmind.sh
set -euo pipefail

APP_ID="net.xmind.XMind8"
DATA_DIR="$HOME/.var/app/$APP_ID/data"
WRAPPER="$DATA_DIR/xmind-open.sh"
DESKTOP="$HOME/.local/share/applications/$APP_ID.desktop"
MIME_XML="$HOME/.local/share/mime/packages/$APP_ID.xml"

mkdir -p "$DATA_DIR" "$(dirname "$DESKTOP")" "$(dirname "$MIME_XML")"

# --- 1) wrapper (recebe os arquivos ja traduzidos pelo document portal) ---
cat > "$WRAPPER" <<'WRAPPER_EOF'
#!/bin/bash
# Wrapper para abrir arquivos .xmind direto no XMind 8 (Flatpak).
# O launcher oficial /app/bin/XMind termina com `exec ./XMind` SEM "$@",
# descartando qualquer arquivo passado por argumento. Este wrapper faz
# a mesma inicializacao e repassa os argumentos: exec ./XMind "$@"
set -e
APPDIR=~/.var/app/net.xmind.XMind8/data/.app
STAMP_FILE=$APPDIR/stamp
if [ ! -f $STAMP_FILE ] || [ $STAMP_FILE -ot /app/extra/xmind.zip ]; then
    mkdir -p $APPDIR ||:
    cd $APPDIR
    if [ $(uname -m) = "x86_64" ]; then
        unzip -o /app/extra/xmind.zip -x XMind_i386* fonts* &>/dev/null
        ln -s XMind_amd64 XMind ||:
    else
        unzip -o /app/extra/xmind.zip -x XMind_amd64* fonts* &>/dev/null
        ln -s XMind_i386 XMind ||:
    fi
    touch -r /app/extra/xmind.zip $STAMP_FILE
fi
cd $APPDIR/XMind
exec ./XMind "$@"
WRAPPER_EOF
chmod +x "$WRAPPER"

# --- 2) entrada .desktop de usuario (prioridade sobre a do Flatpak) ---
cat > "$DESKTOP" <<DESKTOP_EOF
[Desktop Entry]
Name=XMind 8
Name[pt_BR]=XMind 8
Comment=XMind - The most popular mind mapping software.
Comment[pt_BR]=XMind - Software de mapas mentais
Exec=/usr/bin/flatpak run --branch=stable --arch=x86_64 --command=$WRAPPER --file-forwarding $APP_ID @@ %F @@
Terminal=false
Type=Application
Icon=$APP_ID
StartupNotify=true
DBusActivatable=false
StartupWMClass=XMind
MimeType=application/vnd.xmind.workbook;x-scheme-handler/xmind;
Categories=Office;
Keywords=xmind;mindmap;mapa mental;brainstorm;fluxograma;
DESKTOP_EOF

# --- 3) tipo MIME *.xmind ---
cat > "$MIME_XML" <<'MIME_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
  <mime-type type="application/vnd.xmind.workbook">
    <comment>XMind workbook</comment>
    <comment xml:lang="pt_BR">Mapa mental do XMind</comment>
    <sub-class-of type="application/zip"/>
    <glob pattern="*.xmind"/>
    <icon name="net.xmind.XMind8"/>
    <generic-icon name="net.xmind.XMind8"/>
  </mime-type>
</mime-info>
MIME_EOF

# --- 4) registrar nos bancos de dados e definir como padrao ---
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
update-mime-database "$HOME/.local/share/mime" >/dev/null 2>&1 || true
xdg-mime default "$APP_ID.desktop" application/vnd.xmind.workbook || true
xdg-mime default "$APP_ID.desktop" x-scheme-handler/xmind || true

echo "Correcao instalada:"
echo "  wrapper : $WRAPPER"
echo "  desktop : $DESKTOP"
echo "  mime    : $MIME_XML"
echo "Duplo-clique em qualquer arquivo .xmind abre direto no XMind 8."
