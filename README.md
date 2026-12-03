# Locadora de Bicicletas

Aplicativo Flutter que consome uma API REST e faz o CRUD de bicicletas
(`modelo`, `categoria`, `diaria`).

## URL-base

| Ambiente | URL |
|---|---|
| Emulador Android | `http://10.0.2.2:3000/bicicletas` |
| Simulador iOS / Chrome | `http://localhost:3000/bicicletas` |

A URL é escolhida automaticamente. Em dispositivo físico, informe o IP do
computador que executa a API.

## Como executar

A API deve estar rodando na porta 3000.

```
flutter pub get
flutter run
```

No Chrome (`flutter run -d chrome`) a API precisa permitir CORS.

Dispositivo físico (troque o IP):

```
flutter run --dart-define=API_URL=http://192.168.0.10:3000/bicicletas
```

## Endpoints usados

| Método | Rota | Ação |
|---|---|---|
| GET | `/bicicletas` | Listar |
| POST | `/bicicletas` | Cadastrar |
| PUT | `/bicicletas/:id` | Alterar |
| DELETE | `/bicicletas/:id` | Excluir |

## Testes

```
flutter test
```
