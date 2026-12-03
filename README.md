# Meu Jardim

Aplicativo móvel (Flutter) para organizar plantas e acompanhar os cuidados com elas.
Funciona **offline-first**: tudo é gravado primeiro no aparelho (SQLite) e sincronizado
com o Supabase quando há internet.

**UniSENAI · Desenvolvimento para Dispositivos Móveis**
**Integrantes:** Felipe de Sousa Tristão · Bruno Severino

## Funcionalidades

- **4 CRUDs** completos (cadastrar, listar, editar e remover): **Espécie**, **Ambiente**,
  **Planta** e **Registro de cuidado**.
- **Câmera** (recurso nativo): foto da planta no cadastro e na edição, com miniatura na lista.
- **Detalhe da planta**: dados, histórico de cuidados e resumo de rega
  (última rega, próxima rega e aviso de atraso, a partir da frequência da espécie).
- **Regras de negócio**: espécie ou ambiente em uso por alguma planta não pode ser removido.
- **Sincronização automática** com o Supabase e ícone na barra superior com as pendências.
- Telas tratam os estados **carregando, sucesso, vazio e erro**.

## Tecnologias

| Item | Uso |
|---|---|
| Flutter 3.35.3 / Dart 3.9.2 | Aplicativo (alvo: Android) |
| `flutter_bloc` (Cubit) | Gerenciamento de estado |
| `sqflite` | Banco local (fonte principal dos dados) |
| `supabase_flutter` | API/backend remoto (tabelas + Storage de fotos) |
| `image_picker` | Câmera |
| `connectivity_plus` | Detectar quando a internet volta |
| `uuid`, `intl`, `equatable`, `path_provider` | Apoio |

## Arquitetura

```
UI (pages/widgets) -> Cubit -> Repository -> SQLite (fonte principal)
                                                 |
 EventosDados.alterados -> SyncCubit -> SyncService -> Supabase (tabelas + Storage)
```

```
lib/
  core/        utilitários, exceções e EventosDados (avisos entre camadas)
  cubits/      estados e regras de tela (ListaCubit é a base dos demais)
  data/
    local/       DatabaseHelper (SQLite)
    models/      Especie, Ambiente, Planta, RegistroCuidado, PlantaDetalhe
    repositories/  acesso ao SQLite, um por entidade
    services/    FotoService (câmera)
    sync/        SyncService (envio ao Supabase) e SyncMapper
  ui/
    pages/       telas
    widgets/     componentes compartilhados (ListaEstadoView, ItemCard, SyncIndicador...)
```

Cada arquivo começa com um comentário dizendo o seu papel.

### Estados com Cubit

`ListaCubit<T>` é a base: `carregar()`, `recarregar()` e `executar()` (roda uma ação,
avisa que os dados mudaram e recarrega). O estado é um `ListaState` com
`carregando | sucesso | vazio | erro`, e a tela escolhe o que desenhar em
`ListaEstadoView`.

### Offline-first

1. Toda operação (cadastrar, editar, remover) grava **primeiro no SQLite**, com
   `sync_status = 'pending'`.
2. O `SyncCubit` dispara a sincronização ao abrir o app, 2 s depois de alterações,
   quando a internet volta e no toque no ícone.
3. O `SyncService` envia o que está pendente na ordem das chaves estrangeiras
   (espécie e ambiente, planta, registro), sobe as fotos para o Storage e marca `synced`.
4. Exclusões são **lógicas** (`deleted_at`): vão ao servidor e depois são apagadas do aparelho.
5. Conflitos: vale a última alteração enviada (*last-write-wins*).

Todos os IDs são **UUID** gerados no aparelho, então registros criados offline não colidem.

### Modelo de dados

```
Especie (1) --- (N) Planta (N) --- (1) Ambiente
                      |
                     (1)
                      |
                     (N) RegistroCuidado
```

## Como executar

**Pré-requisitos:** Flutter 3.35.3, Android SDK, JDK 21 (`flutter config --jdk-dir=...`) e um
celular com depuração USB ou um emulador. Mantenha o projeto em um caminho **sem espaços**.

1. **Supabase:** crie um projeto e rode `supabase/schema.sql` no *SQL Editor*
   (cria as tabelas, as políticas e o bucket `fotos-plantas`).
2. **Credenciais:** copie `lib/core/env.example.dart` para `lib/core/env.dart` e preencha
   a URL e a chave *publishable* do projeto. Esse arquivo não vai para o Git.
3. Rode:
   ```powershell
   flutter pub get
   flutter run
   ```

### Testes

```powershell
flutter test
flutter analyze
```

### Gerar o APK

```powershell
flutter build apk --release
```
Arquivo: `build/app/outputs/flutter-apk/app-release.apk`.

## Limitações conhecidas

- A sincronização é de **envio** (aparelho -> Supabase); o app não baixa dados do servidor.
- Sem login: as políticas do Supabase liberam leitura e escrita com a chave publishable
  (adequado a um trabalho acadêmico, não a produção).
