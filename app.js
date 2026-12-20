'use strict';
const $ = id => document.getElementById(id);
const fmt = new Intl.NumberFormat('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 });

function formatPct(v) {
  if (v === null || v === undefined) return '\u2014';
  const s = fmt.format(Math.abs(v * 100));
  if (s === '0.00') return '0.00%';
  return (v > 0 ? '+' : '\u2212') + s + '%';
}

function el(tag, text, cls) {
  const e = document.createElement(tag);
  if (text !== undefined) e.textContent = text;
  if (cls) e.className = cls;
  return e;
}

function notice(text) { $('notice').textContent = text; $('notice').hidden = false; }

let data, columns, sort = { id: 'symbol', dir: 1 };

const valueOf = (t, id) => {
  if (id === 'symbol') return t.symbol;
  if (id === 'lastClose') return t.lastClose;
  const r = t.returns[id];
  return r && r.status === 'ok' ? r.annualized : null;
};

function compare(a, b) {
  const x = valueOf(a, sort.id), y = valueOf(b, sort.id);
  if (x === null || y === null) return (x === null) - (y === null); // blanks last either way
  return (x < y ? -1 : x > y ? 1 : 0) * sort.dir;
}

function returnCell(r) {
  if (!r || r.status !== 'ok') {
    const td = el('td', '\u2014');
    td.title = !r ? 'No data' : r.status === 'insufficient_history' ? 'Insufficient history' : 'Invalid price';
    td.setAttribute('aria-label', td.title);
    return td;
  }
  const td = el('td');
  const shown = formatPct(r.annualized);
  td.append(el('span', shown, shown === '0.00%' ? '' : r.annualized > 0 ? 'up' : 'down'));
  td.append(el('small', formatPct(r.actual) + ' actual'));
  td.title = `${r.startDate} to ${data.asOf}`;
  return td;
}

function renderBody() {
  $('body').replaceChildren(...[...data.tickers].sort(compare).map(t => {
    const tr = el('tr');
    const th = el('th', t.symbol);
    th.scope = 'row';
    if (t.error || t.name) th.append(el('small', t.error || t.name));
    tr.append(th, el('td', t.lastClose === null ? '\u2014' : '$' + fmt.format(t.lastClose)));
    for (const w of data.windows) tr.append(returnCell(t.returns[w.id]));
    return tr;
  }));
  for (const c of columns) {
    const on = c.id === sort.id;
    c.th.setAttribute('aria-sort', on ? (sort.dir === 1 ? 'ascending' : 'descending') : 'none');
    c.arrow.textContent = on ? (sort.dir === 1 ? ' \u25B2' : ' \u25BC') : '';
  }
}

function renderHead() {
  columns = [{ id: 'symbol', label: 'Ticker' }, { id: 'lastClose', label: 'Last close' }, ...data.windows];
  columns = columns.map(({ id, label }) => {
    const th = el('th'), button = el('button', label), arrow = el('span');
    th.scope = 'col';
    arrow.setAttribute('aria-hidden', 'true');
    button.append(arrow);
    button.onclick = () => {
      sort = { id, dir: sort.id === id ? -sort.dir : id === 'symbol' ? 1 : -1 };
      renderBody();
    };
    th.append(button);
    $('head').append(th);
    return { id, th, arrow };
  });
}

async function main() {
  try {
    const res = await fetch('data/returns.json', { cache: 'no-cache' });
    if (!res.ok) throw new Error('HTTP ' + res.status);
    data = await res.json();
    if (data.schemaVersion !== 1 || !Array.isArray(data.tickers) || !Array.isArray(data.windows)) throw new Error('Unexpected data format');
    renderHead();
    renderBody();
  } catch (e) {
    console.warn(e);
    notice('Data unavailable. Please try again later.');
    return;
  }
  const made = new Date(data.generatedAt);
  $('meta').textContent = `Prices as of ${data.asOf} close. Updated ${made.toLocaleString('en-US', { dateStyle: 'medium', timeStyle: 'short' })}.`;
  $('source').textContent = `Source: ${data.source}.`;
  if (Date.now() - made > 4 * 864e5) notice('This data is more than 4 days old.');
  $('wrap').hidden = false;
}
main();
