---
description: Publica as páginas redesenhadas no GitHub (um repositório por cliente) para o Cloudflare Pages
argument-hint: "[nome do cliente ou todos]"
---

Publique páginas no GitHub seguindo a skill `deploy-github`.

## Passos

1. Leia `prospector-config.json`. Se os dados do GitHub não estiverem preenchidos, colete-os agora (usuário/organização, prefixo do repositório — e oriente o usuário a preencher o token diretamente no config, nunca no chat) — não prossiga sem eles.
2. Determine o que publicar: `$ARGUMENTS` (um cliente ou "todos"), ou liste as páginas com status `redesenhado` em `leads.md` e pergunte.
3. **Gere a página-capa de cada cliente**: preencha `references/capa-proposta-template.html` (skill `proposta-email`) com os dados do lead + assinatura do config e salve como `sites/[slug]/proposta.html`. É ela que vai no e-mail de proposta.
4. **Publique seguindo a skill `deploy-github`**, nesta ordem: tente o push direto do sandbox (Método 1: cria o repositório `[prefixoRepo][slug]` se não existir, faz `git push`); se a rede bloquear, use o publicador automático local (Método 2) — garanta os arquivos do publicador na pasta, monte a `fila-publicacao.txt` com `sites/[slug]|[prefixoRepo][slug]` de cada cliente e aguarde ~90s: a tarefa agendada publica sozinha (confira a fila renomeada e o `publicador-log.txt`). Se a tarefa ainda não foi instalada, peça o duplo clique único no `instalar-publicador.bat`. Token só no config, nunca no chat.
5. **Cliente novo (repositório criado pela primeira vez)**: siga a seção "Conexão com o Cloudflare Pages" da skill `deploy-github` — é um passo manual do usuário, uma vez só. Peça que ele volte com a URL `.pages.dev` (ou domínio próprio) gerada.
6. **Cliente já publicado antes**: a URL já é conhecida — apenas confirme que o Cloudflare já rebuildou (abra a URL, se ainda mostrar a versão antiga aguarde ~30s e teste de novo). Cloudflare Pages já entrega HTTPS automático, sem passo extra.
7. Atualize `leads.md` e o banco do dashboard: status `publicado` + URL pública (nova ou confirmada).

## Saída

Liste, por cliente: URL da página (ou aviso de que falta a conexão manual com o Cloudflare Pages) e URL da capa (`.../proposta.html`). Sugira o próximo passo: `/proposta` para enviar os e-mails.
