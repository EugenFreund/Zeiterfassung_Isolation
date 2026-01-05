import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/time_entry_response_new.dart';
import '../models/time_entries_response.dart';
import '../services/time_entry_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Zeitübersicht-Bildschirm
///
/// Zeigt eine Tabelle mit den gebuchten Zeiten des Benutzers
class TimeOverviewScreen extends StatefulWidget {
  const TimeOverviewScreen({super.key});

  @override
  State<TimeOverviewScreen> createState() => _TimeOverviewScreenState();
}

class _TimeOverviewScreenState extends State<TimeOverviewScreen>
    with AutomaticKeepAliveClientMixin {
  late TimeEntryService _timeEntryService;
  List<TimeEntryResponseNew> _timeEntries = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _backendMessage;
  String _selectedPeriod = 'today'; // today, week (default: today)

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initializeService();
    _loadTimeEntries();
  }

  void _initializeService() {
    _timeEntryService = Provider.of<TimeEntryService>(context, listen: false);
  }

  Future<void> _loadTimeEntries() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _backendMessage = null;
    });

    try {
      TimeEntriesResponse response;

      switch (_selectedPeriod) {
        case 'week':
          response = await _timeEntryService.getWeekTimeEntries();
          break;
        case 'today':
        default:
          response = await _timeEntryService.getTodayTimeEntries();
          break;
      }

      setState(() {
        _timeEntries = response.entries;
        _backendMessage = 'Zeiteinträge erfolgreich geladen';
        _isLoading = false;
      });

    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openGpsLocation(TimeEntryResponseNew entry) async {
    if (!entry.hasLocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keine GPS-Daten verfügbar')),
      );
      return;
    }

    try {
      final gpsLink = entry.googleMapsLink;
      if (gpsLink != null) {
        final uri = Uri.parse(gpsLink);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          throw 'Keine Karten-App verfügbar';
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fehler beim Öffnen der GPS-Position: $e')),
        );
      }
    }
  }

  String _getPeriodTitle() {
    switch (_selectedPeriod) {
      case 'week':
        return 'Diese Woche';
      case 'today':
      default:
        return 'Heute';
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_getPeriodTitle()),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedPeriod = value;
              });
              _loadTimeEntries();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'today', child: Text('Heute')),
              const PopupMenuItem(value: 'week', child: Text('Diese Woche')),
            ],
            icon: const Icon(Icons.filter_list),
          ),
          IconButton(
            onPressed: _loadTimeEntries,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Lade Zeiteinträge...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red[700], fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadTimeEntries,
              child: const Text('Erneut versuchen'),
            ),
          ],
        ),
      );
    }

    if (_timeEntries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.access_time, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              _getEmptyStateTitle(),
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              _getEmptyStateMessage(),
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadTimeEntries,
              child: const Text('Aktualisieren'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTimeEntries,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _timeEntries.length,
        itemBuilder: (context, index) {
          final entry = _timeEntries[index];
          return _buildTimeEntryCard(entry);
        },
      ),
    );
  }

  Widget _buildTimeEntryCard(TimeEntryResponseNew entry) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getActionColor(entry.entryType),
          child: Text(entry.actionIcon, style: const TextStyle(fontSize: 16)),
        ),
        title: Text(
          entry.actionDescription,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text('${entry.formattedDate} um ${entry.formattedTime}'),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Erfasst: ${entry.formattedCreatedAt}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        trailing: entry.hasLocation
            ? IconButton(
                icon: const Icon(Icons.location_on),
                onPressed: () => _openGpsLocation(entry),
                tooltip: 'GPS-Position anzeigen',
              )
            : null,
        isThreeLine: true,
      ),
    );
  }

  Color _getActionColor(String entryType) {
    switch (entryType.toLowerCase()) {
      case 'start':
        return Colors.green[100]!;
      case 'end':
        return Colors.red[100]!;
      case 'pause_start':
        return Colors.orange[100]!;
      case 'pause_end':
        return Colors.blue[100]!;
      default:
        return Colors.grey[100]!;
    }
  }

  String _getEmptyStateTitle() {
    // Verwende Backend-Nachricht falls vorhanden
    if (_backendMessage != null && _backendMessage!.isNotEmpty) {
      return 'Keine Zeiteinträge gefunden';
    }
    
    switch (_selectedPeriod) {
      case 'week':
        return 'Keine Einträge diese Woche';
      case 'today':
      default:
        return 'Heute noch keine Einträge';
    }
  }

  String _getEmptyStateMessage() {
    // Verwende Backend-Nachricht falls vorhanden
    if (_backendMessage != null && _backendMessage!.isNotEmpty) {
      return _backendMessage!;
    }
    
    switch (_selectedPeriod) {
      case 'week':
        return 'Für diese Woche wurden noch keine Zeiteinträge erfasst.';
      case 'today':
      default:
        return 'Heute wurden noch keine Arbeitszeiten erfasst.';
    }
  }
}
