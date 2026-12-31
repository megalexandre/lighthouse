# Política de privacidade

[Read in English](privacy.md)

*Aplicativo Lighthouse para Android, Linux e navegador. Última atualização: 31
de dezembro de 2026.*

O Lighthouse é um cliente gratuito e de código aberto para servidores
Jellyfin, desenvolvido por Alexandre Bezerra de Queiroz ("nós", nesta
política). **Não coletamos nenhum dado sobre você.** O app não tem anúncios,
estatísticas de uso nem relatórios de erro, e não temos nenhum servidor com o
qual ele se comunique.

O app se conecta ao servidor Jellyfin cujo endereço você informa. Esse
servidor é seu ou de alguém que você conhece, não nosso.

## O que o app envia ao seu servidor Jellyfin

Para funcionar, o app envia ao servidor:

- **Seu usuário e sua senha**, quando você entra. O app não guarda a senha:
  guarda o token de acesso que o servidor devolve.
- **O nome deste aparelho** (o definido nas configurações do Android, ou o nome
  do computador ou do navegador), um identificador aleatório criado para esta
  instalação e a versão do app. O servidor os mostra na lista de dispositivos.
- **O que você faz no app**: o que navega, busca e reproduz, onde parou em um
  vídeo ou livro e o que marca como assistido ou lido.
- **Seus marcadores, destaques e notas escritas em livros**, quando o servidor
  tem o plugin do Lighthouse.

Como em qualquer conexão, o servidor também vê o seu endereço IP. O que ele
guarda, e por quanto tempo, depende de quem o administra: é a essa pessoa que
você deve perguntar sobre esses dados ou pedir que sejam apagados.

**Segurança da conexão:** com um endereço `https://`, tudo é enviado
criptografado. O app também aceita endereços `http://`, comuns em redes
domésticas. Eles não têm criptografia, e alguém na mesma rede poderia ler o que
é enviado, inclusive a sua senha. Prefira `https://`, principalmente fora de
casa.

## O que fica no seu aparelho

- O endereço do servidor, o seu nome de usuário e o token de acesso. No
  Android, eles ficam criptografados.
- Suas preferências e a última velocidade medida da rede até o servidor.
- Os livros que você abriu, para abrir de novo sem baixar.
- O que você baixa: os arquivos, com imagens, legendas e detalhes, enquanto você
  os mantiver.
- O que você assiste, ouve e lê sem conexão: onde parou e quando, até o app
  poder informar o seu servidor.
- Seus marcadores, destaques, notas e notas de voz.
- No Android e no Linux, um registro técnico (log), para investigar problemas.
  Senhas e tokens de acesso são removidos dele, mas ele pode conter o endereço
  do servidor e o que o app pediu a ele, inclusive buscas. O log nunca é
  enviado a ninguém: só sai do aparelho se você o copiar.

**Backup do Android:** se o backup estiver ativado nas configurações do
Android, o Google pode guardar uma cópia dos arquivos do app na sua conta
Google. Isso inclui preferências, marcadores, destaques, notas e notas de voz.
O token de acesso, o identificador da instalação, o log e os seus downloads
ficam de fora. Você pode desativar o backup nas configurações do Android.

## Microfone

O app usa o microfone somente enquanto você grava uma nota de voz em um livro,
e pede permissão na primeira vez. As gravações não são enviadas a nós nem ao
seu servidor Jellyfin. Você pode retirar a permissão nas configurações do
sistema; todo o resto continua funcionando.

## Notificações

No Android, uma notificação mostra o andamento de um download. O app pede
permissão no primeiro download. Sem ela, os downloads funcionam do mesmo jeito.

## Compartilhamento

Quando você compartilha um trecho de um livro, a imagem e o texto vão para o
app que você escolher. A partir daí, vale a política de privacidade desse app.

## Outros serviços

- **Google Play:** se você instalar o app por lá, o Google trata dados sobre a
  instalação e pode nos mostrar estatísticas e relatórios de falhas, conforme a
  [política de privacidade do Google](https://policies.google.com/privacy).
- **No navegador:** para caracteres que as fontes do app não têm (japonês, por
  exemplo), a versão web pode baixar uma fonte do Google Fonts, que então vê o
  seu endereço IP.
- **Este site de documentação**, separado do app, conta visitas com o Google
  Analytics, com cookies somente se você permitir.

Não vendemos dados nem os compartilhamos com terceiros.

## Como apagar seus dados

- **No aparelho:** limpe os dados do app nas configurações do sistema ou
  desinstale-o. No Linux, apague também as pastas do app. No navegador, limpe
  os dados do site. Sair da conta apaga o token de acesso, mas mantém
  preferências, notas e os livros que você abriu; o app pergunta se você quer
  manter os downloads. Você também pode apagá-los quando quiser, em Downloads.
- **No servidor:** peça a quem o administra. O app não cria contas.
- **No backup do Android:** apague-o nas configurações da sua conta Google.

## Crianças

O app não é direcionado a crianças, e não coletamos dados de ninguém, de
nenhuma idade.

## Mudanças

Uma nova versão desta política é publicada nesta página, com nova data. O
[histórico](https://github.com/megalexandre/lighthouse/commits/main/docs/guides/privacy.pt-BR.md)
é público.

## Contato

Dúvidas sobre privacidade:
[abra uma issue no GitHub](https://github.com/megalexandre/lighthouse/issues).
As issues são públicas, então não inclua dados pessoais. No Google Play, você
também pode escrever para o endereço do desenvolvedor na página do app.

O Lighthouse é um projeto independente, sem afiliação com o projeto Jellyfin
nem endosso dele.
