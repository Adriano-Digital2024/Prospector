#!/bin/bash
# Prospector de Sites — publica a fila no GitHub (Mac), um repo por cliente.
# Manual: duplo clique. Automatico (launchd): chamado com --auto (log em publicador-log.txt, sem pause).
cd "$(dirname "$0")"
AUTO=0; [ "$1" = "--auto" ] && AUTO=1
log(){ if [ $AUTO -eq 1 ]; then echo "[$(date '+%d/%m %H:%M:%S')] $1" >> publicador-log.txt; else echo "$1"; fi; }
fim(){ [ $AUTO -eq 0 ] && read -p "Pressione Enter para fechar..."; exit $1; }
[ -f fila-publicacao.txt ] || { [ $AUTO -eq 0 ] && log "Nada na fila — peca /publicar ao Claude primeiro."; fim 0; }
CFG=prospector-config.json
[ -f $CFG ] || { log "ERRO: prospector-config.json nao encontrado."; fim 1; }
OWNER=$(python3 -c "import json;print(json.load(open('$CFG'))['github'].get('usuario',''))")
TOKEN=$(python3 -c "import json;print(json.load(open('$CFG'))['github'].get('token',''))")
PRIVADO=$(python3 -c "import json;print(str(json.load(open('$CFG'))['github'].get('privado',False)).lower())")
[ -n "$OWNER" ] && [ -n "$TOKEN" ] || { log "ERRO: preencha a conexao GitHub no dashboard (Configuracoes), incluindo o token."; fim 1; }
command -v git >/dev/null 2>&1 || { log "ERRO: git nao encontrado. Instale (xcode-select --install) e tente de novo."; fim 1; }
OK=0; FALHA=0
while IFS='|' read -r PASTA REPO; do
  PASTA=$(echo "$PASTA" | xargs); REPO=$(echo "$REPO" | xargs)
  [ -z "$PASTA" ] && continue
  if [ ! -d "$PASTA" ]; then log "PULOU (pasta nao existe): $PASTA"; FALHA=$((FALHA+1)); continue; fi
  log "Publicando $PASTA -> github.com/$OWNER/$REPO ..."
  CODIGO=$(curl -sS -o /dev/null -w "%{http_code}" -H "Authorization: token $TOKEN" -H "User-Agent: prospector-de-sites" "https://api.github.com/repos/$OWNER/$REPO")
  if [ "$CODIGO" = "404" ]; then
    log "  repositorio nao existe, criando..."
    curl -sS -o /dev/null -X POST -H "Authorization: token $TOKEN" -H "User-Agent: prospector-de-sites" "https://api.github.com/user/repos" -d "{\"name\":\"$REPO\",\"private\":$PRIVADO,\"auto_init\":false}"
  fi
  ( cd "$PASTA" \
    && ( [ -d .git ] || git init -b main >/dev/null ) \
    && git add -A \
    && git -c user.email="publicador@prospector.local" -c user.name="Prospector Publicador" commit -m "Publicacao automatica" --allow-empty-message >/dev/null 2>&1 \
    && git remote remove origin >/dev/null 2>&1
    git -C "$PASTA" remote add origin "https://x-access-token:$TOKEN@github.com/$OWNER/$REPO.git" \
    && git -C "$PASTA" push -u origin main --force >/dev/null 2>&1 )
  if [ $? -eq 0 ]; then log "  OK"; OK=$((OK+1)); else log "  FALHOU"; FALHA=$((FALHA+1)); fi
done < fila-publicacao.txt
log "Concluido: $OK enviados, $FALHA falhas."
if [ $FALHA -eq 0 ] && [ $OK -gt 0 ]; then
  mv fila-publicacao.txt "fila-publicada-$(date '+%Y%m%d-%H%M').txt"
  log "Fila concluida. Avise o Claude ('publiquei') para verificar as URLs."
fi
fim 0
