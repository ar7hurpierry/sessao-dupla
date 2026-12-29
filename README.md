# Sessão dupla

**HTML · CSS · JavaScript · Web Animations API**

Lista de filmes, séries e animações para duas pessoas. As duas adicionam o que querem ver, marcam onde está disponível, registram quando assistiram e dão a própria nota de 0 a 10. Fiz para usar a dois, e uso de verdade.

**[Usar com seu par](https://ar7hurpierry.github.io/sessao-dupla/app/)**: crie a conta, crie a lista e mande o convite. Gratuito.

**[Abrir a demonstração](https://ar7hurpierry.github.io/sessao-dupla/)**, com dados fictícios e sem conta, com a busca do TMDB funcionando: digite o nome e escolha o pôster para preencher o resto. O que você mudar fica só no seu navegador, e o botão "Restaurar exemplo" volta tudo ao começo.

![Mural da lista](imagens/capa.jpg)

## O que ele faz

A tela principal é um mural com duas abas, "Queremos ver" e "Já vimos". Dá para filtrar por tipo, gênero, streaming e nota, buscar pelo nome, trocar o mural por uma visão de planilha e sortear o que assistir hoje. Cada título guarda os serviços onde está, um link direto e a data em que foi visto.

A nota é dada numa régua com um rosto que muda de expressão conforme o número, e cada pessoa pode deixar um comentário.

![Dando nota: o rosto muda conforme a régua](imagens/nota.gif)

 Quando um título não tem pôster, o próprio site desenha um: a partir de um número aleatório guardado no título, ele escolhe paleta, fonte e ilustração, então cada um ganha uma capa própria que nunca muda. Para quem quer o pôster de verdade, basta colar a imagem (Ctrl V no computador ou "Colar imagem" no iPhone) e recortar. Se o serviço de envio de arquivos não estiver disponível, o pôster recortado é reduzido para 400 × 600 e guardado em JPEG dentro do próprio título, então a imagem nunca se perde.

| | |
|---|---|
| ![Detalhe de um título com as duas notas](imagens/detalhe.png) | ![Versão para celular](imagens/celular.png) |

## Como foi feito

É uma página só, com HTML, CSS e JavaScript puro, sem framework e sem etapa de build.

O layout foi feito primeiro para o celular, com a navegação embaixo, ao alcance do polegar, e ganha ajustes em telas largas. Tem tema claro e escuro com `light-dark()`, e as animações respeitam a configuração de reduzir movimento do sistema. As transições usam a Web Animations API: o botão "Adicionar" cresce e vira o próprio cartão do formulário, e ao salvar o pôster voa até o lugar dele no mural.

Quando um título é marcado como visto, o pôster se desfaz em poeira: a imagem é desenhada numa textura e um shader em WebGL espalha os pixels em partículas, que correm até a aba "Já vimos". Com a opção de reduzir movimento ligada, o título só muda de aba.

![Marcando como visto: o pôster vira poeira e vai para Já vimos](imagens/poeira.gif)

Na versão que uso, os dados ficam num banco em tempo real compartilhado entre as duas contas, e o que uma pessoa muda aparece na hora para a outra. O código conversa com o banco por uma interface de coleções e documentos com `onSnapshot`, no estilo do Firestore. Nesta demonstração, essa interface é implementada por um adaptador local com `localStorage` (no começo do `index.html`), então a página roda sozinha, sem servidor e sem conta.

Um detalhe que precisou de cuidado: quando uma pessoa salva a nota, só a nota dela é enviada, e o banco junta com o que já existe. Se a gravação substituísse o título inteiro, a nota de uma pessoa apagaria a da outra quando as duas avaliassem ao mesmo tempo.

![Tema escuro](imagens/escuro.png)

## Versão com contas

A pasta [`app`](app/) é a versão de uso real, que qualquer casal pode usar. É o mesmo front-end, com a camada de dados trocada por um adaptador para o [Supabase](https://supabase.com):

- **Contas e listas de duas pessoas.** Quem cria a lista recebe um link de convite; a segunda pessoa entra por ele e a lista se fecha. As regras de acesso ficam no próprio banco (Row Level Security), então cada casal só lê e escreve a própria lista, mesmo que alguém use a chave pública do site. O banco também só aceita imagem em JPEG embutido ou pôster do TMDB, para ninguém esconder código no endereço de uma imagem.
- **Perfil** com nome, cor e foto ajustável (arrastar, pinça ou barra), ou só a inicial. A foto é reduzida no aparelho e só quem está na lista a vê.
- **Manutenção automática.** O streaming e os dados de cada título são conferidos no TMDB a cada 30 dias, sem desfazer o que foi marcado à mão, e um agendamento no banco (`pg_cron` + `pg_net`) mantém o projeto gratuito em uso.
- **Privacidade.** [Aviso claro](https://ar7hurpierry.github.io/sessao-dupla/app/privacidade.html) do que é guardado e botão para apagar a própria conta. Quem fica na lista mantém os títulos.
- **Entrada com Face ID, digital ou Windows Hello** (passkeys do Supabase Auth). É oferecida depois do primeiro login e pode ser ligada ou desligada no perfil. E-mail e senha continuam valendo. Para usar em outro endereço, ligue em Authentication → Passkeys com o domínio do site.
- **Abre na hora e funciona sem internet para consulta.** O aparelho guarda uma cópia da lista; ao abrir, ela aparece antes de qualquer pedido, e a conferência baixa só o que mudou, comparando a hora da última mudança que o banco carimba em cada item.
- **Recuperação de senha** por link no e-mail. O envio padrão do Supabase só atende a equipe do projeto; para outras pessoas, configure um SMTP próprio e a Site URL em Authentication.
- **Tempo real.** As mudanças chegam pelo Supabase Realtime, e a nota de cada pessoa é gravada por uma função no banco que junta os campos, sem apagar a do outro.
- **Busca no TMDB.** Ao digitar o nome, aparecem pôsteres oficiais; escolher um preenche pôster, ano, tipo, gêneros e onde assistir no Brasil.
- **Para vocês.** Recomendação híbrida para o casal, descrita abaixo.
- **Filtros** por tipo, gênero, nota, streaming e por quem adicionou.
- **Retrospectiva.** Página com o tempo que os dois passaram assistindo, a média de cada um por gênero, a sintonia das notas, a composição da lista e os destaques, por período e nas cores de cada perfil. Os gráficos são SVG e CSS, sem biblioteca. A duração vem do TMDB e fica guardada no título; nas séries, é a soma dos episódios já lançados.
- **Sinopse.** Vem do TMDB ao escolher o título e pode ser editada. Os títulos antigos são preenchidos sozinhos, uma busca por título, uma vez só; no painel aparecem quatro linhas, com "Ler mais".

O esquema do banco está em [`app/schema.sql`](app/schema.sql).

### Como funciona a recomendação

Com duas pessoas e poucas notas em comum, a filtragem colaborativa clássica não tem vizinhos com quem comparar. Por isso o motor parte do conteúdo e usa o sinal coletivo que o TMDB já oferece. Tudo roda no navegador.

1. **Candidatos:** recomendações do TMDB a partir dos títulos de que o casal gosta, mais os gêneros preferidos. O que agradou aos dois puxa mais do que o que só um amou, e nota que falta não conta como zero. Uma peneira em rodízio escolhe até 36 para a leitura completa, para um único filme não dominar.
2. **Conteúdo:** cada título vira um vetor TF-IDF de gêneros e palavras-chave. Elenco e direção ficaram de fora: eram cerca de 80% do tamanho de cada consulta e pesavam pouco na escolha.
3. **Gosto de cada um:** soma dos vetores com peso `nota - média da pessoa`, com decaimento no tempo. Querer ver conta como sinal implícito fraco, e "Não temos interesse" desconta.
4. **Casal:** `0,6 * média + 0,4 * mínimo` das duas afinidades, para evitar o que só um vai gostar. Essa afinidade e a proximidade com cada título de que gostam somam 50% da nota final; o resto é a nota do público (34%, média bayesiana medida contra a média e a variação do próprio tipo, porque no TMDB as séries recebem cerca de um ponto a mais que os filmes), o sinal coletivo do TMDB (10%) e a disponibilidade em streaming no Brasil (6%).
5. **Diversidade:** seleção por relevância marginal (MMR), com até três sugestões por motivo a cada dez e uma por franquia.
6. **Explicação:** cada sugestão mostra o título da lista que mais a puxou.

O carregamento tem duas etapas. A primeira consulta só os dez títulos de que o casal mais gosta e mostra ideias logo, com fichas leves (gêneros, nota do público e sinal do TMDB). A segunda lê as fichas completas enquanto a área está aberta e refina a seleção. Cada pedido tem prazo e endereço reserva, para um atraso isolado não segurar a tela. Nada disso roda com a área fechada: fechar cancela os pedidos em andamento, e uma nota nova só refaz as contas na próxima abertura.

"Comecem por" ordena o que já está na lista só com dados do aparelho, sem internet, usando a nota do público que veio nas fichas já guardadas.

O resultado fica guardado no aparelho por um dia e é refeito quando uma nota muda.

**Avaliação offline.** Com notas reais de duplas sorteadas ([MovieLens](https://grouplens.org/datasets/movielens/) e [MovieTweetings](https://github.com/sidooms/MovieTweetings)) e as fichas do TMDB, parte dos filmes que os dois avaliaram foi escondida para ver o que cada versão colocaria no topo. Os pesos foram escolhidos em um grupo de duplas e conferidos em outro, com pessoas diferentes. A tabela é do segundo grupo (311 duplas; 148 na última coluna):

| Entre os dez primeiros | 6 notas em comum | 15 notas | 30 notas |
|---|---|---|---|
| Os dois gostaram, antes → agora | 50% → 53% | 51% → 55% | 49% → 51% |
| Alguém não gostou, antes → agora | 19% → 17% | 19% → 16% | 18% → 16% |
| Os dois gostaram, só pela nota do público | 59% | 57% | 54% |
| Os dois gostaram, ao acaso | 40% | 39% | 39% |

Ordenar só pela nota do público acerta mais nesse teste, mas daria a mesma lista para todos os casais. Por isso ela ficou em 34%: mais peso acertava um pouco mais e repetia os mesmos títulos famosos entre casais diferentes. A regra que dá mais força ao que agradou aos dois entrou por ser o comportamento desejado, não por mudar a média.

Também foram testados diretor e elenco, década, descontos por títulos de que não gostaram e outras proporções entre gênero e tema: o ganho ficou perto de zero, então não entraram. O limite do teste: os dados públicos só têm filmes, e pessoas sorteadas não são casais de verdade.

## Rodar localmente

Basta abrir o `index.html` no navegador. Para a versão com contas, crie um projeto no Supabase, rode o `app/schema.sql` no editor SQL e troque a URL e a chave pública no começo do `app/index.html`.

Pôsteres e dados de títulos: [TMDB](https://www.themoviedb.org/). Onde assistir: [JustWatch](https://www.justwatch.com/br), por meio do TMDB. This application uses TMDB and the TMDB APIs but is not endorsed, certified, or otherwise approved by TMDB.

Arthur Pierry Costa · Ciência da Computação, Centro Universitário Dom Helder Câmara (BH) · arthurpierry78@gmail.com
