import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
import { randomUUID } from 'node:crypto';

const assets = new Map([
  ['/', ['index.html', 'text/html']],
  ['/styles.css', ['styles.css', 'text/css']],
  ['/app.js', ['app.js', 'text/javascript']],
  ['/quinoa-salad.jpg', ['quinoa-salad.jpg', 'image/jpeg']],
  ['/demo-photos/583898.jpg', ['../../mobile_demo/assets/photos/583898.jpg', 'image/jpeg']],
  ['/demo-photos/737543.jpg', ['../../mobile_demo/assets/photos/737543.jpg', 'image/jpeg']],
]);
const publicRoot = fileURLToPath(new URL('../public/', import.meta.url));
const extensionRecipeIds = new Set(['296687', '737543', '583898']);
const presentationCatalog = JSON.parse(readFileSync(
  new URL('../../book_demo_support/presentation_catalog.json', import.meta.url), 'utf8',
));
const validId = (id) => typeof id === 'string' && /^[a-zA-Z0-9-]{1,80}$/.test(id);

function json(res, status, data) {
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  res.end(JSON.stringify(data));
}

async function readJson(req) {
  let body = '';
  for await (const chunk of req) {
    body += chunk;
    if (Buffer.byteLength(body) > 4096) return null;
  }
  try {
    return JSON.parse(body);
  } catch {
    return null;
  }
}

function sendEvent(res, data) {
  if (!res.destroyed) res.write('data: ' + JSON.stringify(data) + '\n\n');
}

function subscribe(res, clients, initial, onChange) {
  res.writeHead(200, {
    'Content-Type': 'text/event-stream; charset=utf-8',
    'Cache-Control': 'no-cache, no-transform',
    'Connection': 'keep-alive',
  });
  sendEvent(res, initial);
  clients.add(res);
  onChange?.();
  const heartbeat = setInterval(() => res.write(': heartbeat\n\n'), 12000);
  res.on('close', () => {
    clearInterval(heartbeat);
    clients.delete(res);
    onChange?.();
  });
}

export function createDemoServer({ bookDemo = false } = {}) {
  const recipeIds = bookDemo ? new Set(presentationCatalog.map(({ id }) => String(id))) : extensionRecipeIds;
  const generation = randomUUID();
  const saved = new Set();
  const mobileClients = new Set();
  const observers = new Set();
  const traces = new Map();
  let revision = 0;
  let lastTraceId = null;

  function snapshot(type = 'snapshot') {
    return { type, generation, revision, bookmarks: [...saved], traceId: lastTraceId };
  }

  function sendObservers(message) {
    for (const observer of observers) sendEvent(observer, message);
  }

  function addStep(trace, stage, data) {
    const step = { stage, at: new Date().toISOString(), data };
    trace.steps.push(step);
    sendObservers({
      type: 'step', traceId: trace.id, action: trace.action, recipeId: trace.recipeId, step,
    });
  }

  function beginTrace(id, action, recipeId) {
    if (traces.size >= 30) traces.delete(traces.keys().next().value);
    const trace = { id, action, recipeId, steps: [] };
    traces.set(id, trace);
    return trace;
  }

  function publish(trace, before) {
    revision++;
    lastTraceId = trace.id;
    const update = snapshot('bookmarks.changed');
    trace.snapshot = update;
    addStep(trace, 'repository', { before, after: update.bookmarks, revision });
    for (const client of mobileClients) sendEvent(client, update);
    addStep(trace, 'publish', {
      event: update.type, mobileListeners: mobileClients.size, ...update,
    });
    return update;
  }

  async function route(req, res) {
    const { pathname } = new URL(req.url, 'http://localhost');
    const method = req.method;
    if (method === 'GET' && pathname === '/api/events') {
      subscribe(res, mobileClients, snapshot(), () => {
        sendObservers({ type: 'presence', mobileListeners: mobileClients.size });
      });
      return;
    }
    if (method === 'GET' && pathname === '/api/traces') {
      subscribe(res, observers, {
        type: 'history', bookDemo, mobileListeners: mobileClients.size,
        bookmarks: [...saved],
        recipes: bookDemo ? presentationCatalog : [],
        traces: Array.from(traces.values(), ({ id, action, recipeId, steps }) => ({
          id, action, recipeId, steps,
        })),
      });
      return;
    }
    if (method === 'GET' && pathname === '/api/bookmarks') {
      return json(res, 200, snapshot());
    }

    const bookmark = /^\/api\/bookmarks\/(\d+)$/.exec(pathname);
    if (method === 'PUT' && bookmark) {
      const recipeId = bookmark[1];
      const body = await readJson(req);
      if (!validId(body?.traceId)) return json(res, 400, { error: 'traceId không hợp lệ' });
      const existing = traces.get(body.traceId);
      if (existing) {
        if (existing.recipeId !== recipeId ||
            existing.action !== (body.saved === true ? 'save' : 'remove') ||
            typeof body.saved !== 'boolean') {
          return json(res, 409, { error: 'Mã lượt thao tác đã được sử dụng' });
        }
        return existing.snapshot
          ? json(res, 200, existing.snapshot)
          : json(res, 400, { error: 'Yêu cầu lưu không hợp lệ' });
      }
      const action = body.saved === true ? 'save' : 'remove';
      const trace = beginTrace(body.traceId, action, recipeId);
      if (validId(body.clientId)) {
        addStep(trace, 'request', {
          source: 'Flutter Android', clientId: body.clientId, method, path: pathname,
          saved: body.saved,
        });
      }
      addStep(trace, 'api', { method, path: pathname, body });
      if (!recipeIds.has(recipeId) || typeof body.saved !== 'boolean') {
        addStep(trace, 'error', { status: 400, error: 'Yêu cầu lưu không hợp lệ' });
        return json(res, 400, { error: 'Yêu cầu lưu không hợp lệ' });
      }
      const before = [...saved];
      if (body.saved) saved.add(recipeId);
      else saved.delete(recipeId);
      return json(res, 200, publish(trace, before));
    }

    const report = /^\/api\/traces\/([a-zA-Z0-9-]{1,80})$/.exec(pathname);
    if (method === 'POST' && report) {
      const body = await readJson(req);
      const trace = traces.get(report[1]);
      const update = trace?.snapshot;
      if (!update || body?.generation !== generation || body?.revision !== update.revision ||
          !validId(body.clientId) || !['stream', 'render'].includes(body.stage) ||
          JSON.stringify(body.bookmarks) !== JSON.stringify(update.bookmarks)) {
        return json(res, 400, { error: 'Xác nhận mobile không khớp snapshot' });
      }
      if (!trace.steps.some((step) => step.stage === body.stage)) {
        const bookmarksWidget = bookDemo
          ? 'StreamBuilder<List<Recipe>>'
          : 'StreamBuilder<BookmarkSnapshot>';
        addStep(trace, body.stage, {
          source: 'Flutter Android', clientId: body.clientId, revision: body.revision,
          bookmarks: body.bookmarks,
          component: body.stage === 'stream' ? 'StreamController<BookmarkSnapshot>' : bookmarksWidget,
        });
      }
      return json(res, 200, { received: true });
    }

    if (method === 'POST' && pathname === '/api/reset') {
      const trace = beginTrace(randomUUID(), 'reset', null);
      addStep(trace, 'request', { source: 'Bảng theo dõi', method, path: pathname });
      addStep(trace, 'api', { method, path: pathname });
      const before = [...saved];
      saved.clear();
      return json(res, 200, publish(trace, before));
    }
    const asset = assets.get(pathname);
    if (method === 'GET' && asset) {
      const [name, contentType] = asset;
      const content = await readFile(resolve(publicRoot, name));
      res.writeHead(200, {
        'Content-Type': contentType.startsWith('image/') ? contentType : contentType + '; charset=utf-8',
        'Cache-Control': 'no-cache',
      });
      res.end(content);
      return;
    }
    json(res, 404, { error: 'Không tìm thấy đường dẫn' });
  }

  return createServer((req, res) => {
    route(req, res).catch((error) => {
      console.error(error.message);
      if (!res.headersSent) json(res, 500, { error: 'Lỗi backend local' });
      else res.end();
    });
  });
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const bookDemo = process.env.DEMO_MODE === 'book';
  const port = Number(process.env.DEMO_PORT ?? (bookDemo ? 8788 : 8787));
  createDemoServer({ bookDemo }).listen(port, '127.0.0.1', () => {
    console.log('Recipe Finder · http://127.0.0.1:' + port);
  });
}
