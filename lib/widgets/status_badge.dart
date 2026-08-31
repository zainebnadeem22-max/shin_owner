import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({
    super.key,
    required this.status,
  });

  static const Color orange = Color(0xFFFF6A00);
  static const Color white = Colors.white;

  String get normalizedStatus {
    return status
        .trim()
        .toLowerCase()
        .replaceAll(' ', '_');
  }

  Color get backgroundColor {
    switch (normalizedStatus) {
      case 'pending':
        return Colors.orange.withOpacity(.12);

      case 'confirmed':
        return Colors.blue.withOpacity(.12);

      case 'preparing':
        return Colors.deepPurple.withOpacity(.12);

      case 'out_for_delivery':
        return Colors.cyan.withOpacity(.12);

      case 'delivered':
        return Colors.green.withOpacity(.12);

      case 'cancelled':
        return Colors.red.withOpacity(.12);

      default:
        return orange.withOpacity(.12);
    }
  }

  Color get textColor {
    switch (normalizedStatus) {
      case 'pending':
        return Colors.orange;

      case 'confirmed':
        return Colors.blueAccent;

      case 'preparing':
        return Colors.deepPurpleAccent;

      case 'out_for_delivery':
        return Colors.cyanAccent;

      case 'delivered':
        return Colors.greenAccent;

      case 'cancelled':
        return Colors.redAccent;

      default:
        return orange;
    }
  }

  String get formattedStatus {
    switch (normalizedStatus) {
      case 'pending':
        return 'PENDING';

      case 'confirmed':
        return 'CONFIRMED';

      case 'preparing':
        return 'PREPARING';

      case 'out_for_delivery':
        return 'OUT FOR DELIVERY';

      case 'delivered':
        return 'DELIVERED';

      case 'cancelled':
        return 'CANCELLED';

      default:
        return status
            .replaceAll('_', ' ')
            .toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        formattedStatus,
        style: TextStyle(
          color: textColor,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: .4,
        ),
      ),
    );
  }
}