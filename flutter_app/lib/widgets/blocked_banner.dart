import 'package:flutter/material.dart';

class BlockedBanner extends StatelessWidget {
  final String blockingTaskTitle;

  const BlockedBanner({
    super.key,
    required this.blockingTaskTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.amber.withOpacity(0.2),
        border: Border.all(color: Colors.amber),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.block, color: Colors.amber, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Blocked by: $blockingTaskTitle',
              style: const TextStyle(color: Colors.amber, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
