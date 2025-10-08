# Gravador de Áudio - Flutter App

Um aplicativo Flutter para gravação de áudio em formato WAV com funcionalidade de compartilhamento, otimizado para iOS.

## Funcionalidades

- ✅ Gravação de áudio em formato WAV
- ✅ Interface intuitiva com botões de gravação e parada
- ✅ Indicador visual de status da gravação
- ✅ Timer de duração da gravação
- ✅ Compartilhamento de arquivos de áudio
- ✅ Solicitação automática de permissões
- ✅ Feedback haptic para melhor experiência do usuário
- ✅ Design responsivo e moderno

## Tecnologias Utilizadas

- **Flutter**: Framework de desenvolvimento
- **record**: Gravação de áudio
- **permission_handler**: Gerenciamento de permissões
- **share_plus**: Compartilhamento de arquivos
- **path_provider**: Gerenciamento de caminhos de arquivos
- **wav**: Suporte ao formato WAV

## Configuração do Projeto

### Pré-requisitos

- Flutter SDK (versão 3.7.2 ou superior)
- Xcode (para desenvolvimento iOS)
- iOS Simulator ou dispositivo físico iOS

### Instalação

1. Clone o repositório:
```bash
git clone <url-do-repositorio>
cd recorder_audio_app
```

2. Instale as dependências:
```bash
flutter pub get
```

3. Execute o aplicativo:
```bash
flutter run
```

## Configuração para iOS

### Permissões

O aplicativo já está configurado com as permissões necessárias no arquivo `ios/Runner/Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Este aplicativo precisa de acesso ao microfone para gravar áudio.</string>
```

### Executando no iOS

1. **Simulador iOS:**
```bash
flutter run -d ios
```

2. **Dispositivo físico iOS:**
```bash
flutter run -d ios --release
```

3. **Build para distribuição:**
```bash
flutter build ios --release
```

## Estrutura do Projeto

```
lib/
├── main.dart                          # Arquivo principal da aplicação
├── services/
│   ├── audio_recorder_service.dart    # Serviço de gravação de áudio
│   └── share_service.dart             # Serviço de compartilhamento
└── widgets/
    ├── recording_button.dart          # Botão de gravação
    ├── recording_status.dart          # Status da gravação
    └── share_button.dart              # Botão de compartilhamento
```

## Como Usar

1. **Iniciar Gravação**: Toque no botão circular azul com ícone de microfone
2. **Parar Gravação**: Toque no botão circular vermelho com ícone de parada
3. **Compartilhar**: Após gravar, aparecerá um botão verde para compartilhar o arquivo
4. **Permissões**: Na primeira execução, o app solicitará permissão para acessar o microfone

## Características Técnicas

- **Formato de Áudio**: WAV
- **Taxa de Amostragem**: 44.1 kHz
- **Taxa de Bits**: 128 kbps
- **Canais**: Mono (1 canal)
- **Localização**: Arquivos salvos no diretório de documentos do aplicativo

## Solução de Problemas

### Erro de Permissão
Se o aplicativo não conseguir acessar o microfone:
1. Vá para Configurações > Privacidade e Segurança > Microfone
2. Ative a permissão para o aplicativo

### Problemas de Compilação
Se encontrar erros de compilação:
```bash
flutter clean
flutter pub get
flutter run
```

### Problemas no iOS
Para problemas específicos do iOS:
```bash
cd ios
pod install
cd ..
flutter run
```

## Desenvolvimento

### Adicionando Novas Funcionalidades

1. **Novos Serviços**: Adicione na pasta `lib/services/`
2. **Novos Widgets**: Adicione na pasta `lib/widgets/`
3. **Dependências**: Atualize o arquivo `pubspec.yaml`

### Testes

Para executar os testes:
```bash
flutter test
```

## Licença

Este projeto está sob a licença MIT. Veja o arquivo LICENSE para mais detalhes.

## Contribuição

Contribuições são bem-vindas! Por favor, abra uma issue ou pull request.

## Suporte

Para suporte ou dúvidas, abra uma issue no repositório do projeto.