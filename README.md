# EstacionaAI

O **Estaciona Aí** tem como objetivo principal otimizar a experiência de estacionamento urbano, permitindo que os usuários encontrem rapidamente vagas disponíveis, comparem preços e realizem todo o processo de entrada e pagamento de forma automatizada. A aplicação integra informações em tempo real sobre estacionamentos próximos, reduzindo o tempo gasto na busca por vagas e tornando o processo mais eficiente e transparente.

Além disso, o projeto busca modernizar a gestão de estacionamentos ao substituir métodos tradicionais, como tickets e catracas, por um sistema baseado em scanner e pagamento digital. Dessa forma, a solução promove maior praticidade para os usuários e oferece aos administradores ferramentas para melhor controle de vagas, fluxo de veículos e receita.

## Instalação e Configuração Inicial do Flutter

O Flutter deve ser instalado juntamente com o SDK do Android, Android Studio e as variáveis de ambiente configuradas corretamente. Após a instalação, execute `flutter doctor` para verificar dependências, configurar um dispositivo físico ou emulador e garantir que o ambiente esteja pronto para compilar e executar projetos.

## Instruções de utilização


### Estaciona Aí

<img width="100" src="Codigo/estacionaai/assets/images/logos/logo_estacionaai.png">

```shell script
flutter run --flavor client -t lib/main_client.dart
```

### Estaciona Aí Business

<img width="100" src="Codigo/estacionaai/assets/images/logos/logo_estacionaai_business.png">

```shell script
flutter run --flavor business -t lib/main_business.dart
```


# Informações Adicionais

# EstacionaAI

## Visao Geral

O EstacionaAI e um aplicativo Flutter multiplataforma com dois flavors:

- `client`: fluxo do usuario final para localizar e utilizar estacionamentos.
- `business`: fluxo operacional para proprietarios e funcionarios.

O projeto compartilha a maior parte do codigo entre os dois perfis e define apenas a configuracao especifica de cada flavor nos entry points.

## Arquitetura do app

### Inicializacao

O processo de bootstrap do app segue esta divisao:

- `lib/main_client.dart`: configura titulo, logo e flavor `client`.
- `lib/main_business.dart`: configura titulo, logo e flavor `business`.
- `lib/main_common.dart`: executa a inicializacao comum.
- `lib/flavor_config.dart`: define a estrutura de configuracao dos flavors.

Na inicializacao comum, o app:

1. garante o binding do Flutter;
2. carrega o arquivo `.env`;
3. inicializa o Firebase;
4. executa a configuracao inicial do aplicativo;
5. restaura sessoes persistidas de cliente e business;
6. sobe a `ProviderScope` do Riverpod e monta a interface.

### Organizacao em camadas

```text
lib/
├── core/
│   ├── constants/
│   └── variables/
├── features/
│   ├── auth/
│   ├── client/
│   └── owner/
├── shared/
│   ├── data/
│   ├── models/
│   ├── presentation/
│   └── Services/
├── flavor_config.dart
├── main_business.dart
├── main_client.dart
└── main_common.dart
```

- `core/`: definicoes globais, constantes visuais e variaveis compartilhadas.
- `features/`: modulos de negocio separados por dominio funcional.
- `shared/data/`: acesso a banco local, Firebase, repositorios e sincronizacao.
- `shared/models/`: entidades e estruturas de dados reutilizadas no app.
- `shared/presentation/`: widgets, layouts e componentes de UI compartilhados.
- `shared/Services/`: servicos auxiliares transversais.

## Dependencias principais

O projeto usa as seguintes bibliotecas como base arquitetural:

- `flutter_riverpod`: gerenciamento de estado e injecao de configuracao.
- `firebase_core`, `cloud_firestore`, `firebase_auth`: integracao com Firebase.
- `sqflite` e `path`: persistencia local.
- `flutter_dotenv`: carga de configuracao por ambiente.
- `google_maps_flutter`, `flutter_map`, `latlong2`, `geolocator`: mapa e geolocalizacao.
- `google_mlkit_text_recognition`: leitura de texto por OCR.

## Requisitos de ambiente

- Flutter SDK compativel com `Dart SDK ^3.10.0`.
- Android Studio para builds Android.
- Xcode para builds iOS/macOS, quando aplicavel.
- Projeto Firebase configurado para os ambientes utilizados.

## Configuracao local

### 1. Instalar dependencias

```bash
flutter pub get
```

### 2. Criar o arquivo `.env`

O projeto referencia o arquivo `.env` nos assets e le a chave `API_KEY` na inicializacao. Crie o arquivo na raiz de `Codigo/estacionaai/`.

Exemplo:

```env
API_KEY=YOUR_GOOGLE_MAPS_API_KEY
APP_ENV=development
ENABLE_ANALYTICS=false
```

### 3. Conferir o ambiente Flutter

```bash
flutter doctor -v
```

## Execucao em desenvolvimento

Como o projeto nao possui `lib/main.dart`, sempre informe o target correto ao executar ou gerar build.

### Rodar flavor cliente

```bash
flutter run --flavor client -t lib/main_client.dart
```

### Rodar flavor business

```bash
flutter run --flavor business -t lib/main_business.dart
```

## Builds

### APK do flavor cliente

```bash
flutter build apk --flavor client -t lib/main_client.dart
```

### APK do flavor business

```bash
flutter build apk --flavor business -t lib/main_business.dart
```

### Web

```bash
flutter build web -t lib/main_client.dart
```

Se um build for executado sem `-t`, o Flutter tentara usar `lib/main.dart`, que nao existe neste projeto.

## Qualidade e manutencao

Comandos uteis durante o desenvolvimento:

```bash
flutter analyze
flutter test
```

## Observacoes importantes

- O arquivo `.env` esta listado em `pubspec.yaml` como asset e precisa existir para a inicializacao funcionar corretamente.
- A configuracao visual e de identidade de cada flavor e definida antes da chamada de `mainCommon`.
- O fluxo inicial decide a tela principal com base nas sessoes persistidas de cliente ou business.
