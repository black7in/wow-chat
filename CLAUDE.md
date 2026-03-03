# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
flutter pub get          # install/update dependencies
flutter run              # run on connected device or emulator
flutter run -d windows   # run on Windows desktop
flutter analyze          # static analysis (lint)
flutter build apk        # build Android APK
flutter build windows    # build Windows executable
```

There are no tests in this project currently.

## Architecture

### Navigation flow

```
LoginScreen → RealmListScreen → CharacterSelectScreen → ChatShell
```

- **LoginScreen**: collects realmlist host, username, password; calls `WowAuthClient.authenticate()` on port 3724.
- **RealmListScreen**: displays realms returned by auth; user picks one; creates `WorldClient` and calls `authenticateAndGetCharacters()`.
- **CharacterSelectScreen**: calls `loginToWorld(characterGuid)`, subscribes to early events (MOTD, guild roster) via `earlySub`, then immediately starts `keepSessionAlive()` (fire-and-forget, critical for ARC4 cipher sync), creates `ChatProvider`, and navigates to `ChatShell`.
- **ChatShell**: BottomNavigationBar with three tabs — Global (`ZoneChatScreen`), Hermandad (`GuildChatScreen`), Susurros (`WhisperListScreen`). /who button in AppBar opens `WhoScreen`.

### State management

`ChatProvider` (ChangeNotifier) is the single source of truth for all chat state. It is instantiated in `CharacterSelectScreen` and passed directly (no Provider package) through the widget tree. It:
- Holds `zoneMessages`, `guildMessages`, `whisperConversations`, `guildMembers`.
- Subscribes to `worldClient.events` broadcast stream.
- Exposes send methods (`sendSay`, `sendGuild`, `sendWhisper`, etc.) that call the library directly.
- Tracks `_disconnected` and `_disposed` flags; `handleSessionError()` triggers the disconnection dialog.

### Library: dart_wotlk_client

Declared as a git dependency in `pubspec.yaml` but the actual source lives at:
```
D:/EmulacionWow/azerothcore-wotlk/tools/dart_wotlk_client/
```

Key entry points:
- `package:dart_wotlk_client/authserver.dart` → `WowAuthClient`
- `package:dart_wotlk_client/worldserver.dart` → `WorldClient`, all events, `ChatMsg`, `GuildMemberInfo`, `CharacterData`, etc.

The library exposes a **sealed class** event hierarchy via `worldClient.events` (broadcast `Stream<WowEvent>`):
- `MotdEvent` — server MOTD lines on login (`SMSG_MOTD`)
- `GuildEvent` — all guild events: MOTD, join/leave/online/offline, promotions (`SMSG_GUILD_EVENT`)
- `GuildRosterUpdatedEvent` — full roster after login or `getGuildRoster()` call
- `ChatMessageEvent` — all chat messages including `whisperInform` (server echo of sent whispers)
- `ServerMessageEvent`, `ChannelNotifyEvent`, `WhoResponseEvent`
- `ConnectionClosedEvent`, `ConnectionErrorEvent`

`keepSessionAlive()` is the packet reader loop. It must be started immediately after `loginToWorld()` returns, before any `await`, to avoid ARC4 cipher desynchronization. Errors from this future must be routed to `chatProvider.handleSessionError()`.

### Session lifecycle detail

```
loginToWorld()        → emits MotdEvent, GuildEvent, GuildRosterUpdatedEvent via earlySub
keepSessionAlive()    → started synchronously (no await) right after loginToWorld returns
earlySub.cancel()     → cancelled before creating ChatProvider
ChatProvider created  → subscribes to worldClient.events, receives all future events
keepAliveFuture       → .catchError routes to chatProvider.handleSessionError()
```

Early events captured in `earlyZone` / `earlyGuild` are passed as separate lists to `ChatProvider` constructor (`initialZoneMessages`, `initialGuildMessages`) — not merged, to avoid type-filtering bugs.

### Assets and avatars

Avatar GIFs live in `assets/avatars/` with naming convention `Clase-Raza-genero.gif` (genero: `m`/`f`).
`CharacterAvatar` widget in `lib/utils/wow_assets.dart` handles loading with fallbacks: GIF → `default.gif` → colored badge with name initial.

## Key conventions

- **Color opacity**: always use `.withValues(alpha: x)`, never `.withOpacity(x)`.
- **ErrorBuilder parameters**: must be named (`context, error, stack`), not `(_, __, ___)`.
- **Whisper echo**: never add outgoing whispers locally in `sendWhisper`; wait for the server's `ChatMsg.whisperInform` event to display the message (prevents duplicates).
- **Guild unread badge**: only increment `_guildUnread` when `event.senderName != myCharacterName`.
- **Guild message format**: display as `[Nombre]: mensaje` (no `[Hermandad]` prefix) since they appear in a dedicated tab. Officer messages keep `[Oficial]` prefix.
- All UI strings are in Spanish.
