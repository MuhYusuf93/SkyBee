'use strict';

const language = new URLSearchParams(location.search).get('lang') === 'en' ? 'en' : 'id';
const {title, policy, help, shortcuts, modes} = modeComparison[language];
document.documentElement.lang = language;
document.querySelector('nav').setAttribute('aria-label', language === 'id' ? 'Bahasa' : 'Language');
document.title = `${title} · SkyBee Kasir`;
for (const [id, value] of Object.entries({title, help, shortcuts})) {
  document.getElementById(id).textContent = value;
}

const table = document.getElementById('features');
const header = table.createTHead().insertRow();
function heading(row, text, scope) {
  const cell = document.createElement('th');
  cell.scope = scope;
  cell.textContent = text;
  row.append(cell);
  return cell;
}
heading(header, policy, 'col');
for (const [[name, example]] of modes) {
  const column = heading(header, name, 'col');
  const exampleText = document.createElement('p');
  exampleText.className = 'examples';
  exampleText.textContent = example;
  column.append(exampleText);
}
const body = table.createTBody();
modes[0].slice(1).forEach(([label], index) => {
  const row = body.insertRow();
  heading(row, label, 'row');
  for (const mode of modes) {
    row.insertCell().textContent = mode[index + 1][1];
  }
});
