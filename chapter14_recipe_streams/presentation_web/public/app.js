const stages = [
  ['request', 'Android', 'Thao tác trên app', 'Bạn bấm biểu tượng bookmark. App gửi yêu cầu cho backend của bản trình chiếu.'],
  ['api', 'Backend', 'Backend nhận yêu cầu', 'Backend đọc mã món và hành động lưu hoặc bỏ lưu.'],
  ['repository', 'Backend', 'Danh sách đã lưu thay đổi', 'Backend cập nhật danh sách món trong bộ nhớ.'],
  ['publish', 'SSE', 'Backend gửi danh sách mới', 'SSE là kết nối để backend gửi cập nhật về app ngay khi dữ liệu thay đổi.'],
  ['stream', 'Dart', 'Dart Stream phát dữ liệu', 'App đưa danh sách nhận được vào Dart Stream để các nơi đang lắng nghe nhận được thay đổi.'],
  ['render', 'Flutter', 'Bookmarks cập nhật', 'StreamBuilder dùng danh sách mới để dựng lại màn Bookmarks.'],
];

const names = {
  296687: 'Món gà',
  737543: 'Bánh nhân gà',
  583898: 'Phở gà',
  749013: 'Quinoa Kale Tomato Corn Salad',
};
const $ = (id) => document.getElementById(id);
const saladId = '749013';
const phoId = '583898';
const examples = [
  { action: 'save', recipeId: saladId, before: [], after: [saladId] },
  { action: 'save', recipeId: phoId, before: [saladId], after: [saladId, phoId] },
  { action: 'remove', recipeId: saladId, before: [saladId, phoId], after: [phoId] },
].map(({ action, recipeId, before, after }) => {
  const saved = action === 'save';
  const data = [
    { saved },
    { method: 'PUT', path: '/api/bookmarks/' + recipeId, body: { saved } },
    { before, after },
    { bookmarks: after, mobileListeners: 1 },
    { bookmarks: after, component: 'StreamController' },
    { bookmarks: after, component: 'StreamBuilder' },
  ];
  return { action, recipeId, steps: stages.map(([stage], index) => ({ stage, data: data[index] })) };
});
const history = new Map();
let catalog = new Map();
let traceId = null;
let selected = 0;
let following = true;
let replayTimer = null;
let online = false;
let bookDemo = false;
let practicing = false;
let mobileCount = 0;
let currentBookmarks = [];

function currentTrace() {
  return practicing ? examples[Number($('practice-scenario').value)] : history.get(traceId);
}

function followLatest() {
  const latest = Array.from(history.values()).at(-1);
  traceId = latest?.action === 'reset' ? null : latest?.id ?? null;
  selected = Math.max(0, latestStep(currentTrace()));
}

const buttons = stages.map(([id, layer, title], index) => {
  const row = document.createElement('li');
  const button = document.createElement('button');
  button.type = 'button';
  button.className = 'step';
  for (const [className, text] of [['step-number', String(index + 1)], ['step-label', title], ['layer', layer]]) {
    const label = document.createElement('span');
    label.className = className;
    label.textContent = text;
    button.append(label);
  }
  button.addEventListener('click', () => inspect(index));
  row.append(button);
  $('flow-list').append(row);
  return { id, row, button };
});

function stopReplay() {
  clearInterval(replayTimer);
  replayTimer = null;
}

function inspect(index) {
  stopReplay();
  following = false;
  selected = index;
  render();
}

function latestStep(trace) {
  return stages.findLastIndex(([id]) => trace?.steps.some((step) => step.stage === id));
}

function label(trace) {
  const action = { save: 'Lưu', remove: 'Bỏ lưu', reset: 'Xóa bookmark' }[trace.action];
  return trace.recipeId ? action + ' · ' + recipeName(trace.recipeId) : action;
}

function recipeName(id) {
  return catalog.get(String(id))?.label ?? names[id] ?? id;
}

function recipeNames(ids = []) {
  return ids.map(recipeName).join(', ') || 'Chưa có món nào';
}

function stepDetails(trace, step) {
  const data = step.data;
  switch (step.stage) {
    case 'request': return [['Bạn vừa làm', label(trace)]];
    case 'api': return [['Yêu cầu', [data.method, data.path].filter(Boolean).join(' ')]];
    case 'repository': {
      const rows = [['Trước thao tác', recipeNames(data.before)], ['Sau thao tác', recipeNames(data.after)]];
      const added = data.after.filter((id) => !data.before.includes(id));
      const removed = data.before.filter((id) => !data.after.includes(id));
      if (added.length > 0) rows.push(['Món vừa thêm', recipeNames(added)]);
      if (removed.length > 0) rows.push(['Món vừa bỏ', recipeNames(removed)]);
      return rows;
    }
    case 'publish': return [['Danh sách gửi về app', recipeNames(data.bookmarks)], ['App đang nghe', String(data.mobileListeners)]];
    case 'stream': return [['Danh sách app nhận', recipeNames(data.bookmarks)], ['Đưa dữ liệu vào Stream', 'StreamController']];
    case 'render': return [['Danh sách trên Bookmarks', recipeNames(data.bookmarks)], ['Widget cập nhật', 'StreamBuilder']];
  }
}

function instructions(trace, last) {
  if (practicing) return 'Chọn tình huống rồi bấm Bước sau hoặc Phát chậm để xem dữ liệu đổi. Đây là dữ liệu mô phỏng.';
  if (!online) return 'Chờ web kết nối lại với backend.';
  if (mobileCount === 0) return 'Mở máy ảo rồi chạy RUN_DEMO.cmd để kết nối app.';
  if (!following) return 'Bạn đang xem lại một lượt đã ghi. Bấm Theo dõi trực tiếp để xem lượt mới.';
  if (bookDemo && last === 4) return 'Bây giờ mở Bookmarks trên máy ảo để xem bước thứ 6.';
  if (bookDemo && last === 5 && trace.action === 'save') {
    if (currentBookmarks.length === 1 && currentBookmarks[0] === saladId) {
      return 'Bạn đã lưu salad. Quay về All, mở Chicken Pho và lưu thêm để thấy danh sách tăng từ một món lên hai món.';
    }
    return 'Mở Groceries để xem nguyên liệu, rồi vào Bookmarks, mở một món và bấm biểu tượng bookmark để bỏ lưu.';
  }
  if (bookDemo && last === 5 && trace.action === 'remove') {
    return 'Mở Groceries để xem nguyên liệu còn lại. Bấm Phát chậm để giải thích lượt bỏ lưu.';
  }
  if (currentBookmarks.length > 0) return 'Danh sách đã có món. Bấm Bắt đầu lượt mới để dọn danh sách trước khi thực hành.';
  return bookDemo
    ? 'Trên máy ảo, vào Recipes → All, mở món salad có sẵn rồi bấm biểu tượng bookmark.'
    : 'Bấm Lưu hoặc Bỏ lưu trên Android để xem dữ liệu thay đổi.';
}

function refreshSelect() {
  $('trace-select').replaceChildren();
  $('trace-select').append(new Option(history.size ? 'Chọn một lượt' : 'Chưa có thao tác', ''));
  for (const trace of Array.from(history.values()).reverse()) {
    const option = document.createElement('option');
    option.value = trace.id;
    option.textContent = label(trace) + ' · ' + trace.id.slice(-8);
    $('trace-select').append(option);
  }
  $('trace-select').disabled = history.size === 0;
  $('trace-select').value = traceId ?? '';
}

function render() {
  const trace = currentTrace();
  const [id, layer, title, description] = stages[selected];
  const step = trace?.steps.find((entry) => entry.stage === id);
  const error = trace?.steps.find((entry) => entry.stage === 'error');
  const last = latestStep(trace);
  let count = 0;
  buttons.forEach(({ id, row, button }, index) => {
    const done = (following || index <= selected) && !!trace?.steps.some((entry) => entry.stage === id);
    if (done) count++;
    row.dataset.complete = String(done);
    button.dataset.complete = String(done);
    button.disabled = index > last;
    if (index === selected) button.setAttribute('aria-current', 'step');
    else button.removeAttribute('aria-current');
  });
  $('progress').textContent = count + '/' + stages.length + ' bước' + (practicing ? ' · Mô phỏng' : '');
  $('step-layer').textContent = layer;
  $('step-title').textContent = trace ? title : 'Chờ bạn lưu món';
  $('step-description').textContent = trace ? description : 'Các bước sẽ sáng lên khi app và backend ghi nhận thay đổi.';
  $('step-time').textContent = step?.at ? new Date(step.at).toLocaleTimeString('vi-VN', {
    hour12: false, fractionalSecondDigits: 3,
    hour: '2-digit', minute: '2-digit', second: '2-digit',
  }) : '';
  $('step-data').replaceChildren();
  if (step) {
    for (const [label, value] of stepDetails(trace, step)) {
      const term = document.createElement('dt');
      const detail = document.createElement('dd');
      term.textContent = label;
      detail.textContent = value;
      $('step-data').append(term, detail);
    }
  }
  const note = {
    stream: 'Trong sách, MemoryRepository phát danh sách món và danh sách nguyên liệu qua hai Stream.',
    render: 'Bookmarks dùng StreamBuilder. Groceries dùng listen() để nhận danh sách nguyên liệu.',
  }[id];
  $('chapter-note').hidden = !step || !note || (!bookDemo && !practicing);
  $('chapter-note').textContent = note ?? '';
  $('technical').hidden = !step;
  $('payload').textContent = step ? JSON.stringify(step.data, null, 2) : '';
  $('previous').disabled = selected === 0;
  $('next').disabled = selected >= last;
  $('replay').disabled = last < 1;
  $('replay').textContent = replayTimer ? 'Dừng phát' : 'Phát chậm';
  $('follow').setAttribute('aria-pressed', String(following));
  $('practice').setAttribute('aria-pressed', String(practicing));
  $('reset').hidden = practicing;
  $('reset').disabled = !online;
  $('history-controls').hidden = practicing;
  $('practice-scenario').hidden = !practicing;
  const photo = $('recipe-photo');
  const recipeId = trace?.recipeId ?? saladId;
  const imagePath = catalog.get(String(recipeId))?.image
    ?? (recipeId === phoId ? '/demo-photos/583898.jpg' : '/quinoa-salad.jpg');
  if (photo.getAttribute('src') !== imagePath) photo.src = imagePath;
  photo.hidden = !bookDemo && !practicing;
  $('guide-title').textContent = practicing ? 'Mô phỏng trên web' : 'Thao tác trên máy ảo';
  $('instructions').textContent = instructions(trace, last);
  $('notice').textContent = error?.data.error ?? '';
}

function setMobile(count) {
  mobileCount = count;
  $('mobile-status').dataset.ready = String(count > 0);
  const app = bookDemo ? 'App sách' : 'Android';
  $('mobile-status').textContent = count > 0 ? app + ' đã kết nối (' + count + ')' : 'Chờ ' + app.toLowerCase();
}

$('trace-select').addEventListener('change', (event) => {
  practicing = false;
  traceId = event.target.value;
  inspect(Math.max(0, latestStep(history.get(traceId))));
});
$('previous').addEventListener('click', () => inspect(selected - 1));
$('next').addEventListener('click', () => inspect(selected + 1));
$('follow').addEventListener('click', () => {
  stopReplay();
  practicing = false;
  following = true;
  followLatest();
  refreshSelect();
  render();
});
$('practice').addEventListener('click', () => {
  stopReplay();
  practicing = true;
  following = false;
  selected = 0;
  render();
});
$('practice-scenario').addEventListener('change', () => inspect(0));
$('replay').addEventListener('click', () => {
  if (replayTimer) {
    stopReplay();
    return render();
  }
  following = false;
  selected = 0;
  const last = latestStep(currentTrace());
  replayTimer = setInterval(() => {
    if (selected < last) selected++;
    if (selected >= last) stopReplay();
    render();
  }, 2500);
  render();
});
$('reset').addEventListener('click', async () => {
  $('follow').click();
  try {
    const response = await fetch('/api/reset', { method: 'POST' });
    if (!response.ok) throw new Error();
  } catch {
    $('notice').textContent = 'Không xóa được bookmark. Hãy kiểm tra kết nối.';
  }
});
$('fullscreen').hidden = !document.fullscreenEnabled;
$('fullscreen').addEventListener('click', async () => {
  if (document.fullscreenElement) await document.exitFullscreen();
  else await document.documentElement.requestFullscreen();
});
document.addEventListener('fullscreenchange', () => {
  $('fullscreen').textContent = document.fullscreenElement ? 'Thoát toàn màn hình' : 'Toàn màn hình';
});

const events = new EventSource('/api/traces');
events.onopen = () => {
  online = true;
  $('server-status').dataset.ready = 'true';
  $('server-status').textContent = 'Backend đã kết nối';
  render();
};
events.onerror = () => {
  online = false;
  $('server-status').dataset.ready = 'false';
  $('server-status').textContent = 'Mất kết nối · đang thử lại';
  setMobile(0);
  render();
};
events.onmessage = ({ data }) => {
  const message = JSON.parse(data);
  if (message.type === 'presence') return setMobile(message.mobileListeners);
  if (message.type === 'history') {
    bookDemo = message.bookDemo === true;
    catalog = new Map((message.recipes ?? []).map((recipe) => [String(recipe.id), recipe]));
    if (bookDemo) {
      document.title = 'Recipe Finder · Flowchart Chapter 14';
    }
    history.clear();
    for (const trace of message.traces) history.set(trace.id, trace);
    currentBookmarks = message.bookmarks ?? [];
    setMobile(message.mobileListeners);
    if (!practicing && !history.has(traceId)) {
      stopReplay();
      following = true;
    }
  }
  if (message.type === 'step') {
    const { traceId: id, action, recipeId, step } = message;
    const trace = history.get(id) ?? { id, action, recipeId, steps: [] };
    trace.steps.push(step);
    if (step.stage === 'repository') currentBookmarks = step.data.after;
    history.set(id, trace);
    if (history.size > 30) history.delete(history.keys().next().value);
  }
  if (following) {
    followLatest();
  } else if (!practicing && traceId && !history.has(traceId)) {
    $('follow').click();
  }
  refreshSelect();
  render();
};
render();
