'use strict';

// v0.3.11: klasifikasi kegagalan node tulis (design §3.1).
// Fungsi di antara penanda BEGIN/END disalin apa adanya ke Code node tool tulis.
// 'definite' = API menolak, tidak ada yang tertulis. Selain itu 'uncertain'.

// BEGIN classifyWriteError
const classifyWriteError = err => {
  const DEFINITE = [400, 401, 403, 404, 412, 429];
  // Pesan baku n8n untuk status di atas (node Gmail dan Google Docs hanya memberi teks).
  const TEXT = [
    /^bad request - please check your parameters/i,
    /^authorization failed/i,
    /^forbidden/i,
    /^the resource you are requesting could not be found/i,
    /^the service is receiving too many requests/i
  ];
  const byText = s => (TEXT.some(re => re.test(String(s || '').trim())) ? 'definite' : 'uncertain');
  if (!err) return 'uncertain';
  if (typeof err === 'string') return byText(err);
  const fromText = String((err.cause && err.cause.message) || err.message || '').match(/^(\d{3}) - /);
  const status = Number(err.httpCode || err.status || err.statusCode || (fromText && fromText[1]) || 0);
  if (status) return DEFINITE.indexOf(status) >= 0 ? 'definite' : 'uncertain';
  if (err.code) return 'uncertain';
  return byText(err.message);
};
// END classifyWriteError

module.exports = { classifyWriteError };
