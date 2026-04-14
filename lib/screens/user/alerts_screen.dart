import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/news_service.dart';
import '../../theme/app_theme.dart';

/// Disaster alerts / news – placeholder list; can be wired to RSS/API later.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final NewsService _newsService = NewsService();
  late Future<List<Map<String, String>>> _alertsFuture;

  @override
  void initState() {
    super.initState();
    _alertsFuture = _newsService.fetchDailyUpdates(limit: 12);
  }

  void _showAlertDetail(BuildContext context, Map<String, String> alert) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            24 + MediaQuery.paddingOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.brandInk.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                alert['title'] ?? '',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandInk,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${alert['source']} · ${alert['date']}',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.brandTextSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _severityColor(alert['severity'] ?? 'Green')
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Severity: ${alert['severity'] ?? 'Green'}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _severityColor(alert['severity'] ?? 'Green'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if ((alert['sourceUrl'] ?? '').isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final url = Uri.parse(alert['sourceUrl']!);
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Could not open source URL')),
                        );
                      }
                    },
                    icon: Icon(MdiIcons.openInNew, size: 18),
                    label: const Text('Open source report'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.brandPrimaryDeep,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              if ((alert['sourceUrl'] ?? '').isNotEmpty)
                const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppTheme.brandSurface,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 112,
            pinned: true,
            stretch: true,
            backgroundColor: AppTheme.brandPrimaryDeep,
            elevation: 0,
            shadowColor: AppTheme.brandPrimaryDeep.withValues(alpha: 0.35),
            leading: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Material(
                color: Colors.white.withValues(alpha: 0.18),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  icon: Icon(
                    MdiIcons.arrowLeft,
                    color: Colors.white,
                    size: 22,
                  ),
                  onPressed: () => context.go('/user-home'),
                  tooltip: 'Back',
                ),
              ),
            ),
            leadingWidth: 56,
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.brandPrimary,
                      AppTheme.brandPrimaryDeep,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Disaster alerts',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 24,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Warnings and news for your region',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                              height: 1.3,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            child: FutureBuilder<List<Map<String, String>>>(
              future: _alertsFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final alerts = snapshot.data!;
                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {
                      _alertsFuture = _newsService.fetchDailyUpdates(
                        limit: 12,
                        forceRefresh: true,
                      );
                    });
                    await _alertsFuture;
                  },
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    itemCount: alerts.length,
                    itemBuilder: (context, i) {
                      final a = alerts[i];
                      final title = (a['title'] ?? '').toLowerCase();
                      final isWeather = title.contains('rain') ||
                          title.contains('flood') ||
                          title.contains('storm') ||
                          title.contains('heat');
                      return Padding(
                        padding: EdgeInsets.only(bottom: i < alerts.length - 1 ? 14 : 0),
                        child: _AlertCard(
                          title: a['title'] ?? 'Update',
                          meta: '${a['source'] ?? 'Source'} · ${a['time'] ?? ''}',
                          severity: a['severity'] ?? 'Green',
                          isWeather: isWeather,
                          onTap: () => _showAlertDetail(context, {
                            'title': a['title'] ?? '',
                            'source': a['source'] ?? '',
                            'date': a['time'] ?? '',
                            'severity': a['severity'] ?? 'Green',
                            'sourceUrl': a['sourceUrl'] ?? '',
                          }),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.title,
    required this.meta,
    required this.severity,
    required this.isWeather,
    required this.onTap,
  });

  final String title;
  final String meta;
  final String severity;
  final bool isWeather;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor =
        isWeather ? AppTheme.brandPrimary : AppTheme.brandPrimaryDeep;
    final iconBg = iconColor.withValues(alpha: 0.12);
    final borderColor = AppTheme.brandInk.withValues(alpha: 0.07);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: AppTheme.brandPrimary.withValues(alpha: 0.08),
        highlightColor: AppTheme.brandPrimary.withValues(alpha: 0.04),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: AppTheme.brandPrimaryDeep.withValues(alpha: 0.07),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: AppTheme.brandInk.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: iconColor.withValues(alpha: 0.22),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    isWeather
                        ? MdiIcons.weatherPouring
                        : MdiIcons.bellAlertOutline,
                    color: iconColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                height: 1.25,
                                color: AppTheme.brandInk,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            MdiIcons.chevronRight,
                            size: 22,
                            color: AppTheme.brandTextSecondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.brandPrimary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isWeather ? 'Weather' : 'Notice',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.brandPrimaryDeep,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _severityColor(severity).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              severity,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _severityColor(severity),
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              meta,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.brandTextSecondary,
                                height: 1.2,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Color _severityColor(String severity) {
  switch (severity.toLowerCase()) {
    case 'red':
      return Colors.red;
    case 'orange':
      return Colors.orange;
    case 'yellow':
      return Colors.amber.shade700;
    default:
      return Colors.green;
  }
}
