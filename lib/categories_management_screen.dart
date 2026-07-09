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
    if (rawData == null) {
      _categories = [
        CategoryModel(id: 'inc_1', name: 'Lương', type: 'income'),
        CategoryModel(id: 'inc_2', name: 'Kinh doanh', type: 'income'),
        CategoryModel(id: 'exp_1', name: 'Ăn uống', type: 'expense'),
        CategoryModel(id: 'exp_2', name: 'Di chuyển', type: 'expense'),
        CategoryModel(id: 'loan_1', name: 'Đi vay', type: 'loan'),
        CategoryModel(id: 'loan_2', name: 'Cho vay', type: 'loan'),
      ];
      _saveCategories();
    } else {
      _categories = (rawData as List)
          .map((e) => CategoryModel.fromMap(e as Map))
          .toList();
    }
    if (!_hasInitializedExpansion) {
      for (var cat in _categories) {
        if (cat.parentId == null) {
          _expandedParentIds.add(cat.id);
        }
      }
      _hasInitializedExpansion = true;
    }
    setState(() {});
  }

  void _saveCategories() {
    _catBox.put('category_models', _categories.map((e) => e.toMap()).toList());
    setState(() {});
  }

  void _deleteCategory(String id) {
    // Remove this category and its children
    _categories.removeWhere((c) => c.id == id || c.parentId == id);
    _saveCategories();
  }

  void _showCategoryOptions(BuildContext context, CategoryModel category) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.blue),
                title: const Text('Sửa nhóm'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddCategoryScreen(
                        initialType: category.type,
                        existingCategory: category,
                      ),
                    ),
                  );
                  if (result == true) {
                    _loadCategories();
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Xóa nhóm'),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDelete(context, category);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, CategoryModel category) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa nhóm?'),
        content: Text(
          'Bạn có muốn xóa nhóm "${category.name}"? Các nhóm con (nếu có) cũng sẽ bị xóa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('HỦY'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteCategory(category.id);
            },
            child: const Text('XÓA', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              onTap: children.isEmpty
                  ? null
                  : () {
                      setState(() {
                        if (isExpanded) {
                          _expandedParentIds.remove(parent.id);
                        } else {
                          _expandedParentIds.add(parent.id);
                        }
                      });
                    },
              leading: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (children.isNotEmpty)
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      color: Colors.grey.shade600,
                    )
                  else
                    const SizedBox(width: 24),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.grey.shade200,
                    child: Icon(
                      // ignore: non_const_argument_for_const_parameter
                      IconData(parent.iconCode, fontFamily: 'MaterialIcons'),
                      color: type == 'income'
                          ? Colors.green
                          : (type == 'expense' ? Colors.red : Colors.blue),
                    ),
                  ),
                ],
              ),
              title: Text(
                parent.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.more_vert),
                onPressed: () => _showCategoryOptions(context, parent),
              ),
            ),
            if (isExpanded)
              ...children.map((child) {
                return Stack(
                  children: [
                    // Đường dọc nối từ trên xuống
                    Positioned(
                      left: 68, // Canh thẳng hàng với giữa CircleAvatar đã dịch chuyển
                      top: 0,
                      bottom: 0,
                      child: Container(width: 2, color: Colors.grey.shade300),
                    ),
                    // Đường rẽ nhánh ngang
                    Positioned(
                      left: 68,
                      top: 28, // Canh giữa chiều cao của ListTile
                      child: Container(
                        width: 20,
                        height: 2,
                        color: Colors.grey.shade300,
                      ),
                    ),
                    // Nội dung nhánh con
                    Padding(
                      padding: const EdgeInsets.only(left: 88.0),
                      child: ListTile(
                        leading: Icon(
                          // ignore: non_const_argument_for_const_parameter
                          IconData(child.iconCode, fontFamily: 'MaterialIcons'),
                          color: Colors.grey.shade600,
                        ),
                        title: Text(
                          child.name,
                          style: const TextStyle(fontSize: 15),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.more_vert),
                          onPressed: () => _showCategoryOptions(context, child),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            const Divider(height: 1),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            color: Colors.white,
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
