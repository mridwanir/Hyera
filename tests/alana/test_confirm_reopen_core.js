'use strict';

const assert = require('assert');
const { classifyWriteError: c } = require('./confirm_reopen_core');

// Bentuk error disalin dari probe n8n (eksekusi 2947), tanpa stack.
const cases = [
  ['HTTP 400 NodeApiError', { message: 'Bad request - please check your parameters', name: 'NodeApiError', cause: { message: '400 - "{...}"' } }, 'definite'],
  ['HTTP 503', { message: 'x', cause: { message: '503 - "{...}"' } }, 'uncertain'],
  ['HTTP 409', { httpCode: '409' }, 'uncertain'],
  ['HTTP 429', { httpCode: 429 }, 'definite'],
  ['timeout', { message: 'timeout of 2000ms exceeded', name: 'AxiosError', code: 'ECONNABORTED' }, 'uncertain'],
  ['koneksi ditolak', { message: 'connect ECONNREFUSED 127.0.0.1:9', code: 'ECONNREFUSED' }, 'uncertain'],
  ['Gmail 400 (teks)', 'Bad request - please check your parameters (item 0)', 'definite'],
  ['Docs 404 (teks)', 'The resource you are requesting could not be found', 'definite'],
  ['teks 5xx', 'The service was not able to process your request', 'uncertain'],
  ['teks tak dikenal', 'something odd', 'uncertain'],
  ['kosong', undefined, 'uncertain'],
  ['objek kosong', {}, 'uncertain']
];

for (const [name, input, want] of cases) {
  assert.strictEqual(c(input), want, name);
  console.log('PASS ' + name);
}
console.log(cases.length + '/' + cases.length + ' lulus');
