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
- Camada de compatibilidade para localizar as APIs do executor em `getgenv()`/ambiente global, incluindo `request`, `http_request`, `syn.request` e `http.request`; interpreta variações comuns dos campos de status e corpo HTTP.
- Campo opcional para Bearer token Edward/Supabase; o token fica apenas na memória da interface e não é salvo.
- Histórico de contexto de até 20 mensagens, restaurado/salvo localmente quando `readfile` e `writefile` estão disponíveis; botão para apagar a memória local.
- Tratamento de erros HTTP/JSON, executor sem `request`, resposta vazia e encerramento do painel.
- Anexos locais de texto TXT/LUA/JSON/MD/CSV via `readfile`, limitados a 20.000 caracteres.
- Conversão da última resposta em wrapper `loadstring(...)` para copiar; o código não é executado automaticamente e deve ser revisado antes de qualquer execução.
- Botão de copiar resposta, quando `setclipboard` existe no executor.
- Círculo inteligente: desenha uma região e consulta posições projetadas dos NPCs e peças/objetos elegíveis no mundo 3D; envia a lista textual ao backend. Não captura pixels da tela, não executa OCR e não envia imagem.
- Mira/câmera ajustada para selecionar somente NPCs marcados explicitamente com a tag `TOBI_AIM_TARGET` via `CollectionService`; personagens de jogadores são rejeitados mesmo se receberem a tag. O controle de toque MIRAR continua opcional e a mira pausa ao perder foco, abrir um campo de texto ou renascer.
- Painel opcional de chat oficial Roblox na aba Plus, usando `TextChatService` e `RBXGeneral`/`RBXTeam`, com envio manual, limite local de 180 caracteres e intervalo mínimo entre envios. A filtragem e entrega continuam sob controle do Roblox.
- Encerramento invalida respostas pendentes e remove a visualização circular.
- Leitura/gravação de arquivos, clipboard e assets locais passam por verificações de disponibilidade; a música não é desativada quando o Delta não oferece persistência, apenas deixa de salvar/restaurar fila e favoritos.

## Auditoria das funções anteriores
A aba e os sistemas da V3.8 foram mantidos na cópia V3.9. A revisão estrutural confirmou a presença de:
- **Habilidades:** leitura de controles, perfis/regras e automações locais já existentes.
- **Mira:** controles de câmera, limites de alcance/FOV, suavização e botão touch; o seletor agora aceita apenas NPCs explicitamente marcados.
- **ESP:** jogadores, equipes, contornos, HP, roster, LV/GEN e alertas.
- **Moedas:** aprendizagem/filtro, varredura, contagem e marcadores.
- **Plus:** recursos de stamina, câmera/FOV/zoom, relógio, mapa/objetos e modo de redução de efeitos.
- **Músicas:** player local, fila, curtidas/favoritos, playlists locais (até 20 playlists e 80 faixas por playlist), volume, repetição/aleatório e consulta ao catálogo oficial de áudio do Roblox.
- **Interface:** navegação horizontal rolável, redimensionamento por área segura, páginas roláveis, minimização e controles touch.
- **Ciclo de vida:** encerramento de conexões, remoção de marcadores e restauração de ajustes locais ao fechar.

Presença no código não prova que cada função esteja operacional em todas as experiências. A disponibilidade de atributos, ferramentas, permissões de áudio e interfaces do jogo depende da experiência Roblox em que o script é executado.

## Instalação
1. Baixe `CODENAME_REDUX_V3_9_MOBILE_TOBI_HUB.lua` da branch `tobi-hub/codename-redux-v3.9-mobile`.
2. Execute no Roblox pelo Delta Android. A camada de compatibilidade procura `request`, `http_request`, `syn.request` ou `http.request`; o Delta precisa expor ao menos uma delas para a aba IA funcionar. Para anexos locais, precisa expor `readfile`; para copiar resposta, `setclipboard` ou `toclipboard`; para cache visual e salvar música, `readfile` e `writefile`.
3. Abra a aba **TOBI AI** e use **Testar conexão com Edward**.
4. Envie uma pergunta. O primeiro acesso pode demorar se o serviço Render estiver em cold start.
5. Para anexar texto, informe o caminho local aceito pelo executor. Imagens não são suportadas por esse fluxo.

## Segurança e limitações conhecidas
- Nenhuma chave privada de API foi adicionada ao cliente.
- A chamada HTTP do Roblox usa o backend público do projeto; autenticação Supabase do aplicativo Android não é automaticamente compartilhada pelo cliente Luau. Se o backend exigir bearer token, a chamada será recusada até existir um fluxo de autenticação Roblox seguro.
- O backend não foi encontrado no repositório, portanto não foi alterado nem auditado.
- O cliente depende do suporte HTTP e de políticas do executor. A camada de compatibilidade reduz diferenças de nomes entre ambientes, mas não prova que a versão instalada do Delta permita a chamada HTTP ou acesso aos arquivos. Se a API não existir, a função correspondente informa indisponibilidade e não deve travar o restante do painel.
- O círculo analisa somente objetos 3D replicados e projetáveis no cliente, com limite de varredura de 2.500 instâncias e 24 resultados. Não vê pixels, GUI arbitrária, imagens externas nem objetos não replicados.
- Não há upload binário de imagem, OCR, histórico sincronizado entre dispositivos ou streaming de tokens. A memória adicionada é apenas local no executor e depende de `readfile`/`writefile`.
- As playlists, curtidas, fila e preferências musicais são salvas no arquivo local da música quando o executor oferece leitura/gravação. A pesquisa do catálogo de áudio e permissões continuam dependendo do Roblox e das APIs já existentes no V3.8.
- A mira não seleciona jogadores. Para usar mira NPC, o desenvolvedor da experiência precisa marcar cada Model permitido com `CollectionService:AddTag(npc, "TOBI_AIM_TARGET")`; o comportamento precisa ser validado no jogo próprio.
- O chat oficial só aparece funcional quando a experiência expõe `TextChatService` e um canal padrão `RBXGeneral` ou `RBXTeam`. Não contorna filtros, permissões, bloqueios ou configurações de privacidade do Roblox.

## Relatório de testes
- Verificado por leitura estática: base V3.8 buscada no repositório; nova aba e página criadas; integração chama o endpoint e trata erros; histórico limitado e persistência local adicionada; playlists adicionadas; encerramento invalida callbacks; V3.8 original permanece intacta.
- Verificação externa do endpoint `/health`: a instância Render iniciou cold start durante a consulta; não foi possível confirmar resposta de saúde nesta execução.
- Não foi possível executar Roblox Studio, Delta Android ou uma sessão real de jogo nesta execução. A compatibilidade foi reforçada por inspeção estática, mas ainda precisa de teste no Delta instalado pelo usuário.
- Não havia compilador Luau/luau-analyze disponível no ambiente para validar a sintaxe por compilação.
- Portanto, inicialização, toques, arrastar, minimizar, renascer, mira em NPC marcado, música, catálogo de áudio, chat oficial, chamada real de IA e análise circular permanecem **não testados em runtime**. Não são declarados aprovados.


## Escopo atual de trabalho
- Círculo inteligente, refinamentos mobile e sessões independentes de IA foram adiados a pedido do usuário.
- O chat global exclusivo do TOBI HUB (comunicação entre usuários do script em servidores diferentes) também foi adiado. Ele exigirá backend próprio e autenticação/controles contra spam; não é o chat público do Roblox.
- A rodada atual prioriza endurecimento do cliente, desempenho, segurança e validação estática.
- O cliente TOBI AI agora limita corpo HTTP recebido a 256 KB, respostas e mensagens restauradas a 6.000 caracteres e configura timeouts de 30 s para chat e 15 s para health check, se suportados pelo executor.
- Ainda não há aprovação de runtime: é necessário compilar/validar Luau e executar testes reais no Delta Android e no backend.
