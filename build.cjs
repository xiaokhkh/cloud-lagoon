const fs = require('node:fs');
const read = (name) => fs.readFileSync(name, 'utf8');
const src = read('page.html')
  .replace('/*code*/', read('app.js') + read('basin.js') + read('interact.js') + read('end.js'))
  .replace(
    /@asset\(([^)]+)\)/g,
    (_, name) => 'data:image/webp;base64,' + fs.readFileSync(name + '.webp').toString('base64'),
  )
  .replace(/@shader\(([^)]+)\)/g, (_, name) => read(name + '.glsl'));
fs.writeFileSync('index.html', src);
