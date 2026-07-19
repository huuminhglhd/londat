import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/category_model.dart';

/// Lớp hỗ trợ quản lý và tạo nhóm bằng code.
/// Bạn có thể chỉnh sửa hàm [createDemoCategories] dưới đây để tạo các nhóm mong muốn.
class CategoryHelper {
  
  /// Hàm tạo nhóm mẫu bằng code. 
  /// Bạn có thể sửa tên nhóm, loại nhóm, icon,... ở đây.
  static void createDemoCategories() {
    final catBox = Hive.box('categories_box');
    
    // 1. Tải danh sách nhóm hiện tại từ Hive
    List<CategoryModel> categories = [];
    var rawData = catBox.get('category_models');
    if (rawData != null) {
      categories = (rawData as List)
          .map((e) => CategoryModel.fromMap(e as Map))
          .toList();
    }

    // 2. Định nghĩa các nhóm mới bạn muốn thêm. 
    // Hãy sửa/thêm bớt các nhóm này theo ý bạn:
    final List<CategoryModel> newCategoriesToAdd = [
      CategoryModel(
        id: 'custom_game', // ID tự đặt (nên là duy nhất)
        name: 'Chơi Game', // Tên nhóm
        type: 'expense',   // Loại: 'expense' (chi tiêu), 'income' (thu nhập), 'loan' (cho vay/nợ)
        iconCode: 0xe5f8,  // Icons.sports_esports (Mã icon game)
      ),
      CategoryModel(
        id: 'custom_freelance',
        name: 'Làm Freelance',
        type: 'income', // Thu nhập
        iconCode: 0xe1db, // Icons.work
      ),
      // Bạn có thể tạo thêm nhóm con bằng cách điền parentId:
      CategoryModel(
        id: 'custom_coffee',
        name: 'Cà phê họp nhóm',
        type: 'expense',
        parentId: 'exp_1', // Cho vào nhóm cha 'Ăn uống' (exp_1)
        iconCode: 0xe3e0, // Icons.local_cafe
      ),
    ];

    // 3. Thêm các nhóm mới vào danh sách hiện tại (tránh trùng ID)
    for (var newCat in newCategoriesToAdd) {
      if (!categories.any((c) => c.id == newCat.id)) {
        categories.add(newCat);
      }
    }

    // 4. Lưu lại danh sách vào Hive
    catBox.put(
      'category_models',
      categories.map((e) => e.toMap()).toList(),
    );
  }
}
