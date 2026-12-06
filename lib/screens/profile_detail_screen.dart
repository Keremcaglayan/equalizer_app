import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/profile.dart';
import '../services/profile_codec.dart';
import '../services/profile_file_service.dart';
import '../state/app_scope.dart';
import '../theme/silver_theme.dart';
import '../widgets/band_curve_preview.dart';
import '../widgets/band_slider.dart';
import '../widgets/silver_chrome.dart';
import 'equalizer_screen.dart';

/// Profil Detay / Düzenleme ekranı – veri alan ekran (SPEC §3).
///
/// İki şekilde açılır:
/// * [ProfileDetailScreen.draft]: Ana ekrandaki "Kaydet" ile, mevcut
///   10 bant verisiyle (yeni profil oluşturma – Senaryo 2).
/// * [ProfileDetailScreen.existing]: Profiller ekranındaki düzenle ikonuyla,
///   `profileId` verisiyle (Senaryo 4, 5, K6).
class ProfileDetailScreen extends StatefulWidget {
  const ProfileDetailScreen.draft({super.key, required Profile settings})
      : draftSettings = settings,
        profileId = null;

  const ProfileDetailScreen.existing({super.key, required String this.profileId})
      : draftSettings = null;

  final Profile? draftSettings;
  final String? profileId;

  bool get isDraft => draftSettings != null;

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  late final TextEditingController _name;
  final _formKey = GlobalKey<FormState>();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    if (widget.isDraft) {
      final c = AppScope.read(context);
      _name.text = 'Profilim ${c.customProfiles.length + 1}';
    } else {
      _name.text =
          AppScope.read(context).profileById(widget.profileId)?.name ?? '';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _goTo(int tab) {
    AppScope.tabs(context).value = tab;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  String? _validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Profil adı boş olamaz.';
    final c = AppScope.read(context);
    final taken = c.allProfiles.any(
      (p) =>
          p.id != widget.profileId && p.name.toLowerCase() == v.toLowerCase(),
    );
    if (taken) return 'Bu adda bir profil zaten var.';
    return null;
  }

  void _save(Profile profile) {
    if (!_formKey.currentState!.validate()) return;
    final c = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    if (widget.isDraft) {
      c.createProfile(_name.text, profile);
      messenger.showSnackBar(
        SnackBar(content: Text('"${_name.text.trim()}" kaydedildi.')),
      );
    } else {
      c.renameProfile(profile.id, _name.text);
      messenger.showSnackBar(
        const SnackBar(content: Text('Profil güncellendi.')),
      );
    }
    _goTo(AppScope.tabProfiles);
  }

  Future<void> _delete(Profile profile) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Profili sil'),
        content: Text('"${profile.name}" kalıcı olarak silinsin mi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          SilverShimmerButton.outlined(
            buttonKey: const Key('confirmDelete'),
            danger: true,
            height: 40,
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            onPressed: () => Navigator.pop(ctx, true),
            label: 'Sil',
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    AppScope.read(context).deleteProfile(profile.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${profile.name}" silindi.')),
    );
    _goTo(AppScope.tabProfiles);
  }

  Future<void> _shareFile(Profile profile) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ProfileFileService.shareProfile(profile);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Dosya paylaşımı başlatılamadı.')),
      );
    }
  }

  void _export(Profile profile) {
    final namedProfile = profile.copyWith(name: _name.text.trim());
    final code = ProfileCodec.encode(namedProfile);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Profili Dışa Aktar'),
        actionsOverflowButtonSpacing: 8,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bu kodu kopyalayabilir veya profili .json dosyası '
              'olarak paylaşabilirsiniz.',
              style: Theme.of(ctx)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: SilverTheme.silver),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SilverTheme.railTrough,
                border: Border.all(
                  color: SilverTheme.silver.withValues(alpha: 0.4),
                  width: 0.9,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(maxHeight: 160),
              child: SingleChildScrollView(
                child: SelectableText(
                  code,
                  key: const Key('exportCode'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: SilverTheme.silverBright,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
          SilverShimmerButton.outlined(
            buttonKey: const Key('shareFileButton'),
            height: 40,
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            icon: Icons.share,
            label: 'Dosya Paylaş',
            onPressed: () {
              Navigator.pop(ctx);
              _shareFile(namedProfile);
            },
          ),
          SilverShimmerButton.filled(
            buttonKey: const Key('copyCode'),
            height: 40,
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            icon: Icons.copy,
            label: 'Kopyala',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Kod panoya kopyalandı.')),
              );
            },
          ),
        ],
      ),
    );
  }

  void _applyNow(Profile profile) {
    AppScope.read(context).applyProfile(profile.id);
    _goTo(AppScope.tabEqualizer);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final Profile? profile =
        widget.isDraft ? widget.draftSettings : c.profileById(widget.profileId);

    if (profile == null) {
      return ObsidianBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(),
          body: const Center(child: Text('Profil bulunamadı.')),
        ),
      );
    }

    // Taslak (yeni profil) her zaman düzenlenebilir; ayarlar hazır bir
    // profilden gelmiş olsa bile.
    final readOnly = !widget.isDraft && profile.isPreset;
    final theme = Theme.of(context);

    return ObsidianBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(widget.isDraft ? 'Yeni Profil' : 'Profil Detayı'),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: SilverHairline(),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                key: const Key('profileNameField'),
                controller: _name,
                readOnly: readOnly,
                validator: readOnly ? null : _validateName,
                style: const TextStyle(color: SilverTheme.platinum),
                decoration: InputDecoration(
                  labelText: 'Profil adı',
                  helperText: readOnly
                      ? 'Hazır profillerin adı değiştirilemez ve silinemez.'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              SilverCard(
                highlighted: true,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '10 BANT ÖZETİ',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: SilverTheme.silver,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        BandCurvePreview(
                          bands: profile.bands,
                          width: 108,
                          height: 40,
                          active: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _BandTable(bands: profile.bands),
                    const SilverHairline(
                      margin: EdgeInsets.symmetric(vertical: 14),
                    ),
                    _InfoRow('Bas Güçlendirme', '%${profile.bassBoost}'),
                    _InfoRow('Sanallaştırıcı', '%${profile.virtualizer}'),
                    _InfoRow('Preamp', EqualizerScreen.dbText(profile.preamp)),
                    _InfoRow(
                      'Kanal Dengesi',
                      EqualizerScreen.balanceText(profile.balance),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (!readOnly)
                SilverShimmerButton.filled(
                  buttonKey: const Key('saveProfile'),
                  expand: true,
                  icon: Icons.save,
                  label: widget.isDraft
                      ? 'Profili Kaydet'
                      : 'Değişiklikleri Kaydet',
                  onPressed: () => _save(profile),
                ),
              if (!widget.isDraft) ...[
                const SizedBox(height: 10),
                SilverShimmerButton.filled(
                  buttonKey: const Key('applyNow'),
                  expand: true,
                  tonal: !readOnly,
                  icon: Icons.play_arrow,
                  label: 'Şimdi Uygula',
                  onPressed: () => _applyNow(profile),
                ),
                const SizedBox(height: 10),
                SilverShimmerButton.outlined(
                  buttonKey: const Key('exportButton'),
                  expand: true,
                  icon: Icons.upload,
                  label: 'Dışa Aktar',
                  onPressed: () => _export(profile),
                ),
                if (!readOnly) ...[
                  const SizedBox(height: 10),
                  SilverShimmerButton.outlined(
                    buttonKey: const Key('deleteButton'),
                    expand: true,
                    danger: true,
                    icon: Icons.delete_outline,
                    label: 'Sil',
                    onPressed: () => _delete(profile),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BandTable extends StatelessWidget {
  const _BandTable({required this.bands});

  final List<double> bands;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < Profile.bandCount; i++)
          SilverPill(
            active: bands[i].abs() > 0.05,
            label:
                '${BandSlider.formatFrequency(Profile.bandFrequencies[i])}: '
                '${bands[i] > 0 ? '+' : ''}${bands[i].toStringAsFixed(0)} dB',
          ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: SilverTheme.silver),
            ),
          ),
          Text(
            value,
            style: SilverTheme.tabular(
              theme.textTheme.titleSmall?.copyWith(
                color: SilverTheme.platinum,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
