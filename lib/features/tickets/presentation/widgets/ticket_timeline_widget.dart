import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';

class TicketTimelineWidget extends StatelessWidget {
  final String currentStatus;

  const TicketTimelineWidget({super.key, required this.currentStatus});

  @override
  Widget build(BuildContext context) {
    final normalized = currentStatus.toLowerCase();
    final isCancelledOrRejected =
        normalized == 'cancelled' || normalized == 'rejected';

    int currentStep = 1;
    switch (normalized) {
      case 'open':
      case 'submitted':
      case 'pending':
      case 'pending_payment':
        currentStep = 1;
        break;
      case 'in_progress':
      case 'processing':
      case 'waiting_for_payment':
        currentStep = 2;
        break;
      case 'answered':
      case 'completed':
      case 'done':
      case 'resolved':
      case 'closed':
      case 'cancelled':
      case 'rejected':
        currentStep = 3;
        break;
      default:
        currentStep = 1;
    }

    final finalLabel = normalized == 'cancelled'
        ? 'لغو شده'
        : normalized == 'rejected'
        ? 'رد شده'
        : 'پایان یافته';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        border: Border(
          bottom: BorderSide(color: AppTheme.borderSubtle(context)),
        ),
      ),
      child: Row(
        children: [
          _buildStep(context, 1, 'ثبت شده', currentStep >= 1, currentStep == 1, false),
          _buildConnector(context, currentStep >= 2, false),
          _buildStep(
            context,
            2,
            'در حال بررسی',
            currentStep >= 2,
            currentStep == 2,
            false,
          ),
          _buildConnector(context, currentStep >= 3, isCancelledOrRejected),
          _buildStep(
            context,
            3,
            finalLabel,
            currentStep >= 3,
            currentStep == 3,
            isCancelledOrRejected,
          ),
        ],
      ),
    );
  }

  Widget _buildStep(
    BuildContext context,
    int step,
    String label,
    bool isActive,
    bool isCurrent,
    bool isError,
  ) {
    final activeColor = isError ? Colors.red : AppTheme.snappPrimary;
    return Expanded(
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isActive ? activeColor : AppTheme.surfaceSubtle(context),
              shape: BoxShape.circle,
              boxShadow: isCurrent
                  ? [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.4),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: isActive
                  ? Icon(
                      isError ? Icons.close : Icons.check,
                      color: Colors.white,
                      size: 18,
                    )
                  : Text(
                      '$step',
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              color: isActive
                  ? (isError ? Colors.red : AppTheme.textPrimary(context))
                  : AppTheme.textSecondary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildConnector(BuildContext context, bool isActive, bool isError) {
    return Expanded(
      child: Container(
        height: 2,
        color: isActive
            ? (isError ? Colors.red.shade300 : AppTheme.snappPrimary)
            : AppTheme.borderSubtle(context),
        margin: const EdgeInsets.only(bottom: 20),
      ),
    );
  }
}
