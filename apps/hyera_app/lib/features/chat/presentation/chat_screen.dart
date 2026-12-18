import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/semantics.dart' show FocusSemanticEvent;
import 'package:flutter/services.dart' show MaxLengthEnforcement;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/repository_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/aurora_flag.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/aurora_copy.dart';
import '../../../core/widgets/hyera_drawer.dart';
import '../../../core/widgets/hyera_icons.dart';
import '../../../core/widgets/hyera_persona.dart';
import '../../../core/widgets/nav_keys.dart';
import '../../../core/widgets/state_views.dart';
import '../../share/share_intake.dart';
import '../attachments/attachment_rules.dart';
import '../attachments/attachment_tray.dart';
import '../attachments/attachment_widgets.dart';
import '../domain/chat_entry.dart';
import '../voice/voice_controller.dart';
import '../voice/voice_models.dart';
import '../voice/voice_recorder.dart';
import '../voice/voice_widgets.dart';
import 'chat_controller.dart';
import 'chat_draft.dart';
import 'chat_time.dart';
import 'chat_widgets.dart';
import 'message_actions.dart';
import 'reply_widgets.dart';
import 'rewrite_sheet.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  /// Draf bersama dengan kotak tulis Home; dimiliki [chatDraftProvider].
  late TextEditingController _input;
  final _inputFocus = FocusNode();
  final _scroll = ScrollController();
  final _scaffold = GlobalKey<ScaffoldState>();
  final _menuKey = GlobalKey();
  final _menuFocus = FocusNode();
  bool _historyRequested = false;
  late final VoiceController _voice;

  // ---- D4: posisi baca ----
  int _lastCount = 0;
  String? _lastFirst;
  String? _lastContent;

  /// Pengguna berada ≤ [_followThreshold] dari dasar (diperbarui saat
  /// menggulir; konten yang tumbuh tidak mengubahnya).
  bool _atBottom = true;

  /// W3: posisi baca lebih dari satu tinggi layar dari dasar.
  bool _farFromBottom = false;

  /// W3: jawaban baru yang datang saat pengguna membaca ke atas (badge).
  int _unseen = 0;

  /// ID entri yang jawabannya sudah dihitung (agar badge tidak menghitung dua
  /// kali dan riwayat lama yang dimuat tidak dihitung baru).
  final _answered = <String>{};

  /// Entri jawaban baru pertama yang belum dilihat (tujuan tombol).
  String? _pillTarget;
  final _pillTargetKey = GlobalKey();

  /// Tombol ke pesan terbaru terlihat (W3).
  bool get _showLatestButton => _farFromBottom || _unseen > 0;

  /// Pengguna baru saja mengirim (Kirim / Kirim ulang / Ya-Batal): perubahan
  /// berikutnya selalu ke dasar.
  bool _ownSendPending = false;

  /// Naik setiap pengguna mulai menggulir sendiri; lompat-ke-dasar yang
  /// tertunda berhenti agar tidak melawan jari pengguna.
  int _userScrollGen = 0;

  // ---- D6: lompat ke pesan asli ----
  final _jumpKey = GlobalKey();

  /// Entri yang jawaban HYERA-nya sedang dituju kutipan (memakai [_jumpKey]).
  String? _jumpTarget;

  /// Entri yang sedang disorot + generasi sorot (memulai ulang animasi).
  String? _highlightTarget;
  int _highlightGen = 0;

  /// Selama lompat ke pesan asli, riwayat lama tidak dimuat (menambah entri
  /// di atas akan menggeser tujuan di tengah gulir).
  bool _jumping = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _input = ref.read(chatDraftProvider)..addListener(_onDraftChanged);
    _scroll.addListener(_onScroll);
    _inputFocus.addListener(_onFocusChanged);
    _voice = ref.read(voiceControllerProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keyboardVisible = _readKeyboardVisible();
    });
    // D10: isi Bagikan yang sudah menunggu saat Chat dibuka.
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumeShare());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Indikator merekam hanya ada di Chat: keluar dari layar = berhenti dan
    // simpan (tidak ada perekaman tanpa indikator).
    unawaited(_voice.interrupt());
    _inputFocus.removeListener(_onFocusChanged);
    _scroll.dispose();
    _inputFocus.dispose();
    _menuFocus.dispose();
    _input.removeListener(_onDraftChanged);
    super.dispose();
  }

  void _onDraftChanged() => setState(() {});

  /// W4: tombol kanan berganti mic ↔ Kirim mengikuti fokus kolom.
  void _onFocusChanged() => setState(() {});

  /// F-APP-30: keyboard terlihat (inset sistem > 0). Back Android hanya
  /// menyembunyikan IME dan kolom tetap fokus, jadi tombol kanan mengikuti
  /// keyboard, bukan fokus. Dibaca dari `View` (bukan MediaQuery) karena
  /// Scaffold menghabiskan inset untuk body-nya.
  bool _keyboardVisible = false;

  bool _readKeyboardVisible() {
    final view = View.maybeOf(context);
    return view != null && view.viewInsets.bottom > 0;
  }

  @override
  void didChangeMetrics() {
    final visible = _readKeyboardVisible();
    if (visible == _keyboardVisible) return;
    final closed = _keyboardVisible && !visible;
    setState(() => _keyboardVisible = visible);
    // Keyboard menutup (Back, gestur, ketuk di luar): lepaskan fokus agar
    // kolom dan tombol kanan konsisten.
    if (closed) _inputFocus.unfocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cabang Chat disembunyikan (tab lain): berhenti merekam.
    if (!TickerMode.valuesOf(context).enabled) unawaited(_voice.interrupt());
  }

  /// App kembali ke depan: muat ulang riwayat (job yang berjalan di
  /// latar direkonsiliasi tanpa kirim ulang).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // App ke belakang: tidak ada perekaman di latar belakang (D9).
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(_voice.interrupt());
    }
    if (state == AppLifecycleState.resumed && _historyRequested) {
      unawaited(ref.read(chatControllerProvider.notifier).loadHistory());
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final distance = _scroll.position.maxScrollExtent - _scroll.position.pixels;
    final atBottom = distance <= _followThreshold;
    final far = distance > _scroll.position.viewportDimension;
    if (atBottom != _atBottom) _atBottom = atBottom;
    // Badge hilang saat pengguna sendiri sampai di dasar.
    if (far != _farFromBottom || (atBottom && _unseen > 0)) {
      setState(() {
        _farFromBottom = far;
        if (atBottom) {
          _unseen = 0;
          _pillTarget = null;
        }
      });
    }
    final meta = ref.read(chatMetaProvider);
    if (!_jumping &&
        _scroll.position.pixels <= 80 &&
        meta.hasOlder &&
        !meta.loadingOlder) {
      final before = _scroll.position.maxScrollExtent;
      unawaited(
        ref.read(chatControllerProvider.notifier).loadOlder().then((_) {
          // Pertahankan posisi baca setelah pesan lama ditambahkan di atas.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_scroll.hasClients) return;
            final delta = _scroll.position.maxScrollExtent - before;
            if (delta > 0) _scroll.jumpTo(_scroll.position.pixels + delta);
          });
        }),
      );
    }
  }

  /// Jarak dari dasar yang masih dianggap "di dasar" (D4).
  static const _followThreshold = 160.0;

  /// Tanda isi yang terlihat pengguna per entri (status, jawaban, kartu).
  static String _contentOf(ChatEntry e) =>
      '${e.clientMessageId}:${e.status.name}:${e.replyText?.length}:'
      '${e.cancelRequested}:${e.confirmationAnswer?.name}';

  /// D4 (menggantikan `_followTail`): tidak melompat saat pengguna membaca
  /// ke atas. Dipanggil di `build`; hanya mengubah field yang dipakai build
  /// ini dan menjadwalkan gulir setelah frame.
  void _trackChanges(List<ChatEntry> entries) {
    final first = entries.isEmpty ? null : entries.first.clientMessageId;
    final content = entries.isEmpty
        ? ''
        : entries.reversed.take(3).map(_contentOf).join('|');
    if (entries.length == _lastCount &&
        first == _lastFirst &&
        content == _lastContent) {
      return;
    }
    final initial = _lastCount == 0;
    // W3: jawaban yang baru muncul (bukan riwayat lama yang dimuat di atas).
    var newlyAnswered = 0;
    for (final e in entries) {
      if (e.replyText != null && _answered.add(e.clientMessageId)) {
        newlyAnswered++;
      }
    }
    final prependedOnly =
        !initial &&
        entries.length > _lastCount &&
        first != _lastFirst &&
        content == _lastContent;
    _lastCount = entries.length;
    _lastFirst = first;
    _lastContent = content;
    if (entries.isEmpty || prependedOnly) {
      // Riwayat lama dimuat di atas: posisi dijaga di `_onScroll`, tanpa
      // pill.
      return;
    }
    final last = entries.last;
    final ownSend =
        _ownSendPending ||
        (!last.fromHistory && last.status == ChatEntryStatus.sending);
    _ownSendPending = false;
    if (initial || ownSend || _atBottom) {
      // Buka pertama / pengguna mengirim sendiri / sudah di dasar → dasar.
      if (ownSend) {
        _unseen = 0;
        _pillTarget = null;
      }
      _jumpToBottomAfterFrame();
      return;
    }
    // Pengguna sedang membaca ke atas: posisi tetap + badge pada tombol.
    if (newlyAnswered > 0) {
      _unseen += newlyAnswered;
      _pillTarget ??= last.clientMessageId;
    }
  }

  /// `maxScrollExtent` di `ListView.builder` adalah perkiraan yang bisa
  /// bertambah setelah item terakhir dibangun; ulangi beberapa frame sampai
  /// benar-benar di dasar.
  void _jumpToBottomAfterFrame([int attempts = 4, int? gen]) {
    final generation = gen ?? _userScrollGen;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (generation != _userScrollGen) return;
      final p = _scroll.position;
      _atBottom = true;
      if (p.pixels < p.maxScrollExtent) {
        _scroll.jumpTo(p.maxScrollExtent);
        if (attempts > 1) _jumpToBottomAfterFrame(attempts - 1, generation);
      }
    });
  }

  /// Ketuk tombol W3: gulir ke dasar. Dekat: animasi 280 ms (reduced motion:
  /// lompat); jauh (lebih dari tiga tinggi layar): lompat.
  Future<void> _goToNew() async {
    if (!_scroll.hasClients) return;
    final far =
        _scroll.position.maxScrollExtent - _scroll.position.pixels >
        3 * _scroll.position.viewportDimension;
    final duration = far
        ? Duration.zero
        : SanctuaryMotion.resolve(context, SanctuaryMotion.transition);
    setState(() {
      _unseen = 0;
      _farFromBottom = false;
    });
    final end = _scroll.position.maxScrollExtent;
    if (duration == Duration.zero) {
      _scroll.jumpTo(end);
    } else {
      await _scroll.animateTo(
        end,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted || !_scroll.hasClients) return;
    // Perkiraan tinggi bisa bertambah selama animasi: pastikan di dasar.
    for (var i = 0; i < 4; i++) {
      final p = _scroll.position;
      if (p.pixels >= p.maxScrollExtent) break;
      _scroll.jumpTo(p.maxScrollExtent);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_scroll.hasClients) return;
    }
    _atBottom = true;
    // Jawaban lebih tinggi dari layar: tampilkan dari awalnya.
    final target = _pillTargetKey.currentContext;
    _pillTarget = null;
    if (target != null && target.mounted) {
      final box = target.findRenderObject();
      final viewport = _scroll.position.viewportDimension;
      if (box is RenderBox && box.size.height > viewport) {
        await Scrollable.ensureVisible(target, duration: duration);
      }
    }
  }

  /// Dipanggil sebelum aksi kirim milik pengguna (D4: selalu ke dasar).
  void _markOwnSend() => _ownSendPending = true;

  void _send() {
    final text = _input.text;
    final tray = ref.read(attachmentTrayProvider);
    if ((text.trim().isEmpty && tray.isEmpty) || ref.read(chatBusyProvider)) {
      return;
    }
    final target = ref.read(chatReplyTargetProvider);
    _markOwnSend();
    _input.clear();
    // Terkirim → kutipan pindah ke bubble, bar hilang (D6). Kepemilikan
    // salinan lokal lampiran pindah ke pesan.
    ref.read(chatReplyTargetProvider.notifier).clear();
    final attachments = ref.read(attachmentTrayProvider.notifier).takeForSend();
    unawaited(
      ref
          .read(chatControllerProvider.notifier)
          .send(
            text,
            replyToMessageId: target?.assistantMessageId,
            attachments: attachments,
          ),
    );
  }

  // ---- D9: voice note ----

  /// Ketuk mic: penjelasan (bila izin belum ada) → dialog sistem → merekam.
  Future<void> _startVoice() async {
    if (ref.read(chatBusyProvider) ||
        ref.read(voiceControllerProvider).active) {
      return;
    }
    _inputFocus.unfocus();
    if (!await _voice.hasPermission()) {
      if (!mounted) return;
      final go = await showMicExplainSheet(context);
      if (!go || !mounted) return;
    }
    final result = await _voice.start();
    if (!mounted) return;
    switch (result) {
      case VoiceStartResult.started:
        break;
      case VoiceStartResult.denied:
        _snack(VoiceCopy.permissionNeeded);
      case VoiceStartResult.permanentlyDenied:
        await showMicSettingsSheet(
          context,
          onOpen: () => ref.read(appSettingsOpenerProvider).open(),
        );
      case VoiceStartResult.unavailable:
        _snack(VoiceCopy.micUnavailable);
    }
  }

  Future<void> _finishVoice() async {
    final result = await _voice.stop();
    if (!mounted) return;
    if (result == VoiceStopResult.tooShort) _snack(VoiceCopy.tooShort);
    if (result == VoiceStopResult.failed) _snack(VoiceCopy.micUnavailable);
  }

  /// Kirim dari Dengar ulang: voice note dikirim **sendiri** (tanpa teks atau
  /// lampiran lain); draf teks, kutipan, dan baki tidak disentuh.
  void _sendVoice() {
    if (ref.read(chatBusyProvider)) return;
    final item = _voice.takeForSend();
    if (item == null) return;
    _markOwnSend();
    unawaited(
      ref.read(chatControllerProvider.notifier).send('', attachments: [item]),
    );
  }

  // ---- D10: berbagi dari aplikasi lain ----

  bool _sharing = false;

  /// Menyiapkan isi Bagikan di kotak tulis/baki. **Tidak pernah mengirim**:
  /// owner menekan Kirim sendiri. Teks mengikuti aturan draf, berkas aturan
  /// baki (sheet Pertahankan / Tambahkan atau Ganti).
  Future<void> _consumeShare() async {
    if (_sharing || !mounted) return;
    final share = ref.read(shareIntakeProvider.notifier).take();
    if (share == null) return;
    _sharing = true;
    try {
      if (share.messages.isNotEmpty) _snack(share.messages.join(' '));
      final text = share.text;
      if (text != null) await _applySharedText(text);
      if (!mounted) return;
      if (share.files.isNotEmpty) {
        final result = await ref
            .read(attachmentTrayProvider.notifier)
            .addRaw(share.files);
        if (!mounted) return;
        await _handleAdd(result);
      }
      if (mounted) _inputFocus.requestFocus();
    } finally {
      _sharing = false;
    }
    if (mounted && ref.read(shareIntakeProvider) != null) {
      unawaited(_consumeShare());
    }
  }

  Future<void> _applySharedText(String text) async {
    if (_input.text.trim().isEmpty) {
      _input.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      return;
    }
    final append = await showAttachDecisionSheet(
      context,
      title: AttachCopy.shareDraftTitle,
      body: '',
      safeLabel: AttachCopy.shareKeepDraft,
      changeLabel: AttachCopy.shareAppend,
    );
    if (!append || !mounted) return; // menutup sheet = pertahankan draf
    final merged = '${_input.text.trimRight()}\n\n$text';
    _input.value = TextEditingValue(
      text: merged,
      selection: TextSelection.collapsed(offset: merged.length),
    );
  }

  // ---- D8: lampiran ----

  void _snack(String text) => ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(chatSnackBar(text));

  /// W4: ikon kamera di dalam kolom → langsung kamera sistem (satu foto).
  Future<void> _openCamera() async {
    final tray = ref.read(attachmentTrayProvider.notifier);
    if (tray.isFull) {
      _snack(AttachCopy.full);
      return;
    }
    _inputFocus.unfocus();
    final result = await tray.takePhoto();
    if (!mounted) return;
    await _handleAdd(result);
  }

  /// W4: ikon lampiran → penuh → alasan; selain itu sheet Galeri · Berkas.
  Future<void> _openAttachSheet() async {
    final tray = ref.read(attachmentTrayProvider.notifier);
    if (tray.isFull) {
      _snack(AttachCopy.full);
      return;
    }
    _inputFocus.unfocus();
    final source = await showAttachSheet(
      context,
      limits: ref.read(uploadLimitsProvider),
    );
    if (source == null || !mounted) return;
    final result = switch (source) {
      AttachSource.camera => await tray.takePhoto(),
      AttachSource.gallery => await tray.pickPhotos(),
      AttachSource.files => await tray.pickFile(),
    };
    if (!mounted) return;
    await _handleAdd(result);
  }

  Future<void> _handleAdd(AddResult result) async {
    if (result.permissionDenied) {
      _snack(AttachCopy.permissionBlocked);
      return;
    }
    if (result.messages.isNotEmpty) _snack(result.messages.join(' '));
    if (result.full) _snack(AttachCopy.full);
    final pending = result.pending;
    if (pending == null) return;
    final tray = ref.read(attachmentTrayProvider.notifier);
    final plan = pending.plan;
    final bool change;
    if (plan is AddTooManyImages) {
      change = await showAttachDecisionSheet(
        context,
        title: AttachCopy.tooManyTitle,
        body: AttachCopy.tooManyBody(plan.max, plan.chosen),
        safeLabel: AttachCopy.cancel,
        changeLabel: AttachCopy.takeFirst(plan.take),
      );
    } else {
      change = await showAttachDecisionSheet(
        context,
        title: AttachCopy.mixedTitle,
        body: AttachCopy.mixedBody,
        safeLabel: AttachCopy.keep,
        changeLabel: AttachCopy.replace,
      );
    }
    if (!change) {
      await tray.discard(pending);
    } else if (plan is AddTooManyImages) {
      await tray.takeFirst(pending);
    } else {
      await tray.replaceWith(pending);
    }
  }

  /// "Balas" (menu, geser, atau aksi TalkBack): kutipan di atas kotak tulis
  /// + fokus ke kotak tulis. Memilih pesan lain mengganti target; draf tetap.
  void _startReply(ChatEntry entry) {
    final id = entry.assistantMessageId;
    final text = entry.replyText;
    if (!entry.canReply || id == null || text == null) return;
    ref
        .read(chatReplyTargetProvider.notifier)
        .set(
          ReplyTarget(
            assistantMessageId: id,
            excerpt: replyExcerpt(text, entry.sourceStatus),
          ),
        );
    _inputFocus.requestFocus();
  }

  /// Ketuk kutipan: gulir ke pesan asli (bila sudah dimuat) + sorot lembut
  /// 1 dtk (reduced motion: tanpa sorot). Fokus pembaca layar pindah ke
  /// pesan itu. Daftar dibangun malas, jadi bila pesan belum dibangun posisi
  /// diperkirakan dari indeks lalu diulang sampai ketemu.
  Future<void> _jumpToAssistant(String assistantMessageId) async {
    final entries = ref.read(chatControllerProvider);
    final index = entries.indexWhere(
      (e) => e.assistantMessageId == assistantMessageId,
    );
    if (index < 0) return;
    final target = entries[index].clientMessageId;
    _userScrollGen++;
    _jumping = true;
    try {
      await _scrollToEntry(index, entries.length, target);
    } finally {
      _jumping = false;
    }
  }

  Future<void> _scrollToEntry(int index, int count, String target) async {
    setState(() => _jumpTarget = target);
    final duration = SanctuaryMotion.resolve(
      context,
      SanctuaryMotion.transition,
    );
    await WidgetsBinding.instance.endOfFrame;
    for (var attempt = 0; attempt < 6; attempt++) {
      if (!mounted) return;
      final ctx = _jumpKey.currentContext;
      if (ctx != null && ctx.mounted) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.2,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
        if (!mounted) return;
        setState(() {
          _highlightTarget = target;
          _highlightGen++;
        });
        if (ctx.mounted) {
          ctx.findRenderObject()?.sendSemanticsEvent(
            const FocusSemanticEvent(),
          );
        }
        return;
      }
      if (!_scroll.hasClients) return;
      final p = _scroll.position;
      final estimate = p.maxScrollExtent * index / math.max(1, count - 1);
      p.jumpTo(estimate.clamp(0.0, p.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  bool _rewriteSheetOpen = false;

  /// "Tulis ulang" (R2 + VD-B22): draf lain tidak ditimpa diam-diam. Bernilai
  /// `true` bila pengguna memilih mempertahankan drafnya.
  Future<bool> _rewrite(String text) async {
    final draft = _input.text.trim();
    if (draft.isEmpty || draft == text.trim()) {
      _fillComposer(text);
      return false;
    }
    if (_rewriteSheetOpen) return false;
    _rewriteSheetOpen = true;
    final replace = await showRewriteSheet(
      context,
      draft: _input.text,
      failed: text,
    );
    _rewriteSheetOpen = false;
    if (!mounted) return false;
    if (replace) _fillComposer(text);
    return !replace;
  }

  /// Teks pesan yang gagal diproses masuk ke kotak tulis sebagai draf. Tidak
  /// ada yang dikirim sampai pengguna menekan Kirim, dan pesan itu menjadi
  /// pesan **baru** (key baru).
  void _fillComposer(String text) {
    _input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _inputFocus.requestFocus();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(chatSnackBar(ChatCopy.rewriteHint));
  }

  /// Drawer hanya di Chat shell Aurora pada lebar HP (rail sudah ada di
  /// layar lebar).
  bool get _hasDrawer =>
      ref.watch(auroraShellProvider) &&
      MediaQuery.sizeOf(context).width < AppSizes.wideLayoutBreakpoint;

  void _openDrawer() {
    // Keyboard ditutup dulu; menutup drawer tidak memunculkannya lagi.
    _inputFocus.unfocus();
    _scaffold.currentState?.openDrawer();
  }

  /// Sesudah drawer ditutup, fokus (dan TalkBack) kembali ke tombol menu.
  void _onDrawerChanged(bool open) {
    if (open) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _menuFocus.requestFocus();
      _menuKey.currentContext?.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  Widget _shell({required bool demo, required Widget body}) {
    final aurora = ref.watch(auroraShellProvider);
    final drawer = _hasDrawer;
    return Scaffold(
      key: _scaffold,
      backgroundColor: Colors.transparent,
      drawer: drawer ? const HyeraDrawer() : null,
      // Tanpa geser dari tepi: bentrok dengan back gesture dan geser-balas.
      drawerEnableOpenDragGesture: false,
      onDrawerChanged: _onDrawerChanged,
      appBar: AppBar(
        // Aurora: menu di kiri, tanpa tombol Kembali (keluar lewat Back
        // sistem). Shell lama tetap memakai ← ke Beranda.
        automaticallyImplyLeading: false,
        leading: !aurora
            ? chatBackButton(context)
            : drawer
            ? Center(
                child: KeyedSubtree(
                  key: _menuKey,
                  child: IconButton(
                    key: NavKeys.menu,
                    focusNode: _menuFocus,
                    tooltip: AuroraCopy.openMenu,
                    icon: const HyeraIcon(HyeraIcons.menu),
                    onPressed: _openDrawer,
                  ),
                ),
              )
            : null,
        centerTitle: aurora,
        title: _ChatTitle(demo: demo, name: aurora ? 'HYERA' : 'Chat'),
      ),
      body: body,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(shareIntakeProvider, (_, next) {
      if (next != null) unawaited(_consumeShare());
    });
    final draft = ref.watch(chatDraftProvider);
    if (!identical(draft, _input)) {
      _input.removeListener(_onDraftChanged);
      _input = draft..addListener(_onDraftChanged);
    }
    final me = ref.watch(meProvider);
    final meta = ref.watch(chatMetaProvider);
    final textChat = me.value?.capabilities.textChat;
    if (textChat != true || meta.chatUnavailable) {
      // Server belum/tidak membuka chat (text_chat false atau 503).
      return _shell(
        demo: false,
        body: me.isLoading && !me.hasValue
            ? const LoadingView()
            : me.hasError && !me.hasValue
            ? ErrorView(
                message: 'Status chat belum bisa dimuat.',
                onRetry: () => ref.invalidate(meProvider),
              )
            : const EmptyView(
                icon: HyeraIcons.chat,
                title: 'Chat belum tersedia',
                message:
                    'Server HYERA belum membuka chat untuk aplikasi. Gunakan '
                    'Telegram untuk sementara.',
              ),
      );
    }
    if (!_historyRequested) {
      _historyRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(ref.read(chatControllerProvider.notifier).loadHistory());
        }
      });
    }
    final entries = ref.watch(chatControllerProvider);
    final busy = ref.watch(chatBusyProvider);
    final attachEnabled = me.value?.capabilities.attachments ?? false;
    final voiceEnabled = me.value?.capabilities.voiceNotes ?? false;
    final voice = ref.watch(voiceControllerProvider);
    final tray = ref.watch(attachmentTrayProvider);
    final replyTarget = ref.watch(chatReplyTargetProvider);
    // Jawaban HYERA yang dimuat, untuk kutipan di bubble user (D6).
    final assistantReplies = <String, ChatEntry>{
      for (final e in entries)
        if (e.assistantMessageId != null && e.replyText != null)
          e.assistantMessageId!: e,
    };
    final isMock =
        ref.watch(appConfigProvider).repositoryMode == RepositoryMode.mock;
    _trackChanges(entries);
    final loadingFirst =
        entries.isEmpty && !meta.historyLoaded && meta.historyError == null;
    return _shell(
      demo: isMock,
      body: ContentWidth(
        child: Column(
          children: [
            if (meta.historyError != null)
              _HistoryBanner(
                message: meta.historyError!,
                onRetry: () => unawaited(
                  ref.read(chatControllerProvider.notifier).loadHistory(),
                ),
              ),
            Expanded(
              child: loadingFirst
                  ? const LoadingView(label: 'Memuat riwayat…')
                  : entries.isEmpty
                  ? EmptyView(
                      icon: HyeraIcons.chat,
                      title: 'Belum ada pesan',
                      message: isMock
                          ? 'Pesan di sini dijawab oleh mock sintetis, bukan '
                                'HYERA sungguhan.'
                          : 'Tulis pesan untuk memulai.',
                    )
                  // D3 (R3): tanpa `SelectionArea`; salin/pilih teks lewat
                  // menu tahan pesan.
                  : Stack(
                      children: [
                        NotificationListener<UserScrollNotification>(
                          onNotification: (n) {
                            // Jari pengguna menang atas lompat tertunda.
                            if (n.direction != ScrollDirection.idle) {
                              _userScrollGen++;
                            }
                            return false;
                          },
                          child: ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.all(
                              SanctuarySpacing.screen,
                            ),
                            itemCount:
                                entries.length + (meta.loadingOlder ? 1 : 0),
                            itemBuilder: (_, i) {
                              if (meta.loadingOlder && i == 0) {
                                return const _OlderLoading();
                              }
                              final index = meta.loadingOlder ? i - 1 : i;
                              final entry = entries[index];
                              // W2: pemisah hari di atas entri pertama tiap
                              // hari (zona waktu HP).
                              final time = entry.createdAt ?? entry.replyAt;
                              final prev = index > 0
                                  ? entries[index - 1]
                                  : null;
                              final prevTime = prev?.replyAt ?? prev?.createdAt;
                              final dayTime =
                                  time != null &&
                                      (prevTime == null ||
                                          !sameDay(time, prevTime))
                                  ? time
                                  : null;
                              final quoted = entry.replyToMessageId == null
                                  ? null
                                  : assistantReplies[entry.replyToMessageId];
                              final id = entry.clientMessageId;
                              return _EntryTile(
                                key: id == _pillTarget
                                    ? _pillTargetKey
                                    : ValueKey(id),
                                entry: entry,
                                dayTime: dayTime,
                                onRewrite: _rewrite,
                                onOwnSend: _markOwnSend,
                                onReply: () => _startReply(entry),
                                onComposerBusy: () =>
                                    _input.text.trim().isNotEmpty ||
                                    ref.read(attachmentTrayProvider).isNotEmpty,
                                quoteExcerpt: quoted == null
                                    ? null
                                    : replyExcerpt(
                                        quoted.replyText!,
                                        quoted.sourceStatus,
                                      ),
                                onQuoteTap: quoted == null
                                    ? null
                                    : () => unawaited(
                                        _jumpToAssistant(
                                          entry.replyToMessageId!,
                                        ),
                                      ),
                                assistantKey: id == _jumpTarget
                                    ? _jumpKey
                                    : null,
                                highlightGen: id == _highlightTarget
                                    ? _highlightGen
                                    : null,
                              );
                            },
                          ),
                        ),
                        // W3 (menggantikan NewMessagesPill): kanan bawah, 12 dp
                        // di atas kotak tulis/kutipan.
                        Positioned(
                          right: SanctuarySpacing.sm,
                          bottom: SanctuarySpacing.sm,
                          child: ScrollToLatestButton(
                            visible: _showLatestButton,
                            unseen: _unseen,
                            onTap: () => unawaited(_goToNew()),
                          ),
                        ),
                      ],
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SanctuarySpacing.md,
                  SanctuarySpacing.xs,
                  SanctuarySpacing.md,
                  SanctuarySpacing.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // D6: bar kutipan tumbuh/mengecil 180 ms (reduced motion:
                    // langsung; `AnimatedSize` berdurasi 0 tidak dipakai).
                    _ReplyBarSlot(
                      child: replyTarget == null
                          ? null
                          : Padding(
                              padding: const EdgeInsets.only(
                                bottom: SanctuarySpacing.xs,
                              ),
                              child: ReplyPreviewBar(
                                excerpt: replyTarget.excerpt,
                                onCancel: () {
                                  ref
                                      .read(chatReplyTargetProvider.notifier)
                                      .clear();
                                  _inputFocus.requestFocus();
                                },
                              ),
                            ),
                    ),
                    if (tray.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: SanctuarySpacing.xs,
                        ),
                        child: AttachmentTrayView(
                          items: tray,
                          onRemove: (item) => unawaited(
                            ref
                                .read(attachmentTrayProvider.notifier)
                                .remove(item.id),
                          ),
                        ),
                      ),
                    if (voice.recording)
                      VoiceRecorderBar(
                        elapsedMs: voice.elapsedMs,
                        levels: voice.levels,
                        warned: voice.warned,
                        onCancel: () => unawaited(_voice.cancel()),
                        onFinish: () => unawaited(_finishVoice()),
                      )
                    else if (voice.inReview && voice.draft != null)
                      VoiceReviewBar(
                        draft: voice.draft!,
                        notice: voice.notice,
                        canSend: !busy,
                        onDelete: () => unawaited(_voice.discard()),
                        onSend: _sendVoice,
                      )
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _input,
                              focusNode: _inputFocus,
                              minLines: 1,
                              maxLines: 4,
                              maxLength: maxMessageLength,
                              maxLengthEnforcement:
                                  MaxLengthEnforcement.enforced,
                              buildCounter:
                                  (
                                    _, {
                                    required currentLength,
                                    required isFocused,
                                    required maxLength,
                                  }) => currentLength >= maxMessageLength - 500
                                  ? Text('$currentLength/$maxMessageLength')
                                  : null,
                              // F-APP-19: Enter menambah baris baru; pesan hanya
                              // terkirim lewat tombol Kirim. Composer tumbuh sampai
                              // [maxLines] lalu isinya bergulir.
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              decoration: InputDecoration(
                                hintText: busy
                                    ? 'Menunggu balasan…'
                                    : 'Tulis pesan…',
                                labelText: 'Pesan',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    SanctuaryRadius.composer,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    SanctuaryRadius.composer,
                                  ),
                                  borderSide: BorderSide(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outline,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    SanctuaryRadius.composer,
                                  ),
                                  borderSide: BorderSide(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    width: 2,
                                  ),
                                ),
                                // W4: lampiran + kamera DI DALAM kolom, kanan.
                                suffixIcon: attachEnabled
                                    ? _FieldActions(
                                        showCamera: _input.text.isEmpty,
                                        onAttach: _openAttachSheet,
                                        onCamera: () =>
                                            unawaited(_openCamera()),
                                      )
                                    : null,
                                suffixIconConstraints: const BoxConstraints(
                                  minHeight: AppSizes.minTouchTarget,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: SanctuarySpacing.lg,
                                  vertical: SanctuarySpacing.sm,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: SanctuarySpacing.xs),
                          _ComposerButton(
                            showMic:
                                voiceEnabled &&
                                tray.isEmpty &&
                                _input.text.isEmpty &&
                                !_keyboardVisible,
                            busy: busy,
                            canSend:
                                !busy &&
                                (_input.text.trim().isNotEmpty ||
                                    tray.isNotEmpty),
                            onMic: () => unawaited(_startVoice()),
                            onSend: _send,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// W4: ikon lampiran (selalu) dan kamera (hanya saat kolom kosong) di dalam
/// kolom, sisi kanan. Area sentuh 48 dp. Pergantian 180 ms; "Kurangi efek"
/// tanpa animasi.
class _FieldActions extends StatelessWidget {
  const _FieldActions({
    required this.showCamera,
    required this.onAttach,
    required this.onCamera,
  });

  final bool showCamera;
  final VoidCallback onAttach;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final duration = SanctuaryMotion.resolve(context, SanctuaryMotion.micro);
    Widget camera() => IconButton(
      key: const ValueKey('composer-camera'),
      tooltip: AttachCopy.openCamera,
      constraints: const BoxConstraints(
        minWidth: AppSizes.minTouchTarget,
        minHeight: AppSizes.minTouchTarget,
      ),
      onPressed: onCamera,
      icon: const HyeraIcon(HyeraIcons.camera),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const ValueKey('composer-attach'),
          tooltip: AttachCopy.attachFile,
          constraints: const BoxConstraints(
            minWidth: AppSizes.minTouchTarget,
            minHeight: AppSizes.minTouchTarget,
          ),
          onPressed: onAttach,
          icon: const HyeraIcon(HyeraIcons.attach),
        ),
        if (duration == Duration.zero) ...[
          if (showCamera) camera(),
        ] else
          AnimatedSize(
            duration: duration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.centerRight,
            child: AnimatedSwitcher(
              duration: duration,
              child: showCamera
                  ? camera()
                  : const SizedBox.shrink(key: ValueKey('no-camera')),
            ),
          ),
      ],
    );
  }
}

/// W4: satu tombol bulat di luar kolom. Mic saat kolom kosong dan tidak
/// difokus; Kirim bila kolom difokus atau ada isi (nonaktif sampai ada
/// teks/lampiran). Ikon bertukar 180 ms (reduced motion: langsung).
class _ComposerButton extends StatelessWidget {
  const _ComposerButton({
    required this.showMic,
    required this.busy,
    required this.canSend,
    required this.onMic,
    required this.onSend,
  });

  final bool showMic;
  final bool busy;
  final bool canSend;
  final VoidCallback onMic;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final duration = SanctuaryMotion.resolve(context, SanctuaryMotion.micro);
    return IconButton.filled(
      key: ValueKey(showMic ? 'composer-mic' : 'composer-send'),
      tooltip: showMic ? VoiceCopy.record : 'Kirim',
      constraints: const BoxConstraints(
        minWidth: AppSizes.minTouchTarget,
        minHeight: AppSizes.minTouchTarget,
      ),
      onPressed: showMic ? (busy ? null : onMic) : (canSend ? onSend : null),
      icon: AnimatedSwitcher(
        duration: duration,
        child: HyeraIcon(
          showMic ? HyeraIcons.mic : HyeraIcons.send,
          key: ValueKey(showMic),
        ),
      ),
    );
  }
}

class _OlderLoading extends StatelessWidget {
  const _OlderLoading();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Memuat riwayat lama',
    child: const Padding(
      padding: EdgeInsets.only(bottom: SanctuarySpacing.md),
      child: Center(
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    ),
  );
}

class _HistoryBanner extends StatelessWidget {
  const _HistoryBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MaterialBanner(
      backgroundColor: scheme.errorContainer,
      content: Text(
        'Riwayat belum bisa dimuat. $message',
        style: TextStyle(color: scheme.onErrorContainer),
      ),
      actions: [TextButton(onPressed: onRetry, child: const Text('Coba lagi'))],
    );
  }
}

/// Judul Chat: avatar persona + nama; penanda mode demo hanya di mock.
class _ChatTitle extends StatelessWidget {
  const _ChatTitle({required this.demo, required this.name});

  final bool demo;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const HyeraPersona.chatAvatar(),
        const SizedBox(width: SanctuarySpacing.sm),
        Flexible(
          child: Text(
            demo ? '$name (demo)' : name,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _EntryTile extends ConsumerWidget {
  const _EntryTile({
    super.key,
    required this.entry,
    this.dayTime,
    required this.onRewrite,
    required this.onOwnSend,
    required this.onReply,
    required this.onComposerBusy,
    this.quoteExcerpt,
    this.onQuoteTap,
    this.assistantKey,
    this.highlightGen,
  });

  final ChatEntry entry;

  /// W2: waktu entri ini bila ia entri pertama di harinya (pemisah tampil).
  final DateTime? dayTime;

  /// D6: "Balas" pada jawaban HYERA entri ini.
  final VoidCallback onReply;

  /// D6: cuplikan pesan HYERA yang dibalas entri ini (`null` = belum dimuat,
  /// tampil generik). Hanya dipakai bila `replyToMessageId` ada.
  final String? quoteExcerpt;
  final VoidCallback? onQuoteTap;

  /// Kunci jawaban HYERA saat dituju kutipan.
  final GlobalKey? assistantKey;

  /// Generasi sorot bila jawaban HYERA entri ini sedang disorot.
  final int? highlightGen;

  /// Kirim ulang / jawaban Ya-Batal adalah kiriman pengguna (D4).
  final VoidCallback onOwnSend;

  /// Kotak tulis atau baki sudah berisi (menahan "Kembalikan ke kotak tulis").
  final bool Function() onComposerBusy;

  /// "Tulis ulang" (R2): hanya mengisi kotak tulis, tidak mengirim.
  final Future<bool> Function(String text) onRewrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final controller = ref.read(chatControllerProvider.notifier);
    final busy = ref.watch(chatBusyProvider);
    final now = ref.watch(chatClockProvider);
    // D7: status "+N" per pesan, bertahan selama App berjalan.
    final sourceKey = entry.assistantMessageId ?? entry.clientMessageId;
    final sourcesExpanded = ref.watch(
      expandedSourcesProvider.select((ids) => ids.contains(sourceKey)),
    );
    final hasCard =
        entry.confirmation != null && entry.assistantMessageId != null;
    final status = entry.displayStatus;
    final failedBubble =
        status == MessageDisplayStatus.sendFailed ||
        status == MessageDisplayStatus.processFailed;
    return Padding(
      padding: const EdgeInsets.only(bottom: SanctuarySpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (dayTime != null) DayDivider(label: dayLabel(dayTime!, now())),
          if (entry.text.isNotEmpty || entry.hasAttachments) ...[
            Align(
              alignment: Alignment.centerRight,
              // D3: pesan yang masih `sending` tidak membuka menu.
              child: MessageActions(
                text: entry.text,
                enabled:
                    entry.status != ChatEntryStatus.sending &&
                    entry.text.isNotEmpty,
                child: UserBubble(
                  text: entry.text,
                  failed: failedBubble,
                  // W1: pesan yang masih `sending` tanpa jam.
                  time: entry.status == ChatEntryStatus.sending
                      ? null
                      : entry.createdAt,
                  status: status,
                  attachments: entry.hasAttachments
                      ? BubbleAttachments(
                          attachments: entry.attachments,
                          progress: entry.upload,
                        )
                      : null,
                  quote: entry.replyToMessageId == null
                      ? null
                      : QuotedReply(excerpt: quoteExcerpt, onTap: onQuoteTap),
                  semanticsActions:
                      entry.status == ChatEntryStatus.sending ||
                          entry.text.isEmpty
                      ? null
                      : copySemanticsAction(context, entry.text),
                ),
              ),
            ),
            // Label hilang setelah jawaban datang (R1): fade 180 ms,
            // langsung bila reduced motion.
            AnimatedSwitcher(
              duration: SanctuaryMotion.resolve(context, SanctuaryMotion.micro),
              child: status == null || !statusNeedsLine(status)
                  ? const SizedBox.shrink()
                  : Padding(
                      key: ValueKey(status),
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: MessageStatusLine(status: status),
                      ),
                    ),
            ),
            if (entry.canCancelUpload)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => unawaited(
                      controller.cancelUpload(entry.clientMessageId),
                    ),
                    icon: const HyeraIcon(HyeraIcons.stop),
                    label: const Text(AttachCopy.uploadCancel),
                  ),
                ),
              ),
            if (status == MessageDisplayStatus.sendFailed)
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.xs,
                  left: SanctuarySpacing.xxl,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FailedMessageActions(
                    entry: entry,
                    busy: busy,
                    now: now,
                    onResend: () {
                      onOwnSend();
                      unawaited(controller.resend(entry.clientMessageId));
                    },
                    onSendWithoutQuote: () {
                      onOwnSend();
                      unawaited(
                        controller.sendWithoutQuote(entry.clientMessageId),
                      );
                    },
                  ),
                ),
              ),
          ],
          if (status == MessageDisplayStatus.sendFailed &&
              entry.hasAttachments &&
              !entry.canResend)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(
                      AppSizes.minTouchTarget,
                      AppSizes.minTouchTarget,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    // Satu isi di kotak tulis pada satu waktu.
                    if (onComposerBusy()) {
                      ScaffoldMessenger.maybeOf(context)
                        ?..hideCurrentSnackBar()
                        ..showSnackBar(chatSnackBar(AttachCopy.returnBlocked));
                      return;
                    }
                    unawaited(
                      controller.returnToComposer(entry.clientMessageId),
                    );
                  },
                  icon: const HyeraIcon(HyeraIcons.edit),
                  label: const Text(AttachCopy.uploadReturn),
                ),
              ),
            ),
          if (entry.canCancel || entry.cancelRequested && entry.isActive)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (entry.canCancel)
                      TextButton.icon(
                        onPressed: () =>
                            unawaited(controller.cancel(entry.clientMessageId)),
                        icon: const HyeraIcon(HyeraIcons.stop),
                        label: const Text('Hentikan'),
                      ),
                    Text(
                      cancelHonestyText,
                      textAlign: TextAlign.end,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (entry.notice != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Align(
                alignment: Alignment.centerRight,
                // Teks gagal tidak merah di atas gradient: merah hanya ikon.
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HyeraIcon(HyeraIcons.alert, size: 16, color: scheme.error),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        entry.notice!,
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (entry.status == ChatEntryStatus.done && entry.replyText != null)
            Padding(
              padding: const EdgeInsets.only(top: SanctuarySpacing.sm),
              child: Align(
                key: assistantKey,
                alignment: Alignment.centerLeft,
                child: _Highlight(
                  generation: highlightGen,
                  child: SwipeToReply(
                    onReply: entry.canReply ? onReply : null,
                    child: MessageActions(
                      text: entry.replyText!,
                      onReply: entry.canReply ? onReply : null,
                      child: AssistantMessage(
                        text: entry.replyText!,
                        time: entry.replyAt,
                        sourceStatus: entry.sourceStatus,
                        partial: entry.partial,
                        sourcesExpanded: sourcesExpanded,
                        onExpandSources: () => ref
                            .read(expandedSourcesProvider.notifier)
                            .expand(sourceKey),
                        semanticsActions: {
                          ...copySemanticsAction(context, entry.replyText!),
                          if (entry.canReply) ...replySemanticsAction(onReply),
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (entry.status == ChatEntryStatus.done && hasCard)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: ConfirmationCard(
                confirmation: entry.confirmation!,
                answer: entry.confirmationAnswer,
                now: now,
                enabled: !busy,
                onAnswer: (a) {
                  onOwnSend();
                  unawaited(
                    controller.answerConfirmation(entry.clientMessageId, a),
                  );
                },
              ),
            ),
          if (status == MessageDisplayStatus.processFailed)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: MessageProblemCard(
                  kind: MessageProblemKind.processFailed,
                  message: entry.errorMessage,
                  correlationId: entry.correlationId,
                  onAction: () async {
                    // D2-B: lampiran tidak ikut; hanya teks yang disalin.
                    if (entry.hasAttachments) {
                      if (entry.text.isNotEmpty) await onRewrite(entry.text);
                      if (context.mounted) {
                        ScaffoldMessenger.maybeOf(context)
                          ?..hideCurrentSnackBar()
                          ..showSnackBar(
                            chatSnackBar(AttachCopy.rewriteNoAttachment),
                          );
                      }
                      return false;
                    }
                    return onRewrite(entry.text);
                  },
                ),
              ),
            ),
          if (status == MessageDisplayStatus.uncertain)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Align(
                alignment: Alignment.centerLeft,
                child: MessageProblemCard(
                  kind: MessageProblemKind.uncertain,
                  correlationId: entry.correlationId,
                  onAction: () {
                    unawaited(controller.loadHistory());
                    return false;
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sorot lembut pesan asli saat kutipan diketuk (D6): latar
/// `surfaceElevated` memudar dalam 1 dtk. Reduced motion: tanpa sorot.
class _Highlight extends StatelessWidget {
  const _Highlight({required this.generation, required this.child});

  final int? generation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gen = generation;
    if (gen == null || MediaQuery.disableAnimationsOf(context)) return child;
    final color = Theme.of(context).colorScheme.surfaceContainerHigh;
    return TweenAnimationBuilder<double>(
      key: ValueKey(gen),
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(seconds: 1),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, t, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: t),
          borderRadius: BorderRadius.circular(SanctuaryRadius.medium),
        ),
        child: child,
      ),
    );
  }
}

/// Tempat `ReplyPreviewBar`: tumbuh/mengecil 180 ms; reduced motion langsung.
class _ReplyBarSlot extends StatelessWidget {
  const _ReplyBarSlot({required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final content = child ?? const SizedBox(width: double.infinity);
    final duration = SanctuaryMotion.resolve(context, SanctuaryMotion.micro);
    if (duration == Duration.zero) return content;
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: content,
    );
  }
}
