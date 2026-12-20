# Build de IPA assinada no Codemagic

O workflow `roominject-signed-ipa` em `codemagic.yaml` compila o target Xcode `3105` e exporta uma IPA assinada para distribuição Ad Hoc. Ele não envia o app à App Store nem dispara automaticamente em pushes: pode ser iniciado manualmente no painel do Codemagic.

## Configuração necessária no Codemagic

1. Conecte o repositório ao Codemagic e habilite o uso de `codemagic.yaml`.
2. Em **Team settings → codemagic.yaml settings → Code signing identities**, carregue o certificado de distribuição `.p12` e o perfil de provisionamento Ad Hoc correspondente ao bundle ID e ao App Group. O perfil deve permitir esse App Group e ser compatível com o certificado.
3. Crie um grupo de variáveis de ambiente chamado `roominject_signing` e adicione `APP_GROUP_ID` com o identificador App Group da equipe, por exemplo `group.com.suaequipe.roominject`. O ID não é uma senha; não coloque o `.p12`, a senha ou a chave privada no repositório.
4. Inicie manualmente o workflow `RoomInject - IPA assinada (Ad Hoc)`. A IPA será disponibilizada nos artifacts após a compilação e as verificações.

O script cria o arquivo `ThreeOneOSFive/RoomInject.entitlements` somente no workspace temporário da build, configura o mesmo identificador no `Info.plist` e valida se a IPA exportada contém o entitlement assinado esperado. Isso mantém o grupo vazio e os entitlements desativados nos builds locais e no workflow unsigned existente.

Se o certificado for **Apple Distribution** com perfil Ad Hoc, mantenha `distribution_type: ad_hoc`. Se for um certificado **Enterprise/In-House**, ajuste o valor para `enterprise` e carregue o perfil In-House correspondente. Certificados e perfis incompatíveis não produzirão uma IPA assinada utilizável.

## Limitação do bundle ID atual

O workflow preserva `com.apple.mobile.MobileHouseArrest`, pois o MHA bridge atual depende desse bundle ID. A equipe precisa conseguir usar esse App ID explícito e associar a ele o App Group no portal Apple Developer. Se a Apple não permitir provisionar esse identificador com o grupo, a etapa de assinatura falhará ou o grupo não poderá ser habilitado; não altere o bundle ID sem revisar o fluxo MHA-C2.

## Estado deste repositório

O arquivo YAML pode ser preparado localmente, mas o Codemagic só consegue lê-lo depois que ele estiver no repositório remoto conectado. Nenhuma alteração é enviada automaticamente por este workflow. O workflow unsigned existente do GitHub não é alterado.
