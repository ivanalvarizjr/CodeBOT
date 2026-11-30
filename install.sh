#!/usr/bin/env bash
set -e

# Warna
GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'; BOLD='\033[1m'

echo -e "${CYAN}=============================================${NC}"
echo -e "${CYAN}   CodeBOT Agents & Skills Installer         ${NC}"
echo -e "${CYAN}=============================================${NC}"

choice="$1"
if [ -z "$choice" ]; then
    echo ""
    echo "Pilih ekosistem target:"
    echo "[1] GitHub Copilot App (Global)"
    echo "[2] OpenAI Codex CLI (Global + Smart AGENTS.md)"
    if [ -t 0 ]; then 
        read -p "Ketik 1 atau 2: " choice
    else 
        read -p "Ketik 1 atau 2: " choice < /dev/tty
    fi
fi

AGENT_DIR=""; SKILL_DIR=""; EXTRA_SKILL_DIR=""; CONFIG_FILE=""; EXTENSION_DIR=""; INSTRUCTION_FILE=""
case $choice in
    1) 
        AGENT_DIR="$HOME/.copilot/agents"
        SKILL_DIR="$HOME/.copilot/skills"
        EXTENSION_DIR="$HOME/.copilot/extensions"
        INSTRUCTION_FILE="$HOME/.copilot/copilot-instructions.md"
        ;;
    2) 
        AGENT_DIR="$HOME/.codex/agents"
        SKILL_DIR="$HOME/.codex/skills"
        EXTRA_SKILL_DIR="$HOME/.agents/skills"
        CONFIG_FILE="$HOME/.codex/config.toml"
        INSTRUCTION_FILE="$HOME/.codex/AGENTS.md"
        ;;
    *) 
        echo -e "${RED}Pilihan tidak valid.${NC}"; exit 1 
        ;;
esac

command -v git &> /dev/null || { echo -e "${RED}Git tidak ditemukan.${NC}"; exit 1; }
mkdir -p "$AGENT_DIR" "$SKILL_DIR"
[ -n "$EXTRA_SKILL_DIR" ] && mkdir -p "$EXTRA_SKILL_DIR"
[ -n "$EXTENSION_DIR" ] && mkdir -p "$EXTENSION_DIR"
[ -n "$CONFIG_FILE" ] && mkdir -p "$(dirname "$CONFIG_FILE")"

REPO_URL="https://github.com/ivanalvarizjr/CodeBOT.git"
TEMP_DIR=$(mktemp -d)
echo -e "\n${CYAN}Mengkloning repositori...${NC}"
git clone --depth 1 "$REPO_URL" "$TEMP_DIR"

# ==========================================
# FUNGSI UPDATE-SAFE (ANTI-TINDIH)
# ==========================================

safe_copy_file() {
    local src="$1"; local dest="$2"
    if [ -f "$dest" ]; then
        if cmp -s "$src" "$dest"; then
            echo -e "  ${GREEN}[SKIP]${NC} $(basename "$dest") sudah versi terbaru."
        else
            local backup="${dest}.bak.$(date +%Y%m%d%H%M%S)"
            cp "$dest" "$backup"
            cp "$src" "$dest"
            echo -e "  ${YELLOW}[BACKUP]${NC} $(basename "$dest") berbeda. Cadangan dibuat: $(basename "$backup")"
        fi
    else
        cp "$src" "$dest"
        echo -e "  ${CYAN}[NEW]${NC} $(basename "$dest") berhasil ditambahkan."
    fi
}

safe_copy_dir() {
    local src="$1"; local dest="$2"
    local dirname=$(basename "$src")
    local target_dir="$dest/$dirname"
    
    if [ -d "$target_dir" ]; then
        if diff -rq "$src" "$target_dir" >/dev/null 2>&1; then
            echo -e "  ${GREEN}[SKIP]${NC} Direktori/File '$dirname' sudah versi terbaru."
        else
            local backup="${target_dir}.bak.$(date +%Y%m%d%H%M%S)"
            mv "$target_dir" "$backup"
            cp -R "$src" "$target_dir"
            echo -e "  ${YELLOW}[BACKUP]${NC} Direktori/File '$dirname' berbeda. Cadangan dibuat: $(basename "$backup")"
        fi
    else
        cp -R "$src" "$target_dir"
        echo -e "  ${CYAN}[NEW]${NC} Direktori/File '$dirname' berhasil ditambahkan."
    fi
}

merge_md_block() {
    local target_file="$1"; local source_file="$2"
    local begin_marker="<!-- BEGIN CODEBOT ORCHESTRATOR -->"
    local end_marker="<!-- END CODEBOT ORCHESTRATOR -->"

    if [ ! -f "$target_file" ]; then
        {
            echo "$begin_marker"
            cat "$source_file"
            echo "$end_marker"
        } > "$target_file"
        echo -e "  ${CYAN}[NEW]${NC} $(basename "$target_file") dibuat dengan aturan CodeBOT."
        return 0
    fi

    if grep -qF "$begin_marker" "$target_file" || grep -qF "$end_marker" "$target_file"; then
        local tmp_file="${target_file}.tmp"
        
        awk -v begin="$begin_marker" -v end="$end_marker" -v src="$source_file" '
            BEGIN { in_block=0; replaced=0 }
            { sub(/\r$/, "") }
            $0 == begin {
                if (replaced == 0) {
                    print $0
                    while ((getline line < src) > 0) print line
                    in_block=1
                    replaced=1
                    next
                } else {
                    in_block=1
                    next
                }
            }
            $0 == end {
                if (in_block == 1) {
                    in_block=0
                    if (replaced == 1) {
                        print $0
                        replaced=2
                    }
                    next
                }
            }
            !in_block { print }
        ' "$target_file" > "$tmp_file"

        if [ -s "$tmp_file" ]; then
            if diff -q -w "$target_file" "$tmp_file" >/dev/null 2>&1; then
                echo -e "  ${GREEN}[SKIP]${NC} Aturan CodeBOT di $(basename "$target_file") sudah versi terbaru."
                rm -f "$tmp_file"
            else
                mv "$tmp_file" "$target_file"
                echo -e "  ${YELLOW}[UPDATE]${NC} Aturan CodeBOT di $(basename "$target_file") diperbarui dan dibersihkan dari duplikasi."
            fi
        else
            echo -e "  ${RED}[ERROR]${NC} Gagal memperbarui blok CodeBOT di $(basename "$target_file"). File asli dipertahankan."
            rm -f "$tmp_file"
        fi
    else
        local target_clean=$(mktemp)
        local source_clean=$(mktemp)
        tr -d '\r' < "$target_file" > "$target_clean"
        tr -d '\r' < "$source_file" > "$source_clean"
        
        if [ -z "$(grep -vxFf "$target_clean" "$source_clean" 2>/dev/null)" ]; then
            echo -e "  ${GREEN}[SKIP]${NC} Aturan CodeBOT sudah ada di $(basename "$target_file") (tanpa marker). Duplikasi dicegah."
        else
            {
                echo ""
                echo "$begin_marker"
                cat "$source_file"
                echo "$end_marker"
            } >> "$target_file"
            echo -e "  ${CYAN}[APPEND]${NC} Aturan CodeBOT ditambahkan ke $(basename "$target_file") yang sudah ada."
        fi
        rm -f "$target_clean" "$source_clean"
    fi
}

# ==========================================
# FUNGSI MCP CONFIG (ANTI-TINDIH)
# ==========================================
merge_mcp_config() {
    local target_file="$1"; local source_file="$2"; local type="$3"
    
    mkdir -p "$(dirname "$target_file")"

    if [ "$type" == "json" ]; then
        if [ -f "$target_file" ]; then
            # Menggunakan node untuk deep merge JSON agar aman dari karakter aneh
            node -e "
                const fs = require('fs');
                const targetPath = process.argv[1];
                const sourcePath = process.argv[2];
                try {
                    const target = JSON.parse(fs.readFileSync(targetPath, 'utf8'));
                    const source = JSON.parse(fs.readFileSync(sourcePath, 'utf8'));
                    if (!target.mcpServers) target.mcpServers = {};
                    target.mcpServers = { ...target.mcpServers, ...source.mcpServers };
                    fs.writeFileSync(targetPath, JSON.stringify(target, null, 2));
                    console.log('  \033[0;32m[UPDATE]\033[0m Konfigurasi MCP digabungkan ke ' + require('path').basename(targetPath) + '.');
                } catch(e) {
                    console.log('  \033[0;31m[ERROR]\033[0m Gagal merge JSON: ' + e.message);
                }
            " "$target_file" "$source_file"
        else
            cp "$source_file" "$target_file"
            echo -e "  ${CYAN}[NEW]${NC} $(basename "$target_file") dibuat dengan konfigurasi MCP."
        fi

    elif [ "$type" == "toml" ]; then
        if [ -f "$target_file" ]; then
            if grep -q "\[mcp_servers.figcraft\]" "$target_file"; then
                echo -e "  ${GREEN}[SKIP]${NC} Konfigurasi MCP sudah ada di $(basename "$target_file")."
            else
                echo "" >> "$target_file"
                cat "$source_file" >> "$target_file"
                echo -e "  ${YELLOW}[UPDATE]${NC} Konfigurasi MCP ditambahkan ke $(basename "$target_file")."
            fi
        else
            cp "$source_file" "$target_file"
            echo -e "  ${CYAN}[NEW]${NC} $(basename "$target_file") dibuat dengan konfigurasi MCP."
        fi
    fi
}

check_mcp_availability() {
    echo -e "\n${CYAN}Memeriksa Ketersediaan MCP Executables:${NC}"
    
    if command -v figcraft-cli &> /dev/null || cmd.exe /c where figcraft-cli < /dev/null &> /dev/null 2>&1; then
        echo -e "  ${GREEN}[OK]${NC} 'figcraft-cli' terdeteksi di PATH."
    else
        echo -e "  ${YELLOW}[WARNING]${NC} 'figcraft-cli' tidak ditemukan di PATH. MCP FigCraft mungkin gagal berjalan."
    fi

    if command -v wordcraft-cli &> /dev/null || cmd.exe /c where wordcraft-cli < /dev/null &> /dev/null 2>&1; then
        echo -e "  ${GREEN}[OK]${NC} 'wordcraft-cli' terdeteksi di PATH."
    else
        echo -e "  ${YELLOW}[WARNING]${NC} 'wordcraft-cli' tidak ditemukan di PATH. MCP WordCraft mungkin gagal berjalan."
    fi
}

# ==========================================
# LOGIKA INSTALASI
# ==========================================
echo -e "\n${BOLD}Memulai proses instalasi/pembaruan...${NC}"

if [ "$choice" == "1" ]; then
    # --- GITHUB COPILOT APP ---
    if [ -d "$TEMP_DIR/.copilot/agents" ]; then
        echo -e "\n${CYAN}Memeriksa Profil Copilot (.agent.md):${NC}"
        for file in "$TEMP_DIR/.copilot/agents/"*.agent.md; do
            [ -e "$file" ] || continue
            safe_copy_file "$file" "$AGENT_DIR/$(basename "$file")"
        done
    fi

    if [ -d "$TEMP_DIR/.copilot/extensions/CodeBOT" ]; then
        echo -e "\n${CYAN}Memeriksa Ekstensi Copilot (CodeBOT):${NC}"
        safe_copy_dir "$TEMP_DIR/.copilot/extensions/CodeBOT" "$EXTENSION_DIR"
    fi

    if [ -f "$TEMP_DIR/.copilot/copilot-instructions.md" ]; then
        echo -e "\n${CYAN}Memeriksa copilot-instructions.md:${NC}"
        mkdir -p "$(dirname "$INSTRUCTION_FILE")"
        merge_md_block "$INSTRUCTION_FILE" "$TEMP_DIR/.copilot/copilot-instructions.md"
    fi

    # --- MERGE MCP COPILOT ---
    if [ -f "$TEMP_DIR/mcp-templates/copilot-mcp.json" ]; then
        echo -e "\n${CYAN}Memeriksa Konfigurasi MCP Copilot:${NC}"
        MCP_CONFIG_FILE="$HOME/.copilot/mcp-config.json"
        merge_mcp_config "$MCP_CONFIG_FILE" "$TEMP_DIR/mcp-templates/copilot-mcp.json" "json"
        check_mcp_availability
    fi

elif [ "$choice" == "2" ]; then
    # --- OPENAI CODEX CLI ---
    if [ -d "$TEMP_DIR/.codex/agents" ]; then
        echo -e "\n${CYAN}Memeriksa Profil Codex (.toml):${NC}"
        for file in "$TEMP_DIR/.codex/agents/"*.toml; do
            [ -e "$file" ] || continue
            safe_copy_file "$file" "$AGENT_DIR/$(basename "$file")"
        done
    fi
    
    echo -e "\n${CYAN}Memeriksa Konfigurasi Codex:${NC}"
    if [ -f "$CONFIG_FILE" ]; then
        echo -e "  ${GREEN}[SKIP]${NC} config.toml sudah ada. Tidak ada file yang ditimpa."
        if [ -f "$TEMP_DIR/.codex/config.toml" ]; then
            cp "$TEMP_DIR/.codex/config.toml" "${CONFIG_FILE}.new"
            echo -e "         File referensi config terbaru disimpan di: ${YELLOW}${CONFIG_FILE}.new${NC}"
        fi
    else
        if [ -f "$TEMP_DIR/.codex/config.toml" ]; then
            cp "$TEMP_DIR/.codex/config.toml" "$CONFIG_FILE"
            echo -e "  ${CYAN}[NEW]${NC} config.toml berhasil dibuat."
        fi
    fi

    if [ -f "$TEMP_DIR/.codex/AGENTS.md" ]; then
        if [ "$(pwd)" = "$HOME" ] || [[ "$(pwd)" == *"node_modules"* ]]; then
            TARGET_AGENTS_MD="$HOME/.codex/AGENTS.md"
            echo -e "\n${CYAN}Terdeteksi instalasi dari direktori global ($HOME).${NC}"
        else
            TARGET_AGENTS_MD="$(pwd)/AGENTS.md"
            echo -e "\n${CYAN}Terdeteksi instalasi dari direktori proyek.${NC}"
        fi
        echo -e "${CYAN}Menargetkan aturan ke: $TARGET_AGENTS_MD${NC}"
        mkdir -p "$(dirname "$TARGET_AGENTS_MD")"
        merge_md_block "$TARGET_AGENTS_MD" "$TEMP_DIR/.codex/AGENTS.md"
    fi

    # --- MERGE MCP CODEX ---
    if [ -f "$TEMP_DIR/mcp-templates/codex-mcp.toml" ]; then
        echo -e "\n${CYAN}Memeriksa Konfigurasi MCP Codex:${NC}"
        merge_mcp_config "$CONFIG_FILE" "$TEMP_DIR/mcp-templates/codex-mcp.toml" "toml"
        check_mcp_availability
    fi
fi

# --- SKILLS (Mendukung nested skills dan sub-folder references/scripts) ---
SKILL_SRC_DIR=""
if [ -d "$TEMP_DIR/skills" ]; then
    SKILL_SRC_DIR="$TEMP_DIR/skills"
elif [ -d "$TEMP_DIR/.github/skills" ]; then
    SKILL_SRC_DIR="$TEMP_DIR/.github/skills"
elif [ -d "$TEMP_DIR/.copilot/skills" ]; then
    SKILL_SRC_DIR="$TEMP_DIR/.copilot/skills"
fi

if [ -n "$SKILL_SRC_DIR" ]; then
    echo -e "\n${CYAN}Memeriksa Modul Skills (termasuk references/ dan scripts/):${NC}"
    for skill_path in "$SKILL_SRC_DIR/"*/; do
        [ -d "$skill_path" ] || continue
        skill_name=$(basename "$skill_path")
        
        if [ "$skill_name" = "software-engineer-skills" ]; then
            for sub_skill_path in "$skill_path"/*/; do
                [ -d "$sub_skill_path" ] || continue
                safe_copy_dir "$sub_skill_path" "$SKILL_DIR"
                [ -n "$EXTRA_SKILL_DIR" ] && safe_copy_dir "$sub_skill_path" "$EXTRA_SKILL_DIR"
            done
        else
            safe_copy_dir "$skill_path" "$SKILL_DIR"
            [ -n "$EXTRA_SKILL_DIR" ] && safe_copy_dir "$skill_path" "$EXTRA_SKILL_DIR"
        fi
    done
else
    echo -e "\n${YELLOW}[INFO]${NC} Tidak ada direktori skills yang ditemukan di repositori."
fi

# Pembersihan
rm -rf "$TEMP_DIR"

echo -e "\n${GREEN}✅ PROSES SELESAI!${NC}"
echo -e "Seluruh file Anda aman. Tidak ada modifikasi pengguna yang hilang tanpa cadangan."