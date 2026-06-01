import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

class SellerNotificationsScreen extends StatefulWidget {
  const SellerNotificationsScreen({super.key});

  @override
  State<SellerNotificationsScreen> createState() =>
      _SellerNotificationsScreenState();
}

class _SellerNotificationsScreenState extends State<SellerNotificationsScreen> {
  final supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    final sellerId = supabase.auth.currentUser?.id;
    final theme = Theme.of(context);

    if (sellerId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          backgroundColor: theme.primaryColor,
        ),
        body: const Center(child: Text('Not logged in')),
      );
    }

    // Supabase stream for realtime notifications
    final Stream<List<Map<String, dynamic>>> notificationsStream = supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', sellerId)
        .order('created_at', ascending: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: theme.primaryColor,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: notificationsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                'No notifications',
                style: GoogleFonts.poppins(fontSize: 16),
              ),
            );
          }

          final notifications = snapshot.data!;

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final n = notifications[i];

              return GestureDetector(
                onTap: () async {
                  await supabase
                      .from('notifications')
                      .update({'is_read': true})
                      .eq('id', n['id']);
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: n['is_read'] == true
                        ? Colors.white
                        : Theme.of(
                            context,
                          ).colorScheme.secondary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundColor: Theme.of(
                          context,
                        ).primaryColor.withOpacity(0.2),
                        child: Icon(
                          Icons.notifications,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n['title'] ?? '',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              n['message'] ?? '',
                              style: GoogleFonts.poppins(fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              (n['created_at'] ?? '')
                                  .toString()
                                  .split('T')
                                  .first,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
