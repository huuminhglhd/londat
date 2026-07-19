import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/category_model.dart';
import 'package:my_first_app/add_category_screen.dart';

class CategoriesManagementScreen extends StatefulWidget {
  const CategoriesManagementScreen({super.key});

  @override
  State<CategoriesManagementScreen> createState() =>
      _CategoriesManagementScreenState();
}

class _CategoriesManagementScreenState extends State<CategoriesManagementScreen>
    with SingleTickerProviderStateMixin {
  late Box _catBox;
  late TabController _tabController;
  List<CategoryModel> _categories = [];
  final Set<String> _expandedParentIds = {};
  bool _hasInitializedExpansion = false;

  @override
  void initState() {
    super.initState();
    _catBox = Hive.box('categories_box');
    _tabController = TabController(length: 3, vsync: this);
    _loadCategories();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadCategories() {
    var rawData = _catBox.get('category_models');
    
    // Danh sách các nhóm mặc định cố định trong ứng dụng.
    // Bạn có thể thêm các nhóm mới của mình vào danh sách này để tránh bị mất.
    final defaultCategories = [
      CategoryModel(id: 'inc_1', name: 'Lương', type: 'income', iconCode: 0xe1db), // Icons.work
      CategoryModel(id: 'inc_2', name: 'Công Ty', type: 'income', iconCode: 0xe0af), // Icons.business
      CategoryModel(id: 'inc_3', name: 'Thu Nhập Khác', type: 'income', iconCode: 0xe227), // Icons.attach_money
      CategoryModel(id: 'inc_4', name: 'Tiền Chuyển Đến', type: 'income', iconCode: 0xe5db), // Icons.arrow_downward
      CategoryModel(id: 'exp_1', name: 'Ăn uống', type: 'expense', iconCode: 0xe5fc), // Icons.restaurant
      CategoryModel(id: 'exp_2', name: 'Xe', type: 'expense', iconCode: 0xe532), // Icons.directions_car
      CategoryModel(id: 'exp_3', name: 'Gia Đình', type: 'expense', iconCode: 0xe7fb), // Icons.people
      CategoryModel(id: 'exp_4', name: 'Giáo Dục', type: 'expense', iconCode: 0xe0b2), // Icons.school
      CategoryModel(id: 'exp_5', name: 'Mua sắm', type: 'expense', iconCode: 0xf0170), // Icons.shopping_bag
      CategoryModel(id: 'exp_6', name: 'Y Tế', type: 'expense', iconCode: 0xe3e4), // Icons.local_hospital
      CategoryModel(id: 'exp_7', name: 'Hóa Đơn Dịch Vụ', type: 'expense', iconCode: 0xe8b0), // Icons.receipt
      CategoryModel(id: 'exp_8', name: 'Đầu Tư', type: 'expense', iconCode: 0xe8e5), // Icons.trending_up
      CategoryModel(id: 'exp_9', name: 'Chi Phí Khác', type: 'expense', iconCode: 0xe148), // Icons.category
      CategoryModel(id: 'exp_10', name: 'Mua Sắm', type: 'expense', iconCode: 0xe59c), // Icons.shopping_cart
      CategoryModel(id: 'exp_11', name: 'Tiết Kiệm', type: 'expense', iconCode: 0xe5c3), // Icons.savings
      CategoryModel(id: 'exp_12', name: 'Trả Lãi', type: 'expense', iconCode: 0xf0680), // Icons.percent
      CategoryModel(id: 'exp_13', name: 'Vui Chơi', type: 'expense', iconCode: 0xea4f), // Icons.celebration
      CategoryModel(id: 'exp_14', name: 'Tiền Chuyển đi', type: 'expense', iconCode: 0xe5d8), // Icons.arrow_upward
      CategoryModel(id: 'loan_1', name: 'Đi Vay', type: 'loan', iconCode: 0xe19b), // Icons.credit_card
      CategoryModel(id: 'loan_2', name: 'Cho Vay', type: 'loan', iconCode: 0xe227), // Icons.attach_money
      CategoryModel(id: 'loan_3', name: 'Thu Nợ', type: 'loan', iconCode: 0xf04d5), // Icons.price_check
      CategoryModel(id: 'loan_4', name: 'Trả Nợ', type: 'loan', iconCode: 0xe8a1), // Icons.payment
 
      // =========================================================
      // THÊM NHÓM CON CỦA ĂN UỐNG TẠI ĐÂY:
      // =========================================================
      CategoryModel(id: 'exp_xang', name: 'Xăng Dầu', type: 'expense', parentId: 'exp_2', iconCode: 0xe3e3), // Icons.local_gas_station
      CategoryModel(id: 'exp_cau_duong', name: 'Phí Cầu Đường', type: 'expense', parentId: 'exp_2', iconCode: 0xe8e4), // Icons.toll
      CategoryModel(id: 'exp_bao_duong', name: 'Bảo Dưỡng Xe', type: 'expense', parentId: 'exp_2', iconCode: 0xe869), // Icons.build
      CategoryModel(id: 'exp_gia_dinh_an_uong', name: 'Gia Đình', type: 'expense', parentId: 'exp_1', iconCode: 0xe544), // Icons.dinner_dining
      CategoryModel(id: 'exp_con', name: 'Con Cái', type: 'expense', parentId: 'exp_1', iconCode: 0xe3c2), // Icons.child_care
      CategoryModel(id: 'exp_noi', name: 'Nội', type: 'expense', parentId: 'exp_3', iconCode: 0xf21a), // Icons.elderly
      CategoryModel(id: 'exp_ngoai', name: 'Ngoại', type: 'expense', parentId: 'exp_3', iconCode: 0xeb69), // Icons.elderly_woman
      CategoryModel(id: 'exp_dien', name: 'Hóa đơn Điện', type: 'expense', parentId: 'exp_7', iconCode: 0xea0b), // Icons.bolt
      CategoryModel(id: 'exp_nuoc', name: 'Hóa đơn Nước', type: 'expense', parentId: 'exp_7', iconCode: 0xe6c4), // Icons.water_drop
      CategoryModel(id: 'exp_internet', name: 'Internet', type: 'expense', parentId: 'exp_7', iconCode: 0xe6e8), // Icons.wifi
      CategoryModel(id: 'exp_mua_online', name: 'Hóa Đơn Mua Online', type: 'expense', parentId: 'exp_7', iconCode: 0xe8cb), // Icons.shopping_basket
    ];

    if (rawData == null) {
      _categories = List.from(defaultCategories);
      _saveCategories();
    } else {
      _categories = (rawData as List)
          .map((e) => CategoryModel.fromMap(e as Map))
          .toList();

      // Kiểm tra tự động: Nếu nhóm mặc định nào bị thiếu (ví dụ do database thay đổi hoặc mới cập nhật code)
      // thì sẽ tự động thêm lại để tránh bị mất dữ liệu.
      bool hasChanges = false;
      for (var defaultCat in defaultCategories) {
        if (!_categories.any((c) => c.id == defaultCat.id)) {
          _categories.add(defaultCat);
          hasChanges = true;
        }
      }
      if (hasChanges) {
        _saveCategories();
      }
    }

    if (!_hasInitializedExpansion) {
      // Mặc định ban đầu thu gọn tất cả các nhóm
      _hasInitializedExpansion = true;
    }
    setState(() {});
  }

  void _saveCategories() {
    _catBox.put('category_models', _categories.map((e) => e.toMap()).toList());
    setState(() {});
  }



  Widget _buildCategoryList(String type) {
    List<CategoryModel> typeCats = _categories
        .where((c) => c.type == type)
        .toList();
    List<CategoryModel> mainCats = typeCats
        .where((c) => c.parentId == null)
        .toList();

    if (mainCats.isEmpty) {
      return const Center(child: Text('Chưa có nhóm nào.'));
    }

    return ListView.builder(
      itemCount: mainCats.length,
      itemBuilder: (ctx, i) {
        final parent = mainCats[i];
        List<CategoryModel> children = typeCats
            .where((c) => c.parentId == parent.id)
            .toList();
        final isExpanded = _expandedParentIds.contains(parent.id);
        final Color themeColor = type == 'income'
            ? Colors.green
            : (type == 'expense' ? Colors.red : Colors.blue);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Giao diện Nhóm Cha dạng Card màu trắng cao cấp, nhỏ gọn hơn
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 3.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: ListTile(
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddCategoryScreen(
                        initialType: parent.type,
                        existingCategory: parent,
                      ),
                    ),
                  );
                  if (result == true) {
                    _loadCategories();
                  }
                },
                leading: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (children.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isExpanded) {
                              _expandedParentIds.remove(parent.id);
                            } else {
                              _expandedParentIds.add(parent.id);
                            }
                          });
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                          child: Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_right,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 40),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: themeColor.withValues(alpha: 0.1),
                      child: Icon(
                        // ignore: non_const_argument_for_const_parameter
                        IconData(parent.iconCode, fontFamily: 'MaterialIcons'),
                        color: themeColor,
                      ),
                    ),
                  ],
                ),
                title: Text(
                  parent.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                dense: true,
              ),
            ),
            if (isExpanded)
              ...children.map((child) {
                return Stack(
                  children: [
                    // Đường dọc nối từ trên xuống (Dịch chuyển sang 80 do parent có margin horizontal 12)
                    Positioned(
                      left: 80,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 2, color: Colors.grey.shade300),
                    ),
                    // Đường rẽ nhánh ngang (Dịch chuyển sang 80, top: 24 cho khớp chiều cao dense)
                    Positioned(
                      left: 80,
                      top: 24, 
                      child: Container(
                        width: 20,
                        height: 2,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    // Nội dung nhánh con dạng Card (Dịch chuyển sang 100)
                    Container(
                      margin: const EdgeInsets.only(left: 100.0, right: 12.0, top: 2.0, bottom: 2.0),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: ListTile(
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddCategoryScreen(
                                initialType: child.type,
                                existingCategory: child,
                              ),
                            ),
                          );
                          if (result == true) {
                            _loadCategories();
                          }
                        },
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: themeColor.withValues(alpha: 0.1),
                          child: Icon(
                            // ignore: non_const_argument_for_const_parameter
                            IconData(child.iconCode, fontFamily: 'MaterialIcons'),
                            color: themeColor,
                            size: 14,
                          ),
                        ),
                        title: Text(
                          child.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                        dense: true,
                      ),
                    ),
                  ],
                );
              }),
            const SizedBox(height: 2),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Nhóm'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'KHOẢN CHI'),
            Tab(text: 'KHOẢN THU'),
            Tab(text: 'VAY/NỢ'),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.grey.shade100,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: ElevatedButton.icon(
              onPressed: () async {
                String initialType = 'expense';
                if (_tabController.index == 1) initialType = 'income';
                if (_tabController.index == 2) initialType = 'loan';

                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddCategoryScreen(initialType: initialType),
                  ),
                );
                if (result == true) {
                  _loadCategories();
                }
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'NHÓM MỚI',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCategoryList('expense'),
                _buildCategoryList('income'),
                _buildCategoryList('loan'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
