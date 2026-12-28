# Auditoria dos pedidos — CODENAME REDUX V3.9 MOBILE / TOBI HUB

Branch de trabalho: `tobi-hub/codename-redux-v3.9-mobile`
Base: `CodenameRedux/CODENAME_REDUX_V3_8_MOBILE.lua` da branch `main`.
A V3.8 original e a branch `main` não foram alteradas por esta atualização.

## Pedidos anteriores conferidos

| Pedido | Estado na V3.9 |
|---|---|
| Atualizar a V3.8 existente, sem recriar do zero | Feito: V3.9 parte da V3.8 e mantém os sistemas anteriores. |
| Preservar créditos, identidade e estrutura | Feito: créditos/referências originais permanecem no cabeçalho. |
| Manter Habilidades, Mira, ESP, Moedas, Plus e Músicas | Feito estruturalmente; as seis abas continuam presentes. |
| Adicionar a aba TOBI AI em português | Feito: nova aba integrada ao painel. |
| Usar Edward/TOBI real, sem inventar um motor de IA | Feito no cliente: usa o contrato observado em `POST /api/chat` e o modelo `z-ai/glm-5.3:free`. O servidor não foi recriado. |
| Histórico e memória | Melhorado: até 20 mensagens podem ser restauradas e salvas num arquivo local do executor; botão para apagar o histórico. Requer `readfile` e `writefile`. |
| Responder perguntas sobre o jogo | Parcial: a IA conversa pelo backend; o círculo envia uma descrição textual de NPCs/objetos 3D elegíveis. Não recebe estado privado do servidor do jogo. |
| Analisar objetos e personagens na área desenhada | Parcial: o círculo identifica NPCs com Humanoid e objetos 3D visíveis/projetáveis dentro da seleção; não reconhece pixels ou elementos arbitrários da interface. |
| Analisar desenhos, imagens e fazer OCR | Pendente por dependência externa: não foi encontrado endpoint multimodal/OCR no backend real, nem fluxo de upload de bytes de imagem no cliente Luau. Não foi inventada uma API que não existe. |
| Anexar arquivos | Feito para TXT, LUA, JSON, MD e CSV, com limite de 20.000 caracteres por arquivo. |
| Anexar PDF, DOCX, ZIP ou XLSX | Não implementado: são formatos binários/estruturados que exigem leitor/conversor e suporte correspondente no backend. |
| Criar loadstring | Feito como ferramenta de cópia: converte a última resposta em wrapper `loadstring(... )()`. Não executa automaticamente; revise o código antes de executar. |
| Música: catálogo oficial do Roblox, favoritos, fila, volume, repetição e aleatório | Preservado e conferido estruturalmente. |
| Música: playlists/biblioteca | Adicionado: até 20 playlists e 80 faixas por playlist, com salvamento local junto das preferências musicais quando o executor permite. |
| Chat oficial, envio voluntário e antispam | Preservado na aba Plus: envio manual via TextChatService, canal padrão disponível, limite local e intervalo entre envios. A moderação/permissões continuam sob controle do Roblox. |
| Mira somente em NPCs autorizados | Feito no código: exige tag `TOBI_AIM_TARGET`; personagens de jogadores são rejeitados. |
| Controles touch, arrastar, minimizar/restaurar, fechar e redimensionamento | Presentes estruturalmente; precisam de validação em sessão real no Delta Android. |
| Desempenho, limites, proteção de erros e limpeza | Há processamento em lotes, limites de dados, verificações de APIs do executor, chamadas protegidas e limpeza no encerramento. Runtime ainda não testado. |

## Integração real encontrada

- Cliente original: `TOBI_AI.lua`.
- Backend usado pelo cliente: `https://tobi-ai-k38o.onrender.com`.
- Chat: `POST /api/chat`.
- Saúde: `GET /health`.
- Modelo configurado no cliente: `z-ai/glm-5.3:free`.
- Não foi localizado código-fonte do servidor/backend dentro do repositório examinado. Portanto, não alterei servidor, autenticação Supabase ou configuração do Render.
- O campo Bearer token continua opcional. A autenticação Supabase do aplicativo Android não é automaticamente compartilhada com o cliente Roblox.

## Testes e limitações

- Auditoria estática do script após as alterações: sete abas, playlist, persistência de memória, wrapper loadstring, anexos CSV, mira restrita a NPCs autorizados, chat oficial, endpoint e limpeza foram encontrados.
- A comparação GitHub indica a branch de trabalho à frente de `main`, sem commits atrás; os arquivos V3.9 e README estão adicionados somente na branch de trabalho.
- Não foi possível executar Roblox Studio, Delta Android ou uma sessão real de jogo.
- Não havia compilador Luau/Luau Analyzer disponível para validar por compilação.
- O backend Render não foi confirmado em runtime nesta execução; a inicialização a frio pode atrasar respostas.
- Portanto, não declaro aprovados em runtime os toques, animações, mira, música, chat ou resposta real da IA. A verificação final precisa ocorrer no Delta Android instalado.

## Arquivos

- Script principal: `CodenameRedux/CODENAME_REDUX_V3_9_MOBILE_TOBI_HUB.lua`
- Manual: `CodenameRedux/README_V3_9_MOBILE_TOBI_HUB.md`


## Escopo atualizado e endurecimento de segurança

Conforme a última orientação do usuário:
- Círculo inteligente: adiado; não é prioridade desta rodada.
- Refinamentos da interface mobile: adiados; não são prioridade desta rodada.
- Sessões/conversas independentes do TOBI AI: adiadas.
- Chat global exclusivo entre usuários do script, inclusive entre servidores: adiado. Não foi criado um chat falso/local nem uma integração que dependa do chat público do Roblox.
- Prioridade atual: desempenho, segurança e validações possíveis sem Roblox Studio/Delta Android.

Endurecimento aplicado ao cliente TOBI AI:
- Timeout de 30 segundos na chamada de chat e 15 segundos no teste de saúde, quando aceitos pelo executor.
- Limite de 256 KB no corpo HTTP recebido antes de tentar decodificar JSON.
- Limite de 6.000 caracteres para mensagens restauradas e respostas exibidas/salvas, além do limite já aplicado às mensagens enviadas.
- Erros da chamada não exibem traceback completo ao usuário.
- O wrapper loadstring continua sendo apenas copiado para a área de transferência; não há execução automática de código recebido.

## Revalidação após esta rodada
- Alteração publicada na branch de trabalho: commit `663345ea451cd327b1bba7af1a0e36a35357f70b`.
- Comparação atual: branch de trabalho 20 commits à frente e 0 atrás de `main`; `main` não foi alterada.
- A revisão estática confirma os limites e timeouts adicionados no cliente. Isso não equivale a teste de runtime.
- Permanecem pendentes: compilação Luau, execução real no Delta Android, teste de resposta do backend e teste de carga/latência em jogo. Não declarar aprovação até executar esses testes.
