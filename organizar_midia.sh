#!/bin/bash
# =============================================================
#  organizar_midia.sh  —  v2
#  Organiza ~/onedrive/Imagens/ em subpastas por ano.
#
#  Usa sempre data de MODIFICAÇÃO (OneDrive corrompe birthtime).
#
#  CATEGORIAS:
#    Imagens/  → .jpg .jpeg .png .gif .bmp .webp .tiff .tif
#                .ico .heic .heif .raw .cr2 .nef .arw .svg
#    Videos/   → .mp4 .mkv .avi .mov .wmv .flv .webm .m4v
#                .mpg .mpeg .3gp .ts .vob
#    Audio/    → .mp3 .wav .flac .aac .ogg .wma .m4a .opus
#    Outros/   → tudo que não for mídia
#
#  REGRAS:
#    • Varre até 2 níveis de profundidade (rápido, sem travar)
#    • Subpastas com nome (ex: Viagem_Europa/) → movidas para o ano
#      do arquivo mais recente dentro delas (até 2 níveis)
#    • Pastas já nomeadas como ano (2000–2099) → verificadas e corrigidas
#    • Pastas vazias → NÃO são apagadas
#
#  Uso:
#    bash organizar_midia.sh            # simulação
#    bash organizar_midia.sh --executar # executa de verdade
# =============================================================

# =============================================================
#  organizar_midia.sh  —  v3
#  Organiza uma pasta de mídia em subpastas por ano e categoria.
#
#  Usa sempre data de MODIFICAÇÃO para determinar o ano.
#
#  CATEGORIAS:
#    Imagens/  → .jpg .jpeg .png .gif .bmp .webp .tiff .tif
#                .ico .heic .heif .raw .cr2 .nef .arw .svg
#    Videos/   → .mp4 .mkv .avi .mov .wmv .flv .webm .m4v
#                .mpg .mpeg .3gp .ts .vob
#    Audio/    → .mp3 .wav .flac .aac .ogg .wma .m4a .opus
#    Outros/   → tudo que não for mídia
#
#  REGRAS:
#    • Varre até 2 níveis de profundidade.
#    • Subpastas são movidas para o ano do arquivo mais recente dentro delas.
#    • Pastas já nomeadas como ano (2000–2099) são verificadas.
#
#  Uso:
#    bash organizar_midia.sh /caminho/para/suas/fotos         # simulação
#    bash organizar_midia.sh /caminho/para/suas/fotos --executar # executa
# =============================================================

# --- Processamento de Argumentos ---
PASTA_ORIGEM=""
MODO_SIMULACAO=true

for arg in "$@"; do
    if [[ "$arg" == "--executar" ]]; then
        MODO_SIMULACAO=false
    elif [[ -z "$PASTA_ORIGEM" ]]; then
        PASTA_ORIGEM="$arg"
    fi
done

# Validar se a pasta de origem foi fornecida
if [[ -z "$PASTA_ORIGEM" ]]; then
    echo -e "\033[0;31mErro: A pasta de origem não foi especificada.\033[0m"
    echo "Uso: $0 <caminho_da_pasta> [--executar]"
    exit 1
fi

# Remover a barra final, se houver, para consistência
PASTA_ORIGEM="${PASTA_ORIGEM%/}"

V="\033[0;32m"; A="\033[1;33m"; AZ="\033[0;34m"; R="\033[0;31m"; CZ="\033[0;37m"; N="\033[0m"

if $MODO_SIMULACAO; then
    echo -e "${A}⚠  MODO SIMULAÇÃO — nenhum arquivo/pasta será movido.${N}"
    echo -e "${A}   Para executar, adicione --executar ao final do comando.${N}\n"
else
    echo -e "${V}▶  MODO EXECUÇÃO — movendo arquivos e pastas.${N}\n"
fi


echo -e "${AZ}📁 Origem: ${PASTA_ORIGEM}${N}"
echo -e "${AZ}📅 Critério: data de modificação${N}\n"
[[ ! -d "$PASTA_ORIGEM" ]] && echo -e "${R}Erro: pasta não encontrada.${N}" && exit 1

# ---------- Categoria ----------
PASTAS_CATEGORIA="Imagens Videos Audio Outros"

eh_pasta_categoria() {
    for t in $PASTAS_CATEGORIA; do [[ "$1" == "$t" ]] && return 0; done
    return 1
}

categoria_do_arquivo() {
    local nome ext
    nome=$(basename "$1"); ext="${nome##*.}"; ext="${ext,,}"
    case "$ext" in
        jpg|jpeg|png|gif|bmp|webp|tiff|tif|ico|heic|heif|raw|cr2|nef|arw|svg)
            echo "Imagens" ;;
        mp4|mkv|avi|mov|wmv|flv|webm|m4v|mpg|mpeg|3gp|ts|vob)
            echo "Videos" ;;
        mp3|wav|flac|aac|ogg|wma|m4a|opus|aiff|mid|midi)
            echo "Audio" ;;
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
    done < <(find "$pasta" -maxdepth 2 -type f -print0 2>/dev/null)
    if [[ "$ts_max" -gt 0 ]]; then
        date -d "@${ts_max}" "+%Y" 2>/dev/null
    else
        get_ano_modificacao "$pasta"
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
        echo -e "      ${A}⚠  Renomeado: $(basename "$destino_final")${N}"
    fi

    if ! $MODO_SIMULACAO; then
        mkdir -p "$destino_dir"
        mv "$item" "$destino_final"
    fi
}

# ---------- Contadores ----------
movidos_arq=0; movidos_pasta=0; ja_ok=0; erros=0

# ==========================================================
# PASSO 0 — Arquivos soltos diretamente na raiz
# ==========================================================
echo -e "${AZ}━━━ PASSO 0: ARQUIVOS SOLTOS NA RAIZ ━━━━━━━━━━━━━━━━━━━━━━━━${N}"

while IFS= read -r -d '' arquivo; do
    nome=$(basename "$arquivo")
    ano=$(get_ano_modificacao "$arquivo")

    if [[ -z "$ano" ]]; then
        echo -e "  ${R}✗ Sem ano: ${nome}${N}"; ((erros++)); continue
    fi

    categoria=$(categoria_do_arquivo "$arquivo")
    echo -e "  ${V}→${N} [${ano}] ${categoria}/ — ${nome}"
    mover_item "$arquivo" "${PASTA_ORIGEM}/${ano}/${categoria}"
    ((movidos_arq++))

done < <(find "$PASTA_ORIGEM" -maxdepth 1 -type f -print0)

# ==========================================================
# PASSO 1 — Coletar e mover TODAS as subpastas não-ano
#           (recursivo, de dentro pra fora para não perder o caminho)
# ==========================================================
echo -e "${AZ}━━━ PASSO 1: SUBPASTAS — movendo para ano correto ━━━━━━━━━━━━${N}"

# Processa subpastas de dentro para fora (sort -zr = mais profundas primeiro)
# Ignora: a raiz, pastas-ano diretas, pastas de categoria
while IFS= read -r -d '' pasta; do
    [[ "$pasta" == "$PASTA_ORIGEM" ]] && continue

    nome=$(basename "$pasta")
    pai=$(dirname "$pasta")

    # Pasta de categoria dentro de pasta-ano → ignorar
    if eh_pasta_categoria "$nome"; then
        continue
    fi

    # Pasta-ano direta na raiz → tratada no passo 2
    if [[ "$pai" == "$PASTA_ORIGEM" && "$nome" =~ ^[0-9]{4}$ && "$nome" -ge 2000 && "$nome" -le 2099 ]]; then
        continue
    fi

    # Pasta-ano dentro de pasta-ano (já corrigida ou recém movida) → ignorar
    if [[ "$nome" =~ ^[0-9]{4}$ && "$nome" -ge 2000 && "$nome" -le 2099 ]]; then
        continue
    fi

    ano=$(ano_mais_recente_na_pasta "$pasta")
    if [[ -z "$ano" ]]; then
        ano=$(get_ano_modificacao "$pasta")
    fi

    if [[ -z "$ano" ]]; then
        echo -e "  ${R}✗ Sem ano: ${pasta#$PASTA_ORIGEM/}${N}"; ((erros++)); continue
    fi

    destino="${PASTA_ORIGEM}/${ano}"

    # Só move se não estiver já no lugar certo
    if [[ "$pai" == "$destino" ]]; then
        echo -e "  ${CZ}✓ OK  [${ano}] ${pasta#$PASTA_ORIGEM/}${N}"
        ((ja_ok++))
        continue
    fi

    echo -e "  ${V}→${N} [${ano}] ${pasta#$PASTA_ORIGEM/}"
    mover_item "$pasta" "$destino"
    ((movidos_pasta++))

done < <(find "$PASTA_ORIGEM" -mindepth 1 -maxdepth 2 -type d -print0 | sort -zr)

# ==========================================================
# PASSO 2 — Verificar pastas-ano: corrigir anos errados
# ==========================================================
echo ""
echo -e "${AZ}━━━ PASSO 2: VERIFICANDO ANOS DAS PASTAS-ANO ━━━━━━━━━━━━━━━━${N}"

while IFS= read -r -d '' pasta_ano; do
    ano_pasta=$(basename "$pasta_ano")
    [[ ! "$ano_pasta" =~ ^[0-9]{4}$ ]] && continue
    [[ "$ano_pasta" -lt 2000 || "$ano_pasta" -gt 2099 ]] && continue

    echo -e "\n  ${AZ}📂 ${ano_pasta}/${N}"

    while IFS= read -r -d '' item; do
        nome=$(basename "$item")
        eh_pasta_categoria "$nome" && continue

        if [[ -f "$item" ]]; then
            ano_correto=$(get_ano_modificacao "$item")
        else
            ano_correto=$(ano_mais_recente_na_pasta "$item")
        fi

        if [[ -z "$ano_correto" ]]; then
            echo -e "    ${R}✗ Sem ano: ${nome}${N}"; ((erros++)); continue
        fi

        if [[ "$ano_correto" != "$ano_pasta" ]]; then
            echo -e "    ${A}✗ ERRADO${N} — ${nome}  ${R}${ano_pasta}${N} → ${V}${ano_correto}${N}"
            mover_item "$item" "${PASTA_ORIGEM}/${ano_correto}"
            ((movidos_arq++))
        else
            echo -e "    ${CZ}✓ OK  [${ano_correto}] ${nome}${N}"
            ((ja_ok++))
        fi
    done < <(find "$pasta_ano" -maxdepth 1 \( -type f -o -type d ! -path "$pasta_ano" \) -print0)

done < <(find "$PASTA_ORIGEM" -maxdepth 1 -type d ! -path "$PASTA_ORIGEM" -print0 | sort -z)

# ==========================================================
# PASSO 3 — Organizar arquivos soltos por categoria
#           dentro de cada pasta-ano
# ==========================================================
echo ""
echo -e "${AZ}━━━ PASSO 3: ORGANIZANDO ARQUIVOS POR CATEGORIA ━━━━━━━━━━━━━${N}"

while IFS= read -r -d '' pasta_ano; do
    ano_pasta=$(basename "$pasta_ano")
    [[ ! "$ano_pasta" =~ ^[0-9]{4}$ ]] && continue
    [[ "$ano_pasta" -lt 2000 || "$ano_pasta" -gt 2099 ]] && continue

    qtd=$(find "$pasta_ano" -maxdepth 1 -type f 2>/dev/null | wc -l)
    [[ "$qtd" -eq 0 ]] && continue

    echo -e "\n  ${AZ}📂 ${ano_pasta}/${N}"

    while IFS= read -r -d '' arquivo; do
        nome=$(basename "$arquivo")
        categoria=$(categoria_do_arquivo "$arquivo")
        echo -e "    ${V}→${N} ${categoria}/ — ${nome}"
        mover_item "$arquivo" "${pasta_ano}/${categoria}"
        ((movidos_arq++))
    done < <(find "$pasta_ano" -maxdepth 1 -type f -print0)

done < <(find "$PASTA_ORIGEM" -maxdepth 1 -type d ! -path "$PASTA_ORIGEM" -print0 | sort -z)

# ---------- Resumo ----------
echo ""
echo -e "${AZ}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${N}"
echo -e "  📂 Subpastas movidas        : ${movidos_pasta}"
echo -e "  🗂  Arquivos organizados     : ${movidos_arq}"
echo -e "  ✅ Já estavam corretos      : ${ja_ok}"
echo -e "  ❌ Erros                    : ${erros}"

if $MODO_SIMULACAO; then
    echo ""
    echo -e "${A}Simulação concluída. Para executar:${N}"
    echo -e "  ${V}bash organizar_midia.sh --executar${N}"
fi
echo ""
