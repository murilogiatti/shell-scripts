#!/bin/bash
LOG_FILE="/home/murilo/Dev/captain-box/night_watch.log"
echo "--- Orion Night Watch Iniciado em $(date) ---" > $LOG_FILE
while true; do
    echo "--- Relatório das $(date +%H:%M) ---" >> $LOG_FILE
    if ps -p 77799 > /dev/null; then
        echo "Status Rclone Purge: EM OPERAÇÃO" >> $LOG_FILE
    else
        echo "Status Rclone Purge: CONCLUÍDO (ou processo encerrado)" >> $LOG_FILE
    fi
    SIZE=$(rclone size cloudflare-r2:backup-arquivos 2>/dev/null | grep "Total size" || echo "Bucket em fase final de expiração ou vazio.")
    echo "Tamanho do Bucket Legado: $SIZE" >> $LOG_FILE
    echo "-----------------------------------" >> $LOG_FILE
    sleep 3600
done
