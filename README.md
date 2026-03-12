# 🎙️ Whisper Dictation — Transforme ton Mac en outil de dictée vocale IA

## 100% local · 100% gratuit · Aucune donnée envoyée sur le cloud

---

> **Tu parles → Le texte apparaît.** Directement dans Slack, Notion, Gmail, WhatsApp, n'importe où. Un raccourci clavier, ta voix, c'est tout. Aucun abonnement, tout tourne sur la puce de ton Mac.

---

## ⚡ Démo en 10 secondes

1. Tu appuies sur **Ctrl+Cmd+R** → un son "Tink" confirme que ça enregistre
2. Tu parles normalement
3. Tu réappuies sur **Ctrl+Cmd+R** → un son "Pop" + un ⏳ apparaît
4. 2-5 secondes plus tard → le texte transcrit remplace le ⏳

Ça fonctionne **partout** : dans un email, un message Slack, un doc Notion, un prompt ChatGPT, un champ de recherche... Partout où il y a un curseur de texte.

---

## 🖥️ Pré-requis

- **Mac Apple Silicon** (M1, M2, M3, M4)
- **macOS 13+** (Ventura, Sonoma, Sequoia)
- **~15 minutes** pour l'installation + ~2 Go d'espace disque

---

## 🚀 Installation — UNE seule commande

### 1. Ouvre le Terminal

Appuie sur **Cmd + Espace**, tape `Terminal`, et ouvre-le.

### 2. Installe Homebrew (si pas déjà fait)

Si tu n'as jamais installé Homebrew, colle cette commande et appuie sur Entrée :

```
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

> ℹ️ Si ça te dit "already installed", c'est parfait, passe à l'étape suivante.

### 3. Lance l'installation automatique

**Copie-colle cette unique commande dans le Terminal et appuie sur Entrée :**

```
curl -fsSL https://raw.githubusercontent.com/Gabriel-The-Formula/whisper-dictation/main/install.sh | bash
```

> ☕ L'installation prend ~5-10 minutes. Le script fait tout automatiquement :
> - Installe les dépendances (SoX, skhd, cmake)
> - Compile Whisper.cpp avec accélération GPU pour ta puce Apple
> - Télécharge le modèle IA de transcription (~1.5 Go)
> - Crée les scripts et l'app
> - Configure le raccourci clavier
> - Configure le lancement automatique au démarrage

### 4. Autorise les permissions macOS

À la fin de l'installation, macOS va te demander des permissions. Tu dois les accepter :

**Ouvre Réglages Système → Confidentialité & Sécurité :**

☑️ **Accessibilité** → Ajoute **Terminal** (c'est ce qui permet de simuler le collage du texte)

☑️ **Microphone** → Autorise **Terminal** (le popup apparaît automatiquement au premier enregistrement)

☑️ **Arrière-plan** → Autorise **WhisperDictation** (le popup apparaît au premier lancement)

### 5. Teste !

Place ton curseur dans n'importe quel champ de texte et fais **Ctrl+Cmd+R** → parle → **Ctrl+Cmd+R**

🎉 **C'est tout. Tu n'as plus jamais besoin d'ouvrir le Terminal.**

---

## 🎯 Utilisation au quotidien

| Action | Résultat |
|--------|----------|
| **Ctrl+Cmd+R** (1er appui) | 🔴 Enregistrement démarre (son "Tink") |
| **Ctrl+Cmd+R** (2e appui) | ⏹️ Stop + ⏳ loader visible |
| 2-5 secondes après | ✅ Texte transcrit remplace le ⏳ |

L'app **WhisperDictation** tourne en fond de manière invisible. Elle se relance automatiquement à chaque démarrage de ton Mac. Tu n'as rien à faire.

---

## 🛠 Personnalisation (optionnel)

### Changer le raccourci clavier

Ouvre le fichier `~/.skhdrc` avec un éditeur de texte et modifie la ligne. Exemples :

- `alt - space` → Option + Espace
- `shift + cmd - r` → Shift + Cmd + R

Puis relance :

```
killall skhd && open ~/Applications/WhisperDictation.app
```

### Changer la langue

Ouvre `~/.whisper-dictation/scripts/dictation.sh` et change `LANGUAGE="fr"` :

- `"en"` → Anglais
- `"es"` → Espagnol
- `"de"` → Allemand
- `"it"` → Italien
- `"pt"` → Portugais

### Changer le modèle IA

Pour plus de précision (mais un peu plus lent) :

```
cd ~/.whisper-dictation/whisper.cpp && bash models/download-ggml-model.sh large-v3
```

Puis dans `dictation.sh`, remplace `ggml-medium.bin` par `ggml-large-v3.bin`.

---

## ❓ FAQ / Dépannage

**Le raccourci ne fait rien**
→ Vérifie que l'app tourne : tape `pgrep skhd` dans le Terminal. Si aucun résultat : `open ~/Applications/WhisperDictation.app`
→ Vérifie que Terminal est bien dans les permissions Accessibilité

**Pas de son capté / fichier vide**
→ Autorise le Microphone pour Terminal dans Réglages Système

**Le texte ne se colle pas**
→ Terminal doit avoir la permission Accessibilité

**Accents cassés (√ß au lieu de ç)**
→ C'est déjà corrigé dans cette version. Si tu as une ancienne installation, réinstalle.

**Transcription lente**
→ Passe au modèle `small` : `cd ~/.whisper-dictation/whisper.cpp && bash models/download-ggml-model.sh small`

---

## 🗑 Désinstallation

```
killall skhd 2>/dev/null; rm -rf ~/.whisper-dictation ~/Applications/WhisperDictation.app ~/Library/LaunchAgents/com.whisper-dictation.plist; sed -i '' '/whisper-dictation/d' ~/.skhdrc
```

---

## 💡 Comment ça marche sous le capot

| Composant | Rôle |
|-----------|------|
| **Whisper.cpp** | L'IA de transcription d'OpenAI, compilée en local avec accélération Metal (GPU Apple Silicon) |
| **SoX** | Capture l'audio du microphone |
| **skhd** | Écoute le raccourci clavier global |
| **AppleScript** | Colle le texte dans le champ actif |

Tout tourne **à 100% sur ton Mac**. Aucune API, aucun serveur, aucune donnée envoyée nulle part. Tu pourrais couper le WiFi et ça marcherait quand même.

---

*Créé par Gabriel Burguiere — [The-formula](https://the-formula.io)*

*Tu veux automatiser d'autres process dans ton business ? Envoie-moi un DM sur [LinkedIn](https://linkedin.com/in/gabrielburguiere).*
