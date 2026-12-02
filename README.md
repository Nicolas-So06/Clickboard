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
| Nicolas Soares Oliveira | Product Owner (PO) | Desenvolvedor | _<definir>_ |
| João Vitor Cirico | Desenvolvedor | Product Owner (PO) | _<definir>_ |
| João Emanuel Silva Neri | Scrum Master (SM) | Desenvolvedor | _<definir>_ |
| Richard Machado dos Santos | Desenvolvedor | Scrum Master (SM) | _<definir>_ |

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

> Pedido do cliente: *"Mandei um aviso novo para a turma e ninguém recebeu, e o app não me
> disse nada. Também quero conseguir tirar do ar um aviso que saiu errado, sem pedir ajuda
> para ninguém."*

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

### 📝 User Story

**US-03 - Publicar e retirar avisos com resposta clara**
**Como** coordenação, **quero** publicar e retirar avisos pelo próprio app, sabendo na hora se
deu certo ou errado, **para** que a turma receba o aviso certo sem eu depender de ninguém.

*Critérios de aceite:*
- **Dado** que sou coordenação, **quando** publico um aviso com título e mensagem (ou arquivo),
  **então** vejo "Aviso publicado para a turma" e ele aparece no topo do mural.
- **Dado** um aluno com o app aberto no mural, **quando** a coordenação publica um aviso,
  **então** o aviso aparece para ele sem reabrir o app.
- **Dado** que a publicação falha (sem internet, servidor recusa, arquivo acima de 2 MB),
  **quando** toco em publicar, **então** vejo o motivo em português, o formulário continua
  aberto com o que digitei e nenhum aviso pela metade é criado.
- **Dado** que sou coordenação, **quando** retiro um aviso e confirmo, **então** ele some do
  mural de todos e vejo "Aviso retirado do mural".
- **Dado** que sou aluno, **quando** abro um aviso, **então** não vejo as opções de publicar
  nem retirar, e o servidor recusa se eu tentar por fora do app.

### 🗺️ Plano do release

**Objetivo:** a coordenação publica e retira avisos sozinha, com resposta clara, e a turma
recebe na hora.

| # | Item do MVP | MoSCoW | Justificativa |
|---|---|---|---|
| 1 | Publicar aviso pelo app (título + mensagem) | Must | É o pedido central do cliente |
| 2 | Retirar aviso com confirmação | Must | "Tirar do ar um aviso que saiu errado" |
| 3 | Mural em tempo real | Must | Causa do "ninguém recebeu" |
| 4 | Resposta clara: prazo, erro em português, nada pela metade | Must | Causa do "o app não me disse nada" |
| 5 | Item de reuso: `FileStorage` (Adapter) | Must | Exigido pela N3 e usado pelo anexo |
| 6 | Anexar PDF ou imagem ao aviso | Should | Avisos antigos já eram PDF; útil, mas o texto resolve o pedido |

**Fica para depois:**
- **Notificação push (Won't):** precisa de um servidor para enviar (Cloud Functions, que exige o
  plano pago Blaze) e de guardar o token de cada aparelho. O mural em tempo real resolve o
  pedido sem custo.
- **Editar aviso (Could):** retirar e publicar de novo atende o caso do aviso errado.

### 🏃 Sprint 3

**Sprint Goal:** *a coordenação publica e retira avisos pelo app e sempre sabe se deu certo; a
turma vê o aviso na hora.*

| Item | Descrição | MoSCoW | Pts (Planning Poker) |
|---|---|---|---|
| N3-1 | Teste de regressão + `FileStorage` (Adapter) | Must | _<votar>_ |
| N3-2 | Repositório e controller: publicar, retirar, tempo real, prazo | Must | _<votar>_ |
| N3-3 | Tela: botão Novo aviso, formulário, retirar com confirmação | Must | _<votar>_ |
| N3-4 | Anexo no aviso | Should | _<votar>_ |
| N3-5 | README da Sprint 3 + vídeo | Must | _<votar>_ |

**Definition of Done:** a mesma da Sprint 2 (teste no caminho principal, sem code smell novo,
revisado por um colega em PR, mergeado na `main`, CI verde).

**Papéis:** ver a tabela da equipe, coluna Sprint 3.

### ♻️ Item de reuso: padrão Adapter
- **Problema real:** o `DocumentController` dependia diretamente do `SupabaseStorageService`, e
  os avisos também iam precisar guardar arquivos.
- **Padrão:** **Adapter**. A interface `FileStorage` (`lib/src/core/services/file_storage.dart`)
  define `upload` e `delete`; o `SupabaseStorageService` é o adaptador da API REST do Supabase.
  Documentos e avisos usam a interface pelo `fileStorageProvider`; trocar de serviço é escrever
  outro adaptador, sem mexer em quem usa.
- **Teste que protege:** `test/features/documents/document_controller_test.dart` (regressão da
  exclusão, escrita antes da mudança e passando antes e depois) e o teste de contrato em
  `supabase_storage_service_test.dart`. Nos testes, o `FakeStorageService` implementa a mesma
  interface.

### 🧪 Testes da Sprint 3
- `test/features/notices/notice_repository_test.dart`: leitura de avisos antigos, gravação,
  retirada e lista em tempo real.
- `test/features/notices/notice_controller_test.dart`: só a coordenação publica/retira,
  validação, recusa do storage, servidor sem resposta e anexo órfão.
- `test/features/notices/notice_screens_test.dart`: botão Novo aviso só para a coordenação,
  aviso aparecendo no mural sem recarregar, erro no formulário e retirada com confirmação.

**Prints:**
- _<print da votação do Planning Poker com os votos de todos>_
- _<print do `flutter test` passando>_

### 📊 Resultado
- **Sprint Goal:** _<atingido? sim/não e por quê>_
- **O que ficou de fora:** notificação push (ver Plano do release).
- **Vídeo:** _<preencher: link não-listado>_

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
