// lib/screens/dashboards/admin/admin_profile_settings_screen.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';

import '../../../core/auth_api.dart';
import '../../../core/auth_storage.dart';
import '../../../core/notifications_store.dart';
import '../../../models/utilisateur.dart';
import 'admin_users.dart';
import 'admin_profile_edit_screen.dart';
import 'admin_documents_management_screen.dart';
import 'admin_requests_hub_screen.dart';

// écran sécurité
import '../../settings/security_password_screen.dart';

class AdminProfileSettingsScreen extends StatelessWidget {
  const AdminProfileSettingsScreen({super.key});

  String _roleLabel(UserRole role) {
    switch (role) {
      case UserRole.ADMIN:
        return 'ADMINISTRATEUR GLOBAL';
      case UserRole.MANAGER:
        return 'MANAGER';
      case UserRole.EMPLOYE:
        return 'EMPLOYÉ';
      case UserRole.CANDIDAT:
        return 'CANDIDAT';
    }
  }

  Future<void> _logout(BuildContext context) async {
    await AuthApi.instance.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final u = AuthStorage.currentUser;
    final isManager = u?.role == UserRole.MANAGER;
    final name = (u == null) ? 'Utilisateur' : '${u.prenom} ${u.nom}'.trim();
    final roleText = (u == null) ? '' : _roleLabel(u.role);

    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 6),
            const Text(
              'Profil & Paramètres',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),

            _HeaderCard(
              name: name,
              roleText: roleText,
              avatarBytes: u?.avatarBytes,
              onEdit: () async {
                await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminProfileEditScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 16),
            _sectionLabel('GÉNÉRAL'),
            const SizedBox(height: 8),

            if (!isManager)
              _SettingsTile(
                icon: Icons.group_outlined,
                title: 'Gestion des Utilisateurs',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminUsersScreen()),
                  );
                },
              ),

            _SettingsTile(
              icon: Icons.assignment_turned_in_outlined,
              title: 'Gestion des demandes',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminRequestsHubScreen(),
                  ),
                );
              },
            ),

            _SettingsTile(
              icon: Icons.folder_shared_outlined,
              title: 'Documents employes',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminDocumentsManagementScreen(),
                  ),
                );
              },
            ),

            _SettingsTile(
              icon: Icons.lock_outline,
              title: 'Sécurité & Mot de passe',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SecurityPasswordScreen(),
                  ),
                );
              },
            ),

            _SettingsTile(
              icon: Icons.notifications_none,
              title: 'Notifications',
              onTap: () {
                Navigator.pushNamed(context, '/notifications');
              },
              leadingWidget: const _NotifLeadingIcon(),
            ),

            const SizedBox(height: 18),

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () => _logout(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2B0F16),
                  foregroundColor: const Color(0xFFFF5A7A),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Déconnexion',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withOpacity(0.35),
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    );
  }
}

// ---------------------------
// UI parts
// ---------------------------
class _HeaderCard extends StatelessWidget {
  final String name;
  final String roleText;
  final Uint8List? avatarBytes;
  final VoidCallback onEdit;

  const _HeaderCard({
    required this.name,
    required this.roleText,
    required this.avatarBytes,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1B2E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          _AvatarWithEditButton(avatarBytes: avatarBytes, onEdit: onEdit),
          const SizedBox(height: 12),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF0A4C9A).withOpacity(0.25),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFF0A4C9A).withOpacity(0.35),
              ),
            ),
            child: Text(
              roleText,
              style: const TextStyle(
                color: Color(0xFF4DA3FF),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: onEdit,
            child: const Text(
              'Modifier le profil',
              style: TextStyle(color: Color(0xFF4DA3FF)),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarWithEditButton extends StatelessWidget {
  final Uint8List? avatarBytes;
  final VoidCallback onEdit;

  const _AvatarWithEditButton({
    required this.avatarBytes,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF2A7CFF), width: 3),
          ),
          child: CircleAvatar(
            backgroundColor: const Color(0xFF13243D),
            backgroundImage: (avatarBytes == null)
                ? null
                : MemoryImage(avatarBytes!),
            child: (avatarBytes == null)
                ? const Icon(Icons.person, color: Colors.white70, size: 44)
                : null,
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: InkWell(
            onTap: onEdit,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF2A7CFF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF0F1B2E), width: 3),
              ),
              child: const Icon(Icons.edit, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotifLeadingIcon extends StatefulWidget {
  const _NotifLeadingIcon();

  @override
  State<_NotifLeadingIcon> createState() => _NotifLeadingIconState();
}

class _NotifLeadingIconState extends State<_NotifLeadingIcon> {
  final _store = NotificationsStore.instance;

  @override
  void initState() {
    super.initState();
    _store.init();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final show = _store.unreadBadgeCount() > 0;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_none, color: Color(0xFF4DA3FF)),
            if (show)
              Positioned(
                right: -1,
                top: -1,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black54, width: 1.2),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final Widget? leadingWidget;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.onTap,
    this.leadingWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1B2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: leadingWidget ?? Icon(icon, color: const Color(0xFF4DA3FF)),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white38),
      ),
    );
  }
}
