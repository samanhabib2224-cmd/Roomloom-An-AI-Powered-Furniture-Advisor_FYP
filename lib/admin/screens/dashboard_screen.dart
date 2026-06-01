import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/order_status_chip.dart';
import '../admin_theme.dart';

class DashboardScreen extends StatefulWidget {
  final String? searchQuery;
  const DashboardScreen({super.key, this.searchQuery});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final supabase = Supabase.instance.client;
  String _timeframe = '30 Days'; // Today / 7 Days / 30 Days
  bool _loading = true;
  Timer? _refreshTimer;

  // KPI
  int todayOrders = 0;
  int last7DaysOrders = 0;
  double totalRevenue = 0;
  int activeSellers = 0;
  int pendingSellers = 0;
  int totalUsers = 0;

  // Charts
  List<FlSpot> salesSpots = [];
  Map<String, double> statusCounts = {};

  // Recent activity
  List<Map<String, String>> recentActivities = [];

  // 🔹 Safe price parser
  double _price(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  @override
  void initState() {
    super.initState();
    loadDashboardData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      loadDashboardData();
    });
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.searchQuery != widget.searchQuery) {
      loadDashboardData();
    }
  }

  Future<void> loadDashboardData() async {
    setState(() => _loading = true);

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final last7Days = now.subtract(const Duration(days: 7));

    // 1️⃣ Fetch Orders
    PostgrestFilterBuilder query = supabase.from('orders').select();
    final finalQuery = query.order('created_at', ascending: false);
    final ordersRaw = await finalQuery;
    final orders = List<Map<String, dynamic>>.from(ordersRaw as List);

    // Apply search filter
    final filteredOrders =
        (widget.searchQuery == null || widget.searchQuery!.trim().isEmpty)
        ? orders
        : orders.where((o) {
            final q = widget.searchQuery!.toLowerCase();
            return (o['order_number'] ?? '').toString().toLowerCase().contains(
                  q,
                ) ||
                (o['status'] ?? '').toString().toLowerCase().contains(q);
          }).toList();

    // 2️⃣ KPIs
    todayOrders = filteredOrders
        .where((o) => DateTime.parse(o['created_at']).isAfter(todayStart))
        .length;
    last7DaysOrders = filteredOrders
        .where((o) => DateTime.parse(o['created_at']).isAfter(last7Days))
        .length;

    totalRevenue = filteredOrders.fold<double>(
      0.0,
      (sum, o) => sum + _price(o['total_price']),
    );

    // Status counts
    statusCounts = {};
    for (final o in filteredOrders) {
      final s = o['status'] ?? 'unknown';
      statusCounts[s] = (statusCounts[s] ?? 0) + 1;
    }

    // 3️⃣ Sellers
    final pendingRaw =
        await supabase.from('admin_pending_sellers').select() as List;
    final verifiedRaw =
        await supabase.from('admin_verified_sellers').select() as List;

    pendingSellers = pendingRaw.length;
    activeSellers = verifiedRaw.length;

    // 4️⃣ Users
    final usersRaw =
        await supabase.from('profiles').select().eq('role', 'customer') as List;
    totalUsers = usersRaw.length;

    // 5️⃣ Sales chart based on timeframe
    salesSpots = [];
    int daysBack = _timeframe == 'Today'
        ? 1
        : _timeframe == '7 Days'
        ? 7
        : 30;

    for (int i = daysBack - 1; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final dayStart = DateTime(day.year, day.month, day.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      final dailyOrders = filteredOrders.where((o) {
        final d = DateTime.parse(o['created_at']);
        return d.isAfter(dayStart) && d.isBefore(dayEnd);
      });

      final dailyRevenue = dailyOrders.fold<double>(
        0,
        (sum, o) => sum + _price(o['total_price']),
      );

      salesSpots.add(FlSpot((daysBack - 1 - i).toDouble(), dailyRevenue));
    }

    // 6️⃣ Recent activity
    recentActivities = filteredOrders.take(5).map((o) {
      return <String, String>{
        'desc': 'Order ${o['order_number'].toString()}',
        'status': (o['status'] ?? 'unknown').toString(),
        'time': o['created_at'].toString().substring(0, 16),
      };
    }).toList();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    // === Y-axis calculation ===
    final rawMax = salesSpots.isEmpty
        ? 1
        : salesSpots.map((s) => s.y).reduce(max);
    final desiredTicks = 4;
    final rawStep = rawMax / desiredTicks;
    double step;
    if (rawStep <= 1) {
      step = 1;
    } else {
      final magnitude = pow(10, rawStep.log10().floor()).toDouble();
      final normalized = rawStep / magnitude;
      double niceNormalized;
      if (normalized <= 1) {
        niceNormalized = 1;
      } else if (normalized <= 2) {
        niceNormalized = 2;
      } else if (normalized <= 5) {
        niceNormalized = 5;
      } else {
        niceNormalized = 10;
      }
      step = (niceNormalized * magnitude).ceilToDouble();
    }
    final niceMaxY = ((rawMax / step).ceil()) * step;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // KPI Cards
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _KpiCard(
                title: "Today's Orders",
                value: todayOrders.toString(),
                color: AdminTheme.primary,
              ),
              _KpiCard(
                title: "7 Days Orders",
                value: last7DaysOrders.toString(),
                color: AdminTheme.success,
              ),
              _KpiCard(
                title: "Revenue",
                value: "Rs ${totalRevenue.toStringAsFixed(0)}",
                color: AdminTheme.warning,
              ),
              _KpiCard(
                title: "Active Sellers",
                value: activeSellers.toString(),
                color: AdminTheme.primaryDark,
              ),
              _KpiCard(
                title: "Pending Approvals",
                value: pendingSellers.toString(),
                color: AdminTheme.danger,
              ),
              _KpiCard(
                title: "Total Users",
                value: totalUsers.toString(),
                color: Colors.purple,
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Charts header + timeframe dropdown
          Row(
            children: [
              const Text(
                "Sales Chart",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.grey[100],
                ),
                child: DropdownButton<String>(
                  value: _timeframe,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'Today', child: Text('Today')),
                    DropdownMenuItem(value: '7 Days', child: Text('7 Days')),
                    DropdownMenuItem(value: '30 Days', child: Text('30 Days')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _timeframe = v;
                        loadDashboardData();
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Text(
                "Showing: $_timeframe",
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Charts row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 6,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 320,
                          child: LineChart(
                            LineChartData(
                              minX: salesSpots.isEmpty ? 0 : salesSpots.first.x,
                              maxX: salesSpots.isEmpty ? 1 : salesSpots.last.x,
                              minY: 0,
                              maxY: niceMaxY,
                              gridData: FlGridData(show: true),
                              borderData: FlBorderData(show: true),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 48,
                                    interval: step,
                                    getTitlesWidget: (val, meta) {
                                      if ((val % step).abs() < 0.0001) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            right: 6.0,
                                          ),
                                          child: Text(
                                            val.toInt().toString(),
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        );
                                      }
                                      return const SizedBox.shrink();
                                    },
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: _timeframe == 'Today'
                                        ? 4
                                        : (_timeframe == '7 Days' ? 1 : 5),
                                    getTitlesWidget: (val, meta) {
                                      if (_timeframe == 'Today') {
                                        return Text(
                                          '${val.toInt()}h',
                                          style: const TextStyle(fontSize: 11),
                                        );
                                      } else if (_timeframe == '7 Days') {
                                        return Text(
                                          'D${val.toInt() + 1}',
                                          style: const TextStyle(fontSize: 11),
                                        );
                                      } else {
                                        return Text(
                                          'Day ${val.toInt()}',
                                          style: const TextStyle(fontSize: 11),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              ),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: salesSpots,
                                  isCurved: true,
                                  barWidth: 3,
                                  gradient: const LinearGradient(
                                    colors: [
                                      AdminTheme.primary,
                                      AdminTheme.primaryLight,
                                    ],
                                  ),
                                  dotData: FlDotData(show: false),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color.fromRGBO(30, 136, 229, 0.14),
                                        Color.fromRGBO(144, 202, 249, 0.06),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Y axis: sales amount. X axis: ${_timeframe == 'Today'
                              ? 'hours'
                              : _timeframe == '7 Days'
                              ? 'days'
                              : 'last 30 days'}",
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Pie chart
              Expanded(
                flex: 1,
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 6,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Orders by status",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 260,
                          child: PieChart(
                            PieChartData(
                              sections: statusCounts.entries.map((e) {
                                return PieChartSectionData(
                                  value: e.value,
                                  title: '${e.value.toInt()}',
                                  color: OrderStatusChip(status: e.key).color,
                                  radius: 56,
                                  titleStyle: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              }).toList(),
                              sectionsSpace: 6,
                              centerSpaceRadius: 28,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: statusCounts.entries.map((e) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    color: OrderStatusChip(status: e.key).color,
                                  ),
                                  const SizedBox(width: 8),
                                  Text('${e.key} — ${e.value.toInt()}'),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Text(
            "Recent Activity",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 300,
            child: ListView.separated(
              itemCount: recentActivities.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, idx) {
                final a = recentActivities[idx];
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  child: ListTile(
                    leading: OrderStatusChip(status: a['status'] ?? 'unknown'),
                    title: Text(a['desc']!),
                    trailing: Text(a['time']!),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}

// KPI Card widget
class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 180,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Extension for log10
extension on double {
  double log10() => log(this) / ln10;
}
