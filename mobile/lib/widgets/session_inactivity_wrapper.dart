import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class SessionInactivityWrapper extends StatefulWidget {
  final Widget child;

  const SessionInactivityWrapper({Key? key, required this.child}) : super(key: key);

  @override
  State<SessionInactivityWrapper> createState() => _SessionInactivityWrapperState();
}

class _SessionInactivityWrapperState extends State<SessionInactivityWrapper>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        context.read<AuthProvider>().handleAppResumed();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        context.read<AuthProvider>().recordUserActivity();
      },
      child: widget.child,
    );
  }
}
