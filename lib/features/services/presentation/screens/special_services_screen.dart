import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../../config/app_theme.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/vista_ui.dart';
import '../../../documents/presentation/screens/documents_screen.dart';

class SpecialServicesScreen extends StatefulWidget {
  const SpecialServicesScreen({super.key});

  @override
  State<SpecialServicesScreen> createState() => _SpecialServicesScreenState();
}

class _SpecialServicesScreenState extends State<SpecialServicesScreen> {
  final _cardController = TextEditingController();
  final _nationalIdController = TextEditingController();
  String? _detectedBank;
  bool? _nationalIdValid;
  DateTime _selectedGregorian = DateTime(1996, 1, 1);

  static const Map<String, String> _binToBank = {
    '603799': 'بانک ملی ایران',
    '589210': 'بانک سپه',
    '627648': 'بانک توسعه صادرات',
    '627961': 'بانک صنعت و معدن',
    '603770': 'بانک کشاورزی',
    '628023': 'بانک مسکن',
    '627760': 'پست بانک ایران',
    '502908': 'بانک توسعه تعاون',
    '627412': 'بانک اقتصاد نوین',
    '622106': 'بانک پارسیان',
    '502229': 'بانک پاسارگاد',
    '627488': 'بانک کارآفرین',
    '621986': 'بانک سامان',
    '639346': 'بانک سینا',
    '639607': 'بانک سرمایه',
    '636214': 'بانک آینده',
    '502806': 'بانک شهر',
    '504706': 'بانک شهر',
    '502938': 'بانک دی',
    '603769': 'بانک صادرات ایران',
    '610433': 'بانک ملت',
    '627353': 'بانک تجارت',
    '585983': 'بانک تجارت',
    '589463': 'بانک رفاه کارگران',
    '627381': 'بانک انصار (سپه)',
    '639599': 'بانک قوامین (سپه)',
    '505785': 'بانک ایران‌زمین',
    '505416': 'بانک گردشگری',
    '606373': 'بانک قرض‌الحسنه مهر ایران',
    '504172': 'بانک قرض‌الحسنه رسالت',
    '636949': 'بانک حکمت ایرانیان',
    '505801': 'موسسه ملل',
    '62198619': 'بلوبانک (سامان)',
  };

  @override
  void dispose() {
    _cardController.dispose();
    _nationalIdController.dispose();
    super.dispose();
  }

  void _onCardChanged(String raw) {
    final digits = PersianUtils.toEnglishDigits(raw).replaceAll(RegExp(r'\D'), '');
    String? match;
    if (digits.length >= 8 && _binToBank.containsKey(digits.substring(0, 8))) {
      match = _binToBank[digits.substring(0, 8)];
    } else if (digits.length >= 6) {
      match = _binToBank[digits.substring(0, 6)] ?? 'بانک نامشخص';
    }
    setState(() => _detectedBank = match);
  }

  void _onNationalIdChanged(String raw) {
    final digits = PersianUtils.toEnglishDigits(raw).replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      setState(() => _nationalIdValid = null);
      return;
    }
    if (RegExp(r'^(\d)\1{9}$').hasMatch(digits)) {
      setState(() => _nationalIdValid = false);
      return;
    }
    final check = int.parse(digits[9]);
    var sum = 0;
    for (var i = 0; i < 9; i++) {
      sum += int.parse(digits[i]) * (10 - i);
    }
    final rem = sum % 11;
    final valid = (rem < 2 && check == rem) || (rem >= 2 && check == 11 - rem);
    setState(() => _nationalIdValid = valid);
  }

  @override
  Widget build(BuildContext context) {
    final jalaliBirth = Jalali.fromDateTime(_selectedGregorian);
    final now = DateTime.now();
    var ageYears = now.year - _selectedGregorian.year;
    if (now.month < _selectedGregorian.month ||
        (now.month == _selectedGregorian.month &&
            now.day < _selectedGregorian.day)) {
      ageYears--;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('ابزارهای کاربردی ویژه')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
        children: [
          const VistaSectionHeader(
            title: 'ابزارهای سریع روزمره',
            subtitle: 'بدون نیاز به اینترنت یا انتظار — محاسبه فوری',
            icon: Icons.auto_awesome_rounded,
            accentColor: AppTheme.accentViolet,
          ),
          const SizedBox(height: 14),

          // Tool 1: Iranian Bank Detector from Card Number
          _ToolCard(
            icon: Icons.credit_card_rounded,
            accent: AppTheme.accentBlue,
            title: 'تشخیص بانک از شماره کارت',
            subtitle: '۶ رقم اول (یا کل شماره کارت) را وارد کنید',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: _cardController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(16),
                    ],
                    onChanged: _onCardChanged,
                    decoration: const InputDecoration(
                      hintText: '6037 99xx xxxx xxxx',
                      prefixIcon: Icon(Icons.credit_card_outlined),
                    ),
                  ),
                ),
                if (_detectedBank != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.accentBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_rounded,
                          color: AppTheme.accentBlue,
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _detectedBank!,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary(context),
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Tool 2: Official National ID Checksum Validator
          _ToolCard(
            icon: Icons.badge_rounded,
            accent: AppTheme.snappPrimary,
            title: 'بررسی صحت کد ملی',
            subtitle: 'کنترل ساختار ریاضی کد ملی ۱۰ رقمی پیش از ثبت نام‌ها',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    controller: _nationalIdController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    onChanged: _onNationalIdChanged,
                    decoration: const InputDecoration(
                      hintText: '0012345678',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                    ),
                  ),
                ),
                if (_nationalIdValid != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: (_nationalIdValid!
                              ? AppTheme.snappPrimary
                              : AppTheme.accentRose)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _nationalIdValid!
                              ? Icons.check_circle_rounded
                              : Icons.error_rounded,
                          color: _nationalIdValid!
                              ? AppTheme.snappPrimary
                              : AppTheme.accentRose,
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _nationalIdValid!
                              ? 'کد ملی از نظر ساختاری معتبر است'
                              : 'کد ملی واردشده نامعتبر است',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _nationalIdValid!
                                ? AppTheme.snappPrimary
                                : AppTheme.accentRose,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Tool 3: Shamsi / Gregorian Date Converter & Age Calculator
          _ToolCard(
            icon: Icons.calendar_month_rounded,
            accent: AppTheme.accentAmber,
            title: 'تبدیل تاریخ و محاسبه سن دقیق',
            subtitle: 'مفید برای فرم‌های استخدامی، گذرنامه و دانشگاهی',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedGregorian,
                      firstDate: DateTime(1930),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() => _selectedGregorian = picked);
                    }
                  },
                  icon: const Icon(Icons.date_range_rounded),
                  label: const Text('انتخاب تاریخ میلادی'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'شمسی: ${PersianUtils.toPersianDigits('${jalaliBirth.year}/${jalaliBirth.month.toString().padLeft(2, '0')}/${jalaliBirth.day.toString().padLeft(2, '0')}')}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'میلادی: ${_selectedGregorian.year}/${_selectedGregorian.month.toString().padLeft(2, '0')}/${_selectedGregorian.day.toString().padLeft(2, '0')}  •  سن: ${PersianUtils.toPersianDigits('$ageYears')} سال',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Shortcut to Documents Vault
          ScaleOnTap(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DocumentsScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.snappSecondary, AppTheme.snappPrimary],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.folder_special_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'گاوصندوق مدارک من',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'مدارک پرکاربرد خود را برای استفاده سریع در فرم‌ها ذخیره کنید',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final Widget child;

  const _ToolCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                        color: AppTheme.textPrimary(context),
                        fontFamily: AppTheme.persianFont,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                        fontFamily: AppTheme.persianFont,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
