#!/bin/bash
# ============================================================
# 🎙️ Whisper Dictation — Installation automatique
# Transcription vocale IA locale pour Mac Apple Silicon
# Par Gabriel Burguiere — TimeAI
# ============================================================

set -e

INSTALL_DIR="$HOME/.whisper-dictation"
SCRIPTS_DIR="$INSTALL_DIR/scripts"
TMP_DIR="$INSTALL_DIR/tmp"
WHISPER_DIR="$INSTALL_DIR/whisper.cpp"
APP_DIR="$HOME/Applications/WhisperDictation.app"

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║  🎙️  Whisper Dictation — Installation   ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ----------------------------------------------------------
# 1. Vérifier le système
# ----------------------------------------------------------
ARCH=$(uname -m)
if [ "$ARCH" != "arm64" ]; then
    echo "❌ Ce script nécessite un Mac Apple Silicon (M1/M2/M3/M4)."
    echo "   Architecture détectée : $ARCH"
    exit 1
fi
echo "✅ Mac Apple Silicon détecté"

# ----------------------------------------------------------
# 2. Vérifier / installer Homebrew
# ----------------------------------------------------------
if [ -f /opt/homebrew/bin/brew ]; then
    echo "✅ Homebrew détecté"
    export PATH="/opt/homebrew/bin:$PATH"
elif command -v brew &> /dev/null; then
    echo "✅ Homebrew détecté"
else
    echo "📦 Installation de Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    export PATH="/opt/homebrew/bin:$PATH"
fi

# ----------------------------------------------------------
# 3. Installer les dépendances
# ----------------------------------------------------------
echo ""
echo "📦 Installation des dépendances..."

for pkg in sox cmake; do
    if brew list $pkg &>/dev/null; then
        echo "   ✅ $pkg déjà installé"
    else
        echo "   → Installation de $pkg..."
        brew install $pkg
    fi
done

if brew list skhd &>/dev/null; then
    echo "   ✅ skhd déjà installé"
else
    echo "   → Installation de skhd..."
    brew install koekeishiya/formulae/skhd
fi

# ----------------------------------------------------------
# 4. Compiler whisper.cpp avec Metal (GPU)
# ----------------------------------------------------------
echo ""
echo "🔨 Compilation de whisper.cpp avec accélération GPU..."

mkdir -p "$INSTALL_DIR"

if [ ! -d "$WHISPER_DIR" ]; then
    git clone https://github.com/ggerganov/whisper.cpp.git "$WHISPER_DIR"
else
    echo "   → Mise à jour de whisper.cpp..."
    cd "$WHISPER_DIR" && git pull --quiet
fi

cd "$WHISPER_DIR"
cmake -B build -DWHISPER_METAL=ON 2>&1 | tail -1
cmake --build build --config Release -j$(sysctl -n hw.ncpu) 2>&1 | tail -1
echo "✅ whisper.cpp compilé avec Metal"

# ----------------------------------------------------------
# 5. Télécharger le modèle
# ----------------------------------------------------------
echo ""
if [ -f "$WHISPER_DIR/models/ggml-medium.bin" ]; then
    echo "✅ Modèle medium déjà téléchargé"
else
    echo "📥 Téléchargement du modèle medium (~1.5 Go)..."
    bash "$WHISPER_DIR/models/download-ggml-model.sh" medium
fi

# ----------------------------------------------------------
# 6. Créer les scripts
# ----------------------------------------------------------
echo ""
echo "📋 Installation des scripts..."

mkdir -p "$SCRIPTS_DIR" "$TMP_DIR"

# --- Script dictation.sh ---
cat > "$SCRIPTS_DIR/dictation.sh" << 'DICTEOF'
#!/bin/bash
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

INSTALL_DIR="$HOME/.whisper-dictation"
WHISPER_CPP="$INSTALL_DIR/whisper.cpp/build/bin/whisper-cli"
MODEL_PATH="$INSTALL_DIR/whisper.cpp/models/ggml-medium.bin"
TMP_DIR="$INSTALL_DIR/tmp"
AUDIO_FILE="$TMP_DIR/recording.wav"
PID_FILE="$TMP_DIR/recording.pid"
TRANSCRIPT_FILE="$TMP_DIR/transcript.txt"
LANGUAGE="fr"
THREADS=$(( $(sysctl -n hw.ncpu) / 2 ))

mkdir -p "$TMP_DIR"

remove_loader() {
    osascript -e 'tell application "System Events" to key code 51'
}

record() {
    rm -f "$AUDIO_FILE"
    /opt/homebrew/bin/rec -r 16000 -c 1 -b 16 "$AUDIO_FILE" silence 1 0.1 0.1% 2>/dev/null &
    REC_PID=$!
    echo "$REC_PID" > "$PID_FILE"
    wait "$REC_PID" 2>/dev/null
}

transcribe() {
    if [ ! -f "$AUDIO_FILE" ]; then
        remove_loader
        osascript -e 'display notification "Aucun enregistrement trouvé" with title "❌ Whisper Dictation"'
        return 1
    fi
    FILE_SIZE=$(stat -f%z "$AUDIO_FILE" 2>/dev/null || echo "0")
    if [ "$FILE_SIZE" -lt 1024 ]; then
        remove_loader
        osascript -e 'display notification "Enregistrement trop court ou vide" with title "❌ Whisper Dictation"'
        rm -f "$AUDIO_FILE"
        return 1
    fi
    "$WHISPER_CPP" -m "$MODEL_PATH" -f "$AUDIO_FILE" -l "$LANGUAGE" --no-timestamps -t "$THREADS" --print-special false 2>/dev/null | sed 's/^[[:space:]]*//' | sed '/^$/d' | tr '\n' ' ' | sed 's/  */ /g' | sed 's/^ *//;s/ *$//' | sed 's/\[_EOT_\]//g' > "$TRANSCRIPT_FILE"
    TRANSCRIPT=$(cat "$TRANSCRIPT_FILE")
    if [ -z "$TRANSCRIPT" ]; then
        remove_loader
        osascript -e 'display notification "Aucun texte détecté" with title "❌ Whisper Dictation"'
        rm -f "$AUDIO_FILE"
        return 1
    fi
    remove_loader
    sleep 0.05
    echo -n "$TRANSCRIPT" | pbcopy
    sleep 0.1
    osascript -e 'tell application "System Events" to keystroke "v" using command down'
    WORD_COUNT=$(echo "$TRANSCRIPT" | wc -w | tr -d ' ')
    osascript -e "display notification \"$WORD_COUNT mots transcrits et collés\" with title \"✅ Whisper Dictation\""
    rm -f "$AUDIO_FILE"
}

case "$1" in
    record) record ;;
    transcribe) transcribe ;;
    *) echo "Usage: $0 {record|transcribe}"; exit 1 ;;
esac
DICTEOF
chmod +x "$SCRIPTS_DIR/dictation.sh"

# --- Script toggle.sh ---
cat > "$SCRIPTS_DIR/toggle.sh" << 'TOGEOF'
#!/bin/bash
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

INSTALL_DIR="$HOME/.whisper-dictation"
PID_FILE="$INSTALL_DIR/tmp/recording.pid"
SCRIPTS_DIR="$INSTALL_DIR/scripts"

play_sound_start() {
    afplay /System/Library/Sounds/Tink.aiff &
}

play_sound_stop() {
    afplay /System/Library/Sounds/Pop.aiff &
}

if [ -f "$PID_FILE" ]; then
    REC_PID=$(cat "$PID_FILE")
    rm -f "$PID_FILE"
    if kill -0 "$REC_PID" 2>/dev/null; then
        kill -INT "$REC_PID" 2>/dev/null
        wait "$REC_PID" 2>/dev/null
    fi
    play_sound_stop
    echo -n "⏳" | pbcopy
    sleep 0.1
    osascript -e 'tell application "System Events" to keystroke "v" using command down'
    "$SCRIPTS_DIR/dictation.sh" transcribe
else
    play_sound_start
    osascript -e 'display notification "Enregistrement... (Ctrl+Cmd+R pour arrêter)" with title "🎙️ Whisper Dictation"' &
    "$SCRIPTS_DIR/dictation.sh" record &
fi
TOGEOF
chmod +x "$SCRIPTS_DIR/toggle.sh"

echo "✅ Scripts installés"

# ----------------------------------------------------------
# 7. Configurer le raccourci clavier
# ----------------------------------------------------------
echo ""
echo "⌨️  Configuration du raccourci Ctrl+Cmd+R..."

SKHD_CONFIG="$HOME/.skhdrc"
if [ -f "$SKHD_CONFIG" ] && grep -q "whisper-dictation" "$SKHD_CONFIG"; then
    echo "   ✅ Raccourci déjà configuré"
else
    echo "" >> "$SKHD_CONFIG"
    echo "# Whisper Dictation - Toggle enregistrement/transcription" >> "$SKHD_CONFIG"
    echo "ctrl + cmd - r : $HOME/.whisper-dictation/scripts/toggle.sh # whisper-dictation" >> "$SKHD_CONFIG"
    echo "   ✅ Raccourci ajouté"
fi

# ----------------------------------------------------------
# 8. Créer l'app (tourne en fond sans Terminal)
# ----------------------------------------------------------
echo ""
echo "📱 Création de l'app WhisperDictation..."

mkdir -p "$APP_DIR/Contents/MacOS"

cat > "$APP_DIR/Contents/MacOS/WhisperDictation" << 'APPEOF'
#!/bin/bash
export PATH=/opt/homebrew/bin:$PATH
exec /opt/homebrew/bin/skhd
APPEOF
chmod +x "$APP_DIR/Contents/MacOS/WhisperDictation"

cat > "$APP_DIR/Contents/Info.plist" << 'PLISTEOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>WhisperDictation</string>
    <key>CFBundleIdentifier</key>
    <string>com.whisper-dictation.app</string>
    <key>CFBundleName</key>
    <string>WhisperDictation</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLISTEOF

echo "✅ App créée"

# ----------------------------------------------------------
# 9. Lancement automatique au démarrage
# ----------------------------------------------------------
echo ""
echo "🔄 Configuration du lancement automatique..."

cat > "$HOME/Library/LaunchAgents/com.whisper-dictation.plist" << LAEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.whisper-dictation</string>
    <key>ProgramArguments</key>
    <array>
        <string>open</string>
        <string>-a</string>
        <string>$HOME/Applications/WhisperDictation.app</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
</dict>
</plist>
LAEOF

echo "✅ Lancement automatique configuré"

# ----------------------------------------------------------
# 10. Stopper les anciens processus et lancer
# ----------------------------------------------------------
echo ""
echo "🚀 Lancement..."

killall skhd 2>/dev/null || true
sleep 1
rm -f /tmp/skhd*.pid /tmp/skhd*.log 2>/dev/null
open "$APP_DIR"

sleep 2
if pgrep skhd > /dev/null; then
    echo "✅ WhisperDictation lancé avec succès"
else
    echo "⚠️  skhd n'est pas encore actif. C'est normal au premier lancement :"
    echo "   macOS va te demander la permission Accessibilité."
fi

# ----------------------------------------------------------
# Résumé final
# ----------------------------------------------------------
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║  ✅  Installation terminée !             ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "  📌 Raccourci : Ctrl + Cmd + R (toggle)"
echo "  📌 Modèle    : whisper medium"
echo ""
echo "  ⚠️  DERNIÈRE ÉTAPE (obligatoire) :"
echo ""
echo "  Ouvre Préférences Système (Réglages Système)"
echo "  → Confidentialité & Sécurité"
echo "  → Accessibilité"
echo "  → Ajoute 'Terminal' (ou ton terminal)"
echo ""
echo "  → Microphone"
echo "  → Autorise 'Terminal' (popup au 1er enregistrement)"
echo ""
echo "  Puis teste : Ctrl+Cmd+R, parle, Ctrl+Cmd+R"
echo ""
echo "  Créé par Gabriel Burguiere — TimeAI"
echo ""
