# Across Words — notas para trabalhar neste repositório

Jogo de palavras cruzadas em Godot 4.7 / GDScript. A lógica principal
fica em `main.gd`, com módulos em `scripts/` (ver Arquitetura). Não há testes
automatizados; a validação é feita rodando o próprio jogo (headless e,
quando o bug é visual, com renderização real via Xvfb).

## Antes de rodar o jogo (sempre, num clone novo)

Os ícones SVG (`assets/icons/*.svg`) e o favicon precisam ser importados
pelo editor antes de qualquer execução, senão aparecem erros
`No loader found for resource: res://assets/icons/*.svg`:

```
godot4 --headless --path . --import
```

(Nesta máquina o binário é `/home/claude/Godot_v4.7-stable_linux.x86_64`.)
Os arquivos `*.svg.import` gerados e o cache em `.godot/` **não** devem
ser commitados — já estão (quase todos) no `.gitignore`; se aparecerem
como `modified`/`??` no `git status`, descarte antes de commitar
(`git checkout -- .godot/... && rm -rf assets/icons/*.svg.import web/favicon.svg.import`).

## Validar uma mudança

1. **Checagem rápida (sempre)** — garante que não há erro de parse/script:
   ```
   godot4 --headless --path . --quit-after 180
   ```
2. **Checagem visual (bugs de renderização, seleção, animação)** — sobe um
   display virtual com renderização por software e tira screenshots reais:
   ```
   Xvfb :99 -screen 0 1280x960x24 &
   export DISPLAY=:99 LIBGL_ALWAYS_SOFTWARE=1
   godot4 --path . --rendering-driver opengl3 --rendering-method gl_compatibility
   ```
   Para automatizar um teste (ex.: selecionar âncora, digitar, confirmar),
   adicione TEMPORARIAMENTE em `_ready()` algo como
   `if OS.get_environment("AW_DEBUG_X") == "1": _debug_x()`, com a função
   de teste chamando `await RenderingServer.frame_post_draw` +
   `get_viewport().get_texture().get_image().save_png(...)` para capturar
   cada passo. **Sempre remova esse código antes de commitar** — confira
   com `grep -n DEBUG main.gd` e comparando o md5 do arquivo com o do HEAD.

## Publicar (branch → PR → merge → Pages)

O usuário pediu que, a partir de agora, toda mudança seja automaticamente
commitada, mergeada e publicada — sem precisar pedir cada etapa:

```
git checkout -b fix/descricao-curta
git commit -m "..."            # ver trailer obrigatório abaixo
git push -u origin fix/descricao-curta

# gh pr create falha (GraphQL bloqueado nesta sessão) — usar REST:
gh api repos/valusuelo/acrosswords/pulls -f title='...' -f head='fix/...' -f base='main' -f body='...'

# esperar mergeable_state=clean, depois:
gh api -X PUT repos/valusuelo/acrosswords/pulls/<N>/merge -f merge_method=squash -f commit_title='...'

git checkout main && git pull origin main
gh workflow run "Publicar jogo no GitHub Pages" -R valusuelo/acrosswords --ref main
gh run watch <run-id> -R valusuelo/acrosswords --exit-status
```

Jogo publicado em: https://valusuelo.github.io/acrosswords/
Outros workflows disponíveis (mesma lógica, `gh workflow run "<nome>" -R valusuelo/acrosswords --ref main`):
"Compilar jogo para computador", "Gerar APK Android (teste)".

Toda mensagem de commit e PR termina com (ver instruções da sessão para o
link de sessão atual — não reutilizar um antigo):
```
Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
Claude-Session: <link da sessão atual>
```

## Arquitetura (v1.0)

- `main.gd` (~3700 linhas) é dividido em 11 seções numeradas (`# 1. ...`
  até `# 11. ...`): constantes/estado, inicialização e banco de palavras,
  zonas circulares e dificuldade, mundo/menu-tabuleiro/transições em onda,
  início de partida e planejamento das etapas, núcleo (seleção, prévia,
  digitação, confirmação), coletáveis/palavra-alvo/inimigos, renderização,
  etapas do Diário/resultado/compartilhamento, interface, entrada/câmera.
- `scripts/board_view.gd` — TODOS os blocos são um único MultiMesh;
  animações por canal (transition, flash, ripple, pulse, ghost, emerging).
  Não converter cores para linear no shader (fica escuro demais).
- `scripts/stats_store.gd` — `user://across_words.cfg`, placares por idioma,
  sequência, distribuição; Diário #1 = 2026-12-01 (`EPOCH_DATE`).
  `archive_<lang>` guarda o resumo de cada Diário jogado (menu "Diários
  anteriores"); só a partida de hoje (`_counts_as_today()`) mexe no placar.
- `scripts/i18n.gd` — textos pt/en + 13 cartas do tutorial; `T(key)` em main.gd.
- `scripts/tutorial_scene.gd` — ilustrações animadas desenhadas em 2D.
- Idioma inicial = navegador (`_detect_language()`). A palavra OPÇÕES/OPTIONS
  do menu abre `_show_options_panel()`: idioma (lista `LANGUAGES`) e tamanho
  da interface (`settings.ui_size` = small/medium/large; `_ui_scale()` encolhe
  a base virtual 720x1280 em `_layout_hud`). Resultado, placar e Diários
  anteriores ficam sempre do tamanho GRANDE no computador: são montados com
  `ui_mult = _big_panel_scale()` (fontes/blocos maiores via `_s()`). Não usar
  `Control.scale` para isso: o texto fica borrado.
- Coroas: `_place_crowns()` (no máx. 1 por palavra da rota, nunca na 1ª palavra
  da rota nem colada na origem). Itens aparecem também sob a prévia.
- Diário salva e retoma o progresso (`resume_<lang>`, `_snapshot()`); não há
  botão de reiniciar. No computador resultado/placar viram 2 colunas (`_columnize`).
- Câmera do menu: `_menu_frame()` enquadra as palavras entre o topo e o cartão
  de baixo (`MENU_CARD_TOP`). Layouts em `MENU_LAYOUTS` (checar que nenhuma
  letra encosta em outra palavra).
- Transições: `_run_transition()` só troca a câmera de lugar quando todos
  os blocos visíveis já afundaram (`_fall_clear_time`); letras/ícones somem
  abaixo da mesa (`_place_label` no BoardView).
- A fonte padrão NÃO tem glifos como ✖★♛◎✓ — não usar na interface
  (emoji só no texto copiado do compartilhamento).

## Mapa rápido da mecânica de seleção (main.gd)

- `words: Array[Dictionary]` — cada palavra tem `answer`, `dir` (Vector2i),
  `start` (Vector2i), `state` ("active"/"solved"/"destroyed"/"menu").
  `_cells(word)` dá as células (com cache); `_rebuild_word_index()` mantém
  o índice de letras ocupadas.
- `preview_parent`/`preview_anchor`/`preview_dir` — âncora e direção sendo
  usadas para ramificar uma nova palavra; `last_solved_word` é a palavra
  destacada em dourado.
- `_select_anchor(index, anchor)` → `_load_preview_choices()` →
  `_possible_children()` (busca em `words_by_initial`, janela de
  dificuldade `_difficulty_window()`, ordem determinística pelo
  `daily_seed`) → `_show_preview_choice()`.
- `_click_tile(p, entry_direction)`, `_solved_words_at_cell(cell)` e
  `_branch_side_directions(anchor_cell)` tratam o caso de "canto". No menu,
  `_click_tile` ativa o botão-palavra (`_activate_menu_word`).
- `_refresh_board()` → `_tile_look()` por célula → BoardView.
  `_run_transition()` faz a onda de saída/entrada entre telas.
- `data/words.json` (pt) e `data/words_en.json` (en). Dicas terminadas em
  `"(pl.)"` são filtradas no load (`_load_word_bank`).
