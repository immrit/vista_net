import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import '../../../../config/app_assets.dart';
import '../../../../config/app_theme.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/vista_ui.dart';
import '../providers/auth_provider.dart';
import 'registration_screen.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  final String phoneNumber;

  const OtpVerificationScreen({super.key, required this.phoneNumber});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  int _resendTimer = 60;
  bool _canResend = false;
  bool _isResending = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    try {
      _otpController.dispose();
    } catch (_) {}
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    _resendTimer = 60;
    _canResend = false;
    if (mounted) setState(() {});

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_resendTimer > 0) {
          _resendTimer--;
        } else {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _verifyCode() async {
    if (!mounted) return;
    if (_otpController.text.length != 5) return;

    final otpCode = PersianUtils.toEnglishDigits(_otpController.text);
    FocusScope.of(context).unfocus();
    ref.read(authProvider.notifier).clearError();

    final result = await ref
        .read(authProvider.notifier)
        .verifyOtp(widget.phoneNumber, otpCode);

    if (!mounted) return;

    switch (result) {
      case 'success':
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      case 'user_not_found':
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                RegistrationScreen(phoneNumber: widget.phoneNumber),
          ),
        );
        break;
      case 'error':
      default:
        final error = ref.read(authProvider).error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error ?? 'کد تایید نامعتبر است'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        break;
    }
  }

  Future<void> _resendCode() async {
    if (!_canResend) return;
    setState(() => _isResending = true);

    final success = await ref
        .read(authProvider.notifier)
        .sendOtp(widget.phoneNumber);

    if (!mounted) return;
    setState(() => _isResending = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('کد تایید مجدداً ارسال شد'),
          backgroundColor: AppTheme.snappPrimary,
        ),
      );
      _startResendTimer();
    } else {
      final error = ref.read(authProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'خطا در ارسال مجدد'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.isLoading;
    final dark = AppTheme.isDark(context);

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.deepForest,
                    AppTheme.snappSecondary,
                    AppTheme.snappPrimary,
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(34),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: CustomPaint(
                      painter: VistaPatternPainter(color: Color(0x18FFFFFF)),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                      child: Column(
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Container(
                            width: 86,
                            height: 86,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                            ),
                            child: Image.asset(
                              AppAssets.otpIllustrator,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.sms_rounded,
                                size: 42,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'تایید شماره موبایل',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceCard(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.borderSubtle(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'کد ۵ رقمی ارسال‌شده به شماره زیر را وارد کنید:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.textSecondary(context),
                        fontFamily: AppTheme.persianFont,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          PersianUtils.toPersianDigits(widget.phoneNumber),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: AppTheme.textPrimary(context),
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.edit_rounded, size: 15),
                        label: const Text('تغییر شماره'),
                        style: TextButton.styleFrom(
                          backgroundColor:
                              AppTheme.snappPrimary.withValues(alpha: 0.1),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                    if (authState.debugOtpCode != null &&
                        authState.debugOtpCode!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.accentAmber.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.accentAmber.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'کد آزمایشی: ${PersianUtils.toPersianDigits(authState.debugOtpCode!)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.accentAmber,
                            fontWeight: FontWeight.bold,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: PinCodeTextField(
                        appContext: context,
                        length: 5,
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        animationType: AnimationType.scale,
                        pinTheme: PinTheme(
                          shape: PinCodeFieldShape.box,
                          borderRadius: BorderRadius.circular(14),
                          fieldHeight: 58,
                          fieldWidth: 50,
                          activeFillColor: AppTheme.surfaceCard(context),
                          inactiveFillColor: AppTheme.surfaceSubtle(context),
                          selectedFillColor:
                              AppTheme.snappPrimary.withValues(alpha: 0.12),
                          activeColor: AppTheme.snappPrimary,
                          inactiveColor: dark
                              ? AppTheme.darkBorder
                              : AppTheme.cardBorderLight,
                          selectedColor: AppTheme.snappPrimary,
                        ),
                        enableActiveFill: true,
                        textStyle: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                        onCompleted: (value) {
                          if (mounted && !isLoading && value.length == 5) {
                            _verifyCode();
                          }
                        },
                        onChanged: (_) {},
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: isLoading ? null : _verifyCode,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text('تایید و ورود'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'کد را دریافت نکردید؟',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary(context),
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed:
                              _canResend && !_isResending ? _resendCode : null,
                          child: _isResending
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _canResend
                                      ? 'ارسال مجدد'
                                      : 'ارسال مجدد (${PersianUtils.toPersianDigits('$_resendTimer')})',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _canResend
                                        ? AppTheme.snappPrimary
                                        : AppTheme.textSecondary(context),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
