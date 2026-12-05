class AppStrings {
  final bool isArabic;
  const AppStrings(this.isArabic);

  String get appTitle => 'CardioPTT';
  String get disclaimer => isArabic
      ? 'تقدير تعليمي فقط. ليس جهازاً طبياً.'
      : 'Educational estimate only. Not a medical device.';

  // Nav
  String get navMonitor => isArabic ? 'المراقبة' : 'Monitor';
  String get navHistory => isArabic ? 'السجل' : 'History';
  String get navCalibrate => isArabic ? 'المعايرة' : 'Calibrate';
  String get navSettings => isArabic ? 'الإعدادات' : 'Settings';

  // Status chips
  String get ecgLeads => isArabic ? 'أقطاب ECG' : 'ECG Leads';
  String get ppgSignal => isArabic ? 'إشارة PPG' : 'PPG Signal';
  String get bluetooth => isArabic ? 'البلوتوث' : 'Bluetooth';
  String get ok => isArabic ? 'جيد' : 'OK';
  String get leadOff => isArabic ? 'مفصول' : 'Lead-Off';
  String get noFinger => isArabic ? 'لا يوجد إصبع' : 'No Finger';
  String get weakSignal => isArabic ? 'ضعيفة' : 'Weak';
  String get connected => isArabic ? 'متصل' : 'Connected';
  String get disconnected => isArabic ? 'غير متصل' : 'Disconnected';
  String get scanning => isArabic ? 'جاري البحث...' : 'Scanning...';
  String get demoMode => isArabic ? 'وضع تجريبي' : 'Demo Mode';

  // Buttons
  String get start => isArabic ? 'بدء' : 'START';
  String get stop => isArabic ? 'إيقاف' : 'STOP';
  String get freeze => isArabic ? 'تجميد' : 'FREEZE';
  String get resume => isArabic ? 'استئناف' : 'RESUME';
  String get calibrate => isArabic ? 'معايرة' : 'CALIBRATE';
  String get exportCsv => isArabic ? 'تصدير CSV' : 'EXPORT CSV';
  String get saveSession => isArabic ? 'حفظ الجلسة' : 'SAVE SESSION';
  String get connect => isArabic ? 'اتصال' : 'Connect';
  String get disconnect => isArabic ? 'قطع الاتصال' : 'Disconnect';
  String get scanDevices => isArabic ? 'بحث عن أجهزة BLE' : 'Scan BLE Devices';
  String get stopScan => isArabic ? 'إيقاف البحث' : 'Stop Scan';
  String get testBeep => isArabic ? 'اختبار البازر' : 'Test Buzzer';

  // Metrics
  String get heartRate => isArabic ? 'معدل النبض (HR)' : 'Heart Rate (HR)';
  String get spo2 => isArabic ? 'الأكسجين (SpO2)' : 'Oxygen (SpO2)';
  String get ptt => isArabic ? 'زمن عبور النبضة (PTT)' : 'Pulse Transit Time (PTT)';
  String get estimatedBp => isArabic ? 'الضغط التقديري (BP)' : 'Estimated BP';
  String get hrv => isArabic ? 'انتظام النبض (HRV)' : 'HRV (RMSSD)';
  String get notCalibrated => isArabic ? 'غير معاير' : 'Not calibrated';
  String get bpm => isArabic ? 'نبضة/د' : 'bpm';
  String get mmhg => 'mmHg';
  String get ms => 'ms';

  // Alerts
  String get alertLeadOff => isArabic
      ? 'تنبيه: أحد أقطاب تخطيط القلب (RA/LA) مفصول!'
      : 'ALERT: ECG electrode lead-off detected!';
  String get alertNoFinger => isArabic
      ? 'تنبيه: ضع إصبعك على حساس MAX30102'
      : 'ALERT: Finger removed from MAX30102 sensor';
  String get alertBadSignal => isArabic
      ? 'تنبيه: جودة الإشارة ضعيفة — اثبت يدك'
      : 'ALERT: Poor signal quality — keep still';
  String get alertOutOfRange => isArabic
      ? 'تنبيه: قراءة خارج النطاق الطبيعي!'
      : 'ALERT: Vital sign reading out of normal range!';

  // Calibration
  String get calibrationTitle => isArabic ? 'معايرة ضغط الدم بالانحدار الخطي' : 'Linear Regression BP Calibration';
  String get calibrationSubtitle => isArabic
      ? 'أدخل 3 قراءات على الأقل من جهاز ضغط حقيقي مع قيمة PTT في نفس اللحظة (BP = a + b × PTT).'
      : 'Enter 3+ cuff blood pressure readings paired with live PTT (BP = a + b × PTT).';
  String get systolic => isArabic ? 'الضغط الانقباضي (Systolic)' : 'Systolic (mmHg)';
  String get diastolic => isArabic ? 'الضغط الانبساطي (Diastolic)' : 'Diastolic (mmHg)';
  String get pttValue => isArabic ? 'قيمة PTT (مللي ثانية)' : 'PTT (ms)';
  String get captureLivePtt => isArabic ? 'التقاط PTT الحالي' : 'Capture Live PTT';
  String get addPoint => isArabic ? 'إضافة قراءة' : 'Add Reading';
  String get fitModel => isArabic ? 'حساب وحفظ المعايرة' : 'Fit & Save Calibration';
  String get clearPoints => isArabic ? 'مسح النقاط' : 'Clear Points';
  String get needMorePoints => isArabic ? 'مطلوب 3 قراءات على الأقل' : 'At least 3 readings required';
  String get activeModel => isArabic ? 'معادلة المعايرة النشطة' : 'Active Calibration Model';

  // History
  String get historyTitle => isArabic ? 'سجل الجلسات المحفوظة' : 'Saved Sessions History';
  String get noSessions => isArabic ? 'لا توجد جلسات محفوظة بعد.' : 'No saved sessions yet.';
  String get exportAllCsv => isArabic ? 'تصدير السجل CSV' : 'Export All CSV';
  String get sessionSaved => isArabic ? 'تم حفظ الجلسة في قاعدة البيانات.' : 'Session saved to SQLite.';
  String get csvExported => isArabic ? 'تم تصدير ملف CSV:' : 'CSV exported to:';

  // Settings
  String get language => isArabic ? 'اللغة' : 'Language';
  String get userProfile => isArabic ? 'ملف المستخدم (للمعايرة)' : 'User Profile (for Calibration)';
  String get addUser => isArabic ? 'إضافة مستخدم' : 'Add User';
  String get buzzerAlerts => isArabic ? 'تنبيهات بازر الـ ESP32' : 'ESP32 Buzzer Alerts';
  String get simulatorToggle => isArabic ? 'تشغيل وضع المحاكاة التجريبي' : 'Enable Demo Simulator';
  String get simulatorHint => isArabic
      ? 'يولّد إشارات ECG وPPG واقعية لاختبار التطبيق بدون توصيل ESP32'
      : 'Generates synthetic ECG & PPG waveforms to test the app without hardware';
}
