import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'water_usage_screen.dart';
import 'notification_screen.dart';
import 'report_screen.dart';
import 'add_usage_screen.dart';
import 'login_screen.dart';
import '../models/water_usage.dart';
import '../services/usage_repository.dart';
import '../services/usage_analytics.dart';
import '../widgets/dashboard_card.dart';

class DashboardScreen extends StatefulWidget {
  final String userName;
  const DashboardScreen({super.key, required this.userName});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [DashboardHome(userName: widget.userName), const WaterUsageScreen(), const ReportScreen(), const NotificationScreen()];
    return Scaffold(
      body: pages[selectedIndex],
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: selectedIndex,
        onDestinationSelected: (i) => setState(() => selectedIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.water_drop_outlined), selectedIcon: Icon(Icons.water_drop), label: 'Usage'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), selectedIcon: Icon(Icons.notifications), label: 'Reminders'),
        ],
      ),
    );
  }
}

class DashboardHome extends StatefulWidget {
  final String userName;
  const DashboardHome({super.key, required this.userName});
  @override
  State<DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<DashboardHome> {
  static const double dailyGoal = 150;
  List<WaterUsage> get records => UsageRepository.instance.all;
  double get todayTotal => dailyTotal(DateTime.now())(records);

  Future<void> addUsage() async {
    final result = await Navigator.push<WaterUsage>(context, MaterialPageRoute(builder: (_) => const AddUsageScreen()));
    if (result != null) setState(() {});
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('logged_in');
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final total = todayTotal;
    final remaining = (dailyGoal - total).clamp(0.0, dailyGoal);
    final progress = (total / dailyGoal).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: const Text('AquaTrack', style: TextStyle(fontWeight: FontWeight.bold)), actions: [IconButton(onPressed: logout, icon: const Icon(Icons.logout), tooltip: 'Logout')]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 25),
        children: [
          Text('Welcome back,', style: const TextStyle(color: Color(0xFF78909C), fontSize: 16)),
          const SizedBox(height: 5),
          Text(widget.userName, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF163B55))),
          const SizedBox(height: 25),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1689C5), Color(0xFF62C9C1)]), borderRadius: BorderRadius.circular(28)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [Icon(Icons.water_drop, color: Colors.white), SizedBox(width: 10), Text("TODAY'S USAGE", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, letterSpacing: 1))]),
                const SizedBox(height: 20),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(total.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold)),
                  const Padding(padding: EdgeInsets.only(left: 8, bottom: 8), child: Text('litres', style: TextStyle(color: Colors.white, fontSize: 16))),
                ]),
                const SizedBox(height: 10),
                ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: progress, minHeight: 12, backgroundColor: Colors.white.withOpacity(0.3), valueColor: const AlwaysStoppedAnimation<Color>(Colors.white))),
                const SizedBox(height: 12),
                Text('${remaining.toStringAsFixed(1)} L remaining of ${dailyGoal.toStringAsFixed(0)} L daily goal', style: const TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 25),
          SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: addUsage, icon: const Icon(Icons.add), label: const Text('Add Water Usage'))),
          const SizedBox(height: 25),
          const Text('Recent activities', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF163B55))),
          const SizedBox(height: 10),
          if (records.isEmpty)
            const Center(child: Text('No activities recorded yet.'))
          else
            ...records.take(3).map((item) => Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFDFF3FF), child: Icon(Icons.water_drop, color: Color(0xFF1689C5))),
              title: Text(item.activity),
              subtitle: Text(item.category),
              trailing: Text('${item.litres.toStringAsFixed(0)} L', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1689C5))),
            ))),
        ],
      ),
    );
  }
}