<div align="center">
<img width="1200" height="475" alt="GHBanner" src="https://github.com/user-attachments/assets/0aa67016-6eaf-458a-adb2-6e31a0763ed6" />

# River Raid: Retro Strike

Классический River Raid 1983 года в стиле ZX Spectrum — теперь в Telegram

</div>

Аркадный шутер по мотивам оригинального River Raid от Activision. Летишь вниз по реке, уничтожаешь вертолёты, корабли и самолёты, собираешь топливо, не врезаешься в берега. Работает как Telegram Mini App — запускается прямо в мессенджере без установки.

## Что умеет

- Бесконечно генерируемый уровень с мостами и разными врагами
- 3 жизни, нарастающая сложность
- Глобальный Hall of Fame — топ-10 игроков по лучшему результату
- Управление с клавиатуры (Desktop) и тап по экрану (мобильный)
- Работает в Telegram на iOS, Android и Desktop

## Стек

| Часть | Технологии |
|---|---|
| Игра | HTML Canvas + React (CDN), без сборки фронтенда |
| Бэкенд | Node.js + Fastify, REST API для хайскоров |
| Деплой | Docker + nginx, GitHub Actions CI/CD |

## Запуск локально

**Нужно:** Node.js 18+

```bash
npm install

# Бэкенд (API хайскоров, порт 3002)
npm run dev:backend

# Фронтенд (Vite dev server, порт 3000)
npm run dev
```

Открой [http://localhost:3000](http://localhost:3000).

> Без бэкенда игра работает, но Hall of Fame недоступен.

## Структура

```
index.html          — вся игра (React + Canvas в одном файле)
backend/
  index.js          — Fastify сервер, отдаёт статику из dist/
  server.js         — API: GET/POST /api/highscores
data/
  highscores.json   — хранилище рекордов (Docker volume на проде)
```

## Деплой

```bash
docker compose up -d
```

Данные хайскоров живут в Docker volume и не теряются при обновлении.
