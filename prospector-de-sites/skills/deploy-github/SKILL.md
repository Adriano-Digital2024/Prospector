---
name: deploy-github
description: Esta skill deve ser usada ao publicar páginas — envio do código para um repositório GitHub próprio de cada cliente, criação do repositório se não existir, e orientação da conexão (manual, uma vez por cliente) com o Cloudflare Pages. Acione quando o usuário disser "publicar", "subir o site", "colocar no ar", "deploy", "github", "cloudflare" ou rodar /publicar ou o teste de conexão do /setup.
---

# Deploy via GitHub (publicação manual no Cloudflare Pages)

Publicar = enviar os arquivos do site (`index.html`, `proposta.html`) para um repositório GitHub próprio do cliente (`[prefixoRepo][slug]`, ex.: `site-clinica-abc`). O Cloudflare Pages é conectado **manualmente pelo usuário, uma vez por cliente** — este plugin não fala com a API do Cloudflare. Depois dessa conexão inicial, todo `git push` novo já dispara build automático no Cloudflare sozinho.

## Credenciais

Tudo vem de `prospector-config.json` (bloco `github`): `usuario` (dono/organização dos repositórios), `token` (Personal Access Token com escopo `repo`), `prefixoRepo` (padrão `site-`), `privado` (`true`/`false`, padrão `false`). **O token vive SÓ nesse arquivo, no computador do usuário — nunca é digitado no chat, nunca é exibido em nenhuma saída, log ou comando mostrado ao usuário**, nem embutido em URLs impressas na tela. Se o token estiver vazio, oriente o usuário: dashboard → aba Configurações → Conexão GitHub → colar o token e salvar (ou editar o arquivo na mão). Nunca pelo chat.

Gerar o token: github.com → Settings → Developer settings → Personal access tokens → Fine-grained (ou classic com escopo `repo`) → copiar uma vez e colar no dashboard.

## Método 1 — Direto do sandbox via API do GitHub (tentar primeiro, silencioso)

Antes de acionar o usuário, tente publicar você mesmo — GitHub costuma ser alcançável pela rede do sandbox (HTTPS 443), diferente de FTP:

1. **Garanta o repositório**: `curl -sS -H "Authorization: token [token]" https://api.github.com/repos/[usuario]/[repo]`. Se vier 404, crie: `curl -sS -X POST -H "Authorization: token [token]" https://api.github.com/user/repos -d '{"name":"[repo]","private":[privado],"auto_init":false}'` (nunca imprima o token no comando mostrado ao usuário — só o resultado).
2. **Envie os arquivos**: em uma pasta temporária com só `index.html` e `proposta.html` do cliente, rode `git init -b main`, `git add -A`, `git commit -m "Publicação [slug]"`, `git remote add origin https://x-access-token:[token]@github.com/[usuario]/[repo].git`, `git push -u origin main --force`. O token só existe nesse comando, nunca em texto exibido.
3. Se qualquer etapa falhar (rede bloqueada, git ausente), caia SEM DRAMA para o Método 2 — não insista em tentativas repetidas.

## Método 2 — Publicador automático local (fallback: instala uma vez, nunca mais clica)

Se o sandbox não alcançar o GitHub: a publicação roda na máquina do usuário via um publicador instalado no agendador do Windows/launchd do Mac — a cada minuto ele verifica a fila e sobe o que houver, escondido, lendo usuário/token do config.

1. **Garanta os arquivos do publicador na pasta conectada** (copie de `references/` desta skill, sobrescrevendo versões antigas):
   - **Windows**: `publicar-agora.ps1`, `publicar-agora.bat`, `publicador-oculto.vbs`, `instalar-publicador.bat`.
   - **Mac**: `publicar-agora.command` e `instalar-publicador.command` (registra no launchd, a cada 60s; desinstalar = `launchctl unload` do plist com.prospector.publicador).
   Em dúvida, copie todos.
2. **Primeira vez**: peça UM duplo clique no `instalar-publicador.bat` (Windows — cria a tarefa "ProspectorPublicador"; erro de permissão = botão direito → Executar como administrador) ou no `instalar-publicador.command` (Mac). Só uma vez na vida. Requer **git** instalado na máquina do usuário (Windows: Git for Windows; Mac: já vem ou `xcode-select --install`).
3. **Monte a fila**: escreva `fila-publicacao.txt` na raiz da pasta conectada, uma linha por cliente: `sites/[slug]|[prefixoRepo][slug]`. Em até 1 minuto o publicador cria o repositório (se necessário) e faz o push sozinho, renomeando a fila para `fila-publicada-[data].txt` (log em `publicador-log.txt`).
4. **Aguarde ~90s e verifique**: confira se a fila foi renomeada. Sem tarefa instalada, o fallback manual é o duplo clique no `publicar-agora.bat` (Windows) ou `publicar-agora.command` (Mac).

## Conexão com o Cloudflare Pages (manual, feita pelo USUÁRIO — uma vez por cliente novo)

Isso nunca é automatizado por este plugin. Depois do primeiro push do repositório do cliente, oriente o usuário:

1. dash.cloudflare.com → **Workers & Pages** → **Create** → aba **Pages** → **Connect to Git**.
2. Selecione o repositório `[prefixoRepo][slug]` recém-criado.
3. Configuração de build: **Framework preset: None**, **Build command:** (vazio), **Build output directory:** `/`.
4. **Save and Deploy**. O Cloudflare devolve uma URL `https://[algo].pages.dev` — peça ao usuário que cole essa URL de volta pro chat ("publiquei, a URL é ...").
5. Guarde essa URL em `leads.md`/dashboard (campo `urlNova`) — a partir daqui, todo `git push` novo (via /publicar) já atualiza esse mesmo endereço sozinho, sem passar por este passo de novo.

Se o cliente já tinha sido publicado antes (repositório e projeto Cloudflare já existem), pule direto para a verificação abaixo — não peça reconexão.

## Verificação (obrigatória, após qualquer método)

1. Se a URL `.pages.dev` (ou domínio próprio) já é conhecida (cliente republicado): abra-a e confirme que carrega o conteúdo novo — o Cloudflare geralmente já buildou em segundos após o push; se ainda mostrar a versão antiga, aguarde ~30s e teste de novo.
2. Se é a primeira publicação do cliente: não há URL ainda — siga a seção "Conexão com o Cloudflare Pages" acima antes de considerar concluído.
3. **HTTPS**: Cloudflare Pages já entrega com certificado válido automaticamente, sem passo extra — só confirme que o cadeado aparece.
4. Atualize `leads.md` + dashboard com status `publicado` e a URL.

## Teste de conexão do /setup

Crie um repositório de teste `[prefixoRepo]teste` com um `index.html` simples ("Funcionou!") pelo Método 1; se bloqueado, já deixe os scripts do Método 2 copiados na pasta, monte a fila com o teste e peça os 2 cliques — assim o usuário aprende o fluxo logo no setup. Explique que o passo manual do Cloudflare Pages (ver seção acima) só existe nesse teste e em clientes novos.
