import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'data/fmis_database.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(FmisDatabase());
  runApp(RskFmisApp(state: state));
}

class RskFmisApp extends StatefulWidget {
  final AppState state;
  const RskFmisApp({super.key, required this.state});

  @override
  State<RskFmisApp> createState() => _RskFmisAppState();
}

class _RskFmisAppState extends State<RskFmisApp> {
  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onStateChanged);
    if (!widget.state.initialized) {
      widget.state.init();
    }
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SSS RSK FMIS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: !widget.state.initialized
          ? const Scaffold(
              backgroundColor: AppColors.navyDark,
              body: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          : (widget.state.currentUser == null
              ? LoginScreen(state: widget.state)
              : HomeShell(state: widget.state)),
    );
  }
}
