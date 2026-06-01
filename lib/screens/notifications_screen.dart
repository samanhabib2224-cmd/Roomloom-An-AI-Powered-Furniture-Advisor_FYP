// lib/screens/notifications_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final supabase = Supabase.instance.client;
  bool isLoading = true;
  List<Map<String, dynamic>> notifications = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      setState(() {
        notifications = [];
        isLoading = false;
      });
      return;
    }
    setState(() => isLoading = true);
    final res = await supabase
        .from('notifications')
        .select('id, title, message, is_read, created_at')
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(100);
    if (!mounted) return;
    setState(() {
      notifications = List<Map<String, dynamic>>.from(res as List<dynamic>);
      isLoading = false;
    });

    // Mark unread as read when viewing (optional)
    final unreadIds = notifications
        .where((n) => n['is_read'] == false)
        .map((n) => n['id'])
        .toList();
    if (unreadIds.isNotEmpty) {
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .inFilter('id', unreadIds);
      // refresh local state
      setState(() {
        notifications = notifications.map((n) {
          n['is_read'] = true;
          return n;
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Colors.brown.shade700;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: primary,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
          ? Center(
              child: Text('No notifications', style: GoogleFonts.poppins()),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = notifications[i];
                return ListTile(
                  tileColor: n['is_read'] ? Colors.white : Colors.grey[100],
                  title: Text(
                    n['title'] ?? '',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    n['message'] ?? '',
                    style: GoogleFonts.poppins(),
                  ),
                  trailing: Text(
                    (n['created_at'] ?? '').toString().split('T').first,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                  onTap: () {},
                );
              },
            ),
    );
  }
}
