import type { FastifyInstance, FastifyRequest } from 'fastify';

/**
 * Endereço sem a query string. Os filtros do painel (`?client=`) podem ter
 * nome ou telefone de cliente, que não podem ir para o log (RNF07, #32).
 */
export function pathWithoutQuery(url: string): string {
  const index = url.indexOf('?');
  return index === -1 ? url : url.slice(0, index);
}

/** O que o log registra de cada pedido: sem query string, cabeçalhos nem corpo. */
export function serializeRequestForLog(request: FastifyRequest) {
  return {
    method: request.method,
    url: pathWithoutQuery(request.url),
    remoteAddress: request.ip,
  };
}

/**
 * Cabeçalhos de segurança em todas as respostas (OWASP A05). Respostas da API
 * não ficam em cache, porque podem ter dados pessoais.
 */
export function registerSecurityHeaders(app: FastifyInstance): void {
  app.addHook('onSend', async (request, reply, payload) => {
    reply.header('X-Content-Type-Options', 'nosniff');
    reply.header('X-Frame-Options', 'DENY');
    reply.header('Referrer-Policy', 'no-referrer');
    if (request.url.startsWith('/api/') && !reply.hasHeader('Cache-Control')) {
      reply.header('Cache-Control', 'no-store');
    }
    return payload;
  });
}
