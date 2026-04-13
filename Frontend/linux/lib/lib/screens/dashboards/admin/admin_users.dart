import 'package:flutter/material.dart';
import '../../../core/api_client.dart';

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final users = ApiClient.getAllUsers();

    return Scaffold(
      appBar: AppBar(title: const Text('Gestion Utilisateurs')),
      body: ListView.builder(
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          return ListTile(
            leading: CircleAvatar(child: Text(user.nom[0])),
            title: Text('${user.prenom} ${user.nom}'),
            subtitle: Text(user.email),
            trailing: Chip(
              label: Text(user.role.toString().split('.').last),
              backgroundColor: Colors.blue.shade100,
            ),
          );
        },
      ),
    );
  }
}
