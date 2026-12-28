# CODENAME REDUX V3.9 MOBILE — TOBI HUB

## Base e preservação
- Base: `CodenameRedux/CODENAME_REDUX_V3_8_MOBILE.lua` da branch `main`.
- A V3.8 original não foi sobrescrita.
- Créditos e referências originais, incluindo Naiko Scripts/Forsaken Plus, foram preservados.
- A entrega está isolada na branch `tobi-hub/codename-redux-v3.9-mobile`.

## Edward / TOBI AI — o que foi encontrado
- `Edward_AI_mobile_preview.apk` contém um aplicativo Android WebView chamado Edward AI. O HTML interno usa o backend `https://tobi-ai-k38o.onrender.com`, endpoint `POST /api/chat`, modelo `z-ai/glm-5.3:free` e endpoint de saúde `/health`.
- `TOBI_AI.lua` é um cliente Roblox separado que já usa o mesmo endpoint `/api/chat` com histórico de mensagens e leitura de arquivos locais de texto.
- `PEDRO_EDW_V2.lua` é um painel de utilidades Roblox com uma chave local e recursos de movimento/ESP; não é o motor de IA e não foi apresentado como backend de Edward.
- Não foi localizado um ModuleScript Luau chamado Edward nem código-fonte do servidor/backend dentro dos arquivos examinados. Por isso, a V3.9 reutiliza o contrato HTTP real do aplicativo Edward/TOBI; não inventa uma implementação interna da IA.

## O que entrou na V3.9
- Nova aba TOBI AI, mantendo as seis abas anteriores.
- Cliente HTTP para `/api/chat`, usando o mesmo nome de modelo e formato de mensagens do cliente TOBI_AI existente.
- Campo opcional para Bearer token Edward/Supabase; o token fica apenas na memória da interface e não é salvo.
- Histórico de contexto limitado à sessão (até 20 mensagens).
- Tratamento de erros HTTP/JSON, executor sem `request`, resposta vazia e encerramento do painel.
- Anexos locais de texto TXT/LUA/JSON/MD via `readfile`, limitados a 20.000 caracteres.
- Botão de copiar resposta, quando `setclipboard` existe no executor.
- Círculo inteligente: desenha uma região e consulta posições projetadas dos NPCs e peças/objetos elegíveis no mundo 3D; envia a lista textual ao backend. Não captura pixels da tela, não executa OCR e não envia imagem.
- Bloqueio do antigo assistente de mira que selecionava jogadores via `Players:GetPlayers()`. A assistência a jogadores públicos não é mantida; mira exclusiva de NPC em jogo próprio/autorizado ainda precisa de implementação e teste separados.
- Encerramento invalida respostas pendentes e remove a visualização circular.

## Instalação
1. Baixe `CODENAME_REDUX_V3_9_MOBILE_TOBI_HUB.lua` da branch `tobi-hub/codename-redux-v3.9-mobile`.
2. Execute no cliente Roblox, em executor que ofereça `request`/ `http_request` e, para anexos/clipboard, `readfile`/ `setclipboard`.
3. Abra a aba **TOBI AI** e use **Testar conexão com Edward**.
4. Envie uma pergunta. O primeiro acesso pode demorar se o serviço Render estiver em cold start.
5. Para anexar texto, informe o caminho local aceito pelo executor. Imagens não são suportadas por esse fluxo.

## Segurança e limitações conhecidas
- Nenhuma chave privada de API foi adicionada ao cliente.
- A chamada HTTP do Roblox usa o backend público do projeto; autenticação Supabase do aplicativo Android não é automaticamente compartilhada pelo cliente Luau. Se o backend exigir bearer token, a chamada será recusada até existir um fluxo de autenticação Roblox seguro.
- O backend não foi encontrado no repositório, portanto não foi alterado nem auditado.
- O cliente depende do suporte HTTP e de políticas do executor.
- O círculo analisa somente objetos 3D replicados e projetáveis no cliente, com limite de varredura de 2.500 instâncias e 24 resultados. Não vê pixels, GUI arbitrária, imagens externas nem objetos não replicados.
- Não há upload binário de imagem, OCR, memória persistente entre sessões, histórico sincronizado ou streaming de tokens.
- A pesquisa do catálogo de áudio e permissões continuam dependendo do Roblox e das APIs já existentes no V3.8.
- A antiga mira assistida a jogadores foi desativada por segurança; não declarar mira NPC como pronta.

## Relatório de testes
- Verificado por leitura estática: base V3.8 buscada no repositório; nova aba e página criadas; integração chama o endpoint e trata erros; histórico limitado; encerramento invalida callbacks; V3.8 original permanece intacta.
- Verificação externa do endpoint `/health`: a instância Render iniciou cold start durante a consulta; não foi possível confirmar resposta de saúde nesta execução.
- Não foi possível executar Roblox Studio, um executor Roblox ou uma sessão real de jogo nesta execução.
- Não havia compilador Luau/luau-analyze disponível no ambiente para validar a sintaxe por compilação.
- Portanto, inicialização, toques, arrastar, minimizar, renascer, música, chat, chamada real de IA e análise circular permanecem **não testados em runtime**. Não são declarados aprovados.
