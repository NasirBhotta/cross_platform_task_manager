import 'package:flutter/material.dart';
import '../../models/attachment.dart';

class AttachmentWidget extends StatelessWidget {
  final Attachment attachment;
  const AttachmentWidget({super.key, required this.attachment});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.attachment),
        const SizedBox(width: 8),
        Expanded(child: Text(attachment.name)),
      ],
    );
  }
}
