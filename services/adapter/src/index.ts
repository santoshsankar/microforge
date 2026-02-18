import express from 'express';

const port = Number.parseInt(process.env.PORT ?? '4000', 10);
const gameServiceUrl = process.env.GAME_SERVICE_URL;

if (!gameServiceUrl) {
  console.error('GAME_SERVICE_URL is required');
  process.exit(1);
}

function buildGamePayload(text: string, user: string) {
  // TODO: Confirm exact /command payload contract in GAME service.
  return { command: text, user };
}

function extractReply(payload: unknown): string {
  if (typeof payload === 'string') {
    return payload;
  }
  if (!payload || typeof payload !== 'object') {
    return '';
  }

  const body = payload as Record<string, unknown>;
  if (typeof body.reply === 'string') {
    return body.reply;
  }
  if (typeof body.message === 'string') {
    return body.message;
  }
  if (typeof body.text === 'string') {
    return body.text;
  }
  if (Array.isArray(body.messages)) {
    return body.messages.filter((item): item is string => typeof item === 'string').join('\n');
  }
  return '';
}

const app = express();
app.use(express.json());

app.post('/play', async (req, res) => {
  const text = req.body?.text;
  const user = req.body?.user;

  if (typeof text !== 'string' || typeof user !== 'string') {
    res.status(400).json({ reply: 'Invalid request. Expected { text: string, user: string }.' });
    return;
  }

  try {
    const response = await fetch(gameServiceUrl, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(buildGamePayload(text, user)),
    });

    const raw = await response.text();
    let parsed: unknown = raw;
    try {
      parsed = raw ? JSON.parse(raw) : {};
    } catch {
      parsed = raw;
    }

    const reply = extractReply(parsed);
    res.status(response.ok ? 200 : response.status).json({ reply });
  } catch {
    res.status(502).json({ reply: 'Game service unreachable.' });
  }
});

app.listen(port, () => {
  console.log(`Adapter listening on :${port} -> ${gameServiceUrl}`);
});
