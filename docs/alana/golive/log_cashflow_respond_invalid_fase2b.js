const v = $('Validate Input').first().json;
if (v.dict_error) {
  return [{ json: {
    status: 'error',
    pesan: v.errors.join(' ')
  } }];
}
if (v.investment_block) {
  return [{ json: { status: 'invalid', pesan: 'Transaksi tidak dicatat sebagai cashflow: ' + v.errors.join(' ') } }];
}
return [{ json: {
  status: 'invalid',
  pesan: 'Transaksi tidak dicatat: ' + v.errors.join(' ') + ' Tanyakan ke user bagian yang kurang, jangan menebak.'
} }];