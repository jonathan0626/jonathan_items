const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const {runInNewContext} = require('node:vm');

const read = name => readFileSync(join(__dirname, '..', 'html', name), 'utf8');
const settle = () => new Promise(resolve => setImmediate(resolve));
const rows = [
  {item:'bread', label:'麵包', count:2, chance:3},
  {item:'water', label:'水', count:1, chance:1}
];

function node() {
  const obj = new EventTarget();
  return Object.assign(obj, {
    classList: {toggle() {}}, dataset: {}, value: '',
    emit(type, props) { this.dispatchEvent(Object.assign(new Event(type, {cancelable:true}), props)); },
    append(...nodes) { this.children = [...(this.children || []), ...nodes]; },
    replaceChildren(...nodes) { this.children = nodes; },
    setAttribute(k,v) { this[k] = v; },
    getAttribute(k) { return this[k] || ''; }
  });
}

function fixture(reject = '', stall = '') {
  const window = node(), document = node(), nodes = {}, calls = [];
  for (const [tag,id] of read('index.html').matchAll(/<[^>]*?\bid="([^"]+)"[^>]*>/g)) {
    nodes[id] = Object.assign(node(), {hidden: /\bhidden\b/.test(tag)});
  }
  document.createElement = document.createElementNS = node;
  document.getElementById = id => nodes[id];
  const timers = new Set();
  const context = {
    AbortController,
    setTimeout(fn) { timers.add(fn); return fn; },
    clearTimeout(fn) { timers.delete(fn); },
    window, document, GetParentResourceName: () => 'renamed',
    async fetch(url, opts) {
      const action = url.replace('https://renamed/', '');
      assert.equal(opts.method, 'POST');
      calls.push([action, JSON.parse(opts.body)]);
      if (action === stall) return new Promise((_, fail) => opts.signal.addEventListener('abort', fail));
      return {ok:action !== reject, json: async () => ({ok:true})};
    }
  };
  for (const file of ['icons.js','app.js']) runInNewContext(read(file), context);
  const send = (action, data) => window.emit('message', {data:{action,data}});
  return {nodes, calls, timers, send, esc: () => document.emit('keydown', {key:'Escape'}),
    show: overrides => send('show', {id:9, packType:'all', items:rows, packLabel:'補給', ...overrides})};
}

test('a preview must be valid and cancellation never requests an award', () => {
  const {show, calls, nodes, esc} = fixture();
  show({items:[]});
  show({packType:'unknown'});
  assert.equal(nodes.panel.hidden, true);
  show();
  esc();
  esc();
  assert.deepEqual(calls,[['ready',{}],['rendered',{id:9}],['closePack',{id:9}]]);
});

test('a single draw locks the button until the matching result arrives', () => {
  const {show, nodes, calls, send} = fixture();
  show({packType:'random'});
  assert.equal(nodes.items.children[0].children[3].textContent, '75%');
  nodes.submit.emit('click');
  nodes.submit.emit('click');
  send('result',{id:8,ok:true,items:[rows[1]]});
  assert.equal(nodes.submit.disabled,true);
  send('result',{id:9,ok:true,items:[rows[1]],message:'已領取'});
  assert.equal(nodes.items.children.length,1);
  assert.equal(nodes.items.children[0].children[1].textContent,'水');
  assert.equal(nodes.panel.dataset.state,'success');
  nodes.submit.emit('click');
  assert.deepEqual(calls.slice(2),[['claimPack',{id:9}],['closePack',{id:9}]]);
});

test('failure and duplicate results are terminal even after a pending reload', () => {
  const {show, nodes, calls, send} = fixture();
  show({pending:true});
  nodes.submit.emit('click');
  send('result',{id:9,ok:false,message:'背包已滿。',items:{}});
  send('result',{id:9,ok:true,message:'ok',items:rows});
  assert.equal(nodes.status.textContent,'背包已滿。');
  nodes.submit.emit('click');
  send('close');
  assert.deepEqual(calls.slice(2),[['closePack',{id:9}]]);
  assert.equal(nodes.panel.hidden,true);
});

test('no replay on a lost callback, Escape remains available', async () => {
  const {show, nodes, calls, esc} = fixture('claimPack');
  show();
  nodes.submit.emit('click');
  await settle();
  assert.ok(nodes.status.textContent.includes('背包'));
  nodes.submit.emit('click');
  esc();
  assert.deepEqual(calls.slice(2),[['claimPack',{id:9}],['closePack',{id:9}]]);
});

test('a stalled close releases the Escape key without repeating a claim', async () => {
  const {show, nodes, calls, esc, timers} = fixture('', 'closePack');
  show();
  nodes.submit.emit('click');
  esc();
  await settle();
  assert.equal(timers.size, 1);
  for (const fn of timers) fn();
  await settle();
  assert.equal(timers.size, 0);
  assert.match(nodes.status.textContent, /Esc/);
  nodes.submit.emit('click');
  esc();
  assert.deepEqual(calls.slice(2).map(row => row[0]), ['claimPack','closePack','closePack']);
});

test('large packs search by text, and the first Escape clears the filter', () => {
  const {show, nodes, calls, esc} = fixture();
  show({items:Array.from({length:23},(_,i)=>({...rows[0],label:'物品'+i}))});
  nodes.filter.value = '物品22';
  nodes.filter.emit('input');
  assert.equal(nodes.items.children.length,1);
  esc();
  assert.equal(nodes.items.children.length,23);
  assert.equal(calls.length,2);
});

test('configured labels remain text and the sprite covers all stock items', () => {
  const {show, nodes} = fixture();
  show({items:[{item:'../unknown',label:'<b>item</b>',count:7}]});
  const children = nodes.items.children[0].children;
  assert.equal(children[1].textContent,'<b>item</b>');
  assert.equal(children[0].children[0].href,'icons.svg#parcel');
  const context = {window:{}};
  runInNewContext(read('icons.js'),context);
  const sprite = read('icons.svg');
  const config = readFileSync(join(__dirname,'../config.lua'),'utf8');
  for (const [,name] of config.matchAll(/\bitem\s*=\s*'([^']+)'/g)) {
    const icon = context.window.itemIcon(name);
    assert.notEqual(icon,'parcel',name);
    assert.ok(sprite.includes('id="' + icon + '"'), icon);
  }
});
