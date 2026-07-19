import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:my_first_app/category_model.dart';

class AddCategoryScreen extends StatefulWidget {
  final String initialType;
  final CategoryModel? existingCategory;
  const AddCategoryScreen({
    super.key,
    this.initialType = 'expense',
    this.existingCategory,
  });

  @override
  State<AddCategoryScreen> createState() => _AddCategoryScreenState();
}

class _AddCategoryScreenState extends State<AddCategoryScreen> {
  final _nameController = TextEditingController();
  late String _selectedType;
  String? _selectedParentId;
  int _selectedIconCode = 0xe148;
  late Box _catBox;
  List<CategoryModel> _allCategories = [];

  @override
  void initState() {
    super.initState();
    if (widget.existingCategory != null) {
      _nameController.text = widget.existingCategory!.name;
      _selectedType = widget.existingCategory!.type;
      _selectedParentId = widget.existingCategory!.parentId;
      _selectedIconCode = widget.existingCategory!.iconCode;
    } else {
      _selectedType = widget.initialType;
    }
    _catBox = Hive.box('categories_box');
    _loadCategories();
  }

  void _loadCategories() {
    var rawData = _catBox.get('category_models');
    if (rawData != null) {
      _allCategories = (rawData as List)
          .map((e) => CategoryModel.fromMap(e as Map))
          .toList();
    }
  }

  void _saveCategory() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final newCat = CategoryModel(
      id:
          widget.existingCategory?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      type: _selectedType,
      parentId: _selectedParentId,
      iconCode: _selectedIconCode,
    );

    if (widget.existingCategory != null) {
      final index = _allCategories.indexWhere(
        (c) => c.id == widget.existingCategory!.id,
      );
      if (index != -1) {
        _allCategories[index] = newCat;
      }
    } else {
      _allCategories.add(newCat);
    }

    _catBox.put(
      'category_models',
      _allCategories.map((e) => e.toMap()).toList(),
    );

    Navigator.pop(context, true); // Trả về true để báo reload
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa nhóm?'),
        content: Text(
          'Bạn có muốn xóa nhóm "${widget.existingCategory!.name}"? Các nhóm con (nếu có) cũng sẽ bị xóa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('HỦY'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteCategory();
            },
            child: const Text('XÓA', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _deleteCategory() {
    final id = widget.existingCategory!.id;
    _allCategories.removeWhere((c) => c.id == id || c.parentId == id);
    _catBox.put(
      'category_models',
      _allCategories.map((e) => e.toMap()).toList(),
    );
    Navigator.pop(context, true); // Trả về true để báo reload
  }

  void _showParentSelector() {
    final availableParents = _allCategories
        .where(
          (c) =>
              c.type == _selectedType &&
              c.parentId == null &&
              c.id != widget.existingCategory?.id,
        )
        .toList();

    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Chọn nhóm cha',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            const Divider(height: 1),
            if (availableParents.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24.0),
                child: Text('Chưa có nhóm cha nào cho loại này.'),
              )
            else
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: availableParents.length,
                  itemBuilder: (context, index) {
                    final p = availableParents[index];
                    return ListTile(
                      leading: const Icon(Icons.folder, color: Colors.teal),
                      title: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () {
                        setState(() {
                          _selectedParentId = p.id;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  void _showIconPicker() {
    final List<Map<String, dynamic>> iconCategories = [
      {
        'title': 'Ăn uống',
        'icon': Icons.restaurant,
        'icons': [
          0xe5fc, // restaurant (Ăn uống)
          0xe3e0, // local_cafe (Cà phê)
          0xe3e6, // local_pizza (Đồ ăn nhanh)
          0xe285, // fastfood (Ăn nhanh)
          0xe13b, // cake (Bánh ngọt)
          0xe3a0, // kitchen (Bếp/Thực phẩm)
          0xe81f, // icecream (Kem)
          0xf02af, // wine_bar (Rượu/Bar)
          0xea53, // bakery_dining (Bánh mì)
          0xe556, // local_grocery_store (Đi chợ)
          0xe3e9, // local_bar (Quán bar)
          0xe544, // dinner_dining (Bữa tối)
        ]
      },
      {
        'title': 'Giải trí',
        'icon': Icons.sports_esports,
        'icons': [
          0xe5f8, // sports_esports (Game)
          0xe406, // movie (Phim ảnh)
          0xe429, // music_note (Ca nhạc)
          0xe4b6, // pets (Thú cưng)
          0xe58b, // spa (Chăm sóc sắc đẹp)
          0xeabe, // sports_soccer (Thể thao)
          0xe338, // videogame_asset (Thiết bị chơi game)
          0xe130, // camera_alt (Máy ảnh)
          0xea4f, // celebration (Tiệc tùng)
          0xea66, // theater_comedy (Hài kịch)
          0xe3e7, // local_florist (Hoa tươi)
        ]
      },
      {
        'title': 'Mua sắm',
        'icon': Icons.shopping_bag,
        'icons': [
          0xe59c, // shopping_cart (Mua sắm)
          0xf0170, // shopping_bag (Túi xách)
          0xf5f3, // checkroom (Quần áo)
          0xe8d1, // store (Cửa hàng)
          0xe334, // watch (Đồng hồ)
          0xe41d, // style (Thời trang)
          0xe15c, // card_giftcard (Quà tặng)
          0xe8b4, // loyalty (Khách hàng thân thiết)
        ]
      },
      {
        'title': 'Di chuyển',
        'icon': Icons.directions_car,
        'icons': [
          0xe532, // directions_car (Ô tô)
          0xe52f, // directions_bus (Xe bus)
          0xe43f, // motorcycle (Xe máy)
          0xe3e3, // local_gas_station (Xăng xe)
          0xe1b1, // flight (Máy bay)
          0xe570, // train (Tàu hỏa)
          0xe530, // directions_bike (Xe đạp)
          0xe55b, // map (Bản đồ)
          0xe549, // hotel (Khách sạn)
          0xe566, // local_taxi (Taxi)
          0xe56c, // subways (Tàu điện ngầm)
        ]
      },
      {
        'title': 'Hóa đơn',
        'icon': Icons.home,
        'icons': [
          0xe318, // home (Nhà cửa)
          0xea0b, // bolt (Điện)
          0xe6c4, // water_drop (Nước)
          0xe6e8, // wifi (Internet)
          0xe4e2, // phone_android (Điện thoại)
          0xe69f, // tv (Truyền hình)
          0xea3c, // construction (Sửa chữa/Xây dựng)
          0xf002b, // electrical_services (Điện gia dụng)
          0xf0021, // cleaning_services (Dọn dẹp)
        ]
      },
      {
        'title': 'Tài chính',
        'icon': Icons.attach_money,
        'icons': [
          0xe227, // attach_money (Tiền tệ)
          0xe19b, // credit_card (Thẻ ngân hàng)
          0xe5c3, // savings (Tiết kiệm)
          0xe00b, // account_balance (Ngân hàng)
          0xe1db, // work (Công việc)
          0xe8e5, // trending_up (Đầu tư)
          0xe8b0, // receipt (Hóa đơn)
          0xef63, // payments (Thanh toán mặt)
          0xf1be, // request_quote (Báo giá)
        ]
      },
      {
        'title': 'Khác',
        'icon': Icons.local_hospital,
        'icons': [
          0xe3e4, // local_hospital (Bệnh viện)
          0xf05a6, // medical_services (Thuốc men)
          0xe2a8, // fitness_center (Phòng gym)
          0xe9cf, // self_improvement (Yoga/Thiền)
          0xe0b2, // school (Học hành)
          0xe0eb, // book (Sách vở)
          0xe35b, // laptop (Thiết bị/Laptop)
          0xe7fb, // people (Gia đình)
          0xe25b, // favorite (Tình yêu/Sức khỏe)
          0xe3c2, // child_care (Trẻ con)
          0xea70, // volunteer_activism (Từ thiện)
          0xe8d0, // star (Yêu thích)
        ]
      }
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DefaultTabController(
          length: iconCategories.length,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.65,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Text(
                  'Chọn biểu tượng nhóm',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TabBar(
                  isScrollable: true,
                  labelColor: Colors.teal.shade800,
                  unselectedLabelColor: Colors.grey.shade600,
                  indicatorColor: Colors.teal.shade700,
                  indicatorWeight: 3,
                  tabs: iconCategories.map((cat) {
                    return Tab(
                      icon: Icon(cat['icon'] as IconData, size: 20),
                      text: cat['title'] as String,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: TabBarView(
                    children: iconCategories.map((cat) {
                      final List<int> catIcons = cat['icons'] as List<int>;
                      return GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: catIcons.length,
                        itemBuilder: (context, index) {
                          final iconCode = catIcons[index];
                          final isSelected = _selectedIconCode == iconCode;
                          return InkWell(
                            onTap: () {
                              setState(() => _selectedIconCode = iconCode);
                              Navigator.pop(ctx);
                            },
                            borderRadius: BorderRadius.circular(30),
                            child: CircleAvatar(
                              backgroundColor: isSelected
                                  ? Colors.teal.shade700
                                  : Colors.teal.shade50,
                              child: Icon(
                                // ignore: non_const_argument_for_const_parameter
                                IconData(iconCode, fontFamily: 'MaterialIcons'),
                                color: isSelected ? Colors.white : Colors.teal.shade800,
                                size: 24,
                              ),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String? parentName;
    if (_selectedParentId != null) {
      parentName = _allCategories
          .firstWhere((c) => c.id == _selectedParentId)
          .name;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingCategory == null ? 'Thêm nhóm mới' : 'Sửa nhóm',
        ),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        actions: [
          if (widget.existingCategory != null)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.white),
              tooltip: 'Xóa nhóm',
              onPressed: () => _confirmDelete(context),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Tên nhóm',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Biểu tượng',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
              ),
              Card(
                margin: const EdgeInsets.only(top: 8, bottom: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.teal.shade50,
                    child: Icon(
                      // ignore: non_const_argument_for_const_parameter
                      IconData(_selectedIconCode, fontFamily: 'MaterialIcons'),
                      color: Colors.teal,
                    ),
                  ),
                  title: const Text('Chọn biểu tượng'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showIconPicker,
                ),
              ),
              const Text(
                'Loại nhóm',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
              ),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      title: const Text('Khoản chi'),
                      value: 'expense',
                      groupValue: _selectedType,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) => setState(() {
                        _selectedType = val!;
                        _selectedParentId = null;
                      }),
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<String>(
                      title: const Text('Khoản thu'),
                      value: 'income',
                      groupValue: _selectedType,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) => setState(() {
                        _selectedType = val!;
                        _selectedParentId = null;
                      }),
                    ),
                  ),
                ],
              ),
              RadioListTile<String>(
                title: const Text('Vay/Nợ'),
                value: 'loan',
                groupValue: _selectedType,
                contentPadding: EdgeInsets.zero,
                onChanged: (val) => setState(() {
                  _selectedType = val!;
                  _selectedParentId = null;
                }),
              ),
              const SizedBox(height: 16),
              const Text(
                'Nhóm cha (Tùy chọn)',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
              ),
              Card(
                margin: const EdgeInsets.only(top: 8),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListTile(
                  leading: const Icon(Icons.account_tree, color: Colors.teal),
                  title: Text(
                    parentName ?? 'Chọn nhóm cha',
                    style: TextStyle(
                      color: parentName == null ? Colors.grey : Colors.black,
                    ),
                  ),
                  trailing: _selectedParentId != null
                      ? IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () =>
                              setState(() => _selectedParentId = null),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _showParentSelector,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveCategory,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'LƯU',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
