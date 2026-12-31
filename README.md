# Video Guestbook — app de recados em vídeo para iPad

App de "cabine" para iPad (iOS 12+, testado para iPad mini 2). Mostra a câmera
frontal ao vivo e um botão **Gravar recado**. O convidado toca, fala olhando
para o iPad e toca em **Encerrar**. Cada recado é salvo como um arquivo `.mov`
dentro do app, com data e hora no nome.

O **áudio de boa qualidade continua sendo o do telefone** (gravado no cartão do
audio guestbook). Esta app cuida do **vídeo**. Depois dá para juntar os dois
pelo horário dos arquivos.

---

## 1. Como transformar isto num app instalável (build no Mac da nuvem)

Você não precisa de um Mac. O GitHub compila para você, de graça.

1. Crie uma conta em https://github.com (se ainda não tiver).
2. Crie um repositório novo (pode ser **Private**). Não marque "Add a README".
3. Envie **todos os arquivos desta pasta** para o repositório. Duas formas:
   - **Pelo site:** no repositório, botão *Add file ▸ Upload files*, arraste a
     pasta inteira e confirme (*Commit changes*).
   - **Pelo programa GitHub Desktop** (mais fácil para reenviar depois).
4. Assim que os arquivos sobem, a aba **Actions** do repositório roda o build
   `build-ipa` sozinha (uns 3–5 minutos). Espere ficar com o ✔ verde.
5. Abra o build concluído em **Actions** e, lá embaixo em **Artifacts**, baixe
   **`VideoGuestbook-ipa`**. É um `.zip` — descompacte e dentro estará o
   arquivo **`VideoGuestbook.ipa`**.

> Observação: o build usa o macOS 13 do GitHub. Se algum dia a Apple tirar o
> suporte ao iOS 12 nas versões novas do Xcode e o build falhar, me avise que
> eu ajusto a versão no arquivo `.github/workflows/build.yml`.

## 2. Instalar o .ipa no iPad pelo Windows (Sideloadly)

1. Baixe e instale o **Sideloadly**: https://sideloadly.io (o instalador já traz
   os drivers da Apple necessários).
2. Ligue o iPad no PC por USB e, no iPad, toque em **Confiar** se perguntar.
3. Abra o Sideloadly, arraste o **`VideoGuestbook.ipa`** para a janela.
4. Em **Apple ID**, digite o **seu** Apple ID (recomendo criar um Apple ID
   gratuito só para isso). **Você digita a senha — eu não faço essa parte.**
5. Clique em **Start**. Ele vai pedir a senha do Apple ID e pode pedir um
   código de verificação (digite o que chegar no seu iPhone/e-mail).
6. No iPad, vá em **Ajustes ▸ Geral ▸ Gerenciamento de VPN e Dispositivos**,
   toque no seu Apple ID e **Confie** no app.
7. Abra o app **Recados**, e permita **Câmera** e **Microfone** quando pedir.

> Com Apple ID gratuito o app **expira em 7 dias**. Perto do evento, repita o
> passo 2 ao 5 para reassinar. Reinstalar não apaga os recados já gravados.

## 3. No dia do evento

- iPad **na tomada** (6 h gravando acabam com a bateria do mini 2).
- iPad **em pé num suporte**, em modo **retrato**, de frente para o convidado.
- Abra o app e **deixe-o aberto** o tempo todo (não tranque o iPad).
- O contador "Recados salvos" no rodapé confirma que está funcionando.

## 4. Recuperar os vídeos depois

Os arquivos ficam dentro do app, na pasta `Recados`. Para tirá-los:

- **Pelo Windows:** abra o Sideloadly ▸ *Advanced ▸ ...* ou use o
  compartilhamento de arquivos do iTunes/app Dispositivos Apple (o app aparece
  na lista de compartilhamento de arquivos) e arraste a pasta `Recados` para o
  PC; **ou**
- **No próprio iPad:** app **Arquivos ▸ No meu iPad ▸ Recados**.

## 5. Personalizar

No arquivo `Sources/ViewController.swift`, no topo, dá para mudar:

- `eventTitle` — título grande na tela.
- `eventSubtitle` — instrução menor.
- `maxDuration` — tempo máximo de cada recado (em segundos).

Depois de editar, reenvie ao GitHub e baixe o novo `.ipa`.
