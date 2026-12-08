# Loja particular Exato para umbrelOS

Contém o app **ZapFlow** (exato-zapflow). A loja só aparece no Umbrel que adicionar este endereço
em App Store → ⋯ → Community App Stores.

1. Actions → "Imagem do ZapFlow" → Run workflow.
2. Em Packages → zapflow → Package settings, deixe a imagem **Public** (o Umbrel não faz login em registro).
3. Copie a linha `image:` do resumo do workflow para `exato-zapflow/docker-compose.yml`.
