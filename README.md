# Sessão dupla

**HTML · CSS · JavaScript · Web Animations API**

Lista de filmes, séries e animações para duas pessoas. As duas adicionam o que querem ver, marcam onde está disponível, registram quando assistiram e dão a própria nota de 0 a 10. Fiz para usar a dois, e uso de verdade.

**[Abrir a demonstração](https://ar7hurpierry.github.io/sessao-dupla/)**, com dados fictícios. O que você mudar fica só no seu navegador, e o botão "Restaurar exemplo" volta tudo ao começo.

![Mural da lista](imagens/mural.png)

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

## Rodar localmente

Basta abrir o `index.html` no navegador.

Arthur Pierry Costa · Ciência da Computação, Centro Universitário Dom Helder Câmara (BH) · arthurpierry78@gmail.com
