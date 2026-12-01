# Monitor Hidro RS

Aplicativo Android desenvolvido em **Flutter** para monitoramento hidrometeorológico e acompanhamento de risco de enchentes no Rio Grande do Sul, com acesso público voltado à consulta cidadã.

---

## 1. Funcionalidades e Requisitos Atendidos

- **HM-01 (Tela Inicial):** Resumo das estações favoritas agrupadas por nível de alerta (*Normal, Atenção, Alerta e Emergência*) com cores semânticas.
- **HM-02 (Lista e Mapa):** Visualização das estações em lista e em mapa interativo gratuito (OpenStreetMap) com marcadores coloridos conforme o risco.
- **HM-03 (Detalhes da Estação):** Exibição do nível do rio, chuva acumulada (24h, 48h, 72h) e dados meteorológicos extras (temperatura, umidade, pressão atmosférica e vento).
- **HM-04 (Gráficos):** Gráfico de linha com histórico horário por estação, exibindo unidade de medida (`mm` ou `m`) e data/hora das medições.
- **HM-05 (Filtros, Busca e Favoritos):** Busca por nome/município, filtros por região, tipo de estação e período do gráfico (24h, 48h, 72h), além de favoritos salvos localmente.
- **HM-06 (Limiares):** Tabela informativa com os limites oficiais de chuva acumulada para Atenção, Alerta e Emergência.
- **HM-07 (Notificações Locais):** Alertas locais automáticos para estações favoritas em risco e botão de **"Testar Notificação"** na tela inicial.
- **HM-08 (Risco de Alagamento):** Card indicativo de potencial risco de alagamento calculado a partir das medições da estação.
- **HM-09 (Status e Erros):** Exibição da data/hora da última atualização, indicador de carregamento (`CircularProgressIndicator`), aviso de dados atrasados (> 3 horas) e mensagens amigáveis em caso de falha de rede ou API.
- **HM-10 (Sobre e Aviso Legal):** Informações sobre a fonte dos dados, nota de privacidade, telefones de emergência e aviso de caráter não oficial.

---

## 2. Estrutura de Pastas

```text
lib/
├── main.dart                      # Inicialização, tema Material 3 e navegação principal
├── models/
│   └── estacao.dart               # Modelo Estacao, MedicaoHistorico e cálculo de alertas
├── services/
│   ├── api_service.dart           # Requisições GraphQL, cache de 60s e modo mock
│   ├── favoritos_service.dart     # Persistência local de favoritos (SharedPreferences)
│   └── notificacao_service.dart   # Notificações locais Android
├── screens/
│   ├── home_screen.dart           # Tela Inicial (Resumo e Favoritas)
│   ├── estacoes_screen.dart       # Lista e Mapa interativo com busca e filtros
│   ├── detalhes_screen.dart       # Detalhes, gráfico histórico, risco e limiares
│   └── sobre_screen.dart          # Aviso legal, telefones úteis e privacidade
└── widgets/
    ├── estacao_card.dart          # Card reutilizável de estação
    └── risco_alagamento_card.dart # Card de potencial risco de alagamento
```

---

## 3. Configuração e Compilação

### Pré-requisitos
- **Flutter SDK** (3.2.0 ou superior)
- **Android Studio** ou **VS Code** com extensões Flutter/Dart
- **JDK 17** (recomendado pelo Android Gradle Plugin)
- Dispositivo Android físico ou Emulador com **Android 7.0 (API 24)** ou superior

### Passo a passo para rodar o projeto

1. **Clone o repositório:**
   ```bash
   git clone https://github.com/SEU-USUARIO/monitor-hidro-rs.git
   cd monitor-hidro-rs
   ```

2. **Instale as dependências:**
   ```bash
   flutter pub get
   ```

3. **Execute em modo de desenvolvimento (Debug):**
   ```bash
   flutter run
   ```

4. **Gere o APK de produção (Release):**
   ```bash
   flutter build apk --release
   ```
   O arquivo gerado ficará disponível em:
   `build/app/outputs/flutter-apk/app-release.apk`

### Configuração de Ambientes (Homologação / Produção / Mock)
No arquivo `lib/services/api_service.dart`, existem flags no topo da classe `ApiService` para facilitar testes e homologação:
- `usarDadosMock = false`: altere para `true` para simular estações offline (útil para demonstrar os 4 níveis de alerta sem depender da rede).
- `usarAmbienteHomologacao = false`: altere para `true` para apontar para `_urlHomologacao`.
- `_tokenAcesso = ''`: preencha caso o ambiente de homologação exija autenticação via cabeçalho `Authorization: Bearer <token>`.

---

## 4. Documentação das Telas

| Tela | Arquivo | Objetivo Principal |
| :--- | :--- | :--- |
| **Início** | `home_screen.dart` | Exibe contadores de estações favoritas por nível de alerta, barra com horário da última atualização, botão para testar notificação e lista das estações acompanhadas. |
| **Estações (Lista / Mapa)** | `estacoes_screen.dart` | Permite buscar estações por nome/município, filtrar por região e tipo, alternar entre visualização em Lista e Mapa interativo (OpenStreetMap) e favoritar estações. |
| **Detalhes da Estação** | `detalhes_screen.dart` | Mostra o card de risco de alagamento, medições hidrológicas (rio e chuva 24h/48h/72h), dados meteorológicos, gráfico histórico interativo (24h/48h/72h) e tabela de limiares. |
| **Sobre e Avisos** | `sobre_screen.dart` | Apresenta o aviso legal (caráter informativo/não oficial), telefones de emergência (199, 193, 192), legenda dos níveis de alerta, fontes de dados e nota de privacidade. |

---

## 5. Fluxo de Navegação

O aplicativo utiliza uma barra de navegação inferior (`NavigationBar`) controlada pelo `TelaPrincipal` em `main.dart`, sem necessidade de login:

```text
TelaPrincipal (NavigationBar)
 ├── Aba 1: Início (HomeScreen)
 │     ├── Botão "Testar Notificação" ──► Dispara notificação local (HM-07)
 │     ├── Botão "Explorar Estações" ──► Muda para a Aba 2
 │     └── Toque em um Card Favorito ──► DetalhesScreen
 │
 ├── Aba 2: Estações (EstacoesScreen)
 │     ├── Alternar Lista ◄──► Mapa Interativo (FlutterMap)
 │     ├── Busca / Filtros (Região e Tipo)
 │     └── Toque em Card ou Marcador no Mapa ──► DetalhesScreen
 │           └── Seletor de Período (24h / 48h / 72h) e Variável (Chuva / Rio)
 │
 └── Aba 3: Sobre (SobreScreen)
       └── Aviso Legal, Telefones de Emergência, Legenda e Privacidade
```

---

## 6. Endpoints Consumidos (GraphQL)

O aplicativo consome a API oficial da Rede Hidrometeorológica da Defesa Civil do RS via **HTTPS POST**:

- **URL Base:** `https://redehidrometeorologica.defesacivil.rs.gov.br/graphql`
- **Cabeçalhos:** `Content-Type: application/json`, `Accept: application/json` (e `Authorization: Bearer <token>` quando configurado).

### Query 1: `Tags_data` (Lista e medições atuais)
Busca todas as estações ativas (`show != "false"`) do cliente `"casa-militar-defesa-civil-rs"`, retornando localização (`latitude`, `longitude`, `bacia`, `regiao`), nível do rio, chuva acumulada (`h024`, `h048`, `h168`) e dados meteorológicos.

### Query 2: `Historic` (Histórico para o gráfico)
Busca a série temporal horária de uma estação específica com os parâmetros:
- `system`: `Qualle_Hidrometeorologia`
- `client`: `"casa-militar-defesa-civil-rs"`
- `stationCode`: código da estação (ex.: `"DCRS-00001"`)
- `startDate` / `endDate`: intervalo no formato `"YYYY-MM-DD HH:mm:ss"`
- `interval`: `"HOUR_1"`
- `opts`: `{ ordenacao: ASC }`

### Tratamento do Limite de Requisições (Rate Limit de 60s)
Como a API limita requisições consecutivas em um intervalo de 60 segundos, o `ApiService` implementa:
1. **Cache em memória de 60 segundos** para a lista de estações e para o histórico individual de cada estação.
2. **Download único de 72 horas:** ao abrir os detalhes de uma estação, o app busca 72h de uma única vez e realiza a filtragem para **24h, 48h ou 72h** localmente na memória.

---

## 7. Regra de Classificação de Alertas

A classificação é calculada localmente em `Estacao.calcularNivelAlerta()`, prevalecendo sempre o maior nível atingido:

| Nível | Cor | Condição (Chuva Acumulada) |
| :--- | :--- | :--- |
| **NORMAL** | Verde (`#2E7D32`) | Nenhuma condição abaixo atingida |
| **ATENÇÃO** | Amarelo (`#F9A825`) | `24h ≥ 30 mm` ou `48h ≥ 50 mm` ou `72h ≥ 60 mm` |
| **ALERTA** | Laranja (`#EF6C00`) | `24h ≥ 50 mm` ou `48h ≥ 70 mm` ou `72h ≥ 90 mm` |
| **EMERGÊNCIA** | Vermelho (`#C62828`) | `24h ≥ 80 mm` ou `48h ≥ 100 mm` ou `72h ≥ 120 mm` |

---

## 8. Permissões do Dispositivo e Privacidade

Declaradas em `android/app/src/main/AndroidManifest.xml`:

- **`android.permission.INTERNET`**: necessária para consultar a API GraphQL da Defesa Civil RS e carregar os blocos de mapa do OpenStreetMap.
- **`android.permission.POST_NOTIFICATIONS`**: necessária no **Android 13 (API 33) ou superior** para exibir notificações locais de alerta das estações favoritas.

**Configurações adicionais do Android (`android/app/build.gradle.kts`):**
- `minSdk = 24` (compatível com Android 7.0 ou superior).
- `isCoreLibraryDesugaringEnabled = true` com `desugar_jdk_libs:2.1.4` (exigido pelo pacote `flutter_local_notifications`).

**Privacidade:** O aplicativo não exige cadastro, não coleta dados pessoais nem envia informações do usuário para servidores externos. Apenas os códigos das estações favoritadas ficam armazenados localmente no aparelho via `SharedPreferences`.