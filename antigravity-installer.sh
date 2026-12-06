#!/usr/bin/env bash
# Antigravity Linux Installer & Updater
# Automatically scrapes latest versions from the official Antigravity download page.

set -e

INSTALL_DIR="/opt"
BIN_DIR="/usr/local/bin"
APP_DIR="/usr/share/applications"
DOWNLOAD_PAGE="https://antigravity.google/download"

# --- Colors for UI ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Check for required tools
for cmd in curl tar sudo tee grep; do
    if ! command -v $cmd &> /dev/null; then
        echo -e "${RED}Error: Required command '$cmd' not found. Please install it via apt.${NC}"
        exit 1
    fi
done

# --- Functions ---

scrape_urls() {
    echo -e "${BLUE}>>> Fetching latest release info from $DOWNLOAD_PAGE...${NC}"
    
    TEMP_HTML=$(mktemp)
    curl -sL --compressed "$DOWNLOAD_PAGE" > "$TEMP_HTML"

    # Scrape URLs
    URL_APP=$(grep -oP 'https://storage\.googleapis\.com/antigravity-public/antigravity-hub/[0-9a-zA-Z.-]+/linux-x64/Antigravity\.tar\.gz' "$TEMP_HTML" | head -n 1)
    URL_IDE=$(grep -oP 'https://edgedl\.me\.gvt1\.com/edgedl/release2/[a-zA-Z0-9]+/antigravity/stable/[0-9a-zA-Z.-]+/linux-x64/Antigravity(?:%20| )IDE\.tar\.gz' "$TEMP_HTML" | head -n 1)

    rm -f "$TEMP_HTML"

    if [ -z "$URL_APP" ] && [ -z "$URL_IDE" ]; then
        echo -e "${RED}Error: Could not scrape download links. The page structure may have changed.${NC}"
        exit 1
    fi

    # Extract version numbers (e.g., 2.38.0, 2.9.0) from the URLs
    VER_APP=$(echo "$URL_APP" | grep -oP 'antigravity-hub/\K[0-9]+\.[0-9]+\.[0-9]+' || echo "unavailable")
    VER_IDE=$(echo "$URL_IDE" | grep -oP 'stable/\K[0-9]+\.[0-9]+\.[0-9]+' || echo "unavailable")
}

install_tarball() {
    local url=$1
    local dest_folder=$2
    local bin_name=$3
    local pretty_name=$4

    if [ -z "$url" ]; then
        echo -e "${RED}Error: Download URL for $pretty_name could not be found on the page!${NC}"
        return 1
    fi

    echo -e "${BLUE}>>> Installing $pretty_name...${NC}"

    # Download
    echo -e "${YELLOW}Downloading tarball...${NC}"
    curl -fL --progress-bar "$url" -o "/tmp/${dest_folder}.tar.gz" || {
        echo -e "${RED}Failed to download $pretty_name.${NC}"
        return 1
    }

    # Extract
    echo -e "${YELLOW}Extracting to $INSTALL_DIR/$dest_folder...${NC}"
    sudo rm -rf "$INSTALL_DIR/$dest_folder"
    sudo mkdir -p "$INSTALL_DIR/$dest_folder"
    sudo tar -xzf "/tmp/${dest_folder}.tar.gz" -C "$INSTALL_DIR/$dest_folder" --strip-components=1

    # Link Binary (Find the executable dynamically in case casing changes, fallback to bin_name)
    echo -e "${YELLOW}Setting up command in $BIN_DIR...${NC}"
    local exec_path=$(find "$INSTALL_DIR/$dest_folder" -maxdepth 1 -type f -executable -iname "*antigravity*" | head -n 1)

    if [ -n "$exec_path" ]; then
        sudo ln -sf "$exec_path" "$BIN_DIR/$bin_name"
    else
        echo -e "${YELLOW}Warning: Executable not found by search. Falling back to default name.${NC}"
        sudo ln -sf "$INSTALL_DIR/$dest_folder/$bin_name" "$BIN_DIR/$bin_name"
    fi

    # Setup GUI Desktop Entry
    echo -e "${YELLOW}Creating Desktop entry...${NC}"
    local desktop_file="$APP_DIR/${dest_folder}.desktop"

    # Use provided icon or fallback to a default system icon
    local icon_path="$INSTALL_DIR/$dest_folder/resources/app/resources/linux/code.png"
    [ ! -f "$icon_path" ] && icon_path="application-default-icon"

    cat <<EOF | sudo tee "$desktop_file" > /dev/null
[Desktop Entry]
Name=$pretty_name
Exec=$BIN_DIR/$bin_name --no-sandbox %U
Terminal=false
Type=Application
Icon=$icon_path
Categories=TextEditor;Development;IDE;
EOF
    sudo update-desktop-database "$APP_DIR" &> /dev/null || true

    # Cleanup
    rm -f "/tmp/${dest_folder}.tar.gz"
    echo -e "${GREEN}SUCCESS: $pretty_name installed successfully!${NC}\n"
}

install_cli() {
    echo -e "${BLUE}>>> Installing Antigravity CLI...${NC}"
    curl -fsSL https://antigravity.google/cli/install.sh | bash
    echo -e "${GREEN}SUCCESS: Antigravity CLI installed successfully!${NC}\n"
}

setup_update_command() {
    # If script is run locally (not piped through curl), copy it to the bin directory
    if [ -f "$0" ] && [ "$0" != "bash" ] && [[ "$0" != *"antigravity-update"* ]]; then
        echo -e "${YELLOW}Installing update command...${NC}"
        sudo cp "$0" "$BIN_DIR/antigravity-update"
        sudo chmod +x "$BIN_DIR/antigravity-update"
        echo -e "${GREEN}System integration complete. Run 'antigravity-update' to update apps in the future.${NC}\n"
    fi
}

update_all() {
    echo -e "${BLUE}>>> Initializing Updater...${NC}"
    scrape_urls
    local updated=false

    echo -e "${BLUE}>>> Checking existing installations...${NC}"

    if [ -d "$INSTALL_DIR/antigravity" ]; then
        install_tarball "$URL_APP" "antigravity" "antigravity" "Antigravity 2.0"
        updated=true
    fi

    if command -v antigravity-cli &> /dev/null; then
        install_cli
        updated=true
    fi

    if [ -d "$INSTALL_DIR/antigravity-ide" ]; then
        install_tarball "$URL_IDE" "antigravity-ide" "antigravity-ide" "Antigravity IDE"
        updated=true
    fi

    if [ "$updated" = false ]; then
        echo -e "${YELLOW}No Antigravity installations found in $INSTALL_DIR or system path to update.${NC}"
    else
        echo -e "${GREEN}Update complete!${NC}"
    fi
    exit 0
}

# --- Main Logic ---

if [ "$1" == "update" ] || [ "$1" == "--update" ] || [[ "$0" == *"antigravity-update"* ]]; then
    update_all
fi

echo -e "${GREEN}==========================================${NC}"
echo -e "${GREEN}   Antigravity Linux Installer (v2.0+)    ${NC}"
echo -e "${GREEN}==========================================${NC}"
echo ""

# Fetch URLs and versions before showing the menu
scrape_urls
echo ""

echo "Select the products to install:"
echo -e "  1) Antigravity 2.0 Desktop App  ${YELLOW}(v${VER_APP})${NC}"
echo -e "  2) Antigravity CLI              ${YELLOW}(latest via official script)${NC}"
echo -e "  3) Antigravity IDE              ${YELLOW}(v${VER_IDE})${NC}"
echo "  4) Install ALL"
echo "  5) Exit"
echo ""
read -p "Enter your choice [1-5]: " choice < /dev/tty

case $choice in
    1)
        install_tarball "$URL_APP" "antigravity" "antigravity" "Antigravity 2.0"
        setup_update_command
        ;;
    2)
        install_cli
        setup_update_command
        ;;
    3)
        install_tarball "$URL_IDE" "antigravity-ide" "antigravity-ide" "Antigravity IDE"
        setup_update_command
        ;;
    4)
        install_tarball "$URL_APP" "antigravity" "antigravity" "Antigravity 2.0"
        install_cli
        install_tarball "$URL_IDE" "antigravity-ide" "antigravity-ide" "Antigravity IDE"
        setup_update_command
        ;;
    5)
        echo "Exiting..."
        exit 0
        ;;
    *)
        echo -e "${RED}Invalid option selected.${NC}"
        exit 1
        ;;
esac

echo -e "${GREEN}Done!${NC}"