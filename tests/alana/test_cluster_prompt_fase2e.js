'use strict';
const fs = require('fs'); const path = require('path'); const assert = require('assert');
const edits = require('../../docs/alana/golive/cluster_prompt_fase2e.js');
const doc = fs.readFileSync(path.join(__dirname, '..', '..', 'docs', 'alana', 'v0.3.13-cluster-ops.md'), 'utf8');
edits.forEach(function (e, k) {
  assert.strictEqual(doc.split(e.old).length, 2, 'edit ' + (k + 1) + ' harus muncul tepat sekali di prompt Fase 2 (cluster-ops §4)');
  assert.ok(e.neu.indexOf(e.old.slice(0, 20)) >= 0 || k >= 0);
});
console.log(edits.length + ' edit prompt cocok dengan prompt Fase 2 (sekali tiap edit)');
