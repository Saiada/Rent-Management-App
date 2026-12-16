import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/application_model.dart';
import '../theme/colors.dart';

// NEW UPDATE (Final Sync - Dual Communication Read/Write Modal Sheet)
class LeaseCommunicationSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final String currentUserRole; // 'tenant' or 'owner'
  final String currentUserName;
  final List<LeaseNegotiationMessage> initialMessages;
  final bool canWrite;
  final bool initialSharePhone;
  final String sharePhoneLabel;
  final int? initialProposedRent;
  final Future<void> Function({
    required String message,
    int? proposedRent,
    required bool sharePhone,
  }) onSend;

  const LeaseCommunicationSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.currentUserRole,
    required this.currentUserName,
    required this.initialMessages,
    required this.canWrite,
    required this.initialSharePhone,
    required this.sharePhoneLabel,
    this.initialProposedRent,
    required this.onSend,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String currentUserRole,
    required String currentUserName,
    required List<LeaseNegotiationMessage> initialMessages,
    required bool canWrite,
    required bool initialSharePhone,
    required String sharePhoneLabel,
    int? initialProposedRent,
    required Future<void> Function({
      required String message,
      int? proposedRent,
      required bool sharePhone,
    }) onSend,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => LeaseCommunicationSheet(
          title: title,
          subtitle: subtitle,
          currentUserRole: currentUserRole,
          currentUserName: currentUserName,
          initialMessages: initialMessages,
          canWrite: canWrite,
          initialSharePhone: initialSharePhone,
          sharePhoneLabel: sharePhoneLabel,
          initialProposedRent: initialProposedRent,
          onSend: onSend,
        ),
      );

  @override
  State<LeaseCommunicationSheet> createState() =>
      _LeaseCommunicationSheetState();
}

class _LeaseCommunicationSheetState extends State<LeaseCommunicationSheet> {
  final _msgCtrl = TextEditingController();
  final _rentCtrl = TextEditingController();
  late List<LeaseNegotiationMessage> _messages;
  late bool _sharePhone;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _messages = List<LeaseNegotiationMessage>.from(widget.initialMessages);
    _sharePhone = widget.initialSharePhone;
    if (widget.initialProposedRent != null && widget.initialProposedRent! > 0) {
      _rentCtrl.text = '${widget.initialProposedRent}';
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _rentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final msgText = _msgCtrl.text.trim();
    if (msgText.isEmpty) {
      setState(() => _error = 'Please enter a message to send.');
      return;
    }
    final rent = int.tryParse(_rentCtrl.text.trim());
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSend(
        message: msgText,
        proposedRent: (rent != null && rent > 0) ? rent : null,
        sharePhone: _sharePhone,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          LeaseNegotiationMessage(
            senderRole: widget.currentUserRole,
            senderName: widget.currentUserName,
            message: msgText,
            proposedRent: (rent != null && rent > 0) ? rent : null,
            timestampLabel: 'Just now',
          ),
        );
        _msgCtrl.clear();
        _sending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'Could not send message: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final taka = NumberFormat('#,##0');

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: _messages.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded,
                              size: 38, color: scheme.onSurfaceVariant),
                          const SizedBox(height: 10),
                          Text(
                            widget.canWrite
                                ? 'No messages yet. Write below to start a direct conversation.'
                                : 'No messages were exchanged on this request.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (context, idx) {
                        final m = _messages[idx];
                        final isMe = m.senderRole == widget.currentUserRole;
                        return Align(
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.78,
                            ),
                            decoration: BoxDecoration(
                              color: isMe
                                  ? AppColors.navy
                                  : AppColors.lightBlue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${isMe ? 'You' : m.senderName} • ${m.timestampLabel}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isMe
                                        ? Colors.white70
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  m.message,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: isMe ? Colors.white : scheme.onSurface,
                                  ),
                                ),
                                if (m.proposedRent != null) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: isMe
                                          ? Colors.white.withValues(alpha: 0.16)
                                          : AppColors.lightBlue
                                              .withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Proposed Rent: ৳${taka.format(m.proposedRent)}/mo',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color:
                                            isMe ? Colors.white : AppColors.navy,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (widget.canWrite) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _msgCtrl,
                      maxLines: 2,
                      minLines: 1,
                      decoration: InputDecoration(
                        labelText: 'Write a message',
                        hintText: 'Discuss move-in, viewing time, or rent terms...',
                        errorText: _error,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _rentCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Propose Rent (optional)',
                              prefixText: '৳ ',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 13),
                          ),
                          onPressed: _sending ? null : _submit,
                          icon: _sending
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: const Text('Send'),
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: _sharePhone,
                      onChanged: (v) => setState(() => _sharePhone = v),
                      title: Text(
                        widget.sharePhoneLabel,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Text(
                  'Read-only archive — negotiation closed for this request.',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
