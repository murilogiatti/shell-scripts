#!/bin/bash
# =============================================================
#  organizar_por_ano.sh  —  v6
#  Organiza ~/onedrive/Documentos em subpastas por ano,
#  e dentro de cada pasta-ano, organiza arquivos soltos por tipo.
#  Ao final, apaga TODAS as pastas vazias recursivamente.
#
#  Usa sempre data de MODIFICAÇÃO (OneDrive corrompe birthtime).
#
#  CATEGORIAS DE TIPO:
#    Documentos/  → .pdf .doc .docx .xls .xlsx .ppt .pptx .txt
#                   .odt .ods .odp .csv .rtf .md .py .js .html
#                   .css .json .xml .sql .sh .bat .ps1 .text
#    Imagens/     → .jpg .jpeg .png .gif .bmp .webp .svg .tiff
#                   .ico .heic .raw .cr2 .nef
#    Videos/      → .mp4 .mkv .avi .mov .wmv .flv .webm .m4v
#                   .mpg .mpeg .3gp
#    Audio/       → .mp3 .wav .flac .aac .ogg .wma .m4a .opus
#    Backup/      → .ffs_batch .ffs_gui .reg .ini .cfg .conf .bak .log
#    Emails/      → .eml .msg .mbox
#    Instaladores/→ .exe .msi .iso .dmg .deb .rpm .appimage
#    Compactados/ → .zip .rar .7z .tar .gz .bz2 .xz .tar.gz
#    Outros/      → tudo que não se encaixar acima
#
#  REGRAS:
#    • Pastas-ano (2000–2099) na raiz → verificadas e corrigidas
#    • Dentro das pastas-ano: só arquivos soltos são organizados por tipo
#    • Subpastas existentes (Helena/, IRPF_2023/ etc.) → não tocadas
#    • Pastas de tipo não são criadas se não houver arquivos para elas
#    • Pastas vazias em qualquer nível → removidas no passo final
#
#  Uso:
#    bash organizar_por_ano.sh            # simulação
#    bash organizar_por_ano.sh --executar # executa de verdade
# =============================================================

PASTA_ORIGEM="${HOME}/onedrive/Documentos"
MODO_SIMULACAO=true

V="\033[0;32m"; A="\033[1;33m"; AZ="\033[0;34m"; R="\033[0;31m"; CZ="\033[0;37m"; N="\033[0m"

[[ "$1" == "--executar" ]] && MODO_SIMULACAO=false

if $MODO_SIMULACAO; then
    echo -e "${A}⚠  MODO SIMULAÇÃO — nenhum arquivo/pasta será movido ou apagado.${N}"
    echo -e "${A}   Use: bash organizar_por_ano.sh --executar${N}\n"
else
    echo -e "${V}▶  MODO EXECUÇÃO — movendo arquivos e pastas.${N}\n"
fi

echo -e "${AZ}📁 Origem: ${PASTA_ORIGEM}${N}"
echo -e "${AZ}📅 Critério: data de modificação${N}\n"
[[ ! -d "$PASTA_ORIGEM" ]] && echo -e "${R}Erro: pasta não encontrada.${N}" && exit 1

# ---------- Mapeamento de extensões → categoria ----------
categoria_do_arquivo() {
    local nome ext
    nome=$(basename "$1")
    case "${nome,,}" in
        *.tar.gz|*.tar.bz2|*.tar.xz) echo "Compactados"; return ;;
    esac
    ext="${nome##*.}"; ext="${ext,,}"
    case "$ext" in
        pdf|doc|docx|xls|xlsx|ppt|pptx|txt|odt|ods|odp|csv|rtf|md|\
        py|js|ts|html|htm|css|json|sql|sh|bash|bat|ps1|psm1|text)
            echo "Documentos" ;;
        jpg|jpeg|png|gif|bmp|webp|svg|tiff|tif|ico|heic|heif|raw|cr2|nef|arw)
            echo "Imagens" ;;
        mp4|mkv|avi|mov|wmv|flv|webm|m4v|mpg|mpeg|3gp|ts|vob)
            echo "Videos" ;;
        mp3|wav|flac|aac|ogg|wma|m4a|opus|aiff|mid|midi)
            echo "Audio" ;;
        ffs_batch|ffs_gui|ffs_real|reg|ini|cfg|conf|bak|log|toml|yaml|yml)
            echo "Backup" ;;
        eml|msg|mbox)
            echo "Emails" ;;
        exe|msi|iso|dmg|deb|rpm|appimage|apk|pkg)
            echo "Instaladores" ;;
        zip|rar|7z|tar|gz|bz2|xz|zst|cab|ace)
            echo "Compactados" ;;
        *)
            echo "Outros" ;;
    esac
}

# ---------- Funções gerais ----------

get_ano_modificacao() {
    local ts
    ts=$(stat --format="%Y" "$1" 2>/dev/null)
    date -d "@${ts}" "+%Y" 2>/dev/null
}

ano_mais_recente_na_pasta() {
    local pasta="$1" ts_max=0 ts
    while IFS= read -r -d '' arq; do
        ts=$(stat --format="%Y" "$arq" 2>/dev/null)
        [[ -n "$ts" && "$ts" -gt "$ts_max" ]] && ts_max="$ts"
    done < <(find "$pasta" -type f -print0 2>/dev/null)
    if [[ "$ts_max" -gt 0 ]]; then
        date -d "@${ts_max}" "+%Y" 2>/dev/null
    else
        get_ano_modificacao "$pasta"
    fi
}

calcular_ano() {
    local item="$1"
    if [[ -f "$item" ]]; then
        get_ano_modificacao "$item"
    elif [[ -d "$item" ]]; then
        local qtd
        qtd=$(find "$item" -maxdepth 1 -type f 2>/dev/null | wc -l)
        if [[ "$qtd" -gt 0 ]]; then
            ano_mais_recente_na_pasta "$item"
        else
            get_ano_modificacao "$item"
        fi
    fi
}

mover_item() {
    local item="$1" destino_dir="$2"
    local nome destino_final
    nome=$(basename "$item")
    destino_final="${destino_dir}/${nome}"

    if [[ -e "$destino_final" ]]; then
        local base ext contador=1
        if [[ -d "$item" ]]; then
            base="$nome"
            while [[ -e "${destino_dir}/${base}_${contador}" ]]; do ((contador++)); done
            destino_final="${destino_dir}/${base}_${contador}"
        else
            base="${nome%.*}"; ext="${nome##*.}"
            [[ "$base" == "$ext" ]] && ext="" || ext=".${ext}"
            while [[ -e "${destino_dir}/${base}_${contador}${ext}" ]]; do ((contador++)); done
            destino_final="${destino_dir}/${base}_${contador}${ext}"
        fi
        echo -e "        ${A}⚠  Renomeado: $(basename "$destino_final")${N}"
    fi

    if ! $MODO_SIMULACAO; then
        mkdir -p "$destino_dir"
        mv "$item" "$destino_final"
    fi
}

PASTAS_TIPO="Documentos Imagens Videos Audio Backup Emails Instaladores Compactados Outros"
eh_pasta_tipo() {
    local nome="$1"
    for t in $PASTAS_TIPO; do [[ "$nome" == "$t" ]] && return 0; done
    return 1
}

# ---------- Contadores ----------
movidos_ano=0; corrigidos_ano=0; movidos_tipo=0; erros=0; vazias=0

# ==========================================================
# PASSO 1 — Itens soltos na raiz (não são pastas-ano)
# ==========================================================
echo -e "${AZ}━━━ PASSO 1: RAIZ — itens fora de pastas-ano ━━━━━━━━━━━━━━━━━${N}"

while IFS= read -r -d '' item; do
    nome=$(basename "$item")
    if [[ -d "$item" && "$nome" =~ ^[0-9]{4}$ && "$nome" -ge 2000 && "$nome" -le 2099 ]]; then
        continue
    fi
    ano=$(calcular_ano "$item")
    if [[ -z "$ano" ]]; then
        echo -e "  ${R}✗ Sem ano: ${nome}${N}"; ((erros++)); continue
    fi
    tipo=$([[ -d "$item" ]] && echo "pasta" || echo "arquivo")
    echo -e "  ${V}→${N} [${ano}] (${tipo}) ${nome}"
    mover_item "$item" "${PASTA_ORIGEM}/${ano}"
    ((movidos_ano++))
done < <(find "$PASTA_ORIGEM" -maxdepth 1 \( -type f -o -type d ! -path "$PASTA_ORIGEM" \) -print0)

# ==========================================================
# PASSO 2 — Verificar/corrigir anos + organizar por tipo
# ==========================================================
echo ""
echo -e "${AZ}━━━ PASSO 2: VERIFICANDO ANOS E ORGANIZANDO POR TIPO ━━━━━━━━━${N}"

while IFS= read -r -d '' pasta_ano; do
    ano_pasta=$(basename "$pasta_ano")
    [[ ! "$ano_pasta" =~ ^[0-9]{4}$ ]] && continue
    [[ "$ano_pasta" -lt 2000 || "$ano_pasta" -gt 2099 ]] && continue

    echo -e "\n  ${AZ}📂 ${ano_pasta}/${N}"

    # 2a: corrigir itens no ano errado
    while IFS= read -r -d '' item; do
        nome=$(basename "$item")
        [[ -d "$item" ]] && eh_pasta_tipo "$nome" && continue
        ano_correto=$(calcular_ano "$item")
        if [[ -z "$ano_correto" ]]; then
            echo -e "    ${R}✗ Sem ano: ${nome}${N}"; ((erros++)); continue
        fi
        if [[ "$ano_correto" != "$ano_pasta" ]]; then
            echo -e "    ${A}✗ ANO ERRADO${N} — ${nome}  ${R}${ano_pasta}${N} → ${V}${ano_correto}${N}"
            mover_item "$item" "${PASTA_ORIGEM}/${ano_correto}"
            ((corrigidos_ano++))
        fi
    done < <(find "$pasta_ano" -maxdepth 1 \( -type f -o -type d ! -path "$pasta_ano" \) -print0)

    # 2b: organizar arquivos soltos por tipo
    while IFS= read -r -d '' arquivo; do
        nome=$(basename "$arquivo")
        categoria=$(categoria_do_arquivo "$arquivo")
        echo -e "    ${V}→${N} ${categoria}/ — ${nome}"
        mover_item "$arquivo" "${pasta_ano}/${categoria}"
        ((movidos_tipo++))
    done < <(find "$pasta_ano" -maxdepth 1 -type f -print0)

done < <(find "$PASTA_ORIGEM" -maxdepth 1 -type d ! -path "$PASTA_ORIGEM" -print0 | sort -z)

# ==========================================================
# PASSO 3 — Apagar TODAS as pastas vazias recursivamente
# ==========================================================
echo ""
echo -e "${AZ}━━━ PASSO 3: APAGANDO PASTAS VAZIAS ━━━━━━━━━━━━━━━━━━━━━━━━${N}"

# find -depth garante que subpastas são avaliadas antes das pai
while IFS= read -r -d '' pasta; do
    # Não apaga a raiz
    [[ "$pasta" == "$PASTA_ORIGEM" ]] && continue

    qtd=$(find "$pasta" -mindepth 1 2>/dev/null | wc -l)
    if [[ "$qtd" -eq 0 ]]; then
        echo -e "  ${A}🗑  ${pasta#$PASTA_ORIGEM/}${N}"
        $MODO_SIMULACAO || rmdir "$pasta"
        ((vazias++))
    fi
done < <(find "$PASTA_ORIGEM" -mindepth 1 -type d -print0 | sort -zr)
# sort -zr = ordem reversa: subpastas mais profundas primeiro

[[ "$vazias" -eq 0 ]] && echo -e "  ${CZ}Nenhuma pasta vazia encontrada.${N}"

# ---------- Resumo ----------
echo ""
echo -e "${AZ}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${N}"
echo -e "  📅 Movidos para ano correto : ${movidos_ano}"
echo -e "  🔀 Anos corrigidos          : ${corrigidos_ano}"
echo -e "  🗂  Organizados por tipo     : ${movidos_tipo}"
echo -e "  🗑  Pastas vazias apagadas   : ${vazias}"
echo -e "  ❌ Erros                    : ${erros}"

if $MODO_SIMULACAO; then
    echo ""
    echo -e "${A}Simulação concluída. Para executar:${N}"
    echo -e "  ${V}bash organizar_por_ano.sh --executar${N}"
fi
echo ""
