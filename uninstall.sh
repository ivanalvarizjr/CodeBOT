#!/usr/bin/env bash
set -e

# Warna
GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'; BOLD='\033[1m'

echo -e "${CYAN}=============================================${NC}"
echo -e "${CYAN}   CodeBOT Agents & Skills Uninstaller       ${NC}"
echo -e "${CYAN}=============================================${NC}"

choice="$1"
if [ -z "$choice" ]; then
    echo ""
    echo "Pilih ekosistem yang ingin di-uninstall:"
    echo "[1] GitHub Copilot App"
    echo "[2] OpenAI Codex CLI"
    echo "[3] Keduanya (Copilot & Codex)"
    if [ -t 0 ]; then 
        read -p "Ketik 1, 2, atau 3: " choice
    else 
        read -p "Ketik 1, 2, atau 3: " choice < /dev/tty
    fi
fi

if [ "$choice" != "1" ] && [ "$choice" != "2" ] && [ "$choice" != "3" ]; then
    echo -e "${RED}Pilihan tidak valid. Proses dibatalkan.${NC}"
    exit 1
fi

command -v git &> /dev/null || { echo -e "${RED}Git tidak ditemukan.${NC}"; exit 1; }

# Fungsi untuk menghapus Managed Block di Markdown
remove_md_block() {
    local target_file="$1"
    local begin_marker="<!-- BEGIN CODEBOT ORCHESTRATOR -->"
    local end_marker="<!-- END CODEBOT ORCHESTRATOR -->"

    if [ ! -f "$target_file" ]; then
        return 0
    fi

    if grep -qF "$begin_marker" "$target_file" || grep -qF "$end_marker" "$target_file"; then
        local tmp_file="${target_file}.tmp"
        
        awk -v begin="$begin_marker" -v end="$end_marker" '
            { sub(/\r$/, "") }
            $0 == begin { skip=1; next }
            $0 == end { skip=0; next }
            !skip { print }
        ' "$target_file" > "$tmp_file"
        
        if grep -q '[^[:space:]]' "$tmp_file"; then
            mv "$tmp_file" "$target_file"
            echo -e "  ${GREEN}[CLEANED]${NC} Aturan CodeBOT dihapus dari $(basename "$target_file")."
        else
            rm "$target_file" "$tmp_file"
            echo -e "  ${CYAN}[DELETED]${NC} $(basename "$target_file") kosong dan telah dihapus."
        fi
    fi
}

# ==========================================
# FUNGSI MCP CLEANUP (ANTI-RUSAK)
# ==========================================
remove_mcp_copilot() {
    local target_file="$HOME/.copilot/mcp-config.json"
    if [ -f "$target_file" ]; then
        echo -e "\n${CYAN}Membersihkan Konfigurasi MCP Copilot:${NC}"
        node -e "
            const fs = require('fs');
            const targetPath = process.argv[1];
            try {
                const data = JSON.parse(fs.readFileSync(targetPath, 'utf8'));
                let changed = false;
                if (data.mcpServers) {
                    const targets = ['figcraft', 'figcraft-headless', 'figcraft-connected', 'wordcraft-headless', 'wordcraft-connected'];
                    for (const key of targets) {
                        if (data.mcpServers[key]) { delete data.mcpServers[key]; changed = true; }
                    }
                }
                if (changed) {
                    fs.writeFileSync(targetPath, JSON.stringify(data, null, 2));
                    console.log('  \033[0;32m[CLEANED]\033[0m Konfigurasi MCP CodeBOT dihapus dari mcp-config.json.');
                } else {
                    console.log('  \033[0;33m[SKIP]\033[0m Tidak ada konfigurasi MCP CodeBOT yang ditemukan.');
                }
            } catch(e) {
                console.log('  \033[0;31m[ERROR]\033[0m Gagal membaca mcp-config.json.');
            }
        " "$target_file" < /dev/null
    fi
}

remove_mcp_codex() {
    local target_file="$HOME/.codex/config.toml"
    if [ -f "$target_file" ]; then
        echo -e "\n${CYAN}Membersihkan Konfigurasi MCP Codex:${NC}"
        # Menggunakan awk untuk menghapus spesifik block TOML
        awk '
            { sub(/\r$/, "") }
            /^\[mcp_servers\.figcraft\]/ { skip=1; next }
            /^\[mcp_servers\.figcraft-headless\]/ { skip=1; next }
            /^\[mcp_servers\.figcraft-connected\]/ { skip=1; next }
            /^\[mcp_servers\.wordcraft-headless\]/ { skip=1; next }
            /^\[mcp_servers\.wordcraft-connected\]/ { skip=1; next }
            /^\[/ { skip=0 }
            !skip { print }
        ' "$target_file" > "${target_file}.tmp"
        
        if ! cmp -s "$target_file" "${target_file}.tmp"; then
            mv "${target_file}.tmp" "$target_file"
            echo -e "  ${GREEN}[CLEANED]${NC} Konfigurasi MCP CodeBOT dihapus dari config.toml."
        else
            rm -f "${target_file}.tmp"
            echo -e "  ${YELLOW}[SKIP]${NC} Tidak ada konfigurasi MCP CodeBOT di config.toml."
        fi
    fi
}

REPO_URL="https://github.com/ivanalvarizjr/CodeBOT.git"
TEMP_DIR=$(mktemp -d)
echo -e "\n${CYAN}Mengambil daftar file CodeBOT dari repositori...${NC}"
git clone --depth 1 "$REPO_URL" "$TEMP_DIR" < /dev/null &>/dev/null

# Menentukan direktori sumber Skills di repo
SKILL_SRC_DIR=""
if [ -d "$TEMP_DIR/skills" ]; then
    SKILL_SRC_DIR="$TEMP_DIR/skills"
elif [ -d "$TEMP_DIR/.github/skills" ]; then
    SKILL_SRC_DIR="$TEMP_DIR/.github/skills"
elif [ -d "$TEMP_DIR/.copilot/skills" ]; then
    SKILL_SRC_DIR="$TEMP_DIR/.copilot/skills"
fi

# ==========================================
# UNINSTALL GITHUB COPILOT
# ==========================================
if [ "$choice" == "1" ] || [ "$choice" == "3" ]; then
    echo -e "\n${BOLD}Memproses uninstall GitHub Copilot App...${NC}"
    COPILOT_DIR="$HOME/.copilot"

    # 1. Hapus Agents
    if [ -d "$TEMP_DIR/.copilot/agents" ]; then
        for file in "$TEMP_DIR/.copilot/agents/"*.agent.md; do
            [ -e "$file" ] || continue
            filename=$(basename "$file")
            if [ -f "$COPILOT_DIR/agents/$filename" ]; then
                rm "$COPILOT_DIR/agents/$filename"
                echo -e "  ${RED}[REMOVED]${NC} Agen $filename"
            fi
        done
    fi

    # 2. Hapus Extensions
    if [ -d "$COPILOT_DIR/extensions/CodeBOT" ]; then
        rm -rf "$COPILOT_DIR/extensions/CodeBOT"
        echo -e "  ${RED}[REMOVED]${NC} Ekstensi CodeBOT"
    fi

    # 3. Bersihkan copilot-instructions.md
    remove_md_block "$COPILOT_DIR/copilot-instructions.md"

    # 4. Hapus Skills
    if [ -n "$SKILL_SRC_DIR" ]; then
        for skill_path in "$SKILL_SRC_DIR/"*/; do
            [ -d "$skill_path" ] || continue
            skill_name=$(basename "$skill_path")
            
            if [ "$skill_name" = "software-engineer-skills" ]; then
                for sub_skill_path in "$skill_path"/*/; do
                    [ -d "$sub_skill_path" ] || continue
                    sub_skill_name=$(basename "$sub_skill_path")
                    if [ -d "$COPILOT_DIR/skills/$sub_skill_name" ]; then
                        rm -rf "$COPILOT_DIR/skills/$sub_skill_name"
                        echo -e "  ${RED}[REMOVED]${NC} Skill $sub_skill_name"
                    fi
                done
            else
                if [ -d "$COPILOT_DIR/skills/$skill_name" ]; then
                    rm -rf "$COPILOT_DIR/skills/$skill_name"
                    echo -e "  ${RED}[REMOVED]${NC} Skill $skill_name (beserta references/scripts)"
                fi
            fi
        done
    fi

    # 5. Bersihkan MCP Copilot
    remove_mcp_copilot
fi

# ==========================================
# UNINSTALL OPENAI CODEX CLI
# ==========================================
if [ "$choice" == "2" ] || [ "$choice" == "3" ]; then
    echo -e "\n${BOLD}Memproses uninstall OpenAI Codex CLI...${NC}"
    CODEX_DIR="$HOME/.codex"

    # 1. Hapus Agents TOML
    if [ -d "$TEMP_DIR/.codex/agents" ]; then
        for file in "$TEMP_DIR/.codex/agents/"*.toml; do
            [ -e "$file" ] || continue
            filename=$(basename "$file")
            if [ -f "$CODEX_DIR/agents/$filename" ]; then
                rm "$CODEX_DIR/agents/$filename"
                echo -e "  ${RED}[REMOVED]${NC} Agen $filename"
            fi
        done
    fi

    # 2. Bersihkan AGENTS.md
    remove_md_block "$CODEX_DIR/AGENTS.md"
    if [ -f "$(pwd)/AGENTS.md" ] && [[ "$(pwd)" != *"node_modules"* ]]; then
        remove_md_block "$(pwd)/AGENTS.md"
    fi

    # 3. Hapus Skills
    if [ -n "$SKILL_SRC_DIR" ]; then
        for skill_path in "$SKILL_SRC_DIR/"*/; do
            [ -d "$skill_path" ] || continue
            skill_name=$(basename "$skill_path")
            
            if [ "$skill_name" = "software-engineer-skills" ]; then
                for sub_skill_path in "$skill_path"/*/; do
                    [ -d "$sub_skill_path" ] || continue
                    sub_skill_name=$(basename "$sub_skill_path")
                    if [ -d "$CODEX_DIR/skills/$sub_skill_name" ]; then
                        rm -rf "$CODEX_DIR/skills/$sub_skill_name"
                        echo -e "  ${RED}[REMOVED]${NC} Skill $sub_skill_name (Codex)"
                    fi
                    if [ -d "$HOME/.agents/skills/$sub_skill_name" ]; then
                        rm -rf "$HOME/.agents/skills/$sub_skill_name"
                        echo -e "  ${RED}[REMOVED]${NC} Skill $sub_skill_name (Agents)"
                    fi
                done
            else
                if [ -d "$CODEX_DIR/skills/$skill_name" ]; then
                    rm -rf "$CODEX_DIR/skills/$skill_name"
                    echo -e "  ${RED}[REMOVED]${NC} Skill $skill_name (Codex)"
                fi
                if [ -d "$HOME/.agents/skills/$skill_name" ]; then
                    rm -rf "$HOME/.agents/skills/$skill_name"
                    echo -e "  ${RED}[REMOVED]${NC} Skill $skill_name (Agents)"
                fi
            fi
        done
    fi

    # 4. Bersihkan MCP Codex
    remove_mcp_codex

    echo -e "\n  ${YELLOW}[PERHATIAN]${NC} File ~/.codex/config.toml TIDAK dihapus sepenuhnya."
    echo -e "  Hanya konfigurasi MCP CodeBOT yang dibersihkan."
fi

rm -rf "$TEMP_DIR"

echo -e "\n${GREEN}✅ PROSES UNINSTALL SELESAI!${NC}"
echo -e "Seluruh file CodeBOT telah dihapus. Konfigurasi pribadi Anda aman."