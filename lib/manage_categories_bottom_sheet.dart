import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ManageCategoriesBottomSheet extends StatefulWidget {
  const ManageCategoriesBottomSheet({super.key});

  @override
  State<ManageCategoriesBottomSheet> createState() =>
      _ManageCategoriesBottomSheetState();
}

class _ManageCategoriesBottomSheetState
    extends State<ManageCategoriesBottomSheet> {
  late Box _catBox;
  List<String> _categories = [];
  final _newCategoryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _catBox = Hive.box('categories_box');
    _loadCategories();
  }

  void _loadCategories() {
    var loaded = _catBox.get('all', defaultValue: <dynamic>[]);
    setState(() {
      _categories = List<String>.from(loaded);
    });
  }

  void _saveCategories() {
    _catBox.put('all', _categories);
    _loadCategories();
  }

  void _addCategory() {
    final val = _newCategoryController.text.trim();
    if (val.isNotEmpty && !_categories.contains(val)) {
      _categories.add(val);
      _saveCategories();
      _newCategoryController.clear();
    }
  }

  void _deleteCategory(String cat) {
    if (_categories.length > 1) {
      _categories.remove(cat);
      _saveCategories();
    } else {
      // Chặn xóa nếu chỉ còn 1 danh mục duy nhất để tránh lỗi Dropdown rỗng
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phải giữ lại ít nhất 1 hạng mục!')),
      );
    }
  }

  void _editCategory(int index) {
    final current = _categories[index];
    final editController = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sửa danh mục'),
        content: TextField(
          controller: editController,
          decoration: const InputDecoration(hintText: 'Tên danh mục mới'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final newVal = editController.text.trim();
              if (newVal.isNotEmpty && !_categories.contains(newVal)) {
                setState(() {
                  _categories[index] = newVal;
                });
                _saveCategories();
                Navigator.pop(ctx);
              } else if (newVal == current) {
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            child: const Text('Lưu', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        top: 24,
        left: 24,
        right: 24,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            const Text(
              'Quản lý Hạng mục',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newCategoryController,
                    decoration: const InputDecoration(
                      labelText: 'Thêm hạng mục mới',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle,
                    color: Colors.teal,
                    size: 40,
                  ),
                  onPressed: _addCategory,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _categories.length,
                itemBuilder: (ctx, i) {
                  final cat = _categories[i];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      title: Text(cat),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _editCategory(i),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteCategory(cat),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
