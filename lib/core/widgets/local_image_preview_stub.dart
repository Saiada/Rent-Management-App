import 'package:flutter/material.dart';

class LocalImagePreview extends StatelessWidget {
  final String path;
  final String label;

  const LocalImagePreview({
    super.key,
    required this.path,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return _FallbackNidTile(label: label, path: path);
  }
}

class _FallbackNidTile extends StatelessWidget {
  final String label;
  final String path;
  const _FallbackNidTile({required this.label, required this.path});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.badge_outlined, size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
