# Meus Scripts de Shell

Uma coleção de scripts de shell (`bash`) para automação de tarefas diversas, como organização de arquivos, diagnósticos de rede e utilitários Git.

## Scripts Principais

| Script | Descrição | Exemplo de Uso |
| :--- | :--- | :--- |
| `organizar_midia.sh` | Organiza uma pasta de mídia em subpastas por ano e categoria (Imagens, Videos, etc.), baseado na data de modificação dos arquivos. | `bash organizar_midia.sh /caminho/para/fotos` |
| `pingnet.sh` | Executa um `ping` em todos os hosts de uma sub-rede para descobrir quais estão ativos. | `bash pingnet.sh 192.168.0` |
| `organizar_por_ano.sh`| Uma versão mais simples que organiza arquivos em pastas por ano de modificação. | `bash organizar_por_ano.sh /caminho/para/arquivos` |
| `organizar_por_ano_tipo.sh`| Organiza arquivos por ano e, em seguida, por tipo (extensão).| `bash organizar_por_ano_tipo.sh /caminho/para/arquivos` |

## Git Hooks

A pasta `git-hooks/` contém uma variedade de scripts que podem ser usados como Git Hooks para automatizar tarefas durante o ciclo de vida do Git (ex: `pre-commit`, `post-update`).

## Licença

Este projeto é de domínio público. Sinta-se à vontade para usar e modificar os scripts como desejar.
