'use strict';

const el = id => document.getElementById(id);
const panel = el('panel');
const button = el('submit');
const search = el('filter');
const parcel = el('symbol').getAttribute('d');
const editions = new Map([
  ['newbie_pack', 'STARTER KIT'], ['house_pack', 'BUILDING KIT'],
  ['love_pack_a', 'VALENTINE A'], ['love_pack_b', 'VALENTINE B'], ['old_pack', 'WELCOME BACK']
]);
const actions = {
  all: ['全部領取', '確認領取後才會扣除 1 份禮包。'],
  random: ['抽取並領取', '隨機獲得一項獎勵，抽取後直接放入背包。'],
  vehicle: ['登記入庫', '確認後，車輛將直接登記至車庫。']
};
let current;

async function post(route, body) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 4000);
  try {
    const response = await fetch('https://' + GetParentResourceName() + '/' + route, {
      signal: controller.signal,
      method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body)
    });
    if (!response.ok || !(await response.json()).ok) throw new Error('Callback failed');
  } finally {
    clearTimeout(timer);
  }
}

function validItems(items) {
  return Array.isArray(items) && items.length > 0 && items.every(row => row &&
    typeof row.item === 'string' && typeof row.label === 'string' &&
    Number.isSafeInteger(row.count) && row.count > 0);
}

function tile(row, totalWeight) {
  const cell = document.createElement('li');
  const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  const use = document.createElementNS(svg.namespaceURI, 'use');
  const icon = window.itemIcon(current.packType === 'vehicle' ? 'vehicle' : row.item);
  use.setAttribute('href', 'icons.svg#' + icon);
  svg.setAttribute('viewBox', '0 0 80 80');
  svg.setAttribute('aria-hidden', 'true');
  svg.append(use);
  const name = document.createElement('span');
  name.textContent = row.label;
  const quantity = document.createElement('strong');
  quantity.textContent = '×' + row.count.toLocaleString('zh-TW');
  cell.append(svg, name, quantity);
  if (totalWeight) {
    const chance = document.createElement('small');
    const percent = (row.chance ?? 1) * 100 / totalWeight;
    chance.textContent = percent < 0.01 ? '<0.01%' : percent.toLocaleString('zh-TW', {maximumFractionDigits: 2}) + '%';
    cell.append(chance);
  }
  return cell;
}

function drawItems() {
  const { items, packType, result } = current;
  const rows = result?.ok ? result.items : items;
  const random = packType === 'random' && !result?.ok;
  const weight = random ? rows.reduce((n, r) => n + (r.chance ?? 1), 0) : 0;
  const query = search.value.trim().toLowerCase();
  const visible = rows.filter(row => row.label.toLowerCase().includes(query));
  el('items').classList.toggle('short', rows.length <= 3);
  el('items').replaceChildren(...visible.map(row => tile(row, weight)));
  el('section').textContent = result?.ok ? '已領取' : random ? '可能獲得' : '禮包內容';
  el('total').textContent = query ? visible.length + ' / ' + rows.length : '共 ' + rows.length + ' 種';
  el('empty').hidden = visible.length > 0;
  el('shelf').scrollTop = 0;
  search.hidden = rows.length <= 12;
}

function updateFooter() {
  const { pending, result, packType } = current;
  const [label, hint] = actions[packType];
  button.disabled = !!pending;
  panel.dataset.state = result ? (result.ok ? 'success' : 'error') : 'preview';
  el('symbol').setAttribute('d', result ? 'm5 12 5 5 9-10' : parcel);
  el('button-label').textContent = result ? '完成' : pending ? '處理中…' : label;
  el('status').textContent = result ? result.message : pending ? '已送出，關閉畫面不會取消領取。' : hint;
}

function show(data) {
  if (!Number.isSafeInteger(data?.id) || !Object.hasOwn(actions, data.packType) || !validItems(data.items)) return;
  current = {...data, closing: false, result: null};
  el('title').textContent = data.packLabel;
  el('desc').textContent = data.description || '';
  el('edition').textContent = editions.get(data.packName) ?? 'SUPPLY KIT';
  search.value = '';
  drawItems();
  updateFooter();
  panel.hidden = false;
  post('rendered', {id: data.id}).catch(() => {});
}

function finish(data) {
  if (!current || current.id !== data?.id || current.result || typeof data.ok !== 'boolean') return;
  if (data.ok && !validItems(data.items)) return;
  current.pending = false;
  current.result = data;
  search.value = '';
  drawItems();
  updateFooter();
}

async function closePanel() {
  if (!current || current.closing) return;
  const session = current;
  session.closing = true;
  try {
    await post('closePack', {id: session.id});
  } catch {
    if (current !== session) return;
    session.closing = false;
    el('status').textContent = '連線中斷，請再次按 Esc。';
  }
}

async function submit() {
  if (!current || current.pending || current.closing) return;
  if (current.result) return closePanel();
  const session = current;
  session.pending = true;
  updateFooter();
  try {
    await post('claimPack', {id: session.id});
  } catch {
    if (current !== session || session.result) return;
    // Do not replay an ambiguous inventory mutation.
    el('status').textContent = '尚未收到確認，請先關閉並檢查背包。';
  }
}

button.addEventListener('click', submit);
el('exit').addEventListener('click', closePanel);
search.addEventListener('input', () => { if (current) drawItems(); });
document.addEventListener('keydown', event => {
  if (event.key !== 'Escape' || event.repeat || event.isComposing || !current) return;
  event.preventDefault();
  if (search.value) {
    search.value = '';
    drawItems();
  } else closePanel();
});
window.addEventListener('message', ({data}) => {
  switch (data?.action) {
    case 'show': show(data.data); break;
    case 'result': finish(data.data); break;
    case 'close':
      current = null;
      panel.hidden = true;
      break;
  }
});
function ready(attempt = 0) {
  post('ready', {}).catch(() => {
    if (attempt < 3) setTimeout(() => { if (!current) ready(attempt + 1); }, 400);
  });
}
if (typeof GetParentResourceName === 'function') ready();
