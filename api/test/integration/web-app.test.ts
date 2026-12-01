import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import type { FastifyInstance } from 'fastify';
import type pg from 'pg';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { buildApp } from '../../src/app.js';
import { createTestPool } from '../helpers/database.js';

const INDEX_HTML = '<!DOCTYPE html><title>TennisHub</title>';

describe('App servido pela API no mesmo endereço (#33)', () => {
  let pool: pg.Pool;
  let webDir: string;
  let app: FastifyInstance;
  let apiOnly: FastifyInstance;

  beforeAll(async () => {
    pool = createTestPool();
    // Uma pasta com a mesma forma do "flutter build web".
    webDir = mkdtempSync(join(tmpdir(), 'tennishub-web-'));
    writeFileSync(join(webDir, 'index.html'), INDEX_HTML);
    writeFileSync(join(webDir, 'main.dart.js'), 'console.log("app");');
    mkdirSync(join(webDir, 'assets'));
    writeFileSync(join(webDir, 'assets', 'AssetManifest.json'), '{}');
    writeFileSync(join(webDir, 'assets', 'Nome com espaço.txt'), 'ok');

    app = await buildApp({ db: pool, sessionSecret: 'x'.repeat(32), webDir });
    apiOnly = await buildApp({ db: pool, sessionSecret: 'x'.repeat(32) });
    await Promise.all([app.ready(), apiOnly.ready()]);
  });

  afterAll(async () => {
    await Promise.all([app.close(), apiOnly.close()]);
    await pool.end();
    rmSync(webDir, { recursive: true, force: true });
  });

  it('abre o app na raiz', async () => {
    const response = await request(app.server).get('/');

    expect(response.status).toBe(200);
    expect(response.headers['content-type']).toBe('text/html; charset=utf-8');
    expect(response.headers['cache-control']).toBe('no-cache');
    expect(response.text).toBe(INDEX_HTML);
  });

  it('serve os arquivos do build com o tipo certo', async () => {
    const script = await request(app.server).get('/main.dart.js?v=1');
    const manifest = await request(app.server).get('/assets/AssetManifest.json');
    const encoded = await request(app.server).get('/assets/Nome%20com%20espa%C3%A7o.txt');

    expect(script.status).toBe(200);
    expect(script.headers['content-type']).toBe('text/javascript; charset=utf-8');
    expect(script.text).toContain('console.log');
    expect(manifest.headers['content-type']).toBe('application/json; charset=utf-8');
    expect(encoded.text).toBe('ok');
  });

  it('caminho sem extensão abre o app; arquivo inexistente é 404', async () => {
    const route = await request(app.server).get('/admin/agendamentos');
    const missing = await request(app.server).get('/nao-existe.js');

    expect(route.text).toBe(INDEX_HTML);
    expect(missing.status).toBe(404);
  });

  it('a API continua respondendo em /api, inclusive o 404 em JSON', async () => {
    const health = await request(app.server).get('/api/health');
    const unknown = await request(app.server).get('/api/nao-existe');

    expect(health.status).not.toBe(404);
    expect(health.headers['content-type']).toContain('application/json');
    expect(unknown.status).toBe(404);
    expect(unknown.body.error.code).toBe('NOT_FOUND');
  });

  it.each([
    '/../package.json',
    '/%2e%2e/package.json',
    '/..%2f..%2fpackage.json',
    '/%5c..%5cpackage.json',
  ])('não deixa sair da pasta do build (%s)', async (path) => {
    const response = await request(app.server).get(path);

    expect(response.status).toBe(404);
    expect(response.text).not.toContain('"dependencies"');
  });

  it('sem build, a raiz responde 404 e a API funciona normalmente', async () => {
    const root = await request(apiOnly.server).get('/');
    const health = await request(apiOnly.server).get('/api/health');

    expect(root.status).toBe(404);
    expect(health.status).not.toBe(404);
  });
});
