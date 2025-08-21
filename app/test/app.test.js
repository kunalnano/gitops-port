const request = require('supertest');
const express = require('express');

// Create an instance mirroring app behavior for tests
function createApp() {
  const app = express();
  app.get('/', (_req, res) => res.send('Hello from GitOps demo app!'));
  app.get('/healthz', (_req, res) => res.status(200).json({ status: 'ok' }));
  return app;
}

describe('demo app', () => {
  const app = createApp();

  it('responds to /', async () => {
    const res = await request(app).get('/');
    expect(res.status).toBe(200);
    expect(res.text).toContain('Hello');
  });

  it('responds to /healthz', async () => {
    const res = await request(app).get('/healthz');
    expect(res.status).toBe(200);
    expect(res.body).toHaveProperty('status', 'ok');
  });
});

