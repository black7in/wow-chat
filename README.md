# WoW Chat

Aplicación Flutter para chatear en servidores de World of Warcraft: Wrath of the Lich King (3.3.5a / AzerothCore) desde el móvil o escritorio, sin necesidad de tener el cliente del juego abierto.

## Funcionalidades

- **Autenticación SRP6** contra el auth server (puerto 3724)
- **Selección de reino y personaje** con avatars animados (GIF) por clase, raza y género
- **Chat global** — Say, Yell, Emote con selector de modo
- **Chat de hermandad** — mensajes y lista de miembros online/offline con actualización manual
- **Susurros** — conversaciones privadas estilo burbuja
- **/who** — búsqueda de jugadores por nombre, hermandad y rango de nivel
- **Reconexión automática** con diálogo cuando se pierde la sesión

## Requisitos

- Flutter SDK ≥ 3.11
- Servidor AzerothCore (u compatible WotLK 3.3.5a) accesible en red

## Instalación

```bash
git clone <este-repo>
cd wow_chat
flutter pub get
flutter run
```

Para escritorio Windows:

```bash
flutter run -d windows
```

## Uso

1. Introduce el **realmlist** (host del auth server), usuario y contraseña de la cuenta.
2. Selecciona el **reino**.
3. Selecciona el **personaje**.
4. Usa las pestañas inferiores para navegar entre **Global**, **Hermandad** y **Susurros**.
5. El icono 👥 en la barra superior abre el panel **/who**.

## Dependencia principal

[dart_wotlk_client](https://github.com/black7in/dart_wotlk_client) — librería Dart que implementa el protocolo WoW WotLK (auth SRP6, cifrado ARC4, packets world server).

## Estructura del proyecto

```
lib/
├── main.dart
├── theme/wow_colors.dart          # paleta WotLK
├── screens/                       # login, reino, personaje
├── chat/
│   ├── models/chat_entry.dart     # modelos de mensaje
│   ├── providers/chat_provider.dart  # estado global de chat
│   ├── screens/                   # shell, global, hermandad, susurros, /who
│   └── widgets/                   # ChatInputBar, ChatMessageTile
└── utils/wow_assets.dart          # CharacterAvatar + helpers
assets/avatars/                    # GIFs: Clase-Raza-genero.gif
```
