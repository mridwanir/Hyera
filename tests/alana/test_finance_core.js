'use strict';

const assert = require('assert');
const fs = require('fs');
const path = require('path');
const core = require('./finance_core');

function runAllTests() {
  let passed = 0;
  function test(name, fn) {
    fn();
    passed += 1;
    console.log('PASS ' + name);
  }

  test('matchCategory matches exact and alias, fails closed on empty dict, does not silent-fallback to Lainnya', () => {
    const exact = core.matchCategory('makan & minum', 'Expense', core.SEED_CATEGORIES);
    assert.strictEqual(exact.ok, true);
    assert.strictEqual(exact.matched, true);
    assert.strictEqual(exact.category, 'Makan & Minum');

    const alias = core.matchCategory('jajan', 'Expense', core.SEED_CATEGORIES);
    assert.strictEqual(alias.ok, true);
    assert.strictEqual(alias.matched, true);
    assert.strictEqual(alias.category, 'Makan & Minum');
    assert.strictEqual(alias.match_type, 'alias');

    const unknown = core.matchCategory('Kesehatan', 'Expense', core.SEED_CATEGORIES);
    assert.strictEqual(unknown.ok, true);
    assert.strictEqual(unknown.matched, false);
    assert.strictEqual(unknown.proposed, 'Kesehatan');
    assert.ok(unknown.options.includes('Makan & Minum'));

    const explicitLainnya = core.matchCategory('Lainnya', 'Expense', core.SEED_CATEGORIES);
    assert.strictEqual(explicitLainnya.matched, true);
    assert.strictEqual(explicitLainnya.category, 'Lainnya');

    const failClosed = core.matchCategory('Makan & Minum', 'Expense', []);
    assert.strictEqual(failClosed.ok, false);
  });

  test('validateNewCategoryName enforces 2-40 chars, allowed chars, Title Case, and anti-duplicate', () => {
    const ok = core.validateNewCategoryName('  uji   kesehatan  ', core.SEED_CATEGORIES);
    assert.strictEqual(ok.valid, true);
    assert.strictEqual(ok.name, 'Uji Kesehatan');

    const short = core.validateNewCategoryName('A', core.SEED_CATEGORIES);
    assert.strictEqual(short.valid, false);

    const badChar = core.validateNewCategoryName('Uji@123', core.SEED_CATEGORIES);
    assert.strictEqual(badChar.valid, false);

    const dupName = core.validateNewCategoryName('makan & minum', core.SEED_CATEGORIES);
    assert.strictEqual(dupName.valid, false);

    const dupAlias = core.validateNewCategoryName('jajan', core.SEED_CATEGORIES);
    assert.strictEqual(dupAlias.valid, false);
  });

  test('parseCategoryChoice handles number, name, fuzzy, buat baru, batal, and unclear', () => {
    const opts = ['Makan & Minum', 'Transportasi', 'Tagihan & Utilitas', 'Belanja'];

    assert.deepStrictEqual(core.parseCategoryChoice('buat baru', 'Kesehatan', opts), { decision: 'create_new', category: 'Kesehatan' });
    assert.deepStrictEqual(core.parseCategoryChoice('ya', 'Kesehatan', opts), { decision: 'create_new', category: 'Kesehatan' });
    assert.deepStrictEqual(core.parseCategoryChoice('yang 1', 'Kesehatan', opts), { decision: 'pick_existing', category: 'Makan & Minum', index: 1 });
    assert.deepStrictEqual(core.parseCategoryChoice('4', 'Kesehatan', opts), { decision: 'pick_existing', category: 'Belanja', index: 4 });
    assert.deepStrictEqual(core.parseCategoryChoice('masukkan ke belanja', 'Kesehatan', opts), { decision: 'pick_existing', category: 'Belanja', index: 4 });
    assert.deepStrictEqual(core.parseCategoryChoice('makan & minum', 'Kesehatan', opts), { decision: 'pick_existing', category: 'Makan & Minum', index: 1 });
    assert.deepStrictEqual(core.parseCategoryChoice('batal', 'Kesehatan', opts), { decision: 'cancel' });
    assert.deepStrictEqual(core.parseCategoryChoice('ya tapi batal', 'Kesehatan', opts), { decision: 'cancel' });
    assert.deepStrictEqual(core.parseCategoryChoice('hmm nanti aja deh mikir dulu', 'Kesehatan', opts), { decision: 'clarify' });
  });

  test('matchAccount respects tipe and allowUmumFallback flag', () => {
    const expOk = core.matchAccount('qris jago', 'Expense', core.SEED_ACCOUNTS, { allowUmumFallback: false });
    assert.strictEqual(expOk.matched, true);
    assert.strictEqual(expOk.account, 'QRIS Jago');

    const expBad = core.matchAccount('Bank XYZ', 'Expense', core.SEED_ACCOUNTS, { allowUmumFallback: false });
    assert.strictEqual(expBad.matched, false);
    assert.ok(expBad.error.includes('QRIS Jago'));

    const fallback = core.matchAccount('Bank XYZ', 'Expense', core.SEED_ACCOUNTS, { allowUmumFallback: true });
    assert.strictEqual(fallback.account, 'Umum');
    assert.strictEqual(fallback.fallback, true);
  });

  test('validateUpdateChanges validates fields, detects unknown_category, invalid account, and no_change', () => {
    const baseRow = {
      Tanggal: '2026-12-03',
      Tipe: 'Expense',
      Kategori: 'Lainnya',
      Nominal: 1000,
      Keterangan: 'uji 1000',
      Akun: 'Umum',
    };

    const ok = core.validateUpdateChanges({ Akun: 'qris jago' }, baseRow, core.SEED_CATEGORIES, core.SEED_ACCOUNTS, '2026-12-03');
    assert.strictEqual(ok.status, 'ok');
    assert.strictEqual(ok.after.Akun, 'QRIS Jago');
    assert.deepStrictEqual(ok.changed_fields, ['Akun']);

    const badAcc = core.validateUpdateChanges({ Akun: 'Bank XYZ' }, baseRow, core.SEED_CATEGORIES, core.SEED_ACCOUNTS, '2026-12-03');
    assert.strictEqual(badAcc.status, 'invalid');

    const unkCat = core.validateUpdateChanges({ Kategori: 'Uji Kesehatan' }, baseRow, core.SEED_CATEGORIES, core.SEED_ACCOUNTS, '2026-12-03');
    assert.strictEqual(unkCat.status, 'unknown_category');

    const noChg = core.validateUpdateChanges({ Akun: 'Umum' }, baseRow, core.SEED_CATEGORIES, core.SEED_ACCOUNTS, '2026-12-03');
    assert.strictEqual(noChg.status, 'no_change');
  });

  test('computeRowFingerprint & formatBeforeAfterPreview detect stale edits and format preview', () => {
    const row = { Tanggal: '2026-12-03', Tipe: 'Expense', Kategori: 'Lainnya', Nominal: '1000', Keterangan: 'uji', Akun: 'Umum' };
    const fp = core.computeRowFingerprint(row);
    assert.strictEqual(core.matchesFingerprint(row, fp), true);
    assert.strictEqual(core.matchesFingerprint({ ...row, Nominal: '2000' }, fp), false);

    const previewUpd = core.formatBeforeAfterPreview('update', row, { ...row, Akun: 'QRIS Jago' }, 10);
    assert.ok(previewUpd.includes('Akun: Umum -> QRIS Jago'));
    assert.ok(previewUpd.includes('Balas ya / batal.'));

    const previewDel = core.formatBeforeAfterPreview('delete', row, null, 10);
    assert.ok(previewDel.includes('Hapus transaksi (baris 10)'));
  });

  test('matchCategory maps near-miss names to one official category (F-ALANA-32)', () => {
    const cats = core.SEED_CATEGORIES.concat([
      { kind: 'category', tipe: 'Both', name: 'Kesehatan', aliases: [], status: 'active' },
      { kind: 'category', tipe: 'Both', name: 'Obat', aliases: [], status: 'active' },
    ]);
    const cases = [
      ['Makanan & Minuman', 'Makan & Minum'],
      ['makanan', 'Makan & Minum'],
      ['Minuman', 'Makan & Minum'],
      ['Operasional', 'Operasional Project'],
      ['biaya operasional project', 'Operasional Project'],
      ['Tagihan', 'Tagihan & Utilitas'],
      ['belanjaan', 'Belanja'],
      ['obat-obatan', 'Obat'],
    ];
    cases.forEach(([raw, want]) => {
      const r = core.matchCategory(raw, 'Expense', cats);
      assert.strictEqual(r.matched, true, raw);
      assert.strictEqual(r.category, want, raw);
    });
    const fuzzy = core.matchCategory('Makanan & Minuman', 'Expense', cats);
    assert.strictEqual(fuzzy.match_type, 'fuzzy');
    // Tetap bertanya bila tidak ada kandidat, kandidat lebih dari satu, atau hanya cocok ke Lainnya.
    assert.strictEqual(core.matchCategory('pembayaran supplier', 'Expense', cats).matched, false);
    assert.strictEqual(core.matchCategory('lain lain', 'Expense', cats).matched, false);
    assert.strictEqual(core.matchCategory('Pendidikan', 'Expense', cats).matched, false);
    assert.strictEqual(core.matchCategory('pembayaran supplier', 'Expense', cats).proposed, 'Pembayaran Supplier');
  });

  test('Lainnya chosen by the model without the user saying it is held (F-ALANA-36)', () => {
    const cats = core.SEED_CATEGORIES;
    const held = core.matchCategory('Lainnya', 'Expense', cats, { userText: 'pengeluaran 20rb buat beli akses kelas kursus keuangan' });
    assert.strictEqual(held.matched, false);
    assert.strictEqual(held.proposed, '');
    assert.strictEqual(held.guard, 'lainnya_unrequested');
    assert.ok(held.options.includes('Lainnya'));
    ['masukin ke lainnya aja', 'catat 5rb lain-lain', 'jajan lain lain 3rb', 'kategori lain2 ya', 'Lainnya'].forEach(t => {
      const ok = core.matchCategory('Lainnya', 'Expense', cats, { userText: t });
      assert.strictEqual(ok.matched, true, t);
      assert.strictEqual(ok.category, 'Lainnya', t);
    });
    // Kata yang sekadar mengandung "lain" tidak dihitung.
    assert.strictEqual(core.mentionsLainnya('pelaini kain'), false);
    assert.strictEqual(core.mentionsLainnya('selain itu beli buku'), false);
    // Kategori lain tidak terpengaruh guard.
    assert.strictEqual(core.matchCategory('Makan & Minum', 'Expense', cats, { userText: 'beli sate' }).matched, true);
  });

  test('Category answer inside a sentence and reply adoption (F-ALANA-39)', () => {
    const opts = ['Makan & Minum', 'Transportasi', 'Belanja', 'Lainnya'];
    assert.deepStrictEqual(core.parseCategoryChoice('ini masuk ke kategori pendidikan', 'Pendidikan', opts), { decision: 'create_new', category: 'Pendidikan' });
    assert.deepStrictEqual(core.parseCategoryChoice('masukin ke belanja aja', 'Pendidikan', opts), { decision: 'pick_existing', category: 'Belanja', index: 3 });
    assert.deepStrictEqual(core.parseCategoryChoice('itu makan & minum kok', 'Pendidikan', opts), { decision: 'pick_existing', category: 'Makan & Minum', index: 1 });
    assert.deepStrictEqual(core.parseCategoryChoice('hmm belanja atau transportasi ya', '', opts), { decision: 'clarify' });
    assert.deepStrictEqual(core.parseCategoryChoice('ya', '', opts), { decision: 'clarify' });
    assert.deepStrictEqual(core.parseCategoryChoice('ya lainnya', '', opts), { decision: 'pick_existing', category: 'Lainnya', index: 4 });
    assert.deepStrictEqual(core.parseCategoryChoice('entahlah nanti saja', 'Pendidikan', opts), { decision: 'clarify' });
    // Perilaku lama tetap.
    assert.deepStrictEqual(core.parseCategoryChoice('batal', 'Pendidikan', opts), { decision: 'cancel' });
    assert.deepStrictEqual(core.parseCategoryChoice('2', 'Pendidikan', opts), { decision: 'pick_existing', category: 'Transportasi', index: 2 });

    const row = { confirmation_id: 'x', bound_via: 'reply', action_type: 'log_cashflow_category', status: 'awaiting' };
    assert.strictEqual(core.shouldAdoptBoundConfirmation('ini masuk ke kategori pendidikan', row), true);
    assert.strictEqual(core.shouldAdoptBoundConfirmation('buat baru', row), true);
    assert.strictEqual(core.shouldAdoptBoundConfirmation('eh salah, catat 30rb buku', row), false);
    assert.strictEqual(core.shouldAdoptBoundConfirmation('buat baru', { ...row, bound_via: 'recent' }), false);
    assert.strictEqual(core.shouldAdoptBoundConfirmation('ya', { ...row, action_type: 'update_cashflow' }), false);
    assert.strictEqual(core.shouldAdoptBoundConfirmation('ya', null), false);
  });

  test('No literal {{ or }} in tests/alana/finance_core.js', () => {
    const src = fs.readFileSync(path.join(__dirname, 'finance_core.js'), 'utf8');
    assert.strictEqual(src.includes('{{'), false);
    assert.strictEqual(src.includes('}}'), false);
  });

  console.log('\nALL ' + passed + ' TESTS PASSED');
}

runAllTests();
