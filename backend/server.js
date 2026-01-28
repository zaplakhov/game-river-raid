import fastify from 'fastify';
import cors from '@fastify/cors';
import { promises as fs } from 'fs';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const HIGHSCORES_FILE = join(__dirname, 'highscores.json');

const app = fastify({ logger: true });

app.register(cors, {
  origin: ['http://localhost:3000', 'https://t.me', 'https://web.telegram.org', /\.railway\.app$/],
  methods: ['GET', 'POST'],
});

const rateLimitMap = new Map();

const loadHighScores = async () => {
  try {
    const data = await fs.readFile(HIGHSCORES_FILE, 'utf8');
    const parsed = JSON.parse(data);
    return parsed.highscores || [];
  } catch (error) {
    app.log.error('Error loading highscores:', error);
    return [];
  }
};

const saveHighScores = async (highscores) => {
  try {
    const data = JSON.stringify({ highscores }, null, 2);
    await fs.writeFile(HIGHSCORES_FILE, data, 'utf8');
  } catch (error) {
    app.log.error('Error saving highscores:', error);
    throw error;
  }
};

const checkRateLimit = (playerId) => {
  const now = Date.now();
  const lastRequest = rateLimitMap.get(playerId);
  
  if (lastRequest && now - lastRequest < 60000) {
    return false;
  }
  
  rateLimitMap.set(playerId, now);
  return true;
};

app.get('/api/highscores', async (request, reply) => {
  try {
    const highscores = await loadHighScores();
    const top10 = highscores
      .sort((a, b) => b.score - a.score)
      .slice(0, 10);
    return top10;
  } catch (error) {
    reply.code(500).send({ error: 'Failed to load highscores' });
  }
});

app.post('/api/highscores', async (request, reply) => {
  try {
    const { playerId, displayName, score } = request.body;
    
    if (!playerId || typeof playerId !== 'string') {
      reply.code(400).send({ error: 'Invalid playerId' });
      return;
    }
    
    if (!displayName || typeof displayName !== 'string' || displayName.trim().length === 0) {
      reply.code(400).send({ error: 'Invalid displayName' });
      return;
    }
    
    if (typeof score !== 'number' || score < 0) {
      reply.code(400).send({ error: 'Invalid score' });
      return;
    }
    
    if (!checkRateLimit(playerId)) {
      reply.code(429).send({ error: 'Too many requests. Please wait a minute.' });
      return;
    }
    
    const highscores = await loadHighScores();
    
    const existingEntryIndex = highscores.findIndex(h => h.playerId === playerId);
    const newEntry = {
      playerId,
      displayName: displayName.trim(),
      score,
      date: new Date().toISOString()
    };
    
    if (existingEntryIndex >= 0) {
      if (score > highscores[existingEntryIndex].score) {
        highscores[existingEntryIndex] = newEntry;
      } else {
        reply.code(200).send({ message: 'Score not updated. Existing score is higher.' });
        return;
      }
    } else {
      highscores.push(newEntry);
    }
    
    await saveHighScores(highscores);
    
    const top10 = highscores
      .sort((a, b) => b.score - a.score)
      .slice(0, 10);
    
    reply.code(201).send({ message: 'Score saved', highscores: top10 });
  } catch (error) {
    app.log.error('Error saving highscore:', error);
    reply.code(500).send({ error: 'Failed to save highscore' });
  }
});

const start = async () => {
  try {
    await app.listen({ port: 3001, host: '0.0.0.0' });
    console.log('Server listening on http://localhost:3001');
  } catch (err) {
    app.log.error(err);
    process.exit(1);
  }
};

start();
