# Stream Deck iOS

Controlador remoto para macOS desenvolvido em **Swift** e **SwiftUI**, com interface inspirada na Central de Controle (Liquid Glass), comunicação bidirecional em tempo real via **WebSocket**, assinatura de comandos com **HMAC-SHA256** e bloqueio biométrico (**Face ID / Touch ID**).

## Requisitos

- **iOS Deployment Target:** 16.2+
- **Xcode:** 14.2+ (Swift 5.7.2)
- **macOS:** servidor WebSocket compatível na mesma rede local

## Arquitetura (MVVM + Injeção de Dependências)

O projeto desacopla interface, gestão de estado, rede e criptografia por meio de protocolos Swift, permitindo testes unitários determinísticos sem rede real nem hardware biométrico:

- **Models:** [DeckButton](Stream%20Deck%20IOS/Models/DeckButton.swift) (Codable, Equatable, id estável e DeckButtonColor).
- **Network:**
  - WebSocketTransport / URLSessionWebSocketTransport: isola URLSessionWebSocketTask, evita *tasks* órfãs ao reconectar e usa proxy fraco de *delegate* para impedir *retain cycles*.
  - MessageSigning / HMACSHA256Signer + SignatureMessage: calcula a assinatura HMAC-SHA256 dos comandos.
  - CommandPayloadBuilder: serializa o payload JSON enviado ao servidor.
  - CredentialsProviding / KeychainCredentialsProvider: fornece a URL do servidor e a chave HMAC armazenada no Keychain.
  - ReconnectPolicy / Scheduling: reconexão automática com *backoff* exponencial (1s -> 30s).
  - NetworkManager (@MainActor, CommandSending): orquestra conexão, estado (ConnectionState), envio de comandos e sincronização de deviceStates.
- **Auth:** BiometricAuthenticating / LocalAuthenticationAuthenticator (LAContextProtocol).
- **ViewModels:** AppLockViewModel, DeckViewModel e SliderViewModel (com *throttle* de 100 ms testável via DateProviding).
- **Views:** AppLockView, StreamDeckView (ContentView), CredentialsSettingsView, LiquidGlassButtonView, ControlCenterFocusButtonView e LiquidGlassSliderView.

## Segurança

- **Keychain & UserDefaults:** a chave secreta HMAC é armazenada de forma cifrada no **Keychain do iOS** (KeychainCredentialsProvider), enquanto o endereço WebSocket do servidor é salvo em UserDefaults. Nenhuma credencial sensível fica fixa no código-fonte.
- **Autenticação biométrica:** LocalAuthenticationAuthenticator utiliza .deviceOwnerAuthentication (Face ID / Touch ID com *fallback* automático para a senha do iPhone), bloqueando o acesso caso não haja biometria ou código configurado.
- **Ciclo de vida:** ao entrar em .background, Stream_Deck_IOSApp bloqueia o aplicativo (lock()) e encerra o WebSocket; ao voltar para .active, exige nova autenticação antes de reconectar.
- **Logs:** utiliza os.Logger apenas com metadados operacionais, sem expor tokens, assinaturas ou payloads.

## Protocolo WebSocket + HMAC-SHA256

### Assinatura dos comandos

A mensagem assinada segue o contrato esperado pelo servidor no Mac:

- **Sem valor:** action|timestamp (ex.: modo_foco|1700000000)
- **Com valor:** action|value|timestamp (ex.: set_volume|0.5|1700000000)

A assinatura é calculada com HMAC<SHA256> sobre a string UTF-8 utilizando a chave do Keychain e codificada em **hexadecimal minúsculo (64 caracteres)**.

### Payload enviado (JSON)

```json
{
  "action": "set_volume",
  "timestamp": 1700000000,
  "signature": "<hmac_sha256_hex>",
  "value": 0.5
}
```

> A chave secreta nunca trafega na rede. O campo "value" é omitido quando nil.

### Atualização de estado recebida do servidor

```json
{
  "updateState": "modo_foco",
  "isOn": true
}
```

## Como configurar o servidor no aplicativo

1. Abra o aplicativo no iPhone ou Simulador e autentique-se com Face ID / Touch ID (ou código do dispositivo).
2. Toque no ícone de engrenagem no canto superior direito (ContentView) para abrir CredentialsSettingsView.
3. Informe o endereço WebSocket do servidor no Mac (ex.: ws://192.168.1.100:8080/ws) e o token secreto compartilhado (salvo no Keychain).
4. Toque em **Guardar e Reconectar** para aplicar a configuração.

## Testes unitários

A suíte Stream Deck IOSTests reúne **26 testes unitários** executados com dublês/mocks (MockWebSocketTransport, MockBiometricAuthenticator, MockLAContext, FixedDateProvider, ManualScheduler, SpyCommandSender e SpyHapticFeedback), sem dependências de rede ou hardware:

- HMACSHA256SignerTests: vetores *golden* e redação de segredos nos logs.
- CommandPayloadTests: estrutura JSON e omissão de segredo/valor nulo.
- DeckButtonCodingTests: serialização Codable e *fallback* de cores.
- NetworkManagerTests: estados de conexão, *backoff* exponencial, atualização de estado e ausência de *retain cycles*.
- AppLockViewModelTests: máquina de estados, concorrência e *fallback* .deviceOwnerAuthentication.
- DeckAndSliderViewModelTests: *throttle*, *clamping* (0...1), *haptics* e prevenção de envios duplicados.

Para executar todos os testes no Terminal:

```bash
xcodebuild test \
  -project "Stream Deck IOS.xcodeproj" \
  -scheme "Stream Deck IOS" \
  -destination 'platform=iOS Simulator,name=iPhone 14' \
  -only-testing:"Stream Deck IOSTests" \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO
```
