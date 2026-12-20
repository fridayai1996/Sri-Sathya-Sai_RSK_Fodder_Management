import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models/fodder_report.dart';
import '../models/village.dart';
import 'admin_more_screen.dart';
import 'dashboard_screen.dart';
import 'mandal_summary_screen.dart';
import 'report_form_screen.dart';
import 'reports_screen.dart';

class HomeShell extends StatefulWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  String? _reportFilter;
  String? _mandalFilter;

  Future<void> _openReportForm({Village? village, FodderReport? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportFormScreen(
          state: widget.state,
          initialVillage: village,
          existingReport: existing,
        ),
      ),
    );
  }

  void _goToReports({String? filter, String? mandal}) {
    setState(() {
      _reportFilter = filter;
      _mandalFilter = mandal;
      _index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final user = widget.state.currentUser!;

    final pages = [
      DashboardScreen(
        state: widget.state,
        onNewReport: () => _openReportForm(),
        onOpenReport: (r) => _openReportForm(existing: r),
        onFilterReports: (f) => _goToReports(filter: f),
      ),
      ReportsScreen(
        state: widget.state,
        initialFilter: _reportFilter,
        initialMandal: _mandalFilter,
        onClearExternalFilters: () => setState(() {
          _reportFilter = null;
          _mandalFilter = null;
        }),
        onNewReport: () => _openReportForm(),
        onOpenReport: (r) => _openReportForm(existing: r),
        onStartVillageReport: (v) => _openReportForm(village: v),
      ),
      MandalSummaryScreen(
        state: widget.state,
        onOpenMandalReports: (m) => _goToReports(mandal: m),
      ),
      AdminMoreScreen(state: widget.state),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: (_index == 0 || _index == 1)
          ? FloatingActionButton.extended(
              onPressed: () => _openReportForm(),
              icon: const Icon(Icons.add),
              label: Text(s.newReport),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: s.navDashboard,
          ),
          NavigationDestination(
            icon: const Icon(Icons.assignment_outlined),
            selectedIcon: const Icon(Icons.assignment),
            label: s.navReports,
          ),
          NavigationDestination(
            icon: Icon(user.isField ? Icons.location_on_outlined : Icons.map_outlined),
            selectedIcon: Icon(user.isField ? Icons.location_on : Icons.map),
            label: user.isField ? s.navVillages : s.navMandals,
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune),
            label: s.navMore,
          ),
        ],
      ),
    );
  }
}
