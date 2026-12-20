import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class UserAdminScreen extends StatefulWidget {
  final AppState state;
  const UserAdminScreen({super.key, required this.state});

  @override
  State<UserAdminScreen> createState() => _UserAdminScreenState();
}

class _UserAdminScreenState extends State<UserAdminScreen> {
  List<FmisUser> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await widget.state.database.listUsers();
    if (mounted) {
      setState(() {
        _users = list;
        _loading = false;
      });
    }
  }

  Future<void> _showAddDialog() async {
    final uCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final pCtrl = TextEditingController();
    final mCtrl = TextEditingController();
    final rCtrl = TextEditingController();
    var role = UserRole.field;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Create User'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: uCtrl,
                  decoration: const InputDecoration(labelText: 'Username *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Display name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password (12+ chars) *',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<UserRole>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: UserRole.values
                      .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                      .toList(),
                  onChanged: (r) {
                    if (r != null) setLocal(() => role = r);
                  },
                ),
                if (role == UserRole.mandal) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: mCtrl,
                    decoration: const InputDecoration(labelText: 'Assigned Mandal *'),
                  ),
                ],
                if (role == UserRole.field) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: rCtrl,
                    decoration: const InputDecoration(labelText: 'Assigned RSK code *'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await widget.state.database.createUser(
                    username: uCtrl.text,
                    displayName: nameCtrl.text,
                    password: pCtrl.text,
                    role: role,
                    mandal: mCtrl.text,
                    rskCode: rCtrl.text,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (created == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User created')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BrandedTopBar(showBack: true, title: widget.state.s.manageUsers),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add User'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: _users.length,
              itemBuilder: (_, i) {
                final u = _users[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: u.isAdmin
                            ? AppColors.navy
                            : (u.isMandal ? AppColors.teal : AppColors.dryColor),
                        child: Icon(
                          u.isAdmin
                              ? Icons.admin_panel_settings
                              : (u.isMandal ? Icons.fact_check : Icons.person),
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        '${u.displayName} (@${u.username})',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      subtitle: Text('${u.role.label} · ${u.scopeLabel}'),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
