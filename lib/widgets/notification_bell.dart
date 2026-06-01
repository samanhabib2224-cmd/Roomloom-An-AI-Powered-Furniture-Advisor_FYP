// lib/widgets/notification_bell.dart
import 'package:flutter/material.dart';
import 'package:roomloom/screens/notifications_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationBell extends StatefulWidget {
  final Color? color;
  const NotificationBell({super.key, this.color});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final supabase = Supabase.instance.client;
  int _unread = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchUnread();
  }

  Future<void> _fetchUnread() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      setState(() {
        _unread = 0;
        _loading = false;
      });
      return;
    }

    try {
      final all = await supabase
          .from('notifications')
          .select('id')
          .eq('user_id', uid)
          .eq('is_read', false)
          .limit(50);

      if (!mounted) return;

      setState(() {
        _unread = (all as List).length;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _unread = 0;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Colors.white;
    return GestureDetector(
      onTap: () async {
        // Open notifications screen
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        );
        // Refresh unread count when returning
        _fetchUnread();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.notifications_none, color: color),
          if (!_loading && _unread > 0)
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                width: _unread > 9 ? 24 : 20, // Slightly wider for 2+ digits
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  _unread > 99 ? '99+' : '$_unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
