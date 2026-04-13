import 'package:flutter/material.dart';
import '../../../models/utilisateur.dart';


class ApplyCvSection extends StatelessWidget {
  final bool hasDefault;
  final ProfileDocument? defaultDoc;

  final bool useDefault;
  final ProfileDocument? pickedDoc;

  final VoidCallback? onSelectDefault;
  final VoidCallback onSelectUpload;
  final VoidCallback onPickUpload;

  final VoidCallback? onOpenDefault;
  final VoidCallback? onOpenPicked;

  const ApplyCvSection({
    super.key,
    required this.hasDefault,
    required this.defaultDoc,
    required this.useDefault,
    required this.pickedDoc,
    required this.onSelectDefault,
    required this.onSelectUpload,
    required this.onPickUpload,
    required this.onOpenDefault,
    required this.onOpenPicked,
  });

  static const _card = Color(0xFF101F2A);
  static const _muted = Color(0xFF7D8A97);
  static const _accent = Color(0xFF1FB6FF);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _choiceTile(
          title: 'Utiliser mon CV par défaut',
          subtitle: hasDefault
              ? (defaultDoc?.name ?? '')
              : 'Aucun CV disponible',
          selected: useDefault,
          enabled: hasDefault,
          leading: Icons.description_outlined,
          onTap: hasDefault ? onSelectDefault : null,
          onOpen: hasDefault ? onOpenDefault : null,
          trailing: null,
        ),
        const SizedBox(height: 10),
        _choiceTile(
          title: 'Télécharger un nouveau CV',
          subtitle: pickedDoc?.name ?? 'Choisir un fichier',
          selected: !useDefault,
          enabled: true,
          leading: Icons.upload_file,
          onTap: onSelectUpload,
          onOpen: pickedDoc == null ? null : onOpenPicked,
          trailing: TextButton(
            onPressed: onPickUpload,
            child: const Text(
              'Choisir',
              style: TextStyle(
                color: _accent,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _choiceTile({
    required String title,
    required String subtitle,
    required bool selected,
    required bool enabled,
    required IconData leading,
    required VoidCallback? onTap,
    required VoidCallback? onOpen,
    required Widget? trailing,
  }) {
    final borderColor = selected ? _accent : Colors.white12;
    final bg = enabled ? _card : Colors.white10;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(
              leading,
              color: enabled ? Colors.white70 : Colors.white30,
            ),
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: enabled ? Colors.white : Colors.white38,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: enabled ? _muted : Colors.white30,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            if (onOpen != null) ...[
              IconButton(
                onPressed: onOpen,
                icon: const Icon(Icons.visibility, color: Colors.white70),
                tooltip: 'Ouvrir',
              ),
            ],

            if (trailing != null) trailing,

            const SizedBox(width: 6),

            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? _accent : Colors.white30,
            ),
          ],
        ),
      ),
    );
  }
}
