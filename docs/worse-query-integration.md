# Integração do worse_query

O RoomInject agora inclui uma adaptação local do backend [forcequitOS/worse_query](https://github.com/forcequitOS/worse_query), mantendo `bad_query` como fallback. O código tenta `worse_query` primeiro somente nos builds candidatos que o upstream declara (iOS 26.0–26.7.2 e iOS 27.2) e quando consegue abrir o App Group configurado; se a tentativa falhar, continua para `bad_query`. O uso de `worse_query` não é ativado em iOS 17–18 nem nos builds iOS 27.0 beta.

## Requisito de assinatura

O `.p12`/certificado não autoriza App Groups por si só. É necessário um App Group `group.*` registrado para a equipe de desenvolvimento, autorizado no App ID/perfil de provisionamento e incluído nos entitlements efetivamente assinados. Não use o identificador do projeto upstream.

**Possível bloqueio específico deste projeto:** o target usa o bundle ID `com.apple.mobile.MobileHouseArrest`. A Apple exige que o App ID explícito corresponda ao bundle ID do target e que o grupo seja associado a esse App ID. Confirme no portal da equipe se esse identificador pode ser registrado e receber App Groups. O MHA bridge do RoomInject também recusa outro bundle ID; portanto, não o altere sem revisar esse fluxo. Se a equipe não puder autorizar o grupo para o App ID usado, o backend `worse_query` ficará inativo mesmo com certificado pago.

Para habilitar o caminho:

1. Registre um App Group próprio na conta Apple Developer da equipe que assina o aplicativo.
2. Copie `ThreeOneOSFive/RoomInject.entitlements.example` para `ThreeOneOSFive/RoomInject.entitlements` e substitua o texto de exemplo pelo ID registrado.
3. Nas configurações Debug e Release do target `3105`, defina `CODE_SIGN_ENTITLEMENTS` como `ThreeOneOSFive/RoomInject.entitlements` e substitua o valor vazio de `RoomInjectWorseQueryAppGroupIdentifier` em `ThreeOneOSFive/Info.plist` pelo mesmo ID `group.*`.
4. Assine o IPA com um perfil que inclua a autorização desse grupo. Em runtime, o código também confere `FileManager.containerURL`; se o entitlement não estiver presente/ativo, o backend é ignorado e o fluxo legado permanece.

A configuração padrão do projeto deixa o identificador vazio e não ativa entitlements. Assim, IPA unsigned e builds sem App Group continuam compiláveis e seguem o caminho `bad_query`/MHA-C2 existente. O workflow unsigned não adiciona nem fabrica permissões.

## Compatibilidade prevista

| Build | Com App Group próprio assinado | Sem App Group |
| --- | --- | --- |
| iOS 17–18, nos intervalos atuais do RoomInject | Caminho atual de kernel; sem `worse_query` | Igual |
| iOS 26.0–26.6.1 | `worse_query` primeiro; `bad_query` fallback | `bad_query` existente |
| iOS 26.6.2–26.7.2 | Candidato `worse_query`; `bad_query` pode ser tentado como fallback, mas não é declarado pelo upstream nesse intervalo | Não habilitado pelo RoomInject |
| iOS 27.0 beta 1–4 | `bad_query`/MHA-C2 atual; `worse_query` não é declarado para 27.0 | Igual |
| iOS 27.2 build `24B119` | `worse_query` primeiro, com fallback; ainda experimental | MHA-C2/fluxo existente experimental; sem `worse_query` |
| iOS 27.3 beta ou builds não listados | Sem suporte declarado | Sem suporte declarado |

Essa tabela descreve roteamento/candidatos declarados, não uma garantia de funcionamento. RoomInject ainda precisa ser compilado no Xcode e testado com Apply/Restore em aparelho físico e com um perfil que contenha o entitlement. O candidato `24B119` continua experimental.

## Segurança e atribuição

O PoC upstream originalmente apagava e recriava `Library/Caches` do App Group. A adaptação do RoomInject serializa a chamada e move a pasta original para um backup temporário, removendo apenas o symlink temporário e restaurando a pasta depois da consulta. Se a restauração detectar que outro processo alterou o caminho, não apaga essa alteração e registra aviso; verifique a pasta `Library` do grupo se esse aviso aparecer.

O código upstream e esta adaptação permanecem sob GPL-3.0, com os avisos de copyright e licença preservados. Fonte upstream: https://github.com/forcequitOS/worse_query

Referências oficiais: [registrar App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id/), [habilitar App Groups no App ID](https://developer.apple.com/help/account/identifiers/enable-app-capabilities/), [registrar App Group](https://developer.apple.com/help/account/identifiers/register-an-app-group/), [entitlement de App Groups](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.application-groups).
