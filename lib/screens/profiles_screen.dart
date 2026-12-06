import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/profile.dart';
import '../services/profile_codec.dart';
import '../services/profile_file_service.dart';
import '../state/app_scope.dart';
import '../theme/silver_theme.dart';
import '../widgets/band_curve_preview.dart';
import '../widgets/silver_chrome.dart';
import 'profile_detail_screen.dart';

/// Profiller ekranı (SPEC §3, K2, K6).
class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key});

  void _apply(BuildContext context, Profile p) {
    AppScope.read(context).applyProfile(p.id);
    AppScope.tabs(context).value = AppScope.tabEqualizer;
  }

  void _edit(BuildContext context, Profile p) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProfileDetailScreen.existing(profileId: p.id),
    ));
  }

  Future<void> _import(BuildContext context) async {
    final imported = await showDialog<Profile>(
      context: context,
      builder: (_) => const _ImportDialog(),
    );
    if (imported == null || !context.mounted) return;
    final added = AppScope.read(context).importProfile(imported);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${added.name}" profili eklendi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final activeId = c.appState.activeProfileId;
    final theme = Theme.of(context);

    Widget tile(Profile p) {
      final isSelected = p.id == activeId;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SilverCard(
          key: Key('profile_${p.id}'),
          borderRadius: 14,
          highlighted: isSelected,
          glow: isSelected,
          subtle: !isSelected,
          onTap: () => _apply(context, p),
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          child: Row(
            children: [
              BandCurvePreview(bands: p.bands, active: isSelected),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isSelected) ...[
                          const SilverLedDot(active: true, size: 6),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            p.name,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: isSelected
                                  ? SilverTheme.platinum
                                  : SilverTheme.silverBright,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Bas %${p.bassBoost} · Sanal %${p.virtualizer}',
                      style: SilverTheme.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: SilverTheme.steel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('edit_${p.id}'),
                tooltip: 'Düzenle',
                icon: Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: isSelected ? SilverTheme.platinum : SilverTheme.silver,
                ),
                onPressed: () => _edit(context, p),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Profiller'),
        actions: [
          SilverShimmerButton.outlined(
            buttonKey: const Key('importButton'),
            height: 36,
            borderRadius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            icon: Icons.download,
            label: 'İçe Aktar',
            onPressed: () => _import(context),
          ),
          const SizedBox(width: 12),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: SilverHairline(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          const SilverSectionHeader(title: 'Hazır Profiller'),
          for (final p in c.presetProfiles) tile(p),
          const SilverSectionHeader(title: 'Özel Profillerim'),
          if (c.customProfiles.isEmpty)
            SilverCard(
              subtle: true,
              borderRadius: 14,
              padding: const EdgeInsets.all(14),
              child: Text(
                'Henüz özel profil yok. Ana ekranda "Kaydet" ile '
                'oluşturabilir veya "İçe Aktar" ile ekleyebilirsiniz.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: SilverTheme.steel),
              ),
            ),
          for (final p in c.customProfiles) tile(p),
        ],
      ),
    );
  }
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog();

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      setState(() {
        _text.text = data!.text!;
        _error = null;
      });
    }
  }

  Future<void> _pickFile() async {
    try {
      final profile = await ProfileFileService.pickProfile();
      if (profile == null || !mounted) return;
      Navigator.of(context).pop(profile);
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'Dosya okunamadı. Geçerli bir profil dosyası seçin.');
      }
    }
  }

  void _submit() {
    try {
      final profile = ProfileCodec.decode(_text.text);
      Navigator.of(context).pop(profile);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Profil İçe Aktar'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('importField'),
            controller: _text,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              hintText: 'Profil kodunu yapıştırın (EQP1:...) veya dosya seçin',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.content_paste, size: 18),
                  label: const Text('Panodan Yapıştır'),
                  onPressed: _paste,
                ),
                TextButton.icon(
                  key: const Key('pickProfileFile'),
                  icon: const Icon(Icons.folder_open, size: 18),
                  label: const Text('Dosya Seç'),
                  onPressed: _pickFile,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        SilverShimmerButton.filled(
          buttonKey: const Key('importConfirm'),
          height: 40,
          borderRadius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          onPressed: _submit,
          label: 'İçe Aktar',
        ),
      ],
    );
  }
}
