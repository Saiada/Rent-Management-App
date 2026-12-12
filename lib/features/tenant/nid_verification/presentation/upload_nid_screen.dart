import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// UPDATED SECTION (NID Validation & Dark Mode)
import '../../../../core/constants/validators.dart';
import '../../../../core/models/auth_models.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/responsive.dart';
import '../../../auth/providers/auth_providers.dart';

class UploadNidScreen extends ConsumerStatefulWidget {
  const UploadNidScreen({super.key});

  @override
  ConsumerState<UploadNidScreen> createState() => _UploadNidScreenState();
}

class _UploadNidScreenState extends ConsumerState<UploadNidScreen> {
  final _nidCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _fatherCtrl = TextEditingController();

  bool _scanningFront = false;
  bool _scanningBack = false;
  bool _saving = false;
  String? _frontImagePath;
  String? _backImagePath;
  DateTime? _dob;

  bool get _detailsReady => _frontImagePath != null;

  @override
  void dispose() {
    _nidCtrl.dispose();
    _nameCtrl.dispose();
    _fatherCtrl.dispose();
    super.dispose();
  }

  // TODO(Phase 4 - Member 4): Wire Google ML Kit OCR + private Firestore Blob upload here
  Future<void> _simulateFrontScan() async {
    setState(() => _scanningFront = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() {
      _scanningFront = false;
      _frontImagePath = 'nid_front_local.jpg';
      _nidCtrl.text = '19922695847000182';
      _nameCtrl.text = 'KAMRUL HASSAN';
      _fatherCtrl.text = 'Late Mahbubul Hassan';
      _dob = DateTime(1992, 10, 14);
    });
  }

  // TODO(Phase 4 - Member 4): Capture back side via camera/gallery + upload Blob here
  Future<void> _scanBackSide() async {
    setState(() => _scanningBack = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() {
      _scanningBack = false;
      _backImagePath = 'nid_back_local.jpg';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Back side linked to your profile.')),
    );
  }

  // UPDATED SECTION (NID Validation & Dark Mode)
  Future<void> _save() async {
    if (!_detailsReady) return;
    final nidError = validateBdNid(_nidCtrl.text.trim());
    if (nidError != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(nidError)));
      return;
    }
    if (_nameCtrl.text.trim().isEmpty ||
        _fatherCtrl.text.trim().isEmpty ||
        _dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complete all 4 fields before saving.')),
      );
      return;
    }
    setState(() => _saving = true);
    final nid = NidInfo(
      nidNumber: _nidCtrl.text.trim(),
      fullName: _nameCtrl.text.trim(),
      fatherName: _fatherCtrl.text.trim(),
      dateOfBirth: _dob,
      frontImagePath: _frontImagePath!,
      backImagePath: _backImagePath ?? '',
    );
    final error = await ref.read(authStateProvider.notifier).saveNid(nid);
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    // UPDATED SECTION (NID Validation & Dark Mode)
    final theme = Theme.of(context);
    final surfaceColor = theme.cardTheme.color ?? theme.colorScheme.surface;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: Responsive.isWide(context) ? 560 : double.infinity,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _topBar(),
                  const SizedBox(height: 16),
                  _infoBanner(surfaceColor),
                  const SizedBox(height: 16),
                  _scannerCard(),
                  const SizedBox(height: 12),
                  _captureButtons(surfaceColor),
                  if (_detailsReady) ...[
                    const SizedBox(height: 24),
                    _detailsHeader(),
                    const SizedBox(height: 12),
                    // UPDATED SECTION (Read-only Scanned NID Number)
                    _fieldCard(
                      surfaceColor: surfaceColor,
                      label: 'National ID / Smart Card Number',
                      trailing: const _OcrChip(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _nidCtrl.text,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.lock_outline,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Scanned NID number is locked and cannot be edited manually. Re-scan front side if needed.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _fieldCard(
                      surfaceColor: surfaceColor,
                      label: 'Full Name (as per NID)',
                      child: _valueRow(
                        _nameCtrl.text,
                        Icons.edit_outlined,
                        () => _editField('Full Name', _nameCtrl),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _fieldCard(
                      surfaceColor: surfaceColor,
                      label: "Father's Name",
                      child: _valueRow(
                        _fatherCtrl.text,
                        Icons.edit_outlined,
                        () => _editField("Father's Name", _fatherCtrl),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _fieldCard(
                      surfaceColor: surfaceColor,
                      label: 'Date of Birth',
                      child: InkWell(
                        onTap: _pickDob,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _dob == null
                                    ? '—'
                                    : '${_dob!.day} ${_month(_dob!.month)} ${_dob!.year}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 24),
                    Card(
                      color: surfaceColor,
                      child: const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Capture or upload your NID front side to extract your details automatically.',
                          style: TextStyle(color: AppColors.mutedText),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _saveButton(),
                  const SizedBox(height: 12),
                  _backSideButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            await ref.read(authStateProvider.notifier).signOut();
          },
        ),
        const Expanded(
          child: Text(
            'Upload Nid',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close),
          onPressed: () async {
            await ref.read(authStateProvider.notifier).signOut();
          },
        ),
        const CircleAvatar(
          backgroundColor: AppColors.navy,
          child: Icon(Icons.person_outline, color: Colors.white),
        ),
      ],
    );
  }

  Widget _infoBanner(Color surfaceColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: const Border(left: BorderSide(color: AppColors.navy, width: 4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFEAF1FB),
            child: Icon(Icons.shield_outlined, color: AppColors.navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '100% On-Device OCR Processing',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F6EC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'ENCRYPTED',
                        style: TextStyle(
                          color: Color(0xFF1E9E5A),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Your National ID photo is scanned on your phone and never stored on third-party public clouds.',
                  style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _scannerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const _PulseDot(),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'REAL-TIME SENSOR ACTIVE',
                  style: TextStyle(
                    color: Colors.white70,
                    letterSpacing: 1,
                    fontSize: 12,
                  ),
                ),
              ),
              if (_detailsReady)
                const Icon(
                  Icons.check_circle,
                  color: AppColors.greenAccent,
                  size: 18,
                ),
            ],
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1.6,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Stack(
                children: [
                  const Positioned.fill(child: _CornerFrame()),
                  Center(
                    child: _scanningFront
                        ? const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Reading NID with On-Device OCR...',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Neural parsing: MRZ & Microtext patterns',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                        : Icon(
                            _detailsReady
                                ? Icons.badge_outlined
                                : Icons.document_scanner_outlined,
                            size: 44,
                            color: Colors.white38,
                          ),
                  ),
                  const Positioned(
                    left: 16,
                    bottom: 12,
                    child: Text(
                      'Smart NID Horizontal Frame',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.tune, color: Colors.white70, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Document clarity: 98.4% (Optimal Lighting)',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              Text(
                '1080P RAW',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _captureButtons(Color surfaceColor) {
    return Row(
      children: [
        Expanded(
          child: _whiteButton(
            surfaceColor: surfaceColor,
            icon: Icons.camera_alt_outlined,
            label: 'Retake Photo',
            onTap: _simulateFrontScan,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _whiteButton(
            surfaceColor: surfaceColor,
            icon: Icons.photo_library_outlined,
            label: 'Upload from Gallery',
            onTap: _simulateFrontScan,
          ),
        ),
      ],
    );
  }

  Widget _detailsHeader() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Extracted NID Details',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 4),
              Text(
                'Please review and correct if needed before attaching to lease.',
                style: TextStyle(color: AppColors.mutedText, fontSize: 13),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE3EEFB),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            '4 of 4\nReady',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldCard({
    required Color surfaceColor,
    required String label,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _valueRow(String value, IconData icon, VoidCallback onEdit) {
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onEdit,
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
          ),
          Icon(icon, size: 20, color: primary),
        ],
      ),
    );
  }

  Widget _saveButton() {
    return FilledButton.icon(
      onPressed: (_saving || !_detailsReady) ? null : _save,
      icon: _saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.check_circle),
      label: const Text(
        'Save & Link to Tenant Profile',
        style: TextStyle(fontSize: 16),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.navy,
        disabledBackgroundColor: AppColors.navy.withOpacity(0.4),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  // UPDATED SECTION (NID Validation & Dark Mode)
  Widget _backSideButton() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFFE3EEFB),
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: (_scanningBack || !_detailsReady) ? null : _scanBackSide,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _scanningBack
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.document_scanner_outlined,
                      color: AppColors.navy,
                    ),
              const SizedBox(width: 8),
              const Flexible(
                child: Text(
                  'Scan Back Side',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              if (_backImagePath != null) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.check_circle,
                  color: AppColors.greenAccent,
                  size: 18,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _whiteButton({
    required Color surfaceColor,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fgColor = isDark ? Colors.white : AppColors.navy;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: fgColor, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fgColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editField(String title, TextEditingController ctrl) async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _EditFieldDialog(
        title: title,
        initialValue: ctrl.text,
      ),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => ctrl.text = result);
    }
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(1995),
      firstDate: DateTime(1940),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  static String _month(int m) => const [
        '',
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ][m];
}

// UPDATED SECTION (Read-only Scanned NID Number)
class _EditFieldDialog extends StatefulWidget {
  final String title;
  final String initialValue;

  const _EditFieldDialog({
    required this.title,
    required this.initialValue,
  });

  @override
  State<_EditFieldDialog> createState() => _EditFieldDialogState();
}

class _EditFieldDialogState extends State<_EditFieldDialog> {
  late final TextEditingController _fieldCtrl;

  @override
  void initState() {
    super.initState();
    _fieldCtrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _fieldCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${widget.title}'),
      content: TextField(
        controller: _fieldCtrl,
        autofocus: true,
        decoration: InputDecoration(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: () => Navigator.pop(context, _fieldCtrl.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// UPDATED SECTION (Read-only Scanned NID Number)
class _OcrChip extends StatelessWidget {
  const _OcrChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F6EC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline, color: Color(0xFF1E9E5A), size: 14),
          SizedBox(width: 4),
          Text(
            'OCR Locked (17 digits)',
            style: TextStyle(
              color: Color(0xFF1E9E5A),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatelessWidget {
  const _PulseDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: const BoxDecoration(
        color: AppColors.greenAccent,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _CornerFrame extends StatelessWidget {
  const _CornerFrame();

  @override
  Widget build(BuildContext context) {
    Widget corner({bool top = true, bool left = true}) {
      return Positioned(
        top: top ? 14 : null,
        bottom: top ? null : 14,
        left: left ? 14 : null,
        right: left ? null : 14,
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            border: Border(
              top: top
                  ? const BorderSide(color: Color(0xFF9CC9F5), width: 3)
                  : BorderSide.none,
              bottom: top
                  ? BorderSide.none
                  : const BorderSide(color: Color(0xFF9CC9F5), width: 3),
              left: left
                  ? const BorderSide(color: Color(0xFF9CC9F5), width: 3)
                  : BorderSide.none,
              right: left
                  ? BorderSide.none
                  : const BorderSide(color: Color(0xFF9CC9F5), width: 3),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        corner(),
        corner(top: false),
        corner(left: false),
        corner(top: false, left: false),
      ],
    );
  }
}
