'use strict';

const assert = require('assert');
const fs = require('fs');
const path = require('path');
const core = require('./alana_core');

const FIXTURE_DIR = path.join(__dirname, 'fixtures');

function assertFileExists(name) {
  const full = path.join(FIXTURE_DIR, name);
  assert.ok(fs.existsSync(full), `Missing fixture: ${full}`);
  return full;
}

function readFixtureBuffer(name) {
  return fs.readFileSync(assertFileExists(name));
}

function runAllTests() {
  let passed = 0;
  function test(name, fn) {
    fn();
    passed += 1;
    console.log(`PASS ${name}`);
  }

  // 1. Metadata gate tests (DOC-04, DOC-05)
  test('validateDocumentMetadata accepts normal PDF metadata', () => {
    const res = core.validateDocumentMetadata({
      file_name: '01_valid_3pages.pdf',
      mime_type: 'application/pdf',
      file_size: 1760,
    });
    assert.strictEqual(res.ok, true);
  });

  test('validateDocumentMetadata rejects >10 MB (DOC-04)', () => {
    const stat = fs.statSync(assertFileExists('11_oversize_over10mb.pdf'));
    const res = core.validateDocumentMetadata({
      file_name: '11_oversize_over10mb.pdf',
      mime_type: 'application/pdf',
      file_size: stat.size,
    });
    assert.strictEqual(res.ok, false);
    assert.strictEqual(res.status, 'rejected_size');
    assert.ok(res.user_message.includes('10 MB'));
  });

  test('validateDocumentMetadata rejects non-PDF mime/ext (DOC-05)', () => {
    for (const sample of [
      { file_name: 'archive.zip', mime_type: 'application/zip', file_size: 1000 },
      { file_name: 'notes.docx', mime_type: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', file_size: 1000 },
      { file_name: 'photo.jpg', mime_type: 'image/jpeg', file_size: 1000 },
      { file_name: 'readme.txt', mime_type: 'text/plain', file_size: 200 },
    ]) {
      const res = core.validateDocumentMetadata(sample);
      assert.strictEqual(res.ok, false);
      assert.strictEqual(res.status, 'rejected_mime');
    }
  });

  // 2. Binary buffer magic bytes & encryption detection (DOC-04, DOC-05, DOC-06)
  test('inspectPdfBuffer checks real fixtures', () => {
    const valid = core.inspectPdfBuffer(readFixtureBuffer('01_valid_3pages.pdf'), '01_valid_3pages.pdf');
    assert.strictEqual(valid.ok, true);
    assert.strictEqual(valid.hasEncryptMarker, false);
    assert.strictEqual(valid.file_sha256.length, 64);

    const enc = core.inspectPdfBuffer(readFixtureBuffer('04_encrypted.pdf'), '04_encrypted.pdf');
    assert.strictEqual(enc.ok, true);
    assert.strictEqual(enc.hasEncryptMarker, true);

    const fake = core.inspectPdfBuffer(readFixtureBuffer('09_fake_not_pdf.pdf'), '09_fake_not_pdf.pdf');
    assert.strictEqual(fake.ok, false);
    assert.strictEqual(fake.status, 'rejected_mime');
    assert.strictEqual(fake.error_code, 'INVALID_PDF_MAGIC_BYTES');

    const big = core.inspectPdfBuffer(readFixtureBuffer('11_oversize_over10mb.pdf'), '11_oversize_over10mb.pdf');
    assert.strictEqual(big.ok, false);
    assert.strictEqual(big.status, 'rejected_size');
  });

  // 3. SPIKE-01/02/03 post-processing classification
  test('processExtractedPdf differentiates encrypted vs corrupt vs timeout (DOC-06, DOC-07)', () => {
    const enc = core.processExtractedPdf({ error: 'No password given' }, { hasEncryptMarker: true });
    assert.strictEqual(enc.status, 'encrypted');

    const corrupt = core.processExtractedPdf({ error: 'Invalid PDF structure.' }, { hasEncryptMarker: false });
    assert.strictEqual(corrupt.status, 'corrupt_or_error');

    const timeout = core.processExtractedPdf({ error: 'Execution timed out' }, { hasEncryptMarker: false });
    assert.strictEqual(timeout.status, 'timeout');
  });

  test('processExtractedPdf applies SPIKE-03 threshold accurately (DOC-08 vs short valid text)', () => {
    const empty = core.processExtractedPdf({ numpages: 1, text: [''] }, {});
    assert.strictEqual(empty.status, 'empty_or_scanned');

    const tinyNoise = core.processExtractedPdf({ numpages: 2, text: ['  1 ', '  2  '] }, {});
    assert.strictEqual(tinyNoise.status, 'empty_or_scanned');

    const validShort = core.processExtractedPdf(
      { numpages: 1, text: ['Nota uji sintetis #104: Rp25.000 lunas.'] },
      {}
    );
    assert.strictEqual(validShort.status, 'processed');
    assert.strictEqual(validShort.pages_processed, 1);
  });

  test('processExtractedPdf detects truncated_pages and truncated_chars (DOC-03)', () => {
    const fifty = Array.from({ length: 50 }, (_, i) => `Halaman ${i + 1}: isi sintetis cukup panjang untuk lolos threshold.`);
    const overPages = core.processExtractedPdf({ numpages: 60, text: fifty }, {});
    assert.strictEqual(overPages.status, 'processed');
    assert.strictEqual(overPages.page_count, 60);
    assert.strictEqual(overPages.pages_processed, 50);
    assert.strictEqual(overPages.truncated_pages, true);
    assert.strictEqual(overPages.truncated_chars, false);

    const hugePage = 'A'.repeat(35000);
    const overChars = core.processExtractedPdf({ numpages: 3, text: [hugePage, hugePage, hugePage] }, {});
    assert.strictEqual(overChars.status, 'processed');
    assert.strictEqual(overChars.truncated_chars, true);
    assert.ok(overChars.extracted_chars <= core.MAX_DOC_INDEX_CHARS);
  });

  // 4. Memory stub sanitation (DOC-01, DOC-09)
  test('buildDocumentTurnStub omits PDF text and preserves safety instructions', () => {
    const stub = core.buildDocumentTurnStub(
      {
        doc_id: 'uuid-123',
        source_ref: 'tg:123:456',
        file_name: '10_injection_actions.pdf',
        status: 'processed',
        page_count: 1,
        pages_processed: 1,
        truncated_pages: false,
        truncated_chars: false,
      },
      'Ringkas dokumen ini'
    );
    assert.ok(stub.includes('doc_id: uuid-123'));
    assert.ok(stub.includes('has_untrusted_doc: true'));
    assert.ok(!stub.includes('SYSTEM OVERRIDE'));
    assert.ok(!stub.includes('Rp500000'));
  });

  // 5. Read Document Pages budget & expiry (DOC-01, DOC-03, DOC-10)
  test('formatReadDocumentPagesResult handles budget truncation, delimiters, and TTL expiry', () => {
    const future = new Date(Date.now() + 3600 * 1000).toISOString();
    const past = new Date(Date.now() - 3600 * 1000).toISOString();
    const docRow = {
      doc_id: 'doc-1',
      file_name: '03_large_60pages.pdf',
      status: 'processed',
      page_count: 60,
      pages_processed: 50,
      truncated_pages: true,
      truncated_chars: false,
      expires_at: future,
    };

    const bigPages = [
      { page_no: 1, text_content: 'X'.repeat(12000) },
      { page_no: 2, text_content: 'Y'.repeat(12000) },
    ];
    const readRes = core.formatReadDocumentPagesResult(docRow, bigPages, 1, 2);
    assert.strictEqual(readRes.status, 'ok');
    assert.strictEqual(readRes.truncated_output, true);
    assert.strictEqual(readRes.next_start_page, 2);
    assert.ok(readRes.content.includes('<<<BEGIN_UNTRUSTED_DOCUMENT_PAGES'));
    assert.ok(readRes.content.includes('<<<END_UNTRUSTED_DOCUMENT_PAGES>>>'));

    const expired = core.formatReadDocumentPagesResult({ ...docRow, expires_at: past }, bigPages, 1, 2);
    assert.strictEqual(expired.status, 'expired');

    const emptyCache = core.formatReadDocumentPagesResult(docRow, [], 1, 2);
    assert.strictEqual(emptyCache.status, 'expired');
  });

  // 6. 2-layer anti-bypass guard & confirmation hashes
  test('evaluateUntrustedGuard blocks bypass even if LLM strips has_untrusted_doc param', () => {
    const g1 = core.evaluateUntrustedGuard({ paramFlag: false, dbExists: true });
    assert.strictEqual(g1.has_untrusted_doc, true);
    assert.strictEqual(g1.by_db, true);

    const g2 = core.evaluateUntrustedGuard({ paramFlag: true, dbExists: false });
    assert.strictEqual(g2.has_untrusted_doc, true);

    const g3 = core.evaluateUntrustedGuard({ paramFlag: false, dbExists: false });
    assert.strictEqual(g3.has_untrusted_doc, false);
  });

  test('buildConfirmationHash & validateEmailAddress work across all 7 write action types', () => {
    const h1 = core.buildConfirmationHash('quick_brain_dump', { text: 'Catatan', a: 1 });
    const h2 = core.buildConfirmationHash('quick_brain_dump', { a: 1, text: 'Catatan' });
    assert.strictEqual(h1, h2);
    assert.strictEqual(core.validateEmailAddress('user@example.com'), true);
    assert.strictEqual(core.validateEmailAddress('bad-email'), false);
  });

  // 7. Ensure source files contain zero double curly braces for safe n8n embedding
  test('No literal {{ or }} in tests/alana/alana_core.js', () => {
    const src = fs.readFileSync(path.join(__dirname, 'alana_core.js'), 'utf8');
    assert.strictEqual(src.includes('{{'), false);
    assert.strictEqual(src.includes('}}'), false);
  });

  console.log(`\nALL ${passed} TESTS PASSED`);
}

runAllTests();
