import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/category_model.dart';
import 'package:my_first_app/category_classifier.dart';
import 'package:my_first_app/notification_handler.dart';
import 'package:my_first_app/wallet.dart';

void main() {
  group('BankNotificationParser Tests', () {
    test('Should parse income notification correctly', () {
      const msg = 'BIDV: +50,000 VND. ND: Chuyen khoan tu BUI THI PHUONG HIEN';
      final parsed = BankNotificationParser.parse(msg);
      
      expect(parsed, isNotNull);
      expect(parsed!.amount, 50000.0);
      expect(parsed.isIncome, true);
      expect(parsed.description, contains('Chuyen khoan tu BUI THI PHUONG HIEN'));
    });

    test('Should parse expense notification correctly', () {
      const msg = 'Momo: thanh toan hoa don -120.000d cho AhaMove';
      final parsed = BankNotificationParser.parse(msg);
      
      expect(parsed, isNotNull);
      expect(parsed!.amount, 120000.0);
      expect(parsed.isIncome, false);
      expect(parsed.description, contains('thanh toan hoa don -120.000d cho AhaMove'));
    });

    test('Should parse BIDV low amount interest payment notification correctly', () {
      const msg = 'Thông báo BIDV\n'
          'Thời gian giao dịch: 01:35 27/06/2026.\n'
          'Tài khoản thanh toán: 8806072012\n'
          'Số tiền GD: +30 VND\n'
          'Số dư cuối: 109,968 VND\n'
          'Nội dung giao dịch: Thanh toan lai thang 06/2026\n'
          'Mã giao dịch: 000232fK-8A9tMtDyD';
      final parsed = BankNotificationParser.parse(msg);
      
      expect(parsed, isNotNull);
      expect(parsed!.amount, 30.0);
      expect(parsed.isIncome, true);
      expect(parsed.description, contains('Thanh toan lai thang 06/2026'));
    });

    test('Should parse VETC notification correctly', () {
      const msg = 'Số tiền -10.000đ. Số dư sau giao dịch 32.261đ. Rút thành công số tiền 10.000đ về ngân hàng BIDV';
      final parsed = BankNotificationParser.parse(msg);
      
      expect(parsed, isNotNull);
      expect(parsed!.amount, 10000.0);
      expect(parsed.isIncome, false);
    });

    test('Should return null for non-bank messages', () {
      const msg = 'Hello, how are you?';
      final parsed = BankNotificationParser.parse(msg);
      
      expect(parsed, isNull);
    });

    test('Should match wallet name correctly based on notification bank keywords', () {
      final wallets = [
        Wallet(id: 'w_vcb', name: 'Ví Vietcombank', initialAmount: 0, iconCode: 0),
        Wallet(id: 'w_bidv', name: 'BIDV Account', initialAmount: 0, iconCode: 0),
        Wallet(id: 'w_momo', name: 'Ví Momo', initialAmount: 0, iconCode: 0),
        Wallet(id: 'w_mb', name: 'MB', initialAmount: 0, iconCode: 0),
      ];

      // Test Vietcombank matching
      final matchVcb = BankNotificationParser.findMatchingWalletId(
        packageName: 'com.vietcombank.phone',
        notificationText: 'TK 123456: +200,000 VND. ND: Nhan luong...',
        wallets: wallets,
      );
      expect(matchVcb, 'w_vcb');

      // Test BIDV matching
      final matchBidv = BankNotificationParser.findMatchingWalletId(
        packageName: 'com.vnpay.bidv',
        notificationText: 'BIDV: -50,000 VND. ND: Cafe...',
        wallets: wallets,
      );
      expect(matchBidv, 'w_bidv');

      // Test Momo matching
      final matchMomo = BankNotificationParser.findMatchingWalletId(
        packageName: 'vn.momo.platform',
        notificationText: 'Momo: thanh toan don hang AhaMove...',
        wallets: wallets,
      );
      expect(matchMomo, 'w_momo');

      // Test no match
      final matchNone = BankNotificationParser.findMatchingWalletId(
        packageName: 'com.google.android.talk',
        notificationText: 'Agribank: +1,000,000 VND',
        wallets: wallets,
      );
      expect(matchNone, isNull);

      // Test package name matching prioritization (e.g. vn.com.vetc.app with BIDV in text matches VETC)
      final walletsWithVetc = [
        Wallet(id: 'w_bidv', name: 'BIDV', initialAmount: 0, iconCode: 0),
        Wallet(id: 'w_vetc', name: 'VETC', initialAmount: 0, iconCode: 0),
      ];
      final matchVetcPackage = BankNotificationParser.findMatchingWalletId(
        packageName: 'vn.com.vetc.app',
        notificationText: 'Số tiền -10.000đ. Rút thành công về ngân hàng BIDV',
        wallets: walletsWithVetc,
      );
      expect(matchVetcPackage, 'w_vetc');

      // Test short abbreviation collision prevention: "mb" should not match in "vietcombank"
      final matchNoCollision = BankNotificationParser.findMatchingWalletId(
        packageName: 'com.vietcombank.phone',
        notificationText: 'Vietcombank: +100,000 VND',
        wallets: wallets,
      );
      expect(matchNoCollision, 'w_vcb'); // Should NOT match "w_mb" even though "vietcombank" contains "mb"

      // Test adjacent digits case: "tai khoan vcb123456789" with wallet "VCB"
      final walletsShortName = [
        Wallet(id: 'w_vcb_short', name: 'VCB', initialAmount: 0, iconCode: 0),
        Wallet(id: 'w_bidv_short', name: 'BIDV', initialAmount: 0, iconCode: 0),
      ];
      final matchAdjacentDigits = BankNotificationParser.findMatchingWalletId(
        packageName: 'com.google.android.talk',
        notificationText: 'tai khoan vcb123456789 +100,000 VND',
        wallets: walletsShortName,
      );
      expect(matchAdjacentDigits, 'w_vcb_short');
    });
  });

  group('CategoryClassifier Tests', () {
    final categories = [
      CategoryModel(id: 'inc_1', name: 'Lương', type: 'income'),
      CategoryModel(id: 'inc_2', name: 'Kinh doanh', type: 'income'),
      CategoryModel(id: 'exp_1', name: 'Ăn uống', type: 'expense'),
      CategoryModel(id: 'exp_2', name: 'Di chuyển', type: 'expense'),
      CategoryModel(id: 'exp_3', name: 'Mua sắm', type: 'expense'),
      CategoryModel(id: 'loan_1', name: 'Đi vay', type: 'loan'),
      CategoryModel(id: 'loan_2', name: 'Cho vay', type: 'loan'),
    ];

    test('Should classify food-related messages to "Ăn uống"', () {
      final category = CategoryClassifier.classifyLocal(
        'Thanh toan Highlands Coffee 55k',
        false,
        categories,
      );
      expect(category, 'Ăn uống');
    });

    test('Should classify transport-related messages to "Di chuyển"', () {
      final category = CategoryClassifier.classifyLocal(
        'Giao dịch GrabRide 22.000đ',
        false,
        categories,
      );
      expect(category, 'Di chuyển');
    });

    test('Should classify salary-related messages to "Lương"', () {
      final category = CategoryClassifier.classifyLocal(
        'Tien luong thang 06',
        true,
        categories,
      );
      expect(category, 'Lương');
    });

    test('Should classify shopping-related messages to "Mua sắm"', () {
      final category = CategoryClassifier.classifyLocal(
        'Thanh toan don hang Shopee 250k',
        false,
        categories,
      );
      expect(category, 'Mua sắm');
    });
  });
}
