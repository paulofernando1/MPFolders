#!/bin/bash
# ==============================================================================
# Script de Build para o MPFolders & MPFolders_Card (Edição Portable)
# Evita locks de arquivo do Google Drive / Cloud Sync compilando em pasta temporária.
# ==============================================================================

CORE_FILE="gerenciador_projetos_backup.py"
CARD_ENTRY_FILE="mpfolders_card.py"
ICON_FILE="icon.ico"
ICNS_FILE="icon.icns"
PNG_FILE="icon.png"

WORKSPACE_DIR=$(pwd)
TEMP_BUILD_DIR="${TMPDIR:-/tmp}/MPFolders_Suite_Build"

echo -e "\e[36mIniciando processo de compilação segura (Fora do Google Drive / Cloud Sync)...\e[0m"

if [ -d "$TEMP_BUILD_DIR" ]; then
    rm -rf "$TEMP_BUILD_DIR"
fi
mkdir -p "$TEMP_BUILD_DIR"

cp "$WORKSPACE_DIR/$CORE_FILE" "$TEMP_BUILD_DIR/"
if [ -f "$WORKSPACE_DIR/$CARD_ENTRY_FILE" ]; then
    cp "$WORKSPACE_DIR/$CARD_ENTRY_FILE" "$TEMP_BUILD_DIR/"
fi

HAS_ICON=false
if [ -f "$WORKSPACE_DIR/$ICON_FILE" ]; then
    cp "$WORKSPACE_DIR/$ICON_FILE" "$TEMP_BUILD_DIR/"
    HAS_ICON=true
    echo "Ícone .ico encontrado e copiado."
fi

HAS_ICNS=false
if [ -f "$WORKSPACE_DIR/$ICNS_FILE" ]; then
    cp "$WORKSPACE_DIR/$ICNS_FILE" "$TEMP_BUILD_DIR/"
    HAS_ICNS=true
    echo "Ícone .icns encontrado e copiado."
fi

HAS_PNG=false
if [ -f "$WORKSPACE_DIR/$PNG_FILE" ]; then
    cp "$WORKSPACE_DIR/$PNG_FILE" "$TEMP_BUILD_DIR/"
    HAS_PNG=true
    echo "Ícone .png encontrado e copiado."
fi

if command -v python3 &>/dev/null; then
    PY_CMD="python3"
else
    PY_CMD="python"
fi

if [[ "$OSTYPE" == "msys"* ]] || [[ "$OSTYPE" == "cygwin"* ]]; then
    DATA_SEP=";"
else
    DATA_SEP=":"
fi

mkdir -p "$WORKSPACE_DIR/dist"

build_target() {
    local TARGET_NAME="$1"
    local ENTRY_FILE="$2"

    echo -e "\e[36mIniciando PyInstaller para ${TARGET_NAME} (${ENTRY_FILE})...\e[0m"
    cd "$TEMP_BUILD_DIR" || exit 1

    local PYINSTALLER_ARGS=(
        "--noconfirm"
        "--onefile"
        "--windowed"
        "--name=$TARGET_NAME"
        "--paths=$TEMP_BUILD_DIR"
        "--collect-all=tkinter"
    )

    if [[ "$OSTYPE" == "darwin"* ]]; then
        if [ "$HAS_ICNS" = true ]; then
            PYINSTALLER_ARGS+=("--icon=$ICNS_FILE")
        elif [ "$HAS_ICON" = true ]; then
            PYINSTALLER_ARGS+=("--icon=$ICON_FILE")
        fi
    elif [ "$HAS_ICON" = true ]; then
        PYINSTALLER_ARGS+=("--icon=$ICON_FILE")
        PYINSTALLER_ARGS+=("--add-data=$ICON_FILE${DATA_SEP}.")
    fi

    if [ "$HAS_PNG" = true ]; then
        PYINSTALLER_ARGS+=("--add-data=$PNG_FILE${DATA_SEP}.")
    fi

    $PY_CMD -m PyInstaller "${PYINSTALLER_ARGS[@]}" "$ENTRY_FILE"
    local PYI_EXIT=$?

    if [ $PYI_EXIT -ne 0 ]; then
        echo -e "\e[31mERRO: Falha durante PyInstaller para ${TARGET_NAME} (Código: $PYI_EXIT)\e[0m"
        cd "$WORKSPACE_DIR" || exit 1
        rm -rf "$TEMP_BUILD_DIR"
        exit $PYI_EXIT
    fi

    cd "$WORKSPACE_DIR" || exit 1
    local FOUND_ANY=false

    if [ -d "$TEMP_BUILD_DIR/dist/${TARGET_NAME}.app" ]; then
        echo "App Bundle (.app) detectado para ${TARGET_NAME}. Copiando..."
        rm -rf "$WORKSPACE_DIR/dist/${TARGET_NAME}.app"
        cp -R "$TEMP_BUILD_DIR/dist/${TARGET_NAME}.app" "$WORKSPACE_DIR/dist/${TARGET_NAME}.app"

        if [[ "$OSTYPE" == "darwin"* ]]; then
            echo "Aplicando assinatura ad-hoc codesign no macOS para ${TARGET_NAME}.app..."
            codesign --force --deep --sign - "$WORKSPACE_DIR/dist/${TARGET_NAME}.app" 2>/dev/null || true
        fi
        echo -e "\e[32mSucesso! App Bundle gerado: $WORKSPACE_DIR/dist/${TARGET_NAME}.app\e[0m"
        FOUND_ANY=true
    fi

    if [ -f "$TEMP_BUILD_DIR/dist/${TARGET_NAME}.exe" ]; then
        cp -f "$TEMP_BUILD_DIR/dist/${TARGET_NAME}.exe" "$WORKSPACE_DIR/dist/${TARGET_NAME}.exe"
        echo -e "\e[32mSucesso! Executável gerado: $WORKSPACE_DIR/dist/${TARGET_NAME}.exe\e[0m"
        FOUND_ANY=true
    fi

    if [ -f "$TEMP_BUILD_DIR/dist/${TARGET_NAME}" ]; then
        cp -f "$TEMP_BUILD_DIR/dist/${TARGET_NAME}" "$WORKSPACE_DIR/dist/${TARGET_NAME}"
        chmod +x "$WORKSPACE_DIR/dist/${TARGET_NAME}"
        echo -e "\e[32mSucesso! Binário gerado: $WORKSPACE_DIR/dist/${TARGET_NAME}\e[0m"
        FOUND_ANY=true
    fi

    if [ "$FOUND_ANY" = false ]; then
        echo -e "\e[31mERRO: Nenhum artefato gerado para ${TARGET_NAME} em $TEMP_BUILD_DIR/dist.\e[0m"
        rm -rf "$TEMP_BUILD_DIR"
        exit 1
    fi
}

build_target "MPFolders" "$CORE_FILE"

if [ -f "$WORKSPACE_DIR/$CARD_ENTRY_FILE" ]; then
    build_target "MPFolders_Card" "$CARD_ENTRY_FILE"
fi

echo "Limpando diretório temporário..."
rm -rf "$TEMP_BUILD_DIR"
echo -e "\e[36mBuild finalizado com sucesso.\e[0m"
