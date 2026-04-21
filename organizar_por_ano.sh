#!/bin/bash
# =============================================================
#  organizar_por_ano.sh  —  v4
#  Organiza ~/onedrive/Documentos em subpastas por ano.
#
#  USA SEMPRE DATA DE MODIFICAÇÃO (%Y via stat).
#  Motivo: arquivos sincronizados pelo OneDrive têm data de
#  criação alterada para o momento da sincronização, tornando
#  essa data não confiável. A data de modificação é preservada.
#
#  Regras:
#    RAIZ:
#      • Arquivos soltos          → ano de modificação do arquivo
#      • Pastas com arquivos      → ano do arquivo mais recente (modificação)
#      • Pastas só com subpastas  → ano de modificação da própria pasta
#      • Pastas nomeadas como ano → verificadas (ver abaixo)
#
#    DENTRO DE PASTAS-ANO (ex: 2023/):
#      • Verifica cada item do primeiro nível
#      • Se ano calculado ≠ pasta atual → move para pasta correta
#
#  Uso:
#    bash organizar_por_ano.sh            # simulação (não move nada)
#    bash organizar_por_ano.sh --executar # move de verdade
# =============================================================

PASTA_ORIGEM="${HOME}/onedrive/Documentos"
MODO_SIMULACAO=true

V="\033[0;32m"; A="\033[1;33m"; AZ="\033[0;34m"; R="\033[0;31m"; CZ="\033[0;37m"; N="\033[0m"

[[ "$1" == "--executar" ]] && MODO_SIMULACAO=false

if $MODO_SIMULACAO; then
    echo -e "${A}⚠  MODO SIMULAÇÃO — nenhum arquivo/pasta será movido.${N}"
    echo -e "${A}   Use: bash organizar_por_ano.sh --executar${N}\n"
else
    echo -e "${V}▶  MODO EXECUÇÃO — movendo arquivos e pastas.${N}\n"
fi

echo -e "${AZ}📁 Origem: ${PASTA_ORIGEM}${N}"
echo -e "${AZ}📅 Critério: data de modificação (mais confiável com OneDrive)${N}\n"
[[ ! -d "$PASTA_ORIGEM" ]] && echo -e "${R}Erro: pasta não encontrada.${N}" && exit 1

# ---------- Funções ----------

# Retorna o ano de modificação de um arquivo ou pasta
get_ano_modificacao() {
    local ts
    ts=$(stat --format="%Y" "$1" 2>/dev/null)
    date -d "@${ts}" "+%Y" 2>/dev/null
}

# Ano do arquivo mais recentemente MODIFICADO dentro de uma pasta (recursivo)
ano_mais_recente_na_pasta() {
    local pasta="$1"
    local ts_max=0
    while IFS= read -r -d '' arq; do
        local ts
        ts=$(stat --format="%Y" "$arq" 2>/dev/null)
        [[ -n "$ts" && "$ts" -gt "$ts_max" ]] && ts_max="$ts"
    done < <(find "$pasta" -type f -print0 2>/dev/null)
    if [[ "$ts_max" -gt 0 ]]; then
        date -d "@${ts_max}" "+%Y" 2>/dev/null
    else
        get_ano_modificacao "$pasta"
    fi
}

# Calcula o ano correto para qualquer item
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

# Move item evitando sobrescrever
mover_item() {
    local item="$1"
    local destino_dir="$2"
    local nome
    nome=$(basename "$item")
    local destino_final="${destino_dir}/${nome}"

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
movidos=0; corretos=0; erros=0; vazias=0

# ==========================================================
# PASSO 1 — Itens soltos na raiz (não são pastas-ano)
# ==========================================================
echo -e "${AZ}━━━ PASSO 1: RAIZ — itens fora de pastas-ano ━━━━━━━━━━━━━━━━━${N}"

while IFS= read -r -d '' item; do
    nome=$(basename "$item")

    # Pula pastas que são anos — tratadas no passo 2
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
    ((movidos++))

done < <(find "$PASTA_ORIGEM" -maxdepth 1 \( -type f -o -type d ! -path "$PASTA_ORIGEM" \) -print0)

# ==========================================================
# PASSO 2 — Verificar conteúdo de cada pasta-ano existente
# ==========================================================
echo ""
echo -e "${AZ}━━━ PASSO 2: VERIFICANDO PASTAS-ANO EXISTENTES ━━━━━━━━━━━━━━${N}"

while IFS= read -r -d '' pasta_ano; do
    ano_pasta=$(basename "$pasta_ano")
    [[ ! "$ano_pasta" =~ ^[0-9]{4}$ ]] && continue
    [[ "$ano_pasta" -lt 2000 || "$ano_pasta" -gt 2099 ]] && continue

    echo -e "\n  ${AZ}📂 Verificando ${ano_pasta}/${N}"

    while IFS= read -r -d '' item; do
        nome=$(basename "$item")
        ano_correto=$(calcular_ano "$item")

        if [[ -z "$ano_correto" ]]; then
            echo -e "    ${R}✗ Sem ano: ${nome}${N}"; ((erros++)); continue
        fi

        if [[ "$ano_correto" == "$ano_pasta" ]]; then
            echo -e "    ${CZ}✓ OK  [${ano_correto}] ${nome}${N}"
            ((corretos++))
        else
            echo -e "    ${A}✗ ERRADO${N} — ${nome}  ${R}${ano_pasta}${N} → ${V}${ano_correto}${N}"
            mover_item "$item" "${PASTA_ORIGEM}/${ano_correto}"
            ((movidos++))
        fi

    done < <(find "$pasta_ano" -maxdepth 1 \( -type f -o -type d ! -path "$pasta_ano" \) -print0)

done < <(find "$PASTA_ORIGEM" -maxdepth 1 -type d ! -path "$PASTA_ORIGEM" -print0 | sort -z)

# ==========================================================
# PASSO 3 — Remover pastas-ano que ficaram vazias
# ==========================================================
echo ""
echo -e "${AZ}━━━ PASSO 3: REMOVENDO PASTAS-ANO VAZIAS ━━━━━━━━━━━━━━━━━━━${N}"

while IFS= read -r -d '' pasta_ano; do
    ano_pasta=$(basename "$pasta_ano")
    [[ ! "$ano_pasta" =~ ^[0-9]{4}$ ]] && continue
    [[ "$ano_pasta" -lt 2000 || "$ano_pasta" -gt 2099 ]] && continue

    qtd=$(find "$pasta_ano" -mindepth 1 2>/dev/null | wc -l)
    if [[ "$qtd" -eq 0 ]]; then
        echo -e "  ${A}🗑  Vazia, removendo: ${ano_pasta}/${N}"
        $MODO_SIMULACAO || rmdir "$pasta_ano"
        ((vazias++))
    fi
done < <(find "$PASTA_ORIGEM" -maxdepth 1 -type d ! -path "$PASTA_ORIGEM" -print0)

[[ "$vazias" -eq 0 ]] && echo -e "  ${CZ}Nenhuma pasta vazia encontrada.${N}"

# ---------- Resumo ----------
echo ""
echo -e "${AZ}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${N}"
echo -e "  ✅ Já estavam corretos : ${corretos}"
echo -e "  🔀 Movidos/corrigidos  : ${movidos}"
echo -e "  🗑  Pastas vazias       : ${vazias}"
echo -e "  ❌ Erros/sem ano       : ${erros}"

if $MODO_SIMULACAO; then
    echo ""
    echo -e "${A}Simulação concluída. Para executar de verdade:${N}"
    echo -e "  ${V}bash organizar_por_ano.sh --executar${N}"
fi
echo ""
