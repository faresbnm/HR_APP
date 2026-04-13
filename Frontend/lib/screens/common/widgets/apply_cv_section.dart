import 'package:flutter/material.dart';
import '../../../models/utilisateur.dart';

class ApplyCvSection extends StatelessWidget {
  final List<ProfileDocument> profileDocs;
  final ProfileDocument? selectedProfileDoc;

  final bool useProfileDoc;
  final ProfileDocument? pickedUpload;

  final VoidCallback? onSelectProfile;
  final VoidCallback? onSelectUpload;

  final ValueChanged<ProfileDocument>? onChangeProfileDoc;

  final Future<void> Function()? onPickUpload;

  final Future<void> Function()? onOpenProfile;
  final Future<void> Function()? onOpenPicked;

  const ApplyCvSection({
    super.key,
    required this.profileDocs,
    required this.selectedProfileDoc,
    required this.useProfileDoc,
    required this.pickedUpload,
    required this.onSelectProfile,
    required this.onSelectUpload,
    required this.onChangeProfileDoc,
    required this.onPickUpload,
    required this.onOpenProfile,
    required this.onOpenPicked,
  });

  @override
  Widget build(BuildContext context) {
    final hasProfile = profileDocs.isNotEmpty;
    final hasPicked = pickedUpload != null;

    return Column(
      children: [
        if (hasProfile) _profileCard(context),
        if (hasProfile) const SizedBox(height: 10),
        _uploadCard(context, hasPicked),
      ],
    );
  }

  Widget _profileCard(BuildContext context) {
    final selected = useProfileDoc;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? Colors.lightBlueAccent : Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Radio<bool>(
                value: true,
                groupValue: useProfileDoc,
                onChanged: (_) => onSelectProfile?.call(),
                activeColor: Colors.lightBlueAccent,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Utiliser un CV de mon profil',
                  style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              TextButton.icon(
                onPressed: onOpenProfile == null ? null : () => onOpenProfile!.call(),
                icon: const Icon(Icons.visibility, size: 18),
                label: const Text('Voir'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<ProfileDocument>(
              value: selectedProfileDoc ?? profileDocs.first,
              isExpanded: true,
              dropdownColor: const Color(0xFF0F1B24),
              iconEnabledColor: Colors.white70,
              underline: const SizedBox.shrink(),
              items: profileDocs
                  .map(
                    (d) => DropdownMenuItem(
                      value: d,
                      child: Text(
                        d.name,
                        style: const TextStyle(color: Colors.white),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) onChangeProfileDoc?.call(v);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _uploadCard(BuildContext context, bool hasPicked) {
    final selected = !useProfileDoc;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? Colors.lightBlueAccent : Colors.white12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Radio<bool>(
                value: false,
                groupValue: useProfileDoc,
                onChanged: (_) => onSelectUpload?.call(),
                activeColor: Colors.lightBlueAccent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasPicked ? 'CV upload sélectionné' : 'Uploader un nouveau CV',
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: onPickUpload == null ? null : () => onPickUpload!.call(),
                icon: const Icon(Icons.upload_file, size: 18),
                label: const Text('Choisir'),
              ),
            ],
          ),
          if (hasPicked) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    pickedUpload!.name,
                    style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                TextButton.icon(
                  onPressed: onOpenPicked == null ? null : () => onOpenPicked!.call(),
                  icon: const Icon(Icons.visibility, size: 18),
                  label: const Text('Voir'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}