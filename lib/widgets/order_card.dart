import 'package:flutter/material.dart';

import 'status_badge.dart';

class OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final VoidCallback? onTap;

  const OrderCard({
    super.key,
    required this.order,
    this.onTap,
  });

  static const Color cardBlack = Color(0xFF151515);
  static const Color orange = Color(0xFFFF6A00);
  static const Color white = Colors.white;
  static const Color grey = Color(0xFF9E9E9E);
  static const Color border = Color(0xFF292929);

  String _shortOrderId(String id) {
    if (id.length <= 8) {
      return id.toUpperCase();
    }

    return id.substring(0, 8).toUpperCase();
  }

  String _formatTotal(dynamic value) {
    if (value == null) {
      return '0';
    }

    if (value is num) {
      return value.toStringAsFixed(0);
    }

    return value.toString();
  }

  String _normalizeStatus(dynamic value) {
    final String status =
        value?.toString().trim().toLowerCase() ?? 'pending';

    switch (status) {
      case 'pending':
        return 'pending';

      case 'confirmed':
        return 'confirmed';

      case 'preparing':
        return 'preparing';

      case 'out for delivery':
      case 'out_for_delivery':
        return 'out_for_delivery';

      case 'delivered':
        return 'delivered';

      case 'cancelled':
      case 'canceled':
        return 'cancelled';

      default:
        return status.replaceAll(' ', '_');
    }
  }

  @override
  Widget build(BuildContext context) {
    final String id =
        order['id']?.toString() ?? 'Unknown';

    final String status =
        _normalizeStatus(order['status']);

    final String address =
        order['delivery_address']?.toString() ??
            'No address';

    final String phone =
        order['phone']?.toString() ??
            'No phone';

    final String total =
        _formatTotal(order['total_amount']);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardBlack,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: border,
            ),
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'ORDER #${_shortOrderId(id)}',
                      style: const TextStyle(
                        color: white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),

                  StatusBadge(
                    status: status,
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: orange,
                    size: 18,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      address,
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: grey,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 9),

              Row(
                children: [
                  const Icon(
                    Icons.phone_outlined,
                    color: orange,
                    size: 17,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      phone,
                      overflow:
                          TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: grey,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 13),

              const Divider(
                color: border,
                height: 1,
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  const Text(
                    'Order Total',
                    style: TextStyle(
                      color: grey,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const Spacer(),

                  Text(
                    'Rs. $total',
                    style: const TextStyle(
                      color: orange,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  const SizedBox(width: 10),

                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white38,
                    size: 13,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}