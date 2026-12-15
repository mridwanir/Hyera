import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import 'sample_copy.dart';
import 'sample_widgets.dart';

/// Isi contoh per layar: susunan yang kelak diisi data nyata.

const _gap = SizedBox(height: SanctuarySpacing.sm);

Widget _group(BuildContext context, String title) => Padding(
  padding: const EdgeInsets.symmetric(vertical: SanctuarySpacing.xs),
  child: Row(
    children: [
      const SampleTag(),
      const SizedBox(width: SanctuarySpacing.xs),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
      ),
    ],
  ),
);

/// Kartu utama + dua kartu ringkas Home menurut jam.
class SampleHomeCards extends StatelessWidget {
  const SampleHomeCards({super.key, required this.state});

  final SampleHomeState state;

  @override
  Widget build(BuildContext context) {
    final first = SampleCard(
      title: state.first.$1,
      lines: [state.first.$2],
      frosted: true,
    );
    final second = SampleCard(
      title: state.second.$1,
      lines: [state.second.$2],
      frosted: true,
    );
    final narrow =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(10) > 13;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SampleCard(title: state.title, lines: [state.body], frosted: true),
        _gap,
        if (narrow) ...[
          first,
          _gap,
          second,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: first),
                const SizedBox(width: SanctuarySpacing.sm),
                Expanded(child: second),
              ],
            ),
          ),
      ],
    );
  }
}

class SamplePlanner extends StatelessWidget {
  const SamplePlanner({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: SanctuarySpacing.xs,
        children: [
          FilledButton(
            onPressed: () => explainSample(context),
            child: const Text('Hari ini'),
          ),
          FilledButton.tonal(
            onPressed: () => explainSample(context),
            child: const Text('Mendatang'),
          ),
        ],
      ),
      _gap,
      const SampleCard(
        title: 'Prioritas',
        lines: ['1. Susun Laporan Contoh', '2. Tinjau Proyek Contoh A'],
        frosted: true,
      ),
      _group(context, 'Blok waktu'),
      const SampleRow('09.00–10.00 Rapat Contoh', 'Kalender'),
      const SampleRow('10.30–11.30 Susun Laporan Contoh', 'Tugas'),
      const SampleRow('13.00 Fokus Proyek Contoh A', 'Saran (belum terjadwal)'),
      const SampleCard(
        title: 'Daftar tugas',
        lines: [
          'Kirim Berkas Contoh · Belum',
          'Rapikan Catatan Contoh · Selesai',
        ],
      ),
    ],
  );
}

class SampleActivity extends StatelessWidget {
  const SampleActivity({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _group(context, 'Hari ini'),
      const SampleRow('Briefing pagi', '07.00 · 2 prioritas contoh'),
      const SampleRow('Persetujuan: hapus Tugas Contoh', '08.15 · Menunggu'),
      _group(context, 'Sebelumnya'),
      const SampleRow('Check-in malam', 'Kemarin 20.00 · 2 tugas selesai'),
    ],
  );
}

class SampleFinance extends StatelessWidget {
  const SampleFinance({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SampleCard(
        title: 'Bulan ini',
        lines: [
          'Pemasukan Rp 5.555.000',
          'Pengeluaran Rp 2.222.000',
          'Selisih Rp 3.333.000',
        ],
        frosted: true,
      ),
      _group(context, 'Transaksi'),
      const SampleRow('Belanja Contoh', 'Rp 111.000 · pengeluaran'),
      const SampleRow('Gaji Contoh', 'Rp 5.555.000 · pemasukan'),
    ],
  );
}

class SampleKnowledge extends StatelessWidget {
  const SampleKnowledge({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _group(context, 'Dokumen terbaru'),
      const SampleRow('Panduan Contoh.pdf', 'Dokumen'),
      const SampleRow('Anggaran Contoh.xlsx', 'Spreadsheet'),
      const SampleRow('Catatan Contoh.pdf', 'Dokumen'),
    ],
  );
}

class SampleGoals extends StatelessWidget {
  const SampleGoals({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SampleCard(
        title: 'Proyek Contoh A',
        lines: [
          'Berikutnya: tinjau rancangan contoh',
          'Hambatan: menunggu jawaban Vendor Contoh',
        ],
      ),
      _gap,
      SampleCard(title: 'Target Contoh', lines: ['2 dari 4 milestone']),
    ],
  );
}

class SampleHistory extends StatelessWidget {
  const SampleHistory({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _group(context, 'Terbaru'),
      const SampleRow('Membuat pengingat contoh', 'Selesai'),
      const SampleRow('Menghapus Tugas Contoh', 'Dibatalkan'),
    ],
  );
}
