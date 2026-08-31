import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnerFeedbackScreen extends StatefulWidget {
  const OwnerFeedbackScreen({super.key});

  @override
  State<OwnerFeedbackScreen> createState() =>
      _OwnerFeedbackScreenState();
}

class _OwnerFeedbackScreenState
    extends State<OwnerFeedbackScreen> {
  // ============================================================
  // COLORS
  // ============================================================

  static const Color black = Color(0xFF090909);
  static const Color cardBlack = Color(0xFF151515);
  static const Color orange = Color(0xFFFF6A00);
  static const Color white = Colors.white;
  static const Color grey = Color(0xFF9E9E9E);
  static const Color border = Color(0xFF292929);

  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  RealtimeChannel? _feedbackChannel;

  // ============================================================
  // STATE
  // ============================================================

  bool isLoading = true;

  List<Map<String, dynamic>> feedbackList = [];

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadFeedback();
    _listenToFeedback();
  }

  // ============================================================
  // LOAD FEEDBACK
  // ============================================================

  Future<void> _loadFeedback() async {
    if (mounted) {
      setState(() {
        isLoading = true;
      });
    }

    try {
      final response = await _supabase
          .from('feedback')
          .select()
          .order(
            'created_at',
            ascending: false,
          );

      if (!mounted) return;

      setState(() {
        feedbackList =
            List<Map<String, dynamic>>.from(response);

        isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'OWNER FEEDBACK LOAD ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      _showMessage(
        'Could not load feedback.',
        isError: true,
      );
    }
  }

  // ============================================================
  // REALTIME FEEDBACK
  // ============================================================

  void _listenToFeedback() {
    _feedbackChannel = _supabase
        .channel('owner-feedback')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'feedback',
          callback: (payload) {
            debugPrint(
              'REALTIME FEEDBACK UPDATE: '
              '${payload.eventType}',
            );

            _handleRealtimeFeedbackChange(
              payload,
            );
          },
        )
        .subscribe();
  }

  // ============================================================
  // HANDLE REALTIME CHANGE
  // ============================================================

  void _handleRealtimeFeedbackChange(
    PostgresChangePayload payload,
  ) {
    if (!mounted) return;

    final String eventType =
        payload.eventType.toString().toLowerCase();

    // ==========================================================
    // INSERT
    // ==========================================================

    if (eventType.contains('insert')) {
      final newRecord =
          Map<String, dynamic>.from(
        payload.newRecord,
      );

      final String newId =
          newRecord['id']?.toString() ?? '';

      if (newId.isEmpty) {
        _loadFeedback();
        return;
      }

      final bool alreadyExists =
          feedbackList.any(
        (feedback) =>
            feedback['id']?.toString() == newId,
      );

      if (!alreadyExists) {
        setState(() {
          feedbackList.insert(
            0,
            newRecord,
          );
        });
      }

      return;
    }

    // ==========================================================
    // UPDATE
    // ==========================================================

    if (eventType.contains('update')) {
      final updatedRecord =
          Map<String, dynamic>.from(
        payload.newRecord,
      );

      final String updatedId =
          updatedRecord['id']?.toString() ?? '';

      if (updatedId.isEmpty) {
        _loadFeedback();
        return;
      }

      final int index =
          feedbackList.indexWhere(
        (feedback) =>
            feedback['id']?.toString() ==
            updatedId,
      );

      if (index != -1) {
        setState(() {
          feedbackList[index] =
              updatedRecord;
        });
      } else {
        _loadFeedback();
      }

      return;
    }

    // ==========================================================
    // DELETE
    // ==========================================================

    if (eventType.contains('delete')) {
      final oldRecord =
          Map<String, dynamic>.from(
        payload.oldRecord,
      );

      final String deletedId =
          oldRecord['id']?.toString() ?? '';

      if (deletedId.isEmpty) {
        _loadFeedback();
        return;
      }

      setState(() {
        feedbackList.removeWhere(
          (feedback) =>
              feedback['id']?.toString() ==
              deletedId,
        );
      });

      return;
    }

    _loadFeedback();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    if (_feedbackChannel != null) {
      _supabase.removeChannel(
        _feedbackChannel!,
      );
    }

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: black,

      // ========================================================
      // APP BAR
      // ========================================================

      appBar: AppBar(
        backgroundColor: black,
        elevation: 0,

        title: const Text(
          'CUSTOMER FEEDBACK',
          style: TextStyle(
            color: white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: .7,
          ),
        ),

        actions: [
          IconButton(
            onPressed:
                isLoading ? null : _loadFeedback,

            tooltip: 'Refresh',

            icon: const Icon(
              Icons.refresh_rounded,
              color: white,
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      // ========================================================
      // BODY
      // ========================================================

      body: RefreshIndicator(
        color: orange,
        backgroundColor: cardBlack,
        onRefresh: _loadFeedback,

        child: isLoading
            ? const Center(
                child:
                    CircularProgressIndicator(
                  color: orange,
                ),
              )
            : feedbackList.isEmpty
                ? _emptyFeedback()
                : ListView.builder(
                    physics:
                        const AlwaysScrollableScrollPhysics(),

                    padding:
                        const EdgeInsets.fromLTRB(
                      18,
                      10,
                      18,
                      35,
                    ),

                    itemCount:
                        feedbackList.length,

                    itemBuilder:
                        (context, index) {
                      return _feedbackCard(
                        feedbackList[index],
                      );
                    },
                  ),
      ),
    );
  }

  // ============================================================
  // FEEDBACK CARD
  // ============================================================

  Widget _feedbackCard(
    Map<String, dynamic> feedback,
  ) {
    final int rating =
        _rating(feedback['rating']);

    final String message =
        feedback['message']
                ?.toString()
                .trim() ??
            '';
            final String customerName =
    feedback['customer_name']
            ?.toString()
            .trim()
            .isNotEmpty ==
        true
        ? feedback['customer_name'].toString().trim()
        : 'Unknown';

final String customerEmail =
    feedback['customer_email']
            ?.toString()
            .trim()
            .isNotEmpty ==
        true
        ? feedback['customer_email'].toString().trim()
        : 'No email';

    final String category =
        feedback['category']
                ?.toString()
                .trim() ??
            'General';

    final String status =
        feedback['status']
                ?.toString()
                .trim() ??
            'pending';

    final String orderId =
        feedback['order_id']
                ?.toString() ??
            'Unknown';

    final String createdAt =
        _formatDate(
      feedback['created_at'],
    );

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 14,
      ),

      padding:
          const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: cardBlack,

        borderRadius:
            BorderRadius.circular(18),

        border: Border.all(
          color: border,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          // ======================================================
          // TOP ROW
          // ======================================================

          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.rate_review_rounded,
                      color: orange,
                      size: 20,
                    ),

                    const SizedBox(
                      width: 9,
                    ),

                    Text(
                      category.isEmpty
                          ? 'General'
                          : _formatCategory(
                              category,
                            ),

                      style:
                          const TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),

              _statusBadge(status),
            ],
          ),

          const SizedBox(height: 14),

          // ======================================================
          // RATING
          // ======================================================

          Row(
            children: [
              ...List.generate(
                5,
                (index) {
                  return Icon(
                    index < rating
                        ? Icons.star_rounded
                        : Icons
                            .star_border_rounded,

                    color: orange,
                    size: 21,
                  );
                },
              ),

              const SizedBox(width: 8),

              Text(
                '$rating/5',

                style:
                    const TextStyle(
                  color: grey,
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),


         // ======================================================
// CUSTOMER INFO
// ======================================================

Container(
  width: double.infinity,
  padding: const EdgeInsets.all(12),

  decoration: BoxDecoration(
    color: black,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: border,
    ),
  ),

  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(
        Icons.person_outline_rounded,
        color: orange,
        size: 19,
      ),

      const SizedBox(width: 9),

      Expanded(
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              customerName,
              style: const TextStyle(
                color: white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              customerEmail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: grey,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    ],
  ),
),

const SizedBox(height: 14),
          // ======================================================
          // MESSAGE
          // ======================================================

          if (message.isNotEmpty)
            Container(
              width: double.infinity,

              padding:
                  const EdgeInsets.all(13),

              decoration:
                  BoxDecoration(
                color: black,

                borderRadius:
                    BorderRadius.circular(
                  12,
                ),

                border: Border.all(
                  color: border,
                ),
              ),

              child: Text(
                message,

                style:
                    const TextStyle(
                  color: white,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            )
          else
            const Text(
              'No message provided.',

              style: TextStyle(
                color: grey,
                fontSize: 11,
                fontStyle:
                    FontStyle.italic,
              ),
            ),

          const SizedBox(height: 14),

          const Divider(
            color: border,
            height: 1,
          ),

          const SizedBox(height: 12),

          // ======================================================
          // ORDER + DATE
          // ======================================================

          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                color: orange,
                size: 17,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  'Order: ${_shortId(orderId)}',

                  style:
                      const TextStyle(
                    color: grey,
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              const Icon(
                Icons.access_time_rounded,
                color: orange,
                size: 16,
              ),

              const SizedBox(width: 5),

              Text(
                createdAt,

                style:
                    const TextStyle(
                  color: grey,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STATUS BADGE
  // ============================================================

  Widget _statusBadge(
    String status,
  ) {
    final String formatted =
        _formatStatus(status);

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),

      decoration: BoxDecoration(
        color: orange.withOpacity(.12),

        borderRadius:
            BorderRadius.circular(8),
      ),

      child: Text(
        formatted.toUpperCase(),

        style:
            const TextStyle(
          color: orange,
          fontSize: 8,
          fontWeight:
              FontWeight.w900,
          letterSpacing: .4,
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY FEEDBACK
  // ============================================================

  Widget _emptyFeedback() {
    return ListView(
      physics:
          const AlwaysScrollableScrollPhysics(),

      children: [
        SizedBox(
          height:
              MediaQuery.of(context)
                      .size
                      .height *
                  .32,
        ),

        const Icon(
          Icons.rate_review_outlined,
          color: Colors.white24,
          size: 52,
        ),

        const SizedBox(height: 14),

        const Center(
          child: Text(
            'No feedback yet',

            style: TextStyle(
              color: white,
              fontSize: 15,
              fontWeight:
                  FontWeight.w800,
            ),
          ),
        ),

        const SizedBox(height: 6),

        const Center(
          child: Text(
            'Customer feedback will appear here.',

            textAlign: TextAlign.center,

            style: TextStyle(
              color: grey,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // RATING
  // ============================================================

  int _rating(dynamic value) {
    if (value is num) {
      final int rating =
          value.toInt();

      return rating.clamp(0, 5);
    }

    return int.tryParse(
          value?.toString() ?? '',
        )?.clamp(0, 5) ??
        0;
  }

  // ============================================================
  // SHORT ID
  // ============================================================

  String _shortId(String id) {
    if (id.isEmpty ||
        id == 'Unknown') {
      return 'Unknown';
    }

    if (id.length <= 8) {
      return id.toUpperCase();
    }

    return id
        .substring(0, 8)
        .toUpperCase();
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _formatDate(dynamic value) {
    if (value == null) {
      return 'Unknown date';
    }

    try {
      final DateTime date =
          DateTime.parse(
        value.toString(),
      ).toLocal();

      final String day =
          date.day
              .toString()
              .padLeft(2, '0');

      final String month =
          date.month
              .toString()
              .padLeft(2, '0');

      final String year =
          date.year.toString();

      final String hour =
          date.hour
              .toString()
              .padLeft(2, '0');

      final String minute =
          date.minute
              .toString()
              .padLeft(2, '0');

      return '$day/$month/$year • $hour:$minute';
    } catch (_) {
      return value.toString();
    }
  }

  // ============================================================
  // FORMAT CATEGORY
  // ============================================================

  String _formatCategory(
    String category,
  ) {
    return category
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}'
                  '${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  // ============================================================
  // FORMAT STATUS
  // ============================================================

  String _formatStatus(
    String status,
  ) {
    if (status.trim().isEmpty) {
      return 'Pending';
    }

    return status
        .replaceAll('_', ' ')
        .split(' ')
        .map(
          (word) => word.isEmpty
              ? ''
              : '${word[0].toUpperCase()}'
                  '${word.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: cardBlack,

          behavior:
              SnackBarBehavior.floating,

          margin:
              const EdgeInsets.all(14),

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(12),
          ),

          content: Row(
            children: [
              Icon(
                isError
                    ? Icons
                        .error_outline_rounded
                    : Icons
                        .check_circle_outline_rounded,

                color: isError
                    ? Colors.redAccent
                    : orange,

                size: 20,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  message,

                  style:
                      const TextStyle(
                    color: white,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}