# AGENTS.md - Руководство для агентов по разработке

## Обзор проекта

React + TypeScript + Vite проект для Telegram miniApp. Ретро-игра River Raid в стиле ZX Spectrum с Canvas rendering (512x560 pixels), Web Audio API для звуков, Fastify бэкендом на Railway и JSON файловым хранилищем. HALL OF FAME с никнеймами Telegram и общими рекордами.

## Build/Development команды

```bash
npm run dev              # Frontend dev server (localhost:3000)
npm run dev:backend      # Backend server (localhost:3001) - добавить
npm run build            # Production build для Telegram
npm run preview          # Preview собранной версии
npm run lint             # ESLint проверка (рекомендуется добавить)
npm run format           # Prettier форматирование (рекомендуется добавить)
npm test                 # Все тесты (Vitest - рекомендуется добавить)
npm test path/to/test.ts # Запуск одного теста
```

## Code Style Guidelines

- **Константы**: UPPER_SNAKE_CASE (GameState, EntityType, COLORS, CANVAS_WIDTH)
- **Переменные**: camelCase (playerWorldY, handleDeath)
- **Компоненты**: PascalCase (GameEngine)
- **Хуки**: префикс `use` (useAudioEngine)
- **Обработчики событий**: префикс `handle` (handleDeath, handleKeyPress)
- **API функции**: префикс `fetch`/`submit` (fetchHighScores, submitHighScore)
- **Геттеры/утилиты**: префикс `get` (getBanks)
- **TypeScript**: target ES2022, jsx: react-jsx, paths: @/*

## Telegram WebApp SDK Интеграция

```javascript
window.Telegram.WebApp.ready();
const user = window.Telegram.WebApp.initDataUnsafe?.user;
const firstName = user?.first_name || '';
const lastName = user?.last_name || '';
const fullName = firstName && lastName ? `${firstName} ${lastName}` : firstName || `Player${user?.id || ''}`;
const playerId = user?.id.toString() || 'unknown';
```

## Бэкенд (Fastify + Railway)

Framework: Fastify.js на порту 3001. Deploy: Railway. Storage: JSON файл `highscores.json`.

**API endpoints**:
- `GET /api/highscores` - топ-10 рекордов
- `POST /api/highscores` - отправить новый рекорд

**Структура highscores.json**:
```json
{
  "highscores": [
    {"playerId": "123", "displayName": "Иван Иванов", "score": 1000}
  ]
}
```

## Environment Variables

`.env.local` для dev: `BACKEND_URL=http://localhost:3001`
`.env.production` для Railway: `BACKEND_URL=https://your-api.railway.app`

Удалить `process.env.GEMINI_API_KEY` из `vite.config.ts` - не используется.
Локальный backend использует локальный `highscores.json`, Railway использует свой.

## Frontend интеграция с API

```typescript
const fetchHighScores = async () => {
  const res = await fetch(process.env.BACKEND_URL + '/api/highscores');
  return res.json();
};

const submitHighScore = async (score: number, displayName: string) => {
  await fetch(process.env.BACKEND_URL + '/api/highscores', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ playerId, displayName, score })
  });
};
```

## HALL OF FAME UI

```
HALL OF FAME

1. Иван Иванов     0012500
2. Петр Петров     0011200
3. Сидор Сидоров   0009800
4. Player123456789  0008700
5. Player987654321  0006500
```

Fallback для локального dev: Player1, Player2 и т.д.
Top 10 записей. Обновление при Game Over и записи нового рекорда.

## Безопасность бэкенда

- Rate limiting: 1 POST запрос/минута на playerId
- Валидация: score >= 0, displayName не пустой
- CORS для доступа с Telegram домена
- XSS защита при отображении displayName
- Валидация playerId как string

## Рекомендуемые инструменты

- ESLint: @typescript-eslint, react-hooks, react
- Prettier: trailing comma, semi, single quotes
- Vitest: для тестирования логики игры
- Fastify: `npm install fastify @fastify/cors`

## Архитектура и паттерны

Frontend: React hooks (useState, useRef, useCallback, useEffect), Canvas API (~60 FPS), Web Audio API для звуков. Backend: REST API, JSON файловое хранилище.

Идентификация: playerId (Telegram user id). Отображение: displayName (first_name + last_name). Синхронизация: GET при загрузке меню, POST при Game Over.

## Конвенции именования

Файлы: PascalCase для компонентов, kebab-case для утилит. CSS: Tailwind utility-first + custom `style={{}}`. Цвета: #RRGGBB формат, константа COLORS. Размеры: pixel-based, константы CANVAS_WIDTH (512), CANVAS_HEIGHT (560).

## TODO: Очистка проекта

- Удалить `GEMINI_API_KEY` из `vite.config.ts` и `README.md`
- Удалить пустой `services/geminiService.ts`
- Добавить `.gitignore` (node_modules, dist, highscores.json, .env.local)

## Зависимости для бэкенда

```bash
npm install fastify @fastify/cors
npm install --save-dev @types/node
```
