import { createReadStream, existsSync, statSync } from 'node:fs';
import { extname, join, resolve, sep } from 'node:path';
import type { FastifyInstance, FastifyReply } from 'fastify';

/**
 * Serve o build do Flutter (`app/build/web`) no mesmo endereço da API (#33). Com app e
 * API na mesma origem, o navegador não precisa de CORS. As rotas `/api` têm prioridade.
 */

const CONTENT_TYPES: Record<string, string> = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.map': 'application/json; charset=utf-8',
  '.txt': 'text/plain; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
};

export function contentTypeFor(path: string): string {
  return CONTENT_TYPES[extname(path).toLowerCase()] ?? 'application/octet-stream';
}

/** O build só é servido se a pasta tiver o `index.html` gerado pelo `flutter build web`. */
export function hasWebBuild(dir: string): boolean {
  return existsSync(join(dir, 'index.html'));
}

/**
 * Caminho do arquivo pedido dentro de `root`, ou `null` se a URL tentar sair da pasta
 * (`..`, barra invertida, caractere nulo) ou não for decodificável.
 */
export function resolveWebPath(root: string, urlPath: string): string | null {
  let decoded: string;
  try {
    decoded = decodeURIComponent(urlPath);
  } catch {
    return null;
  }
  if (decoded.includes('\0') || decoded.includes('\\')) return null;

  const base = resolve(root);
  const target = resolve(base, `.${decoded.startsWith('/') ? '' : '/'}${decoded}`);
  return target === base || target.startsWith(base + sep) ? target : null;
}

function isFile(path: string): boolean {
  try {
    return statSync(path).isFile();
  } catch {
    return false;
  }
}

function sendFile(reply: FastifyReply, path: string): FastifyReply {
  return (
    reply
      .type(contentTypeFor(path))
      // Sem cache longo: depois de um novo build, o navegador busca a versão nova.
      .header('Cache-Control', 'no-cache')
      .header('X-Content-Type-Options', 'nosniff')
      .send(createReadStream(path))
  );
}

export function webAppRoutes(webDir: string) {
  const root = resolve(webDir);
  const indexHtml = join(root, 'index.html');

  return async function register(app: FastifyInstance): Promise<void> {
    app.get('/*', async (request, reply) => {
      const urlPath = request.url.split('?')[0]!;
      // Rota da API inexistente continua respondendo o 404 em JSON.
      if (urlPath === '/api' || urlPath.startsWith('/api/')) return reply.callNotFound();

      const file = resolveWebPath(root, urlPath);
      if (file === null) return reply.callNotFound();
      if (isFile(file)) return sendFile(reply, file);

      // Caminho sem extensão (ex.: "/" ou "/admin") abre o app; arquivo faltando é 404.
      return extname(file) === '' ? sendFile(reply, indexHtml) : reply.callNotFound();
    });
  };
}
