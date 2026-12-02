import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';

import '../theme/app_theme.dart';
import '../services/firebase_service.dart';
import 'booking_rating_screen.dart';
import '../widgets/booking_client_avatar.dart';
import 'booking_chat_screen.dart';
import '../widgets/booking_report_button.dart';
import '../core/localization/service_type_localizer.dart';

class ProRequestsScreen extends StatefulWidget {
  const ProRequestsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<ProRequestsScreen> createState() => _ProRequestsScreenState();
}

class _ProRequestsScreenState extends State<ProRequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  late Stream<List<Map<String, dynamic>>> _bookingsStream;

  static const List<Map<String, String?>> _tabs = [
    {'label': 'pro_req_tab_all', 'filter': null},
    {'label': 'pro_req_tab_new', 'filter': 'en_attente'},
    {'label': 'pro_req_tab_inprog', 'filter': 'confirmee'},
    {'label': 'pro_req_tab_done', 'filter': 'terminee'},
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _bookingsStream = FirebaseService().streamProBookings().asBroadcastStream();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'en_attente':
        return const Color(0xFFE05D38);
      case 'confirmee':
        return const Color(0xFF0D544E);
      case 'terminee':
        return const Color(0xFF10B981);
      case 'annulee':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF64748B);
    }
  }

  String _statusLabel(String s, BuildContext ctx) {
    switch (s) {
      case 'en_attente':
        return ctx.tr('pro_req_status_new');
      case 'confirmee':
        return ctx.tr('pro_req_status_confirmed');
      case 'terminee':
        return ctx.tr('pro_req_status_done');
      case 'annulee':
        return ctx.tr('tab_cancelled');
      default:
        return s;
    }
  }

  Future<void> _openRatingPage(Map<String, dynamic> booking) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookingRatingScreen(
          booking: booking,
          isProfessional: true,
          alreadySubmitted: booking['proReviewSubmitted'] == true,
        ),
      ),
    );
    if (submitted == true && mounted) {
      booking['proReviewSubmitted'] = true;
      setState(() {});
    }
  }

  String _fmtDate(dynamic ts) {
    if (ts is Timestamp) {
      final dt = ts.toDate();
      final now = DateTime.now();
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        return '${'today_short'.tr()} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
      final diff = dt.difference(now);
      if (diff.inDays == 1) {
        return '${'tomorrow_short'.tr()} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    if (ts is String && ts.isNotEmpty) return ts;
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTheme.darkBackground : const Color(0xFFFAF7F2);
    final titleColor = AppTheme.titleColorOf(context);

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _bookingsStream,
      builder: (context, bookingSnapshot) {
        final bookings = bookingSnapshot.data ?? const <Map<String, dynamic>>[];
        final pendingCount = bookings
            .where(
              (booking) =>
                  _normalizeBookingStatus(booking['status']) == 'en_attente',
            )
            .length;
        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: isDark
                ? const Color(0xFF0F2D2A)
                : const Color(0xFF0F2D2A),
            foregroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              onPressed: widget.onBack ?? () => Navigator.maybePop(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'pro_req_title'.tr(),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$pendingCount ${'pro_req_new_subtitle'.tr()}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFE05D38),
                  ),
                ),
              ],
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.filter_list_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
            bottom: TabBar(
              controller: _tabCtrl,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: const Color(0xFFE05D38),
              unselectedLabelColor: Colors.white60,
              indicatorColor: const Color(0xFFE05D38),
              indicatorWeight: 2.5,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
              unselectedLabelStyle: const TextStyle(fontSize: 13),
              tabs: _tabs.map((t) {
                final filter = t['filter'];
                if (filter == 'en_attente') {
                  return Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.tr(t['label'] as String)),
                        if (pendingCount > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE05D38),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$pendingCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }
                return Tab(text: context.tr(t['label'] as String));
              }).toList(),
            ),
          ),
          body: TabBarView(
            controller: _tabCtrl,
            children: _tabs.map((tab) {
              final filter = tab['filter'];
              return _RequestTabView(
                allBookings: bookings,
                isLoading:
                    bookingSnapshot.connectionState == ConnectionState.waiting,
                hasError: bookingSnapshot.hasError,
                statusFilter: filter,
                onRefresh: () => setState(() {
                  _bookingsStream = FirebaseService()
                      .streamProBookings()
                      .asBroadcastStream();
                }),
                statusColor: _statusColor,
                statusLabel: _statusLabel,
                fmtDate: _fmtDate,
                isDark: isDark,
                titleColor: titleColor,
                onCompleted: _openRatingPage,
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

String _normalizeBookingStatus(dynamic value) {
  final raw = value?.toString().trim().toLowerCase() ?? '';
  if (raw.contains('attente') || raw.contains('pending') || raw == 'new') {
    return 'en_attente';
  }
  if (raw.contains('confirm') ||
      raw.contains('accept') ||
      raw.contains('progress')) {
    return 'confirmee';
  }
  if (raw.contains('termin') || raw.contains('complet')) return 'terminee';
  if (raw.contains('annul') || raw.contains('cancel')) return 'annulee';
  return raw;
}

String _bookingText(Map<String, dynamic> booking, List<String> fields) {
  for (final field in fields) {
    final value = booking[field]?.toString().trim();
    if (value != null && value.isNotEmpty && value != 'null') return value;
  }
  return '';
}

// ── Tab view ──────────────────────────────────────────────────────────────────
class _RequestTabView extends StatelessWidget {
  final List<Map<String, dynamic>> allBookings;
  final bool isLoading;
  final bool hasError;
  final String? statusFilter;
  final VoidCallback onRefresh;
  final Color Function(String) statusColor;
  final String Function(String, BuildContext) statusLabel;
  final String Function(dynamic) fmtDate;
  final bool isDark;
  final Color titleColor;
  final Future<void> Function(Map<String, dynamic>) onCompleted;

  const _RequestTabView({
    required this.allBookings,
    required this.isLoading,
    required this.hasError,
    required this.statusFilter,
    required this.onRefresh,
    required this.statusColor,
    required this.statusLabel,
    required this.fmtDate,
    required this.isDark,
    required this.titleColor,
    required this.onCompleted,
  });

  @override
  Widget build(BuildContext context) {
    if (hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: Color(0xFFE05D38),
              ),
              const SizedBox(height: 12),
              Text(
                'pro_req_load_error'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.subtitleColorOf(context),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: Text('retry'.tr()),
              ),
            ],
          ),
        ),
      );
    }
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFE05D38)),
      );
    }
    final bookings = statusFilter == null
        ? allBookings
        : allBookings
              .where(
                (booking) =>
                    _normalizeBookingStatus(booking['status']) == statusFilter,
              )
              .toList();
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded, size: 56, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              'pro_req_empty'.tr(),
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.subtitleColorOf(context),
              ),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      itemCount: bookings.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _BookingCard(
        booking: bookings[i],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _ProfessionalRequestDetailsScreen(
              booking: bookings[i],
              statusColor: statusColor,
              statusLabel: statusLabel,
              fmtDate: fmtDate,
              onCompleted: onCompleted,
            ),
          ),
        ),
        statusColor: statusColor,
        statusLabel: statusLabel,
        fmtDate: fmtDate,
        isDark: isDark,
        titleColor: titleColor,
      ),
    );
  }
}

// ── Booking Card ──────────────────────────────────────────────────────────────
class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback onTap;
  final Color Function(String) statusColor;
  final String Function(String, BuildContext) statusLabel;
  final String Function(dynamic) fmtDate;
  final bool isDark;
  final Color titleColor;

  const _BookingCard({
    required this.booking,
    required this.onTap,
    required this.statusColor,
    required this.statusLabel,
    required this.fmtDate,
    required this.isDark,
    required this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final status = _normalizeBookingStatus(booking['status']);
    final color = statusColor(status);
    final clientName =
        booking['clientName']?.toString().trim().isNotEmpty == true
        ? booking['clientName'].toString().trim()
        : 'pro_req_client'.tr();
    final description = _bookingText(booking, const [
      'description',
      'requestDescription',
      'problemDescription',
      'details',
      'notes',
    ]);
    final serviceType = localizeServiceType(
      _bookingText(booking, const ['serviceType', 'category', 'service']),
    );
    final address = _bookingText(booking, const [
      'address',
      'clientAddress',
      'locationLabel',
      'location',
    ]);
    final price = _bookingText(booking, const [
      'price',
      'amount',
      'budget',
      'baseAmount',
    ]);
    final dateLabel = fmtDate(
      _bookingText(booking, const ['scheduledDate', 'dateLabel']).isNotEmpty
          ? booking['scheduledDate'] ?? booking['dateLabel']
          : booking['createdAt'],
    );
    final isPending = status == 'en_attente';
    final isUrgent =
        booking['isUrgent'] == true || description.trimLeft().startsWith('🚨');

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isPending
                  ? color.withValues(alpha: 0.5)
                  : AppTheme.borderColorOf(context),
              width: isPending ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    // Avatar client
                    BookingClientAvatar(
                      booking: booking,
                      size: 46,
                      borderRadius: 23,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  clientName,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: titleColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  statusLabel(status, context),
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isUrgent) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.emergency_rounded,
                                    size: 13,
                                    color: Color(0xFFDC2626),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'pro_req_urgent_badge'.tr(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 2),
                          if (serviceType.isNotEmpty)
                            Text(
                              serviceType,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.subtitleColorOf(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 12,
                                color: Color(0xFF64748B),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                flex: 4,
                                child: Text(
                                  dateLabel,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF64748B),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.location_on_rounded,
                                size: 12,
                                color: Color(0xFFE05D38),
                              ),
                              const SizedBox(width: 2),
                              Flexible(
                                flex: 3,
                                child: Text(
                                  address,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF64748B),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                flex: 2,
                                child: Text(
                                  price,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFE05D38),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'pro_req_show_details'.tr(),
                      onPressed: onTap,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.subtitleColorOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfessionalRequestDetailsScreen extends StatelessWidget {
  const _ProfessionalRequestDetailsScreen({
    required this.booking,
    required this.statusColor,
    required this.statusLabel,
    required this.fmtDate,
    required this.onCompleted,
  });

  final Map<String, dynamic> booking;
  final Color Function(String) statusColor;
  final String Function(String, BuildContext) statusLabel;
  final String Function(dynamic) fmtDate;
  final Future<void> Function(Map<String, dynamic>) onCompleted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = _normalizeBookingStatus(booking['status']);
    final clientName = _bookingText(booking, const ['clientName', 'userName']);
    final serviceType = localizeServiceType(
      _bookingText(booking, const ['serviceType', 'category', 'service']),
    );
    final address = _bookingText(booking, const [
      'address',
      'clientAddress',
      'locationLabel',
      'location',
    ]);
    final price = _bookingText(booking, const [
      'price',
      'amount',
      'budget',
      'baseAmount',
    ]);
    final description = _bookingText(booking, const [
      'description',
      'requestDescription',
      'problemDescription',
      'details',
      'notes',
    ]);
    final dateValue = _bookingText(booking, const [
      'scheduledDate',
      'dateLabel',
    ]);
    final dateLabel = fmtDate(
      dateValue.isNotEmpty
          ? booking['scheduledDate'] ?? booking['dateLabel']
          : booking['createdAt'],
    );
    final name = clientName.isEmpty ? 'pro_req_client'.tr() : clientName;
    final textColor = AppTheme.titleColorOf(context);

    return Scaffold(
      backgroundColor: isDark
          ? AppTheme.darkBackground
          : const Color(0xFFFAF7F2),
      appBar: AppBar(
        title: Text('pro_req_details_title'.tr()),
        backgroundColor: const Color(0xFF0F2D2A),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: isDark ? AppTheme.darkCard : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  BookingClientAvatar(
                    booking: booking,
                    size: 50,
                    borderRadius: 25,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            color: textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          serviceType.isEmpty ? '—' : serviceType,
                          style: TextStyle(
                            color: AppTheme.subtitleColorOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor(status).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusLabel(status, context),
                      style: TextStyle(
                        color: statusColor(status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: isDark ? AppTheme.darkCard : Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RequestDetailValue(
                    icon: Icons.location_on_outlined,
                    label: 'pro_req_detail_location'.tr(),
                    value: address,
                  ),
                  _RequestDetailValue(
                    icon: Icons.schedule_outlined,
                    label: 'pro_req_detail_schedule'.tr(),
                    value: dateLabel,
                  ),
                  _RequestDetailValue(
                    icon: Icons.handyman_outlined,
                    label: 'pro_req_detail_service'.tr(),
                    value: serviceType,
                  ),
                  _RequestDetailValue(
                    icon: Icons.payments_outlined,
                    label: 'pro_req_detail_price'.tr(),
                    value: price,
                  ),
                  const Divider(height: 24),
                  Text(
                    'pro_req_description_label'.tr(),
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description.trim().isEmpty
                        ? 'pro_req_no_description'.tr()
                        : description.trim().replaceFirst('🚨', '').trim(),
                    style: TextStyle(
                      color: AppTheme.subtitleColorOf(context),
                      height: 1.45,
                    ),
                  ),
                  if (booking['clientLocationShared'] == true &&
                      booking['clientLatitude'] is num &&
                      booking['clientLongitude'] is num) ...[
                    const Divider(height: 24),
                    _RequestDetailValue(
                      icon: Icons.my_location_outlined,
                      label: 'pro_req_shared_location'.tr(),
                      value:
                          '${(booking['clientLatitude'] as num).toStringAsFixed(5)}, ${(booking['clientLongitude'] as num).toStringAsFixed(5)}',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          BookingReportButton(booking: booking, isProfessional: true),
          const SizedBox(height: 8),
          if (status == 'en_attente')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        _changeRequestStatus(context, 'annulee', onCompleted),
                    child: Text('pro_req_refuse'.tr()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () =>
                        _changeRequestStatus(context, 'confirmee', onCompleted),
                    child: Text('pro_req_accept'.tr()),
                  ),
                ),
              ],
            )
          else if (status == 'confirmee')
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () =>
                    _changeRequestStatus(context, 'terminee', onCompleted),
                icon: const Icon(Icons.done_all),
                label: Text('pro_req_mark_done'.tr()),
              ),
            ),
          if (status == 'terminee' && booking['proReviewSubmitted'] != true)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => onCompleted(booking),
                icon: const Icon(Icons.star_outline),
                label: Text('rating_rate_client'.tr()),
              ),
            ),
          if (status == 'confirmee' || status == 'terminee')
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BookingChatScreen(booking: booking),
                  ),
                ),
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text('booking_chat_action'.tr()),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _changeRequestStatus(
    BuildContext context,
    String newStatus,
    Future<void> Function(Map<String, dynamic>) onCompleted,
  ) async {
    final bookingId = booking['id']?.toString() ?? '';
    if (bookingId.isEmpty) return;
    final ok = await FirebaseService().updateBookingStatus(
      bookingId,
      newStatus,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (newStatus == 'confirmee'
                    ? 'pro_req_accepted_snack'.tr()
                    : newStatus == 'terminee'
                    ? 'pro_req_done_snack'.tr()
                    : 'pro_req_refused_snack'.tr())
              : 'error'.tr(),
        ),
      ),
    );
    if (ok && newStatus == 'terminee') {
      await onCompleted({...booking, 'status': 'terminee'});
    }
  }
}

class _RequestDetailValue extends StatelessWidget {
  const _RequestDetailValue({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFF0D766E)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppTheme.subtitleColorOf(context),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value.trim().isEmpty ? '—' : value,
                style: TextStyle(
                  color: AppTheme.titleColorOf(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
