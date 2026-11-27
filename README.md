# FOX TDX Macro

Модульный макрос для **Tower Defense X (TDX)** с умной 360° спиралью постановки, безопасным кэшем HUD-способностей и плавным интерфейсом в стиле Neverlose.

## Быстрый запуск

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Zer0mistakes/fox-tdx-macro/main/loader.lua"))()
```

## Структура проекта

- `loader.lua` — компактный загрузчик модулей с GitHub
- `src/config.lua` — сервисы, конфигурация, состояние и очистка предыдущего запуска
- `src/engine.lua` — запись/воспроизведение, ремаппинг ID, проверка позиций, ретраи апгрейдов и кэшированный поиск способностей
- `src/ui.lua` — интерфейс в стиле Neverlose с анимациями `TweenService`
