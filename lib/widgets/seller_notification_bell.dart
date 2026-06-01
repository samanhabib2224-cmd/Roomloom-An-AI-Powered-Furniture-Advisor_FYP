import 'package:flutter/material.dart';
import 'package:roomloom/screens/seller/seller_notifications_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SellerNotificationBell extends StatefulWidget {
  final Color? color;
  const SellerNotificationBell({super.key, this.color});

  @override
  State<SellerNotificationBell> createState() => _SellerNotificationBellState();
}

class _SellerNotificationBellState extends State<SellerNotificationBell> {
  final supabase = Supabase.instance.client;
  int unread = 0;

  @override
  void initState() {
    super.initState();
    _fetchUnread();
  }

  Future<void> _fetchUnread() async {
    final sellerId = supabase.auth.currentUser?.id;
    if (sellerId == null) return;

    final data = await supabase
        .from('notifications')
        .select()
        .eq('user_id', sellerId)
        .eq('is_read', false);

    setState(() {
      unread = data.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SellerNotificationsScreen()),
        );

        // refresh after returning
        _fetchUnread();
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            Icons.notifications_none,
            color: widget.color ?? Colors.white,
            size: 28,
          ),

          if (unread > 0)
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                width: unread > 9 ? 24 : 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
