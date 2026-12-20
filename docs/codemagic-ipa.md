# Build de IPA no Codemagic

O `codemagic.yaml` oferece dois workflows manuais para o target Xcode `3105`:

- **`roominject-unsigned-ipa` — RoomInject - IPA sem assinatura:** compila e empacota uma IPA sem exigir certificado ou perfil. Use quando você só tem o `.p12` e ainda não tem um perfil compatível.
- **`roominject-signed-ipa` — RoomInject - IPA assinada (Ad Hoc):** exige certificado `.p12` e perfil Ad Hoc compatíveis com o Bundle ID e, para ativar `worse_query`, com o App Group.

Os workflows não disparam automaticamente em pushes e nenhum deles publica na App Store.

## Usar a IPA sem assinatura

1. Conecte o repositório ao Codemagic e habilite o uso de `codemagic.yaml`.
2. Inicie manualmente **RoomInject - IPA sem assinatura**.
3. Baixe `RoomInject-unsigned.ipa` nos artifacts da build.

Essa IPA é um pacote de compilação, **não uma IPA instalável**: ela não tem assinatura nem perfil de provisionamento. O workflow unsigned não adiciona entitlements de App Group, portanto não habilita `worse_query`. Para instalá-la, será necessário assiná-la depois com um perfil válido; esse perfil continua tendo de autorizar o App ID e o App Group.

## Usar a IPA assinada

Em **Team settings → codemagic.yaml settings → Code signing identities**, carregue o certificado de distribuição `.p12` e o perfil de provisionamento Ad Hoc correspondente ao Bundle ID e ao App Group. O perfil deve permitir esse App Group e ser compatível com o certificado.

Crie um grupo de variáveis de ambiente chamado `roominject_signing` e adicione `APP_GROUP_ID` com o ID registrado, por exemplo `group.com.suaequipe.roominject`. O ID não é uma senha; não coloque o `.p12`, a senha ou a chave privada no repositório. Inicie manualmente **RoomInject - IPA assinada (Ad Hoc)**.

Se o perfil for **Enterprise/In-House**, ajuste `distribution_type` para `enterprise` e carregue o perfil correspondente. Certificados e perfis incompatíveis não produzem uma IPA assinada utilizável.

## Limitação do bundle ID atual

Ambos os workflows preservam `com.apple.mobile.MobileHouseArrest`. O MHA bridge atual depende desse identificador. Para o workflow assinado, a equipe precisa conseguir usar esse App ID explícito e associar a ele o App Group no portal Apple Developer. Se não houver um perfil válido para esse ID, a IPA unsigned ainda pode ser compilada, mas não poderá ser assinada com esse Bundle ID pelo Codemagic usando os assets disponíveis. Não altere o Bundle ID sem revisar o fluxo MHA-C2.
