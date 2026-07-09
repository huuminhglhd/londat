import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';
import 'package:my_first_app/saving_goal.dart';

class FunFeaturesScreen extends StatefulWidget {
  const FunFeaturesScreen({super.key});

  @override
  State<FunFeaturesScreen> createState() => _FunFeaturesScreenState();
}

class _FunFeaturesScreenState extends State<FunFeaturesScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

  // Trạng thái Confetti tự tạo
  final List<ConfettiParticle> _particles = [];
  late AnimationController _confettiController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _confettiController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..addListener(() {
        if (_particles.isNotEmpty) {
          setState(() {
            for (var p in _particles) {
              p.update();
            }
            _particles.removeWhere((p) => p.y > 800 || p.opacity <= 0);
          });
        }
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  void _triggerConfetti() {
    final random = math.Random();
    _particles.clear();
    for (int i = 0; i < 80; i++) {
      _particles.add(
        ConfettiParticle(
          x: random.nextDouble() * 400,
          y: -20 - random.nextDouble() * 200,
          vx: random.nextDouble() * 6 - 3,
          vy: random.nextDouble() * 8 + 4,
          color: Colors.primaries[random.nextInt(Colors.primaries.length)],
          size: random.nextDouble() * 8 + 6,
        ),
      );
    }
    _confettiController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: AppBar(
            title: const Text(
              'Góc Vui Vẻ & Tiết Kiệm',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.teal.shade700,
            foregroundColor: Colors.white,
            elevation: 2,
            bottom: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.amber,
              indicatorWeight: 3,
              tabs: const [
                Tab(
                  icon: Icon(Icons.savings),
                  text: 'Nuôi Heo Đất',
                ),
                Tab(
                  icon: Icon(Icons.auto_awesome),
                  text: 'Quẻ Bói Tài Chính',
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _PiggyBankTab(
                currencyFormat: currencyFormat,
                onGoalCompleted: _triggerConfetti,
              ),
              _TarotTab(currencyFormat: currencyFormat),
            ],
          ),
        ),
        // Lớp phủ Confetti vẽ hạt bay
        if (_particles.isNotEmpty)
          IgnorePointer(
            child: CustomPaint(
              size: Size.infinite,
              painter: ConfettiPainter(_particles),
            ),
          ),
      ],
    );
  }
}

// ------------------- HEO ĐẤT TAB -------------------
class _PiggyBankTab extends StatefulWidget {
  final NumberFormat currencyFormat;
  final VoidCallback onGoalCompleted;

  const _PiggyBankTab({
    required this.currencyFormat,
    required this.onGoalCompleted,
  });

  @override
  State<_PiggyBankTab> createState() => _PiggyBankTabState();
}

class _PiggyBankTabState extends State<_PiggyBankTab> {
  late Box _savingsBox;
  late Box _walletBox;
  late Box _txBox;

  @override
  void initState() {
    super.initState();
    _savingsBox = Hive.box('savings_box');
    _walletBox = Hive.box('wallets_box');
    _txBox = Hive.box('transactions_box');
  }

  /// Tìm Wallet và key hộp chứa theo walletId
  /// wallets_box dùng key số nguyên, không phải wallet.id
  ({dynamic key, Wallet wallet})? _findWalletById(String walletId) {
    for (var k in _walletBox.keys) {
      final item = _walletBox.get(k);
      if (item == null) continue;
      final w = Wallet.fromMap(item as Map);
      if (w.id == walletId) return (key: k, wallet: w);
    }
    return null;
  }

  void _showAddGoalDialog() {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    String? selectedWalletId;

    List<Wallet> wallets = [];
    for (var item in _walletBox.values) {
      wallets.add(Wallet.fromMap(item as Map));
    }
    if (wallets.isNotEmpty) {
      selectedWalletId = wallets.first.id;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Nuôi Heo Đất Mới 🐷',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên mục tiêu tiết kiệm',
                        hintText: 'Mua điện thoại, du lịch...',
                        prefixIcon: Icon(Icons.edit),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: targetCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Số tiền mục tiêu (đ)',
                        hintText: '5.000.000',
                        prefixIcon: Icon(Icons.monetization_on),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedWalletId,
                      decoration: const InputDecoration(
                        labelText: 'Trích tiền từ Ví',
                        prefixIcon: Icon(Icons.account_balance_wallet),
                      ),
                      items: wallets.map((w) {
                        return DropdownMenuItem(
                          value: w.id,
                          child: Text('${w.name} (Số dư: ${widget.currencyFormat.format(w.balance)})'),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setDialogState(() {
                          selectedWalletId = val;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Hủy'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final target = double.tryParse(targetCtrl.text) ?? 0.0;
                    if (name.isNotEmpty && target > 0 && selectedWalletId != null) {
                      final newGoal = SavingGoal(
                        id: 'goal_${DateTime.now().millisecondsSinceEpoch}',
                        name: name,
                        targetAmount: target,
                        currentAmount: 0.0,
                        walletId: selectedWalletId!,
                        iconCode: Icons.savings.codePoint,
                        deadline: DateTime.now().add(const Duration(days: 30)),
                      );
                      _savingsBox.put(newGoal.id, newGoal.toMap());
                      setState(() {});
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã tạo mục tiêu heo đất thành công! 🐷'),
                          backgroundColor: Colors.teal,
                        ),
                      );
                    }
                  },
                  child: const Text('Tạo Heo'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _feedGoal(SavingGoal goal) {
    final amountCtrl = TextEditingController();
    final found = _findWalletById(goal.walletId);
    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tìm thấy ví liên kết với heo đất này! 😢'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final walletKey = found.key;
    final wallet = found.wallet;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Cho Heo Ăn (${goal.name}) 🍬'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tiền sẽ trích từ Ví: ${wallet.name}\n(Số dư: ${widget.currencyFormat.format(wallet.balance)})',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nhập số tiền nạp (đ)',
                  hintText: '100.000',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final feedVal = double.tryParse(amountCtrl.text) ?? 0.0;
                if (feedVal > 0) {
                  if (feedVal > wallet.balance) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Số dư ví không đủ để nuôi heo! 😢'),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                    return;
                  }

                  // 1. Tạo giao dịch trích tiền
                  final deviceName = Hive.box('settings_box').get('device_user_name', defaultValue: 'Chưa rõ') as String;
                  final tx = Transaction(
                    id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
                    title: 'Nuôi heo: ${goal.name}',
                    amount: feedVal,
                    date: DateTime.now(),
                    isIncome: false,
                    category: 'Nuôi Heo Đất',
                    walletId: goal.walletId,
                    deviceName: deviceName,
                  );
                  _txBox.put(tx.id, tx.toMap());

                  // 2. Trừ tiền ở ví
                  wallet.balance -= feedVal;
                  _walletBox.put(walletKey, wallet.toMap());

                  // 3. Tăng tiền ở Heo đất
                  goal.currentAmount += feedVal;
                  _savingsBox.put(goal.id, goal.toMap());

                  setState(() {});
                  Navigator.pop(ctx);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Heo đã được ăn thêm ${widget.currencyFormat.format(feedVal)}! 🐷❤️'),
                      backgroundColor: Colors.teal,
                    ),
                  );

                  // Kiểm tra hoàn thành mục tiêu
                  if (goal.currentAmount >= goal.targetAmount) {
                    widget.onGoalCompleted();
                    _showGoalReachedDialog(goal);
                  }
                }
              },
              child: const Text('Đút Heo'),
            ),
          ],
        );
      },
    );
  }

  void _showGoalReachedDialog(SavingGoal goal) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Chúc Mừng! 🎉🥳', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '👑🐷👑',
                style: TextStyle(fontSize: 60),
              ),
              const SizedBox(height: 12),
              Text(
                'Bạn đã hoàn thành xuất sắc mục tiêu tiết kiệm "${goal.name}" với số tiền ${widget.currencyFormat.format(goal.targetAmount)}!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              const Text(
                'Bạn có muốn đập heo đất ngay bây giờ để nhận lại tiền vào ví không?',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Để sau'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _smashPiggy(goal);
              },
              child: const Text('Đập Heo Nhận Tiền 🔨'),
            ),
          ],
        );
      },
    );
  }

  void _smashPiggy(SavingGoal goal) {
    if (goal.currentAmount <= 0) {
      // Xóa heo đất rỗng
      _savingsBox.delete(goal.id);
      setState(() {});
      return;
    }

    final found = _findWalletById(goal.walletId);
    if (found == null) {
      // Nếu ví không còn tồn tại, vẫn xóa heo đất
      _savingsBox.delete(goal.id);
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ví không còn tồn tại, đã xóa heo đất.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    final walletKey = found.key;
    final wallet = found.wallet;

    // 1. Tạo giao dịch cộng tiền lại vào ví
    final deviceName = Hive.box('settings_box').get('device_user_name', defaultValue: 'Chưa rõ') as String;
    final tx = Transaction(
      id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Đập heo thu hồi: ${goal.name}',
      amount: goal.currentAmount,
      date: DateTime.now(),
      isIncome: true,
      category: 'Thu hồi heo đất',
      walletId: goal.walletId,
      deviceName: deviceName,
    );
    _txBox.put(tx.id, tx.toMap());

    // 2. Cộng lại tiền vào ví
    wallet.balance += goal.currentAmount;
    _walletBox.put(walletKey, wallet.toMap());

    // 3. Xóa heo đất khỏi danh sách
    _savingsBox.delete(goal.id);

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã đập heo đất! Trả lại ${widget.currencyFormat.format(goal.currentAmount)} vào ví ${wallet.name}. 🔨💰'),
        backgroundColor: Colors.amber.shade800,
      ),
    );
  }

  void _confirmDeleteGoal(SavingGoal goal) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Giải tán Heo đất? 🥺'),
          content: Text(
            'Bạn có chắc muốn xóa Heo đất "${goal.name}" không?\n'
            'Lưu ý: Số tiền ${widget.currencyFormat.format(goal.currentAmount)} đã nạp sẽ được hoàn trả lại vào ví của bạn.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(ctx);
                _smashPiggy(goal);
              },
              child: const Text('Đồng ý & Hoàn tiền'),
            ),
          ],
        );
      },
    );
  }

  String _getPigEmoji(double progress) {
    if (progress >= 1.0) return '👑🐷👑';
    if (progress >= 0.7) return '🐷💰';
    if (progress >= 0.3) return '🐖';
    return '🐷';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _savingsBox.listenable(),
      builder: (context, box, child) {
        List<SavingGoal> goals = [];
        for (var item in box.values) {
          goals.add(SavingGoal.fromMap(item as Map));
        }

        if (goals.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  '🐷',
                  style: TextStyle(fontSize: 80),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Chưa nuôi chú Heo Đất nào!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Hãy lập mục tiêu và nuôi heo để tiết kiệm tiền nhé.',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _showAddGoalDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Bắt đầu nuôi Heo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Đang nuôi ${goals.length} chú heo',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                  ),
                  TextButton.icon(
                    onPressed: _showAddGoalDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Nuôi thêm Heo'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: goals.length,
                itemBuilder: (ctx, index) {
                  final goal = goals[index];
                  final progress = (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0);
                  final isDone = progress >= 1.0;

                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                _getPigEmoji(progress),
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      goal.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Mục tiêu: ${widget.currencyFormat.format(goal.targetAmount)}',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.grey),
                                onPressed: () => _confirmDeleteGoal(goal),
                              )
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Đã tiết kiệm: ${widget.currencyFormat.format(goal.currentAmount)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isDone ? Colors.green.shade700 : Colors.teal.shade800,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${(progress * 100).toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade200,
                              color: isDone ? Colors.green : Colors.teal.shade600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isDone)
                                ElevatedButton.icon(
                                  onPressed: () => _smashPiggy(goal),
                                  icon: const Icon(Icons.gavel),
                                  label: const Text('Đập Heo Nhận Tiền'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.amber.shade700,
                                    foregroundColor: Colors.white,
                                  ),
                                )
                              else
                                ElevatedButton.icon(
                                  onPressed: () => _feedGoal(goal),
                                  icon: const Icon(Icons.cookie),
                                  label: const Text('Cho Heo Ăn'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.teal.shade600,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// ------------------- QUẺ BÓI TAB -------------------
class _TarotTab extends StatefulWidget {
  final NumberFormat currencyFormat;

  const _TarotTab({required this.currencyFormat});

  @override
  State<_TarotTab> createState() => _TarotTabState();
}

class _TarotTabState extends State<_TarotTab> with SingleTickerProviderStateMixin {
  late Box _settingsBox;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  bool _isCardFlipped = false;
  bool _isShaking = false;
  int? _selectedCardIndex;

  // Danh sách quẻ bói tài chính ngẫu nhiên
  final List<TarotCard> _cards = [
    TarotCard(
      title: 'Quẻ Thần Tài Ghé Thăm 💰',
      emoji: '🪙',
      description: 'Hôm nay ví tiền của bạn nhận được hào quang rực rỡ từ vũ trụ. Một khoản tiền bất ngờ, được bao ăn hoặc trúng thưởng nhỏ đang tìm đến bạn!',
      luckyNumber: 9,
      luckyColor: 'Vàng Kim',
      cardColor: Colors.amber,
    ),
    TarotCard(
      title: 'Quẻ Kẻ Hủy Diệt Giỏ Hàng 🚨',
      emoji: '🛒',
      description: 'Cảnh báo đỏ! Ham muốn mua sắm online đang chực chờ bùng nổ. Hãy xóa ứng dụng thương mại điện tử hoặc cất ngay thẻ tín dụng trước khi quá muộn!',
      luckyNumber: 4,
      luckyColor: 'Đen Huyền Bí',
      cardColor: Colors.redAccent,
    ),
    TarotCard(
      title: 'Quẻ Bậc Thầy Tự Nấu Ăn 🍳',
      emoji: '🍜',
      description: 'Tiết kiệm 50k bằng cách tự chuẩn bị bữa trưa hôm nay nào. Thức ăn tự nấu vừa vệ sinh, vừa làm chú heo đất của bạn mập mạp thêm!',
      luckyNumber: 2,
      luckyColor: 'Cam Ấm Áp',
      cardColor: Colors.orange,
    ),
    TarotCard(
      title: 'Quẻ Lộc Lá Rơi Vào Đầu 🍂',
      emoji: '🍀',
      description: 'Bạn sẽ tìm thấy một tờ tiền lẻ cũ kỹ bị bỏ quên trong túi quần áo hoặc ngăn kéo tủ. Nhỏ thôi nhưng cực kỳ may mắn!',
      luckyNumber: 7,
      luckyColor: 'Xanh Lá Cây',
      cardColor: Colors.green,
    ),
    TarotCard(
      title: 'Quẻ Vô Hao Tổn 🧘',
      emoji: '🛡️',
      description: 'Một ngày tài chính bình yên. Không thu nhiều nhưng cũng không tốn đồng nào nếu bạn quyết định ở nhà đọc sách, xem phim và ngủ cả ngày.',
      luckyNumber: 5,
      luckyColor: 'Xanh Da Trời',
      cardColor: Colors.blue,
    ),
    TarotCard(
      title: 'Quẻ Hào Phóng Chiêu Tài 👋',
      emoji: '❤️',
      description: 'Cho đi là nhận lại. Hôm nay mời đồng nghiệp một ly trà đá hoặc quyên góp một ít tiền lẻ sẽ mở cung tài lộc lớn cho bạn trong tuần tới!',
      luckyNumber: 8,
      luckyColor: 'Hồng May Mắn',
      cardColor: Colors.pink,
    ),
    TarotCard(
      title: 'Quẻ Nghèo Sang Chảnh ☕',
      emoji: '💅',
      description: 'Túi tiền hơi eo hẹp nhưng khí chất vẫn ngút trời. Hãy kìm lòng trước những ly cà phê thương hiệu đắt đỏ chỉ để chụp ảnh sống ảo nhé!',
      luckyNumber: 1,
      luckyColor: 'Tím Quý Phái',
      cardColor: Colors.purple,
    ),
    TarotCard(
      title: 'Quẻ Đầu Tư Khôn Ngoan 📚',
      emoji: '🧠',
      description: 'Đầu tư vào bản thân là thương vụ luôn sinh lời cao nhất. Hãy mua một cuốn sách hay hoặc tham gia một khóa học bổ ích ngày hôm nay nhé!',
      luckyNumber: 6,
      luckyColor: 'Nâu Trầm Ấm',
      cardColor: Colors.brown,
    ),
    TarotCard(
      title: 'Quẻ Đại Phú Quý 👑',
      emoji: '💎',
      description: 'Bạn đang quản lý chi tiêu rất khoa học. Heo đất đang rất biết ơn bạn. Sự kiên trì này sẽ mang lại khối tài sản lớn trong tương lai gần.',
      luckyNumber: 10,
      luckyColor: 'Trắng Tinh Khôi',
      cardColor: Colors.teal,
    ),
    TarotCard(
      title: 'Quẻ Cố Nhân Mời Cơm 🤝',
      emoji: '🍖',
      description: 'Bạn có điềm báo sắp được bạn bè cũ hoặc đối tác mời đi ăn một bữa thịnh soạn. Hãy vui vẻ nhận lời và gửi lời chúc tốt đẹp tới họ!',
      luckyNumber: 3,
      luckyColor: 'Xanh Ngọc',
      cardColor: Colors.cyan,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _settingsBox = Hive.box('settings_box');
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _flipAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );

    _checkDailyTarot();
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _checkDailyTarot() {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final lastDate = _settingsBox.get('last_tarot_date', defaultValue: '');
    if (lastDate == todayStr) {
      final savedIdx = _settingsBox.get('last_tarot_idx', defaultValue: -1);
      if (savedIdx >= 0 && savedIdx < _cards.length) {
        setState(() {
          _selectedCardIndex = savedIdx;
          _isCardFlipped = true;
        });
        _flipController.value = 1.0;
      }
    }
  }

  void _drawCard() async {
    if (_isShaking || _isCardFlipped) return;

    setState(() {
      _isShaking = true;
    });

    // Tạo hiệu ứng rung lắc nhẹ giả lập rút bài
    await Future.delayed(const Duration(milliseconds: 1000));

    final random = math.Random();
    final idx = random.nextInt(_cards.length);

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await _settingsBox.put('last_tarot_date', todayStr);
    await _settingsBox.put('last_tarot_idx', idx);

    setState(() {
      _isShaking = false;
      _selectedCardIndex = idx;
      _isCardFlipped = true;
    });

    _flipController.forward(from: 0.0);
  }

  void _shareCard(TarotCard card) {
    Share.share(
      '🔮 Quẻ Bói Tài Chính Hôm Nay Của Tôi 🔮\n'
      '-----------------------------------\n'
      '🃏 Quẻ: ${card.title}\n'
      '📝 Lời khuyên: ${card.description}\n'
      '🎨 Màu may mắn: ${card.luckyColor}\n'
      '🔢 Số may mắn: ${card.luckyNumber}\n'
      '-----------------------------------\n'
      'Rút quẻ tài chính mỗi ngày cùng app Money Lover Clone! 🚀',
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = _selectedCardIndex != null ? _cards[_selectedCardIndex!] : null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '🔮 QUẺ BÓI HẰNG NGÀY 🔮',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mỗi ngày một quẻ bói vui giúp bạn có lời khuyên hữu ích để giữ hầu bao của mình!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 32),

            // Card 3D Lật
            GestureDetector(
              onTap: _isCardFlipped ? null : _drawCard,
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (context, child) {
                  final angle = _flipAnimation.value * math.pi;
                  final isBack = angle < (math.pi / 2);

                  // Tạo hiệu ứng lắc bài khi rút
                  double shakeAngle = 0.0;
                  if (_isShaking) {
                    shakeAngle = math.sin(DateTime.now().millisecondsSinceEpoch * 0.05) * 0.1;
                  }

                  return Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001) // Hiệu ứng phối cảnh 3D
                      ..rotateY(angle)
                      ..rotateZ(shakeAngle),
                    alignment: Alignment.center,
                    child: isBack
                        ? _buildCardBack()
                        : Transform(
                            transform: Matrix4.identity()..rotateY(math.pi),
                            alignment: Alignment.center,
                            child: _buildCardFront(card!),
                          ),
                  );
                },
              ),
            ),

            const SizedBox(height: 32),

            if (!_isCardFlipped)
              ElevatedButton.icon(
                onPressed: _drawCard,
                icon: const Icon(Icons.touch_app),
                label: const Text('RÚT QUẺ TÀI CHÍNH'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 5,
                ),
              )
            else ...[
              const Text(
                'Ngày hôm nay bạn đã xin quẻ rồi. Hãy quay lại vào ngày mai nhé! 🌟',
                style: TextStyle(color: Colors.teal, fontWeight: FontWeight.w500, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _shareCard(card!),
                icon: const Icon(Icons.share),
                label: const Text('Chia sẻ quẻ bói với bạn bè'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.teal.shade700,
                  side: BorderSide(color: Colors.teal.shade700),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildCardBack() {
    return Container(
      width: 240,
      height: 380,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.teal.shade800, Colors.teal.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.shade300, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.auto_awesome, size: 60, color: Colors.amber.shade300),
            const SizedBox(height: 12),
            const Text(
              'MONEY TAROT',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Chạm để lật bài',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardFront(TarotCard card) {
    return Container(
      width: 240,
      height: 380,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: card.cardColor.withValues(alpha: 0.7), width: 3),
        boxShadow: [
          BoxShadow(
            color: card.cardColor.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            card.emoji,
            style: const TextStyle(fontSize: 48),
          ),
          const SizedBox(height: 12),
          Text(
            card.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
              color: card.cardColor,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Text(
                card.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.black87,
                  height: 1.4,
                ),
              ),
            ),
          ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  const Text('Màu may mắn', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  const SizedBox(height: 2),
                  Text(
                    card.luckyColor,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: card.cardColor,
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  const Text('Số may mắn', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  const SizedBox(height: 2),
                  Text(
                    '${card.luckyNumber}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: card.cardColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------- THÔNG TIN LỚP DỰ LIỆU QUẺ BÓI -------------------
class TarotCard {
  final String title;
  final String emoji;
  final String description;
  final int luckyNumber;
  final String luckyColor;
  final Color cardColor;

  TarotCard({
    required this.title,
    required this.emoji,
    required this.description,
    required this.luckyNumber,
    required this.luckyColor,
    required this.cardColor,
  });
}

// ------------------- LỚP HẠT GIẤY CONFETTI TỰ TẠO -------------------
class ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  Color color;
  double size;
  double opacity = 1.0;
  double rotation = 0.0;
  double rotationSpeed = 0.0;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
  }) {
    rotationSpeed = (math.Random().nextDouble() * 0.2) - 0.1;
  }

  void update() {
    x += vx;
    y += vy;
    vy += 0.1; // Lực hút trái đất
    rotation += rotationSpeed;
    if (y > 400) {
      opacity -= 0.02;
    }
  }
}

class ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;

  ConfettiPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      final paint = Paint()
        ..color = p.color.withValues(alpha: p.opacity.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      // Vẽ hình chữ nhật nhỏ mô phỏng hạt giấy
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
