import fastify from 'fastify';
import cors from '@fastify/cors';
import fastifyStatic from '@fastify/static';
import path from 'path';
import { fileURLToPath } from 'url';
import { dirname } from 'path';
import fs from 'fs';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const app = fastify({ logger: true });

// CORS для Telegram
app.register(cors, {
  origin: true,
});

// Статические файлы из dist/
const distPath = path.join(__dirname, '../dist');
if (!fs.existsSync(distPath)) {
  app.log.warn(`dist/ directory not found at ${distPath}`);
} else {
  app.register(fastifyStatic, {
    root: distPath,
    prefix: '/',
  });
  app.log.info(`Serving static files from ${distPath}`);
}

// API routes
import { setupAPI } from './server.js';
setupAPI(app);

// Health check
app.get('/health', async () => ({ 
  status: 'ok', 
  timestamp: new Date().toISOString(),
  version: '1.0.0' 
}));

// Fallback для SPA
app.setNotFoundHandler((request, reply) => {
  if (request.url.startsWith('/api')) {
    reply.code(404).send({ error: 'API endpoint not found' });
  } else {
    reply.sendFile('index.html');
  }
});

// Запуск на порту 3000 (или PORT env var)
const start = async () => {
  const port = process.env.PORT || 3000;
  try {
    await app.listen({ port, host: '0.0.0.0' });
    app.log.info(`Server listening on port ${port}`);
  } catch (err) {
    app.log.error(err);
    process.exit(1);
  }
};

start();
