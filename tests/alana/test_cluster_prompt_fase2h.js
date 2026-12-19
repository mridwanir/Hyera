'use strict';
const fs = require('fs'); const path = require('path'); const assert = require('assert');
const e2h = require('../../docs/alana/golive/cluster_prompt_fase2h.js');
// Prompt live Cluster Finance 4901e1d5 (salinan persis dari instance, tanpa baris baru akhir).
let doc = fs.readFileSync(path.join(__dirname, '..', '..', 'docs', 'alana', 'golive', 'cluster_prompt_live_4901e1d5.txt'), 'utf8').replace(/\r\n/g, '\n').replace(/\n$/, '');
e2h.forEach(function (e, k) {
  assert.strictEqual(doc.split(e.old).length, 2, '2H edit ' + (k + 1) + ' harus muncul tepat sekali di prompt live');
  doc = doc.replace(e.old, function () { return e.neu; });
});
['Pertanyaan BACA', 'tanpa koma dan tanpa desimal', 'label rute internal'].forEach(function (m) { assert.ok(doc.indexOf(m) >= 0 || m === 'label rute internal' && doc.indexOf('label rute internal') >= 0, 'hilang: ' + m); });
// Butir 5: tidak ada lagi rujukan ke tool baca lama; butir 1: tidak ada lagi suruhan memanggil Log Investment untuk bertanya.
['Read Crypto Portfolio', 'Read Saham Portfolio', 'Read Portfolio Summary'].forEach(function (n) { assert.strictEqual(doc.indexOf(n), -1, 'prompt hasil tidak boleh menyebut ' + n); });
assert.strictEqual(doc.indexOf("atau 'Log Investment' dulu"), -1);
fs.writeFileSync(path.join(process.env.F2H_OUT || require('os').tmpdir(), 'cluster_prompt_fase2h_hasil.txt'), doc);
console.log(e2h.length + ' edit prompt Fase 2H cocok di atas prompt live 4901e1d5 (sekali tiap edit)');
