import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/category_model.dart';

class CategoryClassifier {
  /// Phân loại nhóm bằng từ khóa tiếng Việt (Offline, nhanh, không tốn phí)
  static String classifyLocal(String description, bool isIncome, List<CategoryModel> categories) {
    final cleanDesc = _removeDiacritics(description.toLowerCase());
    
    // Nhóm mặc định nếu không khớp
    final defaultCategory = isIncome ? 'Thu nhập khác' : 'Chi tiêu khác';
    
    // Lọc danh sách nhóm theo loại thu nhập / chi tiêu
    final availableCats = categories.where((c) => c.type == (isIncome ? 'income' : 'expense')).toList();
    if (availableCats.isEmpty) return defaultCategory;

    // Bản đồ từ khóa đặc trưng cho các nhóm phổ biến
    final Map<String, List<String>> keywordMap = {
      'Ăn uống': [
        'an uong', 'cafe', 'ca phe', 'tra sua', 'restaurant', 'nha hang', 'com trua', 'pho', 'bun',
        'food', 'drink', 'kfc', 'lotteria', 'highlands', 'starbucks', 'banh mi', 'lau', 'nuong', 'snack',
        'trasua', 'coffe', 'banh ngọt', 'kem', 'milk tea', 'pizza', 'hamburger', 'tra chanh', 'an sang'
      ],
      'Di chuyển': [
        'di chuyen', 'xang', 'dau', 'grab', 'gojek', 'be', 'taxi', 'bus', 'xe bus', 've may bay',
        've xe', 'xe om', 'xe om', 'gui xe', 'phi cau duong', 'thue xe', 'o to', 'xe may', 'scooter'
      ],
      'Kinh doanh': [
        'kinh doanh', 'ban hang', 'doanh thu', 'tien hang', 'khach hang', 'pay', 'order', 'shopee pay',
        'momo pay', 'chuyen khoan hang', 'lai ban hang', 'sell', 'doanh so'
      ],
      'Lương': [
        'luong', 'salary', 'thuong', 'bonus', 'paycheck', 'phu cap', 'tien cong', 'payroll'
      ],
      'Nhà cửa': [
        'nha cua', 'tien dien', 'tien nuoc', 'internet', 'wifi', 'truyen hinh', 'chung cu', 'thue nha',
        'dien nuoc', 'gas', 'sua nha', 'noi that', 'rap', 'don dep'
      ],
      'Sức khỏe': [
        'suc khoe', 'benh vien', 'thuoc', 'pharmacy', 'nha khoa', 'kham benh', 'bao hiem', 'health',
        'doctor', 'vitamin', 'thuoc tay', 'nha thuoc', 'vien phi'
      ],
      'Giáo dục': [
        'giao duc', 'hoc phi', 'sach', 'khoa hoc', 'truong hoc', 'hoc hanh', 'but', 'vo', 'tuyen sinh',
        'education', 'school', 'tutor', 'gia su'
      ],
      'Mua sắm': [
        'mua sam', 'shopee', 'lazada', 'tiki', 'supermarket', 'sieu thi', 'vinmart', 'winmart',
        'bach hoa xanh', 'quan ao', 'thoi trang', 'shopping', 'store', 'mall', 'tivi', 'tu lanh', 'dien thoai'
      ],
      'Giải trí': [
        'giai tri', 'netflix', 'spotify', 'youtube', 'rap chieu phim', 'cgv', 'game', 'nap game',
        'du lich', 'khach san', 'resort', 'karaoke', 'bar', 'club', 'concert'
      ]
    };

    // 1. Tìm kiếm theo bộ từ khóa đặc trưng trước
    String? matchedConcept;
    int maxMatchLength = 0;
    
    keywordMap.forEach((concept, keywords) {
      for (var keyword in keywords) {
        if (cleanDesc.contains(keyword)) {
          if (keyword.length > maxMatchLength) {
            maxMatchLength = keyword.length;
            matchedConcept = concept;
          }
        }
      }
    });

    if (matchedConcept != null) {
      // Tìm nhóm của người dùng khớp nhất với khái niệm tìm thấy
      final matchedCat = availableCats.firstWhere(
        (c) => _compareNormalized(c.name, matchedConcept!),
        orElse: () => availableCats.first,
      );
      if (_compareNormalized(matchedCat.name, matchedConcept!)) {
        return matchedCat.name;
      }
    }

    // 2. Tìm kiếm khớp trực tiếp với tên nhóm của người dùng
    for (var cat in availableCats) {
      final normCatName = _removeDiacritics(cat.name.toLowerCase());
      if (normCatName.length > 2 && cleanDesc.contains(normCatName)) {
        return cat.name;
      }
    }

    // 3. Kiểm tra các nhóm Vay/Nợ đặc thù
    final loanCats = categories.where((c) => c.type == 'loan').toList();
    if (loanCats.isNotEmpty) {
      final loanKeywords = ['vay', 'muon', 'no', 'tra nợ', 'tra no'];
      if (loanKeywords.any((kw) => cleanDesc.contains(kw))) {
        if (cleanDesc.contains('cho vay') || cleanDesc.contains('cho muon')) {
          final target = loanCats.firstWhere((c) => c.id == 'loan_2' || c.name.contains('Cho'), orElse: () => loanCats.first);
          return target.name;
        } else {
          final target = loanCats.firstWhere((c) => c.id == 'loan_1' || c.name.contains('Đi') || c.name.contains('Nhận'), orElse: () => loanCats.first);
          return target.name;
        }
      }
    }

    // Trả về nhóm đầu tiên thuộc phân loại (hoặc Thu nhập khác / Chi tiêu khác)
    final matchedDefault = availableCats.firstWhere(
      (c) => c.name.contains('khác') || c.name.contains('Khác'),
      orElse: () => availableCats.first,
    );
    return matchedDefault.name;
  }

  /// Phân loại nhóm bằng Gemini AI v1.5 Flash (Nếu có API Key cấu hình)
  static Future<String> classifyWithAi({
    required String description,
    required bool isIncome,
    required List<CategoryModel> categories,
  }) async {
    final defaultCat = isIncome ? 'Thu nhập khác' : 'Chi tiêu khác';
    final availableCats = categories.where((c) => c.type == (isIncome ? 'income' : 'expense')).toList();
    if (availableCats.isEmpty) return defaultCat;

    final settingsBox = Hive.box('settings_box');
    var apiKey = settingsBox.get('gemini_api_key', defaultValue: '') as String;

    // Nếu không có API Key hoặc API Key không hợp lệ (không bắt đầu bằng AIzaSy), tự động chuyển sang phân loại Offline bằng từ khóa
    if (apiKey.isEmpty || !apiKey.startsWith('AIzaSy')) {
      return classifyLocal(description, isIncome, categories);
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
      );

      final categoryListStr = availableCats.map((c) => '- "${c.name}"').join('\n');
      final prompt = '''
Bạn là trợ lý ảo phân tích tài chính. Hãy phân loại giao dịch sau vào MỘT nhóm phù hợp nhất từ danh sách cho sẵn.

Thông tin giao dịch:
- Nội dung giao dịch: "$description"
- Phân loại gốc: ${isIncome ? "Thu nhập (Cộng tiền vào ví)" : "Chi tiêu (Trừ tiền khỏi ví)"}

Danh sách nhóm được chọn:
$categoryListStr

Yêu cầu cực kỳ quan trọng:
1. CHỈ TRẢ VỀ duy nhất tên nhóm đã chọn (không có dấu ngoặc kép, không giải thích, không viết thêm chữ nào khác).
2. Tên nhóm được chọn phải chính xác tuyệt đối như trong danh sách trên.
3. Nếu không có nhóm nào phù hợp, hãy trả về nhóm có chữ "khác" hoặc nhóm đầu tiên.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final resultText = response.text?.trim() ?? '';
      
      // Kiểm tra xem kết quả có khớp chính xác với nhóm nào không
      for (var cat in availableCats) {
        if (cat.name.toLowerCase() == resultText.toLowerCase() || 
            resultText.toLowerCase().contains(cat.name.toLowerCase())) {
          return cat.name;
        }
      }
      
      // Nếu AI trả về không khớp tuyệt đối, chạy local để bảo đảm an toàn
      return classifyLocal(description, isIncome, categories);
    } catch (e) {
      print('Lỗi gọi Gemini AI phân loại: $e. Sử dụng phân loại offline.');
      return classifyLocal(description, isIncome, categories);
    }
  }

  // Loại bỏ dấu tiếng Việt để so sánh chính xác hơn
  static String _removeDiacritics(String str) {
    const withDiacritics = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđÀÁẠẢÃÂẦẤẬẨẪĂẰẮẶẲẴÈÉẸẺẼÊỀẾỆỂỄÌÍỊỈĨÒÓỌỎÕÔỒỐỘỔỖƠỜỚỢỞỠÙÚỤỦŨƯỪỨỰỬỮỲÝỸỶỸĐ';
    const withoutDiacritics = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyydAAAAAAAAAAAAAAAAAEEEEEEEEEEEIIIIIOOOOOOOOOOOOOOOOOOUUUUUUUUUUUYYYYYD';

    var result = str;
    for (int i = 0; i < withDiacritics.length; i++) {
      result = result.replaceAll(withDiacritics[i], withoutDiacritics[i]);
    }
    return result;
  }

  static bool _compareNormalized(String s1, String s2) {
    final n1 = _removeDiacritics(s1.toLowerCase());
    final n2 = _removeDiacritics(s2.toLowerCase());
    return n1 == n2 || n1.contains(n2) || n2.contains(n1);
  }
}
