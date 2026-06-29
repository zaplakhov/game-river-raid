import fastify from 'fastify';
import cors from '@fastify/cors';
import { promises as fs } from 'fs';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const HIGHSCORES_FILE = process.env.HIGHSCORES_FILE || join(__dirname, '..', 'data', 'highscores.json');

const rateLimitMap = new Map();

export const setupAPI = (app) => {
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
    
    if (lastRequest && now - lastRequest < 3000) {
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
      
      const newEntry = {
        playerId,
        displayName: displayName.trim(),
        score,
        date: new Date().toISOString()
      };

      const existingEntryIndex = highscores.findIndex(h => h.playerId === playerId);
      if (existingEntryIndex >= 0) {
        if (score > highscores[existingEntryIndex].score) {
          highscores[existingEntryIndex] = newEntry;
        } else {
          const top10current = highscores.sort((a, b) => b.score - a.score).slice(0, 10);
          reply.code(200).send({ message: 'Score not a new personal best', highscores: top10current });
          return;
        }
      } else {
        highscores.push(newEntry);
      }

      const top10 = highscores
        .sort((a, b) => b.score - a.score)
        .slice(0, 10);

      await saveHighScores(top10);

      reply.code(201).send({ message: 'Score saved', highscores: top10 });
    } catch (error) {
      app.log.error('Error saving highscore:', error);
      reply.code(500).send({ error: 'Failed to save highscore' });
    }
  });
};
