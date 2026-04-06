#!/usr/bin/env sh
# Catppuccin for KDE - Installer
# Usage: ./install.sh [flavor] [accent] [style]
#   flavor: 1=Mocha 2=Macchiato 3=Frappe 4=Latte
#   accent: 1=Rosewater ... 14=Lavender
#   style:  1=Modern 2=Classic

set -e

# -----------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------

check_command_exists() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Error: Required command '$1' not found." >&2
        exit 1
    fi
}

check_command_exists "tar"
check_command_exists "unzip"
check_command_exists "kpackagetool6"

# -----------------------------------------------------------------------
# Version
# -----------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
VERSION_FILE="$SCRIPT_DIR/VERSION"

if [ ! -f "$VERSION_FILE" ]; then
    echo "Error: VERSION file not found at $VERSION_FILE" >&2
    echo "Please run this installer from the catppuccin-kde repository directory," >&2
    echo "or download a release tarball directly from:" >&2
    echo "  https://github.com/catppuccin/kde/releases" >&2
    exit 1
fi
VERSION="$(cat "$VERSION_FILE")"

# -----------------------------------------------------------------------
# Interactive prompts
# -----------------------------------------------------------------------

FLAVOUR="$1"
ACCENT="$2"
STYLE="$3"

if [ -z "$1" ]; then
    cat <<EOF

Choose a flavor -
    1. Mocha
    2. Macchiato
    3. Frappe
    4. Latte
    (Type the number)
EOF
    read -r FLAVOUR
fi

case "$FLAVOUR" in
    1) FLAVOURNAME="mocha" ;;
    2) FLAVOURNAME="macchiato" ;;
    3) FLAVOURNAME="frappe" ;;
    4) FLAVOURNAME="latte" ;;
    *)
        echo "Error: Invalid flavor '$FLAVOUR'" >&2
        exit 1
        ;;
esac
echo "Selected flavor: $FLAVOURNAME"

if [ -z "$2" ]; then
    cat <<EOF

Choose an accent -
    1.  Rosewater    8.  Yellow
    2.  Flamingo     9.  Green
    3.  Pink         10. Teal
    4.  Mauve        11. Sky
    5.  Red          12. Sapphire
    6.  Maroon       13. Blue
    7.  Peach        14. Lavender
    (Type the number)
EOF
    read -r ACCENT
fi

case "$ACCENT" in
    1)  ACCENTNAME="rosewater" ;;
    2)  ACCENTNAME="flamingo" ;;
    3)  ACCENTNAME="pink" ;;
    4)  ACCENTNAME="mauve" ;;
    5)  ACCENTNAME="red" ;;
    6)  ACCENTNAME="maroon" ;;
    7)  ACCENTNAME="peach" ;;
    8)  ACCENTNAME="yellow" ;;
    9)  ACCENTNAME="green" ;;
    10) ACCENTNAME="teal" ;;
    11) ACCENTNAME="sky" ;;
    12) ACCENTNAME="sapphire" ;;
    13) ACCENTNAME="blue" ;;
    14) ACCENTNAME="lavender" ;;
    *)
        echo "Error: Invalid accent '$ACCENT'" >&2
        exit 1
        ;;
esac
echo "Selected accent: $ACCENTNAME"

if [ -z "$3" ]; then
    cat <<EOF

Choose a window decoration style -
    1. Modern  (buttons on right)
    2. Classic (macOS-style, buttons on left)
    (Type the number)
EOF
    read -r STYLE
fi

case "$STYLE" in
    1) STYLENAME="modern" ;;
    2) STYLENAME="classic" ;;
    *)
        echo "Error: Invalid style '$STYLE'" >&2
        exit 1
        ;;
esac
echo "Selected style: $STYLENAME"

# -----------------------------------------------------------------------
# Paths
# -----------------------------------------------------------------------

THEME_NAME="catppuccin-${FLAVOURNAME}-${ACCENTNAME}"
AURORAE_NAME="catppuccin-${FLAVOURNAME}-${STYLENAME}"

XDG_DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
COLORDIR="${XDG_DATA}/color-schemes"
AURORAEDIR="${XDG_DATA}/aurorae/themes"
LOOKANDFEELDIR="${XDG_DATA}/plasma/look-and-feel"
PLASMASTYLEDIR="${XDG_DATA}/plasma/desktoptheme"
CURSORDIR="${XDG_DATA}/icons"

mkdir -p "$COLORDIR" "$AURORAEDIR" "$LOOKANDFEELDIR" "$PLASMASTYLEDIR" "$CURSORDIR"

# -----------------------------------------------------------------------
# Download
# -----------------------------------------------------------------------

BASE_URL="https://github.com/catppuccin/kde/releases/download/v${VERSION}"
TARBALL="${THEME_NAME}.tar.gz"
DOWNLOAD_URL="${BASE_URL}/${TARBALL}"

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

if [ -n "${LOCAL_DIST:-}" ]; then
    # Local install: use pre-built files from ./dist/
    DIST_DIR="${LOCAL_DIST}"
    if [ ! -d "${DIST_DIR}/${THEME_NAME}" ]; then
        echo "Error: Local dist directory '${DIST_DIR}/${THEME_NAME}' not found." >&2
        echo "Run './build.sh' first to generate the dist files." >&2
        exit 1
    fi
    echo ""
    echo "Using local dist: ${DIST_DIR}/${THEME_NAME}"
    cp -r "${DIST_DIR}/${THEME_NAME}" "$WORKDIR/"
else
    check_command_exists "curl"

    echo ""
    echo "Downloading ${TARBALL} from release v${VERSION}..."
    curl -fsSL "$DOWNLOAD_URL" -o "${WORKDIR}/${TARBALL}"
    echo "Download complete."

    echo "Extracting..."
    tar -xzf "${WORKDIR}/${TARBALL}" -C "$WORKDIR"
    echo "Extraction complete."
fi

SRCROOT="${WORKDIR}/${THEME_NAME}"

# -----------------------------------------------------------------------
# Install: Global Theme
# -----------------------------------------------------------------------

echo ""
echo "Installing global theme..."

# Select the correct defaults file for the chosen style
cp "${SRCROOT}/contents/defaults.${STYLENAME}" "${SRCROOT}/contents/defaults"

# Select the correct style-specific metadata files
cp "${SRCROOT}/metadata-${STYLENAME}.json" "${SRCROOT}/metadata.json"
cp "${SRCROOT}/metadata-${STYLENAME}.desktop" "${SRCROOT}/metadata.desktop"

kpackagetool6 --type Plasma/LookAndFeel --install "$SRCROOT" || \
    kpackagetool6 --type Plasma/LookAndFeel --upgrade "$SRCROOT"

echo "Global theme installed."

# -----------------------------------------------------------------------
# Install: Color Scheme
# -----------------------------------------------------------------------

echo "Installing color scheme..."
cp "${SRCROOT}/theme.colors" "${COLORDIR}/${THEME_NAME}.colors"
echo "Color scheme installed."

# -----------------------------------------------------------------------
# Install: Splash Screen
# -----------------------------------------------------------------------

echo "Installing splash screen..."
SPLASH_DEST="${LOOKANDFEELDIR}/${THEME_NAME}/contents"
mkdir -p "${SPLASH_DEST}"
cp -r "${SRCROOT}/Splash/contents/splash" "${SPLASH_DEST}/"
cp -r "${SRCROOT}/Splash/contents/previews" "${SPLASH_DEST}/"
echo "Splash screen installed."

# -----------------------------------------------------------------------
# Install: Aurorae Window Decoration
# -----------------------------------------------------------------------

echo "Installing Aurorae window decoration (${STYLENAME})..."
cp -r "${SRCROOT}/${AURORAE_NAME}" "$AURORAEDIR/"
echo "Aurorae theme installed."

# -----------------------------------------------------------------------
# Install: Plasma Style
# -----------------------------------------------------------------------

echo "Installing Plasma style..."
PSSTYLE_DEST="${PLASMASTYLEDIR}/${THEME_NAME}"
mkdir -p "$PSSTYLE_DEST"
cp -r "${SRCROOT}/plasma-style/." "$PSSTYLE_DEST/"
echo "Plasma style installed."

# -----------------------------------------------------------------------
# Install: Cursors
# -----------------------------------------------------------------------

echo ""
echo "Installing Catppuccin cursors..."
CURSOR_VERSION="v0.3.1"
CURSOR_BASE="https://github.com/catppuccin/cursors/releases/download/${CURSOR_VERSION}"

# Capitalize first letter for cursor release naming
FLAVOUR_CAP="$(echo "$FLAVOURNAME" | cut -c1 | tr '[:lower:]' '[:upper:]')$(echo "$FLAVOURNAME" | cut -c2-)"
ACCENT_CAP="$(echo "$ACCENTNAME" | cut -c1 | tr '[:lower:]' '[:upper:]')$(echo "$ACCENTNAME" | cut -c2-)"

CURSOR_FILE="catppuccin-${FLAVOUR_CAP}-${ACCENT_CAP}-cursors.zip"
CURSOR_DARK_FILE="catppuccin-${FLAVOUR_CAP}-dark-cursors.zip"

# Try downloading accent cursors
if curl -fsSL "${CURSOR_BASE}/${CURSOR_FILE}" -o "${WORKDIR}/${CURSOR_FILE}" 2>/dev/null; then
    (cd "$WORKDIR" && unzip -q "$CURSOR_FILE")
    # Copy extracted cursor directories
    CURSOR_FOUND=0
    for cursor_dir in "$WORKDIR"/catppuccin-*-cursors; do
        [ -d "$cursor_dir" ] || continue
        cp -r "$cursor_dir" "$CURSORDIR/"
        CURSOR_FOUND=1
    done
    if [ "$CURSOR_FOUND" -eq 1 ]; then
        echo "Accent cursors installed."
    else
        echo "Warning: cursor archive extracted but no cursor directory found." >&2
    fi
else
    echo "Note: Accent cursor package not found, skipping."
fi

# Try downloading dark cursors
if curl -fsSL "${CURSOR_BASE}/${CURSOR_DARK_FILE}" -o "${WORKDIR}/${CURSOR_DARK_FILE}" 2>/dev/null; then
    (cd "$WORKDIR" && unzip -q "$CURSOR_DARK_FILE")
    DARK_CURSOR_FOUND=0
    for cursor_dir in "$WORKDIR"/catppuccin-*-dark-cursors; do
        [ -d "$cursor_dir" ] || continue
        cp -r "$cursor_dir" "$CURSORDIR/"
        DARK_CURSOR_FOUND=1
    done
    if [ "$DARK_CURSOR_FOUND" -eq 1 ]; then
        echo "Dark cursors installed."
    else
        echo "Warning: dark cursor archive extracted but no cursor directory found." >&2
    fi
else
    echo "Note: Dark cursor package not found, skipping."
fi

# -----------------------------------------------------------------------
# Apply Theme (optional)
# -----------------------------------------------------------------------

echo ""
echo "Installation complete!"
echo ""
printf "Apply theme now with plasma-apply-lookandfeel? [y/N]: "
read -r APPLY

if [ "$APPLY" = "y" ] || [ "$APPLY" = "Y" ]; then
    if command -v plasma-apply-lookandfeel >/dev/null 2>&1; then
        plasma-apply-lookandfeel -a "$THEME_NAME"
        echo "Theme applied!"
    else
        echo "plasma-apply-lookandfeel not found - theme was installed but not applied."
        echo "You can apply it manually via System Settings > Appearance > Global Theme."
    fi
else
    echo "Theme installed. Apply via System Settings > Appearance > Global Theme."
fi

echo ""
echo "Note: Cursors fully apply after logging out and back in."
echo "If cursor appears inconsistent, run:"
echo "  ln -sf ~/.local/share/icons ~/.icons"
