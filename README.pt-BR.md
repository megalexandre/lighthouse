# Lighthouse

[Read in English](README.md)

Um cliente alternativo para o [Jellyfin](https://github.com/jellyfin/jellyfin),
com interface nativa em Flutter.

O Jellyfin é um projeto incrível que você deveria conhecer e, quem sabe, apoiar!

## O que ele faz

- **Vídeo e música**, tocados com [media_kit](https://github.com/media-kit/media-kit) (libmpv).
- **Livros**: PDF, quadrinhos em CBZ e EPUB, com a página que se curva ao virar.
- **Temas** feitos a partir de tokens de design system.
- Fala direto com a API REST do servidor, sem WebView.

Roda no **Linux**, no **Android** e no **navegador** (servido por um plugin do
próprio Jellyfin).

## Instalar

Baixe a versão mais recente em
[Releases](https://github.com/megalexandre/lighthouse/releases):

| Plataforma | Arquivo |
| --- | --- |
| Linux | AppImage |
| Android | APK |
| Navegador | plugin do Jellyfin, que serve o app em `<servidor>/Lighthouse/` |

## Por que

<!-- TODO: completar a parte pessoal ("Eu, ...") -->

## Desenvolvimento

Comece pelo [README em inglês](README.md#development), que aponta para os
guias de desenvolvimento, testes e publicação.

As versões do Flutter, do Dart, do SDK do Android, do servidor Jellyfin e
das bibliotecas principais estão em
[especificações técnicas](docs/guides/tech-stack.md).

## Licença

GPL-3.0-or-later. Veja [LICENSE](LICENSE).

## Privacidade

O app não coleta nenhum dado sobre você: veja a
[política de privacidade](docs/guides/privacy.pt-BR.md).
