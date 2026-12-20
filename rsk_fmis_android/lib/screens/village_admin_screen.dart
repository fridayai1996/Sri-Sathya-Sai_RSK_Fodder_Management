import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/csv_service.dart';
import '../models/village.dart';
import '../widgets/common_widgets.dart';

class VillageAdminScreen extends StatefulWidget {
  final AppState state;
  const VillageAdminScreen({super.key, required this.state});

  @override
  State<VillageAdminScreen> createState() => _VillageAdminScreenState();
}

class _VillageAdminScreenState extends State<VillageAdminScreen> {
  Future<void> _showAddDialog() async {
    final mandalCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final gpCtrl = TextEditingController();
    final villageCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Village / RSK Mapping'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: mandalCtrl,
                decoration: const InputDecoration(labelText: 'Mandal *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'RSK Code *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'RSK Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: gpCtrl,
                decoration: const InputDecoration(labelText: 'Gram Panchayat *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: villageCtrl,
                decoration: const InputDecoration(labelText: 'Village *'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (mandalCtrl.text.trim().isEmpty ||
                  codeCtrl.text.trim().isEmpty ||
                  villageCtrl.text.trim().isEmpty) {
                return;
              }
              try {
                await widget.state.addVillage(Village(
                  rskCode: codeCtrl.text.trim(),
                  rskName: nameCtrl.text.trim().isEmpty
                      ? codeCtrl.text.trim()
                      : nameCtrl.text.trim(),
                  mandal: mandalCtrl.text.trim(),
                  gp: gpCtrl.text.trim().isEmpty
                      ? villageCtrl.text.trim()
                      : gpCtrl.text.trim(),
                  village: villageCtrl.text.trim(),
                ));
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('Could not add village: $e')),
                  );
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Village added')),
      );
    }
  }

  Future<void> _importCsv() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'txt'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final path = file.path;
      if (path == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not read file path.')),
          );
        }
        return;
      }
      final content = await File(path).readAsString();
      final parsed = CsvService.parseRskMasterCsv(content);
      if (parsed.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No valid RSK rows found in CSV.')),
          );
        }
        return;
      }
      final count = await widget.state.importVillages(parsed);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported $count RSK/village row(s).')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV import failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final villages = widget.state.villages;
    return Scaffold(
      appBar: BrandedTopBar(
        showBack: true,
        title: widget.state.s.manageVillages,
        trailing: IconButton(
          tooltip: widget.state.s.importRskCsv,
          onPressed: _importCsv,
          icon: const Icon(Icons.upload_file_rounded),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add_location_alt),
        label: const Text('Add Village'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const PilotBanner(
            text: 'CSV format: RSK code, RSK name, Mandal, Gram Panchayat, Village, Active (Y/N). Matches Excel RSK MASTER sheet.',
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _importCsv,
            icon: const Icon(Icons.upload_file),
            label: Text(widget.state.s.importRskCsv),
          ),
          const SizedBox(height: 12),
          ...villages.map(
            (v) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: SwitchListTile(
                  value: v.active,
                  onChanged: v.id == null
                      ? null
                      : (val) async {
                          await widget.state.setVillageActive(v.id!, val);
                          if (mounted) setState(() {});
                        },
                  title: Text(
                    v.village,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text('${v.mandal} · ${v.rskCode} (${v.rskName})\nGP: ${v.gp}'),
                  isThreeLine: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
