import { join, resolve } from 'node:path';
import { describe, expect, it } from 'vitest';
import { contentTypeFor, resolveWebPath } from '../../src/modules/web/web-app.routes.js';

const ROOT = resolve('/srv/build/web');

describe('Arquivos do app (unidade)', () => {
  it('resolve caminhos dentro da pasta do build', () => {
    expect(resolveWebPath(ROOT, '/')).toBe(ROOT);
    expect(resolveWebPath(ROOT, '/main.dart.js')).toBe(join(ROOT, 'main.dart.js'));
    expect(resolveWebPath(ROOT, '/assets/a%20b.png')).toBe(join(ROOT, 'assets', 'a b.png'));
    expect(resolveWebPath(ROOT, '/assets/../index.html')).toBe(join(ROOT, 'index.html'));
  });

  it.each([
    '/../secret.txt',
    '/assets/../../secret.txt',
    '/%2e%2e/secret.txt',
    '/..%2fsecret.txt',
    '/..%5csecret.txt',
    '/index.html%00.js',
    '/%E0%A4%A',
  ])('recusa %s', (path) => {
    expect(resolveWebPath(ROOT, path)).toBeNull();
  });

  it('não confunde pasta irmã com o mesmo prefixo', () => {
    expect(resolveWebPath(ROOT, '/../web-copia/index.html')).toBeNull();
  });

  it('informa o tipo de cada arquivo do build do Flutter', () => {
    expect(contentTypeFor('index.html')).toBe('text/html; charset=utf-8');
    expect(contentTypeFor('main.dart.js')).toBe('text/javascript; charset=utf-8');
    expect(contentTypeFor('canvaskit/canvaskit.wasm')).toBe('application/wasm');
    expect(contentTypeFor('assets/fonts/MaterialIcons-Regular.OTF')).toBe('font/otf');
    expect(contentTypeFor('assets/AssetManifest.bin')).toBe('application/octet-stream');
  });
});
