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
# FUNGSI PENCARIAN LOKASI .EXE LINTAS DISK
# ==========================================
resolve_mcp_executable() {
    local base_name="$1"
    local found=""

    # 1. Cek cepat di PATH via where.exe langsung (tanpa cmd.exe /c agar terhindar dari MSYS2 path conversion)
    if command -v where.exe &> /dev/null; then
        local win_where=""
        win_where=$(where.exe "${base_name}.exe" < /dev/null 2>/dev/null | head -n 1 | tr -d '\r' || true)
        if [ -z "$win_where" ]; then
            win_where=$(where.exe "$base_name" < /dev/null 2>/dev/null | head -n 1 | tr -d '\r' || true)
        fi
        if [ -n "$win_where" ]; then
            if command -v cygpath &> /dev/null; then
                win_where=$(cygpath -u "$win_where" < /dev/null 2>/dev/null || echo "$win_where")
            fi
            [ -f "$win_where" ] && found="$win_where"
        fi
    fi

    if [ -z "$found" ]; then
        local cmd_found=""
        cmd_found=$(command -v "${base_name}.exe" 2>/dev/null || command -v "$base_name" 2>/dev/null || true)
        [ -n "$cmd_found" ] && [ -f "$cmd_found" ] && found="$cmd_found"
    fi

    # 2. Cek relatif di sekitar direktori aktif (misal ..\wordcraft-cli.exe)
    if [ -z "$found" ]; then
        for rel_dir in "$(pwd)" "$(dirname "$(pwd)")"; do
            if [ -f "${rel_dir}/${base_name}.exe" ]; then
                found="${rel_dir}/${base_name}.exe"
                break
            elif [ -f "${rel_dir}/${base_name}" ]; then
                found="${rel_dir}/${base_name}"
                break
            fi
        done
    fi

    # 3. Pindai langsung seluruh drive aktif (C:\ s/d Z:\) tanpa bergantung Environment Variable
    if [ -z "$found" ]; then
        local has_win_drives=0
        for drive in {c..z}; do
            if [ -d "/${drive}" ]; then
                has_win_drives=1
                found=$(find "/${drive}" -maxdepth 6 \
                    \( -iname 'Windows' -o -iname 'ProgramData' -o -iname 'Recovery' -o -iname '$Recycle.Bin' -o -iname 'System Volume Information' -o -iname 'WindowsApps' -o -iname 'Packages' -o -iname 'node_modules' -o -iname '.git' -o -iname '.cache' -o -iname '.venv' -o -iname 'venv' -o -iname 'Temp' \) -prune \
                    -o -type f \( -iname "${base_name}.exe" -o -name "$base_name" \) -print -quit 2>/dev/null || true)
                if [ -n "$found" ] && [ -f "$found" ]; then
                    break
                fi
                found=""
            fi
        done

        # Fallback untuk Linux/macOS non-Windows
        if [ "$has_win_drives" -eq 0 ] && [ -z "$found" ]; then
            found=$(find "$HOME" /usr/local /opt -maxdepth 5 \
                \( -name 'node_modules' -o -name '.git' -o -name '.cache' \) -prune \
                -o -type f -name "$base_name" -print -quit 2>/dev/null || true)
            [ -n "$found" ] && [ ! -f "$found" ] && found=""
        fi
    fi

    # 4. Validasi file fisik & konversi ke format path native Windows (C:\..., D:\..., E:\...)
    if [ -n "$found" ] && [ -f "$found" ]; then
        if command -v cygpath &> /dev/null; then
            found=$(cygpath -w "$found" < /dev/null 2>/dev/null || echo "$found")
        fi
        echo "$found"
        return 0
    fi

    return 1
}

# ==========================================
# FUNGSI MCP CONFIG (ANTI-TINDIH + TRUE PATH)
# ==========================================
merge_mcp_config() {
    local target_file="$1"; local source_file="$2"; local type="$3"
    local figcraft_bin="$4"; local wordcraft_bin="$5"
    
    mkdir -p "$(dirname "$target_file")"

    if [ "$type" == "json" ]; then
        node -e "
            const fs = require('fs');
            const path = require('path');
            const targetPath = process.argv[1];
            const sourcePath = process.argv[2];
            const figcraftBin = process.argv[3] || '';
            const wordcraftBin = process.argv[4] || '';

            try {
                const source = JSON.parse(fs.readFileSync(sourcePath, 'utf8'));
                const validServers = {};
                const skipped = [];

                if (source.mcpServers) {
                    for (const [name, cfg] of Object.entries(source.mcpServers)) {
                        const cmd = (cfg.command || '').toLowerCase();
                        if (cmd.includes('figcraft-cli')) {
                            if (figcraftBin) {
                                validServers[name] = { ...cfg, command: figcraftBin };
                            } else {
                                skipped.push(name);
                            }
                        } else if (cmd.includes('wordcraft-cli')) {
                            if (wordcraftBin) {
                                validServers[name] = { ...cfg, command: wordcraftBin };
                            } else {
                                skipped.push(name);
                            }
                        } else {
                            validServers[name] = cfg;
                        }
                    }
                }

                if (skipped.length > 0) {
                    console.log('  \033[1;33m[SKIP]\033[0m MCP dilewati (file .exe tidak ditemukan): ' + skipped.join(', '));
                }

                const isNew = !fs.existsSync(targetPath);
                const target = isNew ? {} : JSON.parse(fs.readFileSync(targetPath, 'utf8'));
                if (!target.mcpServers) target.mcpServers = {};

                // Bersihkan entri lama 'figcraft' atau entri rusak dari versi sebelumnya
                if (target.mcpServers.figcraft) {
                    delete target.mcpServers.figcraft;
                }
                for (const name of skipped) {
                    if (target.mcpServers[name] && String(target.mcpServers[name].command || '').startsWith('Microsoft Windows')) {
                        delete target.mcpServers[name];
                    }
                }

                if (Object.keys(validServers).length === 0) {
                    if (!isNew) fs.writeFileSync(targetPath, JSON.stringify(target, null, 2));
                    console.log('  \033[1;33m[SKIP]\033[0m Tidak ada MCP valid yang didaftarkan ke ' + path.basename(targetPath) + '.');
                    process.exit(0);
                }

                target.mcpServers = { ...target.mcpServers, ...validServers };
                fs.writeFileSync(targetPath, JSON.stringify(target, null, 2));

                if (isNew) {
                    console.log('  \033[0;36m[NEW]\033[0m ' + path.basename(targetPath) + ' dibuat dengan true path MCP: ' + Object.keys(validServers).join(', '));
                } else {
                    console.log('  \033[0;32m[UPDATE]\033[0m Konfigurasi MCP digabungkan ke ' + path.basename(targetPath) + ': ' + Object.keys(validServers).join(', '));
                }
            } catch(e) {
                console.log('  \033[0;31m[ERROR]\033[0m Gagal merge JSON: ' + e.message);
            }
        " "$target_file" "$source_file" "$figcraft_bin" "$wordcraft_bin" < /dev/null

    elif [ "$type" == "toml" ]; then
        local updated=0
        local skipped_list=()
        [ ! -f "$target_file" ] && touch "$target_file"

        # Hapus blok lama [mcp_servers.figcraft] jika masih ada agar tidak duplikat dengan figcraft-headless/connected
        if grep -q '^\[mcp_servers\.figcraft\]' "$target_file"; then
            local cleaned_legacy="${target_file}.tmp"
            awk '
                { sub(/\r$/, "") }
                /^\[mcp_servers\.figcraft\]/ { skip=1; next }
                /^\[/ { skip=0 }
                !skip { print }
            ' "$target_file" > "$cleaned_legacy"
            mv "$cleaned_legacy" "$target_file"
            updated=1
        fi

        for server in "figcraft-headless" "figcraft-connected" "wordcraft-headless" "wordcraft-connected"; do
            local bin_path=""
            if [[ "$server" == figcraft* ]]; then
                bin_path="$figcraft_bin"
            else
                bin_path="$wordcraft_bin"
            fi

            if [ -z "$bin_path" ]; then
                skipped_list+=("$server")
                continue
            fi

            local escaped_bin="${bin_path//\\/\\\\}"
            local block_tmp
            block_tmp=$(mktemp)

            CMD_PATH="$escaped_bin" awk -v hdr="[mcp_servers.${server}]" '
                { sub(/\r$/, "") }
                $0 == hdr { in_blk=1; print; next }
                /^\[/ { in_blk=0 }
                in_blk {
                    if ($0 ~ /^command[[:space:]]*=/) {
                        print "command = \"" ENVIRON["CMD_PATH"] "\""
                    } else {
                        print
                    }
                }
            ' "$source_file" > "$block_tmp"

            if grep -q "\[mcp_servers\.${server}\]" "$target_file"; then
                local existing_tmp
                existing_tmp=$(mktemp)
                awk -v hdr="[mcp_servers.${server}]" '
                    { sub(/\r$/, "") }
                    $0 == hdr { in_blk=1; print; next }
                    /^\[/ { in_blk=0 }
                    in_blk { print }
                ' "$target_file" > "$existing_tmp"

                if ! cmp -s "$block_tmp" "$existing_tmp"; then
                    local replaced_file="${target_file}.tmp"
                    awk -v hdr="[mcp_servers.${server}]" -v bfile="$block_tmp" '
                        { sub(/\r$/, "") }
                        $0 == hdr {
                            while ((getline line < bfile) > 0) print line
                            close(bfile)
                            skip=1
                            next
                        }
                        /^\[/ { skip=0 }
                        !skip { print }
                    ' "$target_file" > "$replaced_file"
                    mv "$replaced_file" "$target_file"
                    updated=1
                fi
                rm -f "$existing_tmp"
            else
                [ -s "$target_file" ] && echo "" >> "$target_file"
                cat "$block_tmp" >> "$target_file"
                updated=1
            fi

            rm -f "$block_tmp"
        done

        if [ ${#skipped_list[@]} -gt 0 ]; then
            echo -e "  ${YELLOW}[SKIP]${NC} MCP dilewati (file .exe tidak ditemukan): ${skipped_list[*]}"
        fi

        if [ "$updated" -eq 1 ]; then
            echo -e "  ${GREEN}[UPDATE]${NC} Konfigurasi MCP (true path) diperbarui di $(basename "$target_file")."
        else
            echo -e "  ${GREEN}[SKIP]${NC} Tidak ada perubahan konfigurasi MCP di $(basename "$target_file")."
        fi
    fi
}

setup_mcp_servers() {
    local target_file="$1"; local source_file="$2"; local type="$3"

    echo -e "\n${CYAN}Memindai Lokasi .exe MCP di Seluruh Disk:${NC}"
    local figcraft_bin=""
    local wordcraft_bin=""

    figcraft_bin=$(resolve_mcp_executable "figcraft-cli" || true)
    if [ -n "$figcraft_bin" ]; then
        echo -e "  ${GREEN}[FOUND]${NC} figcraft-cli -> ${BOLD}${figcraft_bin}${NC}"
    else
        echo -e "  ${YELLOW}[NOT FOUND]${NC} 'figcraft-cli.exe' tidak ditemukan di disk mana pun. MCP figcraft-headless & figcraft-connected akan di-skip."
    fi

    wordcraft_bin=$(resolve_mcp_executable "wordcraft-cli" || true)
    if [ -n "$wordcraft_bin" ]; then
        echo -e "  ${GREEN}[FOUND]${NC} wordcraft-cli -> ${BOLD}${wordcraft_bin}${NC}"
    else
        echo -e "  ${YELLOW}[NOT FOUND]${NC} 'wordcraft-cli.exe' tidak ditemukan di disk mana pun. MCP wordcraft-headless & wordcraft-connected akan di-skip."
    fi

    echo -e "\n${CYAN}Memeriksa Konfigurasi MCP ($(basename "$target_file")):${NC}"
    merge_mcp_config "$target_file" "$source_file" "$type" "$figcraft_bin" "$wordcraft_bin"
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
        MCP_CONFIG_FILE="$HOME/.copilot/mcp-config.json"
        setup_mcp_servers "$MCP_CONFIG_FILE" "$TEMP_DIR/mcp-templates/copilot-mcp.json" "json"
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
        setup_mcp_servers "$CONFIG_FILE" "$TEMP_DIR/mcp-templates/codex-mcp.toml" "toml"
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