# Across Words v1.0 — Web e Android

Jogo de palavras cruzadas em Godot 4.7, em português e inglês, com modo
Diário (5 etapas num tabuleiro circular que cresce, placar e resultado
compartilhável) e modo Infinito (exploração com inimigos, dicas e
palavra-alvo). Jogue em https://valusuelo.github.io/acrosswords/

## Estrutura
- `main.gd` — fluxo do jogo: menu-tabuleiro, modos, regras, inimigos, HUD.
- `scripts/board_view.gd` — renderização de todos os blocos num único MultiMesh.
- `scripts/stats_store.gd` — placar/estatísticas persistentes por idioma.
- `scripts/i18n.gd` — textos e cartas do tutorial (pt/en).
- `scripts/tutorial_scene.gd` — ilustrações animadas do tutorial.
- `data/words.json` / `data/words_en.json` — bancos de palavras.

## Publicar
1. Envie os arquivos à raiz do repositório, inclusive `.github/workflows/web-pages.yml`.
2. Em GitHub Settings > Pages, escolha **GitHub Actions** como fonte de publicação.
3. Vá a Actions > Publicar jogo no GitHub Pages > Run workflow (ou aguarde o push).
4. Quando a execução terminar com sucesso, acesse `https://valusuelo.github.io/acrosswords/`.

O projeto deve estar em repositório público para o Pages gratuito no plano GitHub Free. Caso queira manter o código privado, avalie o suporte do seu plano ou outro serviço de hospedagem.

O workflow exporta HTML5 sem threads, para evitar a necessidade de headers COOP/COEP. O jogo ainda precisa ser testado no navegador, principalmente toque, dimensionamento da tela e áudio.
