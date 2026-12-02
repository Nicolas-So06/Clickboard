<p align="center">
  <img src="assets/logo/logo.png" alt="ClickBoard" width="160">
</p>

<h1 align="center">ClickBoard</h1>

<p align="center">
  Aplicativo acadêmico em <strong>Flutter</strong> para alunos acompanharem
  <strong>avisos, notas e documentos</strong> da faculdade.
</p>

---

## 📌 Sobre o projeto

O **ClickBoard** é um aplicativo **Flutter** originalmente desenvolvido por
[Abhigyan103](https://github.com/Abhigyan103/Clickboard). Na disciplina de
**Análise, Projeto e Desenvolvimento Ágil**, a nossa equipe recebeu o projeto **pronto** (via *fork*)
para dar continuidade, aplicando práticas ágeis (Scrum + XP): backlog, user stories, Planning Poker,
MoSCoW e entregas incrementais por Sprint.

Este documento descreve **o que foi entregue**, **como o projeto está organizado** e **como executá-lo**.

---

## 👥 Equipe (Grupo 4)

Os papéis são **rotativos** entre as Sprints (prática de XP).

| Integrante | Papel na Sprint 1 | Papel na Sprint 2 | Papel na Sprint 3 |
|---|---|---|---|
| Nicolas Soares Oliveira | Product Owner (PO) | Desenvolvedor | Scrum Master (SM) |
| João Vitor Cirico | Desenvolvedor | Product Owner (PO) | Desenvolvedor |
| João Emanuel Silva Neri | Scrum Master (SM) | Desenvolvedor | Product Owner (PO) |
| Richard Machado dos Santos | Desenvolvedor | Scrum Master (SM) | Desenvolvedor |

> O Matheus Modro Krueger saiu do time no Sprint 2.

---

## ✅ O que foi entregue na Sprint 1

A história da Sprint 1 (pedida pela professora, no papel de cliente) se desdobrou em duas user stories:

### HU01 - Só a coordenação altera conteúdo oficial
Antes, **qualquer** aluno logado podia renomear ou excluir avisos e documentos. Agora:
- cada usuário tem um **perfil** (aluno ou coordenação);
- **adicionar, renomear e excluir** documentos é permitido **apenas à coordenação** - na interface
  (os botões não aparecem para o aluno) **e** no servidor (regras de segurança do Firestore);
- as regras impedem, inclusive, que um usuário se promova a coordenação por conta própria.

### HU02 - Cadastro e acesso apenas com e-mail institucional
- o app aceita apenas e-mails **`@catolicasc.edu.br`** no cadastro, no login e na recuperação de senha
  (inclusive no acesso via Google), com mensagem clara quando o e-mail é de outro domínio;
- e-mails fora do padrão **não travam o app** nem geram departamento/matrícula incorretos.

> Como parte da continuidade, o armazenamento também foi ajustado para funcionar **sem custo** - ver
> a seção [Arquitetura](#-arquitetura).

---

## 🚀 Sprint 2 (N2)

> No Sprint 2 o time passou a trabalhar com TDD, refatoração com teste de regressão,
> revisão por Pull Request e integração contínua. Esta seção **incrementa** a N1.

### 🎯 Sprint Goal
Tornar a autorização de conteúdo oficial confiável **no servidor** (não só na interface) e
corrigir a edição de perfil, com cobertura de testes automatizados e CI.

### 📝 User Stories

#### US-01 - Autorização de avisos e documentos no servidor
**Como** coordenação, **quero** que apenas usuários autorizados consigam renomear, excluir ou
enviar avisos e documentos - inclusive por fora da interface -, **para** que o conteúdo oficial
não seja alterado por quem tenta contornar o aplicativo.

*INVEST:* independente da US-02; negociável (Firestore e Storage podem evoluir em etapas);
tem valor direto de segurança; estimável; pequena o suficiente para um Sprint; testável via
regras no emulador.

**Critérios de aceite:**
- **Dado** um aluno, **quando** ele chama o servidor direto para gravar/apagar em `Documents` ou
  `Notices`, **então** a regra recusa.
- **Dado** um aluno, **quando** tenta mudar o próprio `isAdmin`, **então** é recusado.
- **Dado** a coordenação, **quando** envia/renomeia/apaga pelo app, **então** funciona.
- **Dado** um aluno, **quando** chama o Storage direto para apagar um arquivo, **então** o servidor
  recusa e o arquivo permanece.

#### US-02 - Edição do nome no perfil
**Como** aluno, **quero** alterar meu nome no perfil e vê-lo salvo, **para** manter meus dados
corretos no aplicativo.

*INVEST:* independente; negociável; tem valor para o usuário; estimável; pequena; testável por
testes de unidade e de repositório.

**Critérios de aceite:**
- **Dado** um aluno, **quando** altera o nome e salva, **então** o nome é salvo e persiste após
  reabrir o app.
- **Dado** um nome vazio ou só com espaços, **quando** salva, **então** recebe erro em português e
  nada é gravado.
- **Dado** que a gravação falhou, **quando** salva, **então** recebe mensagem clara (sem sucesso
  falso nem erro silencioso).

### 📋 Backlog do Sprint 2

> Priorização (MoSCoW) e estimativa (Planning Poker) - ratificadas no Planning (issue #1).

| Item | Descrição | MoSCoW | Pts |
|---|---|---|---|
| T3 (US-01) | Autorização no servidor (regras + spike do storage) | Must | 13 |
| T4 (US-02) | Corrigir nome do perfil que não salva | Must | 5 |
| T1 | CI no GitHub Actions + primeiros testes | Must | 5 |
| T6 | Remover código herdado da JGEC (code smell) | Should | 3 |
| T2 | Injetar o storage no DocumentController (testabilidade) | Should | 3 |
| T5 | Tratamento de erro: catch vazio e BuildContext após await | Should | 3 |

**Pendências da N1 levadas ao Sprint 2:** a adaptação do `regValidate` (matrícula fora do padrão
da JGEC) estava em aberto e foi concluída junto da US-02.

### ✅ Definition of Done
Uma história está pronta quando: tem teste automatizado cobrindo o caminho principal; não
introduz code smell conhecido; foi revisada por um colega em Pull Request; está mergeada na
`main`; e a CI está verde (`flutter analyze` e `flutter test`).

### 🔎 Catálogo de code smells

| # | Onde | Smell | Refatoração aplicada | Teste de regressão | Tipo |
|---|---|---|---|---|---|
| 1 | `validators.dart` (`regValidate`) | Validação herdada da JGEC barrava matrícula "N/A", travando o `Form.validate()` e impedindo salvar o perfil | Aceitar matrícula vazia/"N/A"; padrão JGEC extraído para constante nomeada | `test/core/validators_test.dart` | Bug |
| 2 | `profile_repository.dart` (`editProfile`) | Gravava o documento inteiro, reenviando `isAdmin` como string e fazendo a regra do servidor recusar o update | Atualiza apenas os campos editáveis (nome e matrícula) | `test/features/profile/profile_repository_test.dart` | Bug |
| 3 | `student_model.dart` | Código morto: regex e derivações do padrão `@...jgec.ac.in`, nunca exercidas (o app só aceita `@catolicasc.edu.br`) | Remoção dos métodos mortos; `fromEmail` com valores neutros | `test/models/student_model_test.dart` | Refatoração |
| 4 | `supabase_storage_service.dart` + `supabase/policies.sql` | Anon key embutida no app autoriza escrita/exclusão direto no Storage | Chamadas ao Storage passam a enviar o **JWT do usuário** (não a anon key); políticas do bucket só liberam escrita para quem está em `public.admins` (coordenação), via `is_coordinator()` | `test/features/documents/supabase_storage_service_test.dart` (cliente) + evidência manual da recusa no servidor | Bug |
| 5 | `firestore.rules` (`Users` / `isCoordinator`) | Leitura direta de `resource.data.isAdmin`: em contas criadas antes da HU01 o campo não existe, a regra dá erro e recusa a edição do nome | `get('isAdmin', false)` nos dois lados da comparação e em `isCoordinator()` | `firebase/rules-tests/rules.test.js` (aluno antigo sem `isAdmin`) | Bug |
| 6 | `result.dart` e `documents.dart` (ramo `error` do `when`) | Código duplicado e widget errado: o erro devolvia um `Center` dentro do `CustomScrollView`, e a tela inteira ficava vermelha quando a busca falhava | Widget único `SliverMessage` (mensagem dentro de `SliverToBoxAdapter`) usado nas duas telas | `test/features/result/result_screen_test.dart`, `test/features/documents/document_screen_test.dart` | Bug |
| 7 | `signup_form.dart` (callback do `registerUser`) | Uso de `ref`/`context` depois do `dispose`: o roteador leva à verificação de e-mail e descarta o formulário antes do callback ("Cannot use ref after the widget was disposed") | Retorno antecipado com `if (!mounted) return;`; o usuário já é carregado pelo `authStateChanges` no `main.dart` | `test/features/authentication/signup_form_test.dart` | Bug |
| 8 | `document_controller.dart` (campos do `DocumentController`) | Dependências criadas dentro da classe (`DocumentRepository()`, `SupabaseStorageService()`, `RemoteFileService()`): impossível testar o controller sem Firebase e Supabase de verdade | Injeção por providers do Riverpod (`document_providers.dart`); os testes trocam por fakes (`FakeStorageService`, `FakeDocumentRepository`) | `test/features/documents/document_controller_test.dart` (coordenação apaga; aluno é recusado sem chamar o storage; erro do storage vira mensagem em português) | Refatoração |

> **Limitação declarada (US-01, arquivos):** a restrição de escrita no Storage vale depois que
> `supabase/policies.sql` é aplicado no painel do Supabase, com o Third-Party Auth do Firebase
> ativo e os uids da coordenação cadastrados em `public.admins`. O teste automatizado do Storage
> prova o lado do cliente (envio do JWT e tratamento da recusa); a recusa pelo servidor é
> comprovada por evidência manual. Detalhes em `docs/sprint-2/spike-autorizacao-storage.md`.

### 🧪 Como rodar os testes

```sh
# Testes Dart (unidade e repositório)
flutter test

# Testes das regras do Firestore (precisa de Node e JDK/Java)
cd firebase/rules-tests && npm install && cd ../..
firebase emulators:exec --only firestore --project=demo-clickboard "npm --prefix firebase/rules-tests test"
```

> As regras rodam sobre um emulador em Java; no ambiente local sem Java, a execução ocorre na CI.

### 🔗 Links

- **Pipeline de CI (GitHub Actions):** <https://github.com/Nicolas-So06/Clickboard/actions/workflows/ci.yaml>
- **Pull Requests principais:** [#29 — Sprint 2 (N2)](https://github.com/Nicolas-So06/Clickboard/pull/29) (com revisão)
- **Vídeo de demonstração:** <https://youtu.be/7nWzzacQwPI>

---

## 📣 Sprint 3 (N3)

Na Sprint 3 o time mantém o que já foi feito na N1 e na N2 (permissões, acesso só com e-mail
institucional, autorização no servidor e tratamento de erro) e entrega o controle dos avisos pela
coordenação. Todo código novo tem teste, as mudanças entram por Pull Request revisado por um colega e
a CI (`flutter analyze` e `flutter test`) precisa passar. Esta seção soma ao que já foi feito antes.

> Pedido do cliente: *"Mandei um aviso novo para a turma e ninguém recebeu, e o app não me
> disse nada. Também quero conseguir tirar do ar um aviso que saiu errado, sem pedir ajuda
> para ninguém."*

### Papéis do Sprint 3

A cada sprint os papéis giram, e quem ainda não tinha sido PO ou SM assume agora.

| Papel | Pessoa | GitHub |
|---|---|---|
| Product Owner | João Emanuel Silva Neri | `COXANAY` |
| Scrum Master | Nícolas Soares Oliveira | `Nicolas-So06` |
| Desenvolvedor | João Vitor Cirico | `Ciricoo` |
| Desenvolvedor | Richard Machado dos Santos | `RichardMachadoSantos` |

O PO e o SM também auxiliam nos reviews dos Pull Requests.

### 🔍 O que a equipe encontrou no código
- A coordenação **não tinha como publicar nem retirar avisos pelo app**: o `NoticeRepository`
  só lia, e os avisos só podiam ser criados direto no console do Firebase.
- **"Ninguém recebeu":** o `NoticeController` guardava a lista na primeira carga
  (`keepAlive` + `if (!isRefreshed && state.isNotEmpty) return;`), então quem já estava com o
  app aberto não via o aviso novo sem puxar a tela para atualizar.
- **"O app não me disse nada":** sem internet, a gravação no Firestore espera a confirmação do
  servidor para sempre; sem um prazo, a tela ficaria parada sem resposta.
- A notificação push (FCM) nunca funcionou: o token só era impresso no console e não existe
  servidor que envie a notificação.

### User Story

#### US-03: publicar e remover avisos com feedback claro

Como coordenação, quero publicar e retirar avisos pelo próprio app e receber sempre uma confirmação
clara de sucesso ou de erro, para saber que o aviso chegou (ou não) aos alunos e nunca ficar diante de
uma tela parada.

Verificação INVEST: é independente das histórias anteriores; é negociável, já que publicar, remover e
o feedback de erro podem evoluir em etapas; tem valor direto para a coordenação; é estimável; é pequena
o bastante para caber num Sprint; e é testável por testes de unidade, de widget e pelas regras no
emulador.

Critérios de aceite:

- Dada a coordenação com um aviso válido preenchido, quando toca em publicar, então o aviso é salvo,
  aparece na lista dos alunos (sem eles reabrirem o app) e ela recebe uma confirmação de sucesso.
- Dada uma falha na publicação (sem rede, servidor recusa ou arquivo acima de 2 MB), quando a
  coordenação toca em publicar, então ela recebe uma mensagem de erro clara, o formulário continua
  aberto com o que digitou e o app não trava.
- Dada a coordenação, quando ela remove um aviso e confirma, então ele some da lista de todos e ela
  recebe confirmação; se a remoção falhar, ela recebe um erro claro.
- Dado um aluno, quando ele acessa o mural, então não vê as ações de publicar e remover, e o servidor
  recusa caso ele tente chamar direto.

### Plano do release

Objetivo: dar à coordenação o controle total dos avisos (publicar e remover) com feedback claro,
acabando com a tela parada e o erro silencioso.

MVP (o mínimo que resolve o pedido do cliente):

| Item | MoSCoW | Justificativa |
|---|---|---|
| Publicar aviso com feedback de sucesso ou erro | Must | É o coração do pedido do cliente: hoje não existe publicar aviso no app. |
| Remover aviso com feedback de sucesso ou erro | Must | O cliente pediu publicar e retirar; sem remover a história não se completa. |
| Nenhuma falha silenciosa e nenhuma tela parada | Must | O cliente foi explícito: resposta clara de sucesso ou erro, sempre. |
| Regras do Firestore para a coleção `Notices` (só coordenação escreve e apaga) | Must | Defesa no servidor; sem isso qualquer logado poderia publicar. |
| Item de reuso: padrão de projeto com teste de regressão | Should | Exigido na avaliação da N3 e aplica um padrão a um problema real do repositório. |
| Validação do formulário (título obrigatório) | Should | Evita avisos vazios e deixa a mensagem de erro mais clara ao usuário. |

O que fica para depois e por quê:

- Confirmação antes de remover um aviso (diálogo): reduz remoção acidental, mas não é essencial para a
  história (Could). *Acabou entregue; ver Resultado.*
- Anexar arquivo ao aviso (upload, como nos documentos): útil, porém o aviso já funciona só com texto
  (Could). *Acabou entregue; ver Resultado.*
- Editar ou renomear um aviso: o cliente não pediu, está fora do escopo deste Sprint (Won't).
- Notificações push de novo aviso: fora do escopo e envolveria custo e configuração extra (Won't). O
  envio exige um servidor (Cloud Functions, do plano pago Blaze) e guardar o token de cada aparelho.

### Sprint 3

Sprint Goal: a coordenação publica e remove avisos pelo app e recebe sempre uma confirmação clara de
sucesso ou erro, sem tela parada nem falha silenciosa.

Backlog com a priorização (MoSCoW) e a estimativa (Planning Poker):

| Item | Descrição | Responsável | MoSCoW | Pts |
|---|---|---|---|---|
| T1 | Teste de regressão do fluxo de avisos, escrito antes de mexer (test-first) | Cirico | Must | 2 |
| T2 | `NoticeRepository`: `addNotice` e `deleteNotice` na coleção `Notices` | Cirico | Must | 3 |
| T3 | `NoticeController`: `publishNotice` e `deleteNotice` com gate de coordenação e retorno `Either` | Cirico | Must | 5 |
| T4 | UI: formulário de publicar (só coordenação) e ação de remover no aviso, com `SnackBar` de sucesso e de erro | Richard | Must | 5 |
| T5 | Tratamento de erro ponta a ponta: nenhuma falha engolida, sem tela parada | Richard | Must | 8 |
| T6 | `firestore.rules` para a coleção `Notices` (só coordenação escreve e apaga) e teste no emulador | Richard | Must | 5 |
| T7 | Item de reuso: padrão de projeto com teste de regressão antes | Cirico e Richard | Should | 5 |

Total de pontos: 33.

**Votação do Planning Poker** (pelo grupo do WhatsApp, todos enviando no mesmo horário):

| Item | João Vitor | Richard | Nicolas | João Emanuel | Final |
|---|---|---|---|---|---|
| T1 | 2 | 1 | 5 | 2 | 2 |
| T2 | 3 | 3 | 3 | 3 | 3 |
| T3 | 5 | 2 | 5 | 1 | 5 |
| T4 | 8 | 5 | 5 | 5 | 5 |
| T5 | 3 | 8 | 1 | 8 | 8 |
| T6 | 1 | 2 | 8 | 13 | 5 |
| T7 | 5 | 13 | 5 | 3 | 5 |

Regra do valor final: o voto da maioria; sem maioria, a mediana (T6). Os itens T1, T3, T5 e T6 tiveram
votos bem distantes e o ideal seria discutir e votar de novo; por falta de tempo antes da entrega, o
time registrou a divergência e aplicou a regra. No T6 a divergência veio de o item já estar pronto
desde a N2 (quem votou baixo considerou isso; quem votou alto estimou escrever as regras do zero).

**T6 já estava pronto:** as regras de `Notices` (só a coordenação escreve) e os testes no emulador
(`firebase/rules-tests/rules.test.js`: aluno não grava em `Notices`, coordenação grava) vieram da N2.
Conforme a N3, o item entra no backlog como pronto, com o teste que comprova.

Definition of Done: uma história fica pronta quando tem teste automatizado cobrindo o caminho
principal; as mensagens de sucesso e de erro são claras e em português, sem falha silenciosa; não
introduz code smell conhecido; foi revisada por um colega em Pull Request (o PO e o SM podem revisar);
está mergeada na `main`; a CI está verde (`flutter analyze` e `flutter test`); e o que funcionava na
N1 e na N2 continua funcionando.

### Item de reuso: padrão Adapter

Padrão escolhido: **Adapter**.

Onde foi aplicado: no armazenamento de arquivos. O `DocumentController` dependia diretamente do
`SupabaseStorageService`, e os avisos também passaram a precisar guardar arquivos (anexo). A interface
`FileStorage` (`lib/src/core/services/file_storage.dart`) define `upload` e `delete`; o
`SupabaseStorageService` é o adaptador da API REST do Supabase. Documentos e avisos usam a interface
pelo `fileStorageProvider`, e trocar de serviço (por exemplo, Firebase Storage) é escrever outro
adaptador, sem mexer em quem usa.

Teste que protege: `test/features/documents/document_controller_test.dart` (regressão da exclusão de
documento, escrita antes da mudança e passando antes e depois) e o teste de contrato em
`test/features/documents/supabase_storage_service_test.dart`. Nos testes, o `FakeStorageService`
implementa a mesma interface.

### Testes do Sprint 3
- `test/features/notices/notice_repository_test.dart`: leitura de avisos antigos, gravação, retirada e
  lista em tempo real.
- `test/features/notices/notice_controller_test.dart`: só a coordenação publica/retira, validação,
  recusa do storage, servidor sem resposta e anexo órfão.
- `test/features/notices/notice_screens_test.dart`: botão Novo aviso só para a coordenação, aviso
  aparecendo no mural sem recarregar, erro no formulário e retirada com confirmação.

### Prints

- Votação do Planning Poker (com os votos de todos):

  ![Votação do Planning Poker no grupo do WhatsApp](docs/sprint-3/planning-poker.png)
- Resultado dos testes (`flutter test` passando, 75 testes):

  ![flutter test: 75 testes passando](docs/sprint-3/flutter-test.png)

### Resultado

- **Sprint Goal atingido: sim.** A coordenação publica e retira avisos pelo app, sempre com
  mensagem de sucesso ou de erro, e o aviso aparece para a turma na hora.
- **Mudança de padrão no item de reuso:** o Planning previa uma Factory na criação do aviso. Durante o
  Sprint, a criação do `Notice` ficou simples (um construtor e o `fromSnapshot`), e o problema real
  apareceu no armazenamento: documentos e avisos precisavam guardar arquivos. Por isso o time aplicou o
  **Adapter** (`FileStorage`), com o teste de regressão escrito antes.
- **Entregue além do MVP:** confirmação antes de retirar, anexo no aviso (até 2 MB) e o mural em tempo
  real, que resolve o "ninguém recebeu" sem notificação push.
- O que ficou de fora e por quê: notificações push (precisam de servidor pago) e editar aviso (o cliente
  não pediu).
- Vídeo de demonstração: `<inserir link não listado>`

### Links

- Pipeline de CI (GitHub Actions): <https://github.com/Nicolas-So06/Clickboard/actions/workflows/ci.yaml>
- Pull Requests principais do Sprint 3: [#32 — US-03 publicar e retirar avisos](https://github.com/Nicolas-So06/Clickboard/pull/32)

---

## 🛠️ Tecnologias

- **Flutter** `3.38.7` · **Dart** `3.10.7` (SDK Dart `>=3.0.5 <4.0.0`)
- **Firebase Authentication** - login (e-mail/senha e Google)
- **Cloud Firestore** - dados (perfis, metadados de avisos e documentos)
- **Supabase Storage** - arquivos (PDFs/imagens dos documentos)
- **Riverpod** - gerência de estado · **go_router** - navegação

> ⚠️ Use as versões acima do Flutter/Dart. Versões muito diferentes podem gerar erros de dependência
> e de API.

---

## 🧱 Arquitetura

O projeto segue **Clean Architecture** com **Riverpod**, separando cada funcionalidade em camadas:

```
lib/src/features/<feature>/
  ├── models/         # modelos de dados (ex.: Document, Notice, Student)
  ├── repository/     # acesso a dados (Firestore, Supabase)
  ├── controllers/    # regras de aplicação e estado (Riverpod)
  └── screens/        # interface (telas e widgets)
```

**Divisão de responsabilidades no backend (tudo em plano gratuito):**

| Precisa | Serviço | Por quê |
|---|---|---|
| Login | Firebase Authentication | e-mail/senha e Google |
| Dados (perfis, avisos, documentos) | Cloud Firestore | gratuito no plano Spark |
| Arquivos (PDF/imagem) | Supabase Storage | gratuito, sem cartão |

O **Firebase Storage** exige o plano pago **Blaze**; por isso os arquivos ficam no **Supabase** e os
metadados no **Firestore** (a URL pública do arquivo é guardada junto do documento). As regras de
segurança do Firestore estão versionadas em [`firestore.rules`](firestore.rules).

---

## ▶️ Como rodar

### 1. Pré-requisitos
- **Flutter `3.38.7`** instalado (`flutter --version` para conferir).
- Os **arquivos de configuração** (contêm chaves, por isso **não ficam no Git**):
  - `lib/firebase_options.dart` e `android/app/google-services.json` (Firebase)
  - `lib/supabase_config.dart` (Supabase - copie de `lib/supabase_config.example.dart` e preencha)
  - 🔑 Peça esses arquivos ao **PO** e cole nos caminhos acima. O time usa **um único** projeto
    Firebase e **um único** projeto Supabase - **não crie projetos próprios**.

### 2. Baixar dependências
```sh
git clone https://github.com/Nicolas-So06/Clickboard.git
cd Clickboard
flutter pub get      # o Flutter também regenera os arquivos de plugin automaticamente
flutter analyze      # deve terminar com 0 erros
```

### 3. Executar
```sh
flutter run            # Android: com um emulador aberto ou um celular (depuração USB)
flutter run -d chrome  # Web: para testar/demonstrar sem emulador
```

| Plataforma | Comportamento |
|---|---|
| **Android** (emulador ou celular) | Experiência completa (inclui notificações e câmera). |
| **Web** (Chrome) | Login, Firestore e documentos (upload/abrir/baixar). Notificações e câmera ficam desligadas - no `lib/main.dart` as notificações só são inicializadas fora da web (`if (!kIsWeb)`), o que **não afeta** o Android. |

<details>
<summary>Preparar a máquina para rodar no Android</summary>

- Instalar o **Android Studio** (traz o Android SDK) e criar um **emulador (AVD)**.
- Ligar o **Modo desenvolvedor** do Windows: `start ms-settings:developers`.
- Aceitar as licenças: `flutter doctor --android-licenses`.
- Validar com `flutter doctor` e rodar `flutter run`.
</details>

---

## 👤 Perfis de usuário (aluno × coordenação)

O perfil é definido pelo campo **`isAdmin`** no documento do usuário na coleção `Users` do Firestore:

- **Aluno** (`isAdmin` = `false`) - vê e baixa avisos/documentos, mas **não** adiciona, renomeia nem exclui.
- **Coordenação** (`isAdmin` = `true`) - gerencia o conteúdo oficial (adicionar, renomear, excluir).

**Para tornar um usuário coordenação:** Firebase Console → Firestore → coleção `Users` → documento do
usuário → definir **`isAdmin` = `true`** → no app, **sair e entrar de novo** para recarregar o perfil.

---

## 📄 Créditos e licença

- **Projeto original:** [Abhigyan103/Clickboard](https://github.com/Abhigyan103/Clickboard) - criado por Abhigyan Singh.
- Distribuído sob a licença **MIT** (ver [`LICENSE`](LICENSE)).
- Continuação acadêmica pela **Equipe 4** - disciplina de Análise, Projeto e Desenvolvimento Ágil.
