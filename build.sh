#!/usr/bin/env bash

set -eo pipefail

FLAVORS="mocha frappe macchiato latte"
ACCENTS="rosewater flamingo pink mauve red maroon peach yellow green teal sky sapphire blue lavender"
STYLES="modern classic"

check_command_exists() {
    local cmd="$1"
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' not found." >&2
        exit 1
    fi
}

check_command_exists "whiskers"
check_command_exists "tar"

# Lookup storeCode for a given flavor + style combination
get_store_code() {
    local flavor="$1"
    local style="$2"
    case "${flavor}-${style}" in
        mocha-modern)      echo "2135229" ;;
        macchiato-modern)  echo "2135227" ;;
        frappe-modern)     echo "2135225" ;;
        latte-modern)      echo "2135223" ;;
        mocha-classic)     echo "2135228" ;;
        macchiato-classic) echo "2135226" ;;
        frappe-classic)    echo "2135224" ;;
        latte-classic)     echo "2135222" ;;
        *)
            echo "Error: Unknown flavor-style combination: ${flavor}-${style}" >&2
            exit 1
            ;;
    esac
}

# Run a whiskers template (generates all matrix combinations at once)
build_template() {
    local template="$1"
    shift
    whiskers "$template" "$@"
}

# Render all matrix templates that don't need per-combo overrides
render_templates() {
    echo "Rendering palette templates..."
    build_template templates/palette.tera

    echo "Rendering look-and-feel defaults templates..."
    build_template templates/look-and-feel/defaults.tera

    echo "Rendering splash screen templates..."
    build_template templates/splash-screen/busywidget.tera
    build_template templates/splash-screen/splash-qml.tera
    build_template templates/splash-screen/metadata.json.tera
    build_template templates/splash-screen/metadata.desktop.tera

    echo "Rendering plasma style templates..."
    build_template templates/plasma-style/colors.tera
    build_template templates/plasma-style/metadata.json.tera
}

# Render metadata templates that require a storeCode override.
# Called once per flavor+style combination (8 calls total).
# The "style" override restricts output to metadata-{style}.json/desktop files.
render_metadata_templates() {
    echo "Rendering look-and-feel metadata templates (with store codes)..."
    for flavor in $FLAVORS; do
        for style in $STYLES; do
            local store_code
            store_code="$(get_store_code "$flavor" "$style")"
            local overrides="{\"storeCode\": \"${store_code}\", \"style\": \"${style}\"}"
            echo "  ${flavor}-${style} (storeCode=${store_code})..."
            whiskers templates/look-and-feel/metadata.json.tera \
                --flavor "$flavor" \
                --overrides "$overrides"
            whiskers templates/look-and-feel/metadata.desktop.tera \
                --flavor "$flavor" \
                --overrides "$overrides"
        done
    done
}

# Copy the pre-built aurorae theme into the dist directory for a given combo
build_aurorae_theme() {
    local flavor="$1"
    local accent="$2"
    local style="$3"
    local dist="./dist/catppuccin-${flavor}-${accent}"
    local src="./resources/aurorae/catppuccin-${flavor}-${style}"

    cp -r "$src" "$dist/"

    # Copy the correct .rc config file (latte has its own rc files)
    local rc_src
    if [[ "$flavor" == "latte" ]]; then
        rc_src="./resources/aurorae/common/catppuccin-latte-${style}.rc"
    else
        rc_src="./resources/aurorae/common/catppuccin-${style}.rc"
    fi
    cp "$rc_src" "$dist/catppuccin-${flavor}-${style}/catppuccin-${flavor}-${style}rc"
}

# Copy splash screen static assets (logo + preview) into the dist directory
build_splash_screen() {
    local flavor="$1"
    local accent="$2"
    local splash_dir="./dist/catppuccin-${flavor}-${accent}/Splash"

    mkdir -p "${splash_dir}/contents/splash/images"
    mkdir -p "${splash_dir}/contents/previews"

    # Select the correct logo (Latte uses a light variant)
    if [[ "$flavor" == "latte" ]]; then
        cp "./resources/splash-screen/latte-logo.png" "${splash_dir}/contents/splash/images/Logo.png"
    else
        cp "./resources/splash-screen/logo.png" "${splash_dir}/contents/splash/images/Logo.png"
    fi

    cp "./resources/splash-previews/${flavor}.png" "${splash_dir}/contents/previews/splash.png"
}

# Copy plasma-style static assets into the dist directory
build_plasma_style() {
    local flavor="$1"
    local accent="$2"
    local ps_dir="./dist/catppuccin-${flavor}-${accent}/plasma-style"

    mkdir -p "$ps_dir"
    cp "./resources/plasma-style/plasmarc" "$ps_dir/plasmarc"
}

# -----------------------------------------------------------------------
# Main build
# -----------------------------------------------------------------------

mkdir -p dist

echo "==> Rendering Whiskers templates..."
render_templates

echo "==> Rendering metadata templates with store codes..."
render_metadata_templates

echo "==> Building per-combo assets..."
for flavor in $FLAVORS; do
    for accent in $ACCENTS; do
        echo -n "  Building catppuccin-${flavor}-${accent}..."

        # Copy look-and-feel base (previews)
        cp -r "./resources/look-and-feel/catppuccin-${flavor}-global/." \
              "./dist/catppuccin-${flavor}-${accent}/"

        # Copy both aurorae styles
        build_aurorae_theme "$flavor" "$accent" "modern"
        build_aurorae_theme "$flavor" "$accent" "classic"

        # Copy splash screen static assets
        build_splash_screen "$flavor" "$accent"

        # Copy plasma-style static assets
        build_plasma_style "$flavor" "$accent"

        # Package into tarball (skip if DEBUG is set)
        if [[ -z "${DEBUG:-}" ]]; then
            (
                cd dist
                tar -czf "catppuccin-${flavor}-${accent}.tar.gz" "catppuccin-${flavor}-${accent}"
            )
        fi

        echo " done"
    done
done

echo ""
echo "==> Build complete. Output in ./dist/"
