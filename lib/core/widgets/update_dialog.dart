import 'package:flutter/material.dart';

import '../../data/services/apk_download_service.dart';
import '../../data/services/update_checker.dart';
import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';

/// Opens the stylish update dialog. Force-updates lock the user in (barrier
/// tap + back button disabled via [PopScope] + `barrierDismissible: false`).
void showUpdateDialog(BuildContext context, UpdateInfo info) {
  showDialog(
    context: context,
    barrierDismissible: !info.forceUpdate,
    builder: (context) => PopScope(
      canPop: !info.forceUpdate,
      child: _UpdateDialogContent(info: info),
    ),
  );
}

/// Internal states of the Update Now button — idle, streaming APK, errored
/// out (so user can retry), or finished downloading and awaiting the system
/// install prompt.
enum _DownloadState { idle, downloading, error, done }

class _UpdateDialogContent extends StatefulWidget {
  const _UpdateDialogContent({required this.info});
  final UpdateInfo info;

  @override
  State<_UpdateDialogContent> createState() => _UpdateDialogContentState();
}

class _UpdateDialogContentState extends State<_UpdateDialogContent>
    with SingleTickerProviderStateMixin {
  _DownloadState _state = _DownloadState.idle;
  int _progress = 0;
  late final AnimationController _iconAnim;

  @override
  void initState() {
    super.initState();
    _iconAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _iconAnim.dispose();
    super.dispose();
  }

  Future<void> _startDownload() async {
    setState(() {
      _state = _DownloadState.downloading;
      _progress = 0;
    });

    final success = await ApkDownloadService.downloadAndInstall(
      widget.info.updateUrl,
      (progress) {
        if (mounted) setState(() => _progress = progress);
      },
    );

    if (!mounted) return;
    setState(() =>
        _state = success ? _DownloadState.done : _DownloadState.error);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Container(
        // Hard cap so the dialog never grows past 80% of screen height —
        // the changelog card scrolls internally instead of pushing the
        // Update Now button off the bottom.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.15),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: _buildChangelog()),
                    const SizedBox(height: 16),
                    if (_state == _DownloadState.downloading) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _progress > 0 ? _progress / 100 : null,
                          backgroundColor:
                              AppColors.accent.withValues(alpha: 0.1),
                          color: AppColors.accent,
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tr('ডাউনলোড হচ্ছে... $_progress%',
                            'Downloading... $_progress%'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _buildUpdateButton(),
                    if (!widget.info.forceUpdate &&
                        _state != _DownloadState.downloading) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          tr('পরে করব', 'Later'),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryDark,
            AppColors.primary,
            AppColors.accent,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _iconAnim,
            builder: (_, __) => Transform.translate(
              offset: Offset(0, -4 * _iconAnim.value),
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.rocket_launch_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr('নতুন আপডেট পাওয়া গেছে!', 'New update available!'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'v${widget.info.latestVersion}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpdateButton() {
    String label;
    IconData icon;
    Color bgColor;

    switch (_state) {
      case _DownloadState.idle:
        label = tr('এখনই আপডেট করুন', 'Update now');
        icon = Icons.download_rounded;
        bgColor = AppColors.primary;
      case _DownloadState.downloading:
        label = tr('ডাউনলোড হচ্ছে...', 'Downloading...');
        icon = Icons.downloading_rounded;
        bgColor = AppColors.accent;
      case _DownloadState.error:
        label = tr('আবার চেষ্টা করুন', 'Try again');
        icon = Icons.refresh_rounded;
        bgColor = AppColors.error;
      case _DownloadState.done:
        label = tr('ইনস্টল হচ্ছে...', 'Installing...');
        icon = Icons.check_circle_rounded;
        bgColor = AppColors.accent;
    }

    final busy = _state == _DownloadState.downloading ||
        _state == _DownloadState.done;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: busy ? null : _startDownload,
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: bgColor.withValues(alpha: 0.7),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_state == _DownloadState.downloading)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  value: _progress > 0 ? _progress / 100 : null,
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            else
              Icon(icon, size: 20),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChangelog() {
    final items = widget.info.changelog;

    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.new_releases_rounded,
              color: AppColors.accent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tr(
                  'v${widget.info.latestVersion} — নতুন সংস্করণ প্রস্তুত',
                  'v${widget.info.latestVersion} — new version ready',
                ),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 8),
                Text(
                  tr('কী কী নতুন আছে', "What's new"),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
          // Flexible + SingleChildScrollView is the critical bit — the
          // dialog stays fixed height and only this list scrolls when the
          // changelog is long.
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: idx < items.length - 1 ? 8 : 0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
