import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/glucose_reading.dart';
import '../services/libre_link_service.dart';
import '../widgets/sparkline_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.service});

  final LibreLinkService service;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  LibrePatient? _patient;
  List<GlucoseReading> _history = [];
  String? _error;
  bool _loading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    // The sensor/app only updates every few minutes server-side, so
    // polling every 60s is plenty and avoids hammering the API.
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (_) => _loadData());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final connections = await widget.service.getConnections();
      if (connections.isEmpty) {
        setState(() {
          _error = 'No connected sensors found on this account.';
          _loading = false;
        });
        return;
      }
      final patient = connections.first;
      final history = await widget.service.getGraph(patient.patientId);

      if (!mounted) return;
      setState(() {
        _patient = patient;
        _history = history;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Color _colorForValue(double value, int low, int high) {
    if (value < low) return const Color(0xFFE53935); // red
    if (value > high) return const Color(0xFFFB8C00); // orange
    return const Color(0xFF43A047); // green
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF15141F),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _buildError()
                  : _buildDashboard(),
        ),
      ),
    );
  }

  Widget _buildError() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
        const SizedBox(height: 16),
        Text(_error!, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
      ],
    );
  }

  Widget _buildDashboard() {
    final patient = _patient!;
    final latest = patient.latest;
    final now = DateTime.now();
    final ageMinutes = latest != null ? now.difference(latest.timestamp).inMinutes : null;
    final color = latest != null
        ? _colorForValue(latest.value, patient.targetLow, patient.targetHigh)
        : Colors.grey;

    final avg = _history.isEmpty
        ? 0
        : _history.map((r) => r.value).reduce((a, b) => a + b) / _history.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF8E6FCE), Color(0xFF6F5AA6)],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top status row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('h:mm').format(now),
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.wifi, color: Colors.white70, size: 16),
                      const SizedBox(width: 6),
                      const Icon(Icons.battery_full, color: Colors.white70, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        ageMinutes != null ? _formatAge(ageMinutes) : '--',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Name + delta
              Row(
                children: [
                  Text(
                    patient.displayName,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _deltaText(),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // Big number + arrow
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    latest != null ? latest.value.round().toString() : '--',
                    style: TextStyle(
                      color: color,
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      latest?.arrowGlyph ?? '',
                      style: TextStyle(color: color, fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Sparkline
              SizedBox(
                height: 90,
                child: SparklineChart(
                  readings: _history,
                  targetLow: patient.targetLow,
                  targetHigh: patient.targetHigh,
                ),
              ),
              const SizedBox(height: 20),
              // Footer stats
              Row(
                children: [
                  _statChip('Low range', '${patient.targetLow}'),
                  const SizedBox(width: 12),
                  _statChip('Average', avg == 0 ? '--' : avg.round().toString()),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Text('Target', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        Text(
                          '${patient.targetHigh}',
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statChip(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    );
  }

  String _formatAge(int minutes) {
    if (minutes < 60) return '${minutes}m ago';
    final hours = (minutes / 60).floor();
    return '${hours}h ago';
  }

  String _deltaText() {
    if (_history.length < 2) return '';
    final delta = (_history.last.value - _history[_history.length - 2].value).round();
    final sign = delta >= 0 ? '+' : '';
    return '$sign$delta';
  }
}
