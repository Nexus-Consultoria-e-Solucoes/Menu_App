# Referências de UX para o feed do cardápio

## Direção visual
- Mobile primeiro. Categorias em uma faixa horizontal no topo, com estado ativo visível. Selecionar uma categoria leva ao início dos seus produtos.
- Um produto por área visível, com mídia em destaque e rolagem vertical com pontos de encaixe. Nome, preço e acesso aos detalhes permanecem legíveis sobre fundo de contraste adequado.
- Detalhes em painel inferior no celular e painel lateral esquerdo no desktop. Incluir fechamento visível, suporte a teclado, foco contido no painel modal e retorno do foco ao acionador.
- Evitar reprodução automática com áudio. Respeitar preferência por movimento reduzido e oferecer alternativa estática quando não houver vídeo. Preservar navegação por teclado e permitir rolagem natural quando o conteúdo exceder a tela.

## Referências
- [DishUp — exemplos de cardápios](https://dishupmenu.com/examples/) mostram fotografias, categorias e preços em menus reais de demonstração. Útil para hierarquia de informação.
- [Material Design — bottom sheets](https://www.mdui.org/en/design/1/components/bottom-sheets.html) descreve painéis inferiores em telas pequenas e adaptação lateral esquerda em telas maiores.
- [web.dev — Overflow](https://web.dev/learn/css/overflow) explica encaixe de rolagem e alinhamento. Validar o comportamento com conteúdo longo.
- [Chrome Developers — carrosséis acessíveis](https://developer.chrome.com/blog/accessible-carousel?hl=en) reúne cuidados de navegação e acessibilidade.

As referências orientam padrões gerais. A identidade visual e a composição devem ser próprias. As sugestões acima são insumos para design e não substituem decisões registradas no OpenSpec.

## Critérios de revisão visual e movimento

Pesquisa complementar conduzida pelo GPT-6 Luna para a análise do GPT-6.3 Astra em 20/12/2026.

- Priorizar fotografia gastronômica, tipografia da marca e uma hierarquia curta e funcional. Usar bordas arredondadas e transparência onde ajudam a reconhecer controles e reduzem obstruções da mídia. [Apple Design Principles](https://developer.apple.com/design/human-interface-guidelines/design-principles/) e [Materials](https://developer.apple.com/design/human-interface-guidelines/materials).
- Verificar textos e controles sobre imagens claras e escuras. O contraste dos textos de tamanho normal deve atingir 4,5:1, e textos grandes devem atingir 3:1. [WCAG Contrast Minimum](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html).
- Manter a rolagem vertical por produto, os gestos horizontais na galeria e a faixa de categorias com rolagem própria, evitando a captura indevida de gestos entre eixos. [MDN CSS scroll snap](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Scroll_snap).
- Utilizar movimentos breves para mudanças de estado e abertura dos painéis, respeitando a preferência de movimento reduzido do dispositivo. [Apple Motion](https://developer.apple.com/design/human-interface-guidelines/motion) e [MDN prefers-reduced-motion](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@media/prefers-reduced-motion).
- Conferir alvos de toque, navegação por teclado, fechamento de drawers e retorno do foco ao acionador. [WCAG Target Size](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html) e [WAI-ARIA Dialog](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/).

### Resultado da revisão do GPT-6.3 Astra

Na versão disponibilizada na rede privada, a revisão verificou a sobreposição da navegação e a legibilidade do feed em 390 e 1280 pixels. Aumentou a área de toque e o contraste das categorias e ocultou os indicadores de posição quando há somente um item ou uma mídia. Corrigiu a transferência de foco ao mudar de produto pelo teclado. A rolagem horizontal da galeria manteve a posição vertical e a rolagem vertical encaixou o produto seguinte. Os drawers fecharam com Escape e restauraram o foco, e suas animações respeitaram a preferência de movimento reduzido. A demonstração existente possui um produto e uma foto, portanto os testes com três produtos e múltiplas mídias utilizaram dados simulados no navegador para exercitar as interações sem alterar o catálogo.

## Instagram como referência de interação
- Reels apresenta mídia vertical e avanço por gesto para cima. [Digital Trends — uso de Reels](https://www.digitaltrends.com/phones/how-to-use-instagram-reels/) documenta o gesto. Para o cardápio, usar esse ritmo entre produtos, com controles equivalentes para teclado.
- O [Centro de Ajuda do Instagram — carrosséis](https://srt.facebook.com/help/instagram/269314186824048) descreve mídia inicial, indicadores em pontos e gesto lateral para ver as demais fotos ou vídeos. Adaptar o gesto lateral à mídia do mesmo produto, mantendo o gesto vertical para produtos diferentes.
- A mesma documentação descreve uma legenda para a publicação. No cardápio, manter nome e preço visíveis e reservar a descrição extensa para o painel de detalhes.
- [Instagram — legendas automáticas em Reels](https://www.youtube.com/watch?v=qSGOhvWujYc) mostra o uso de legendas para acessibilidade. Se houver fala em vídeos, oferecer legendas.
- [Digital Trends — navegação em Reels](https://www.digitaltrends.com/phones/how-to-use-instagram-reels/) serve como referência de navegação sequencial. A faixa de categorias proposta é uma adaptação própria para localizar itens do cardápio.
