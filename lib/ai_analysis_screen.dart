import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:my_first_app/transaction.dart';
import 'package:my_first_app/wallet.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class AiAnalysisScreen extends StatefulWidget {
  const AiAnalysisScreen({super.key});

  @override
  State<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends State<AiAnalysisScreen> {
  bool _isLoadingGemini = false;
  String _geminiResponse = '';

  String _getGeminiApiKey() {
    final settingsBox = Hive.box('settings_box');
    var apiKey = settingsBox.get('gemini_api_key', defaultValue: '') as String;
    return apiKey;
  }

  Future<void> _analyzeWithGemini({
    required double totalIncome,
    required double totalExpense,
    required double currentTotalBalance,
    required List<Transaction> transactions,
  }) async {
    final apiKey = _getGeminiApiKey();
    if (apiKey.isEmpty) {
      setState(() {
        _geminiResponse = 'Vui lòng cấu hình API Key trong mục Thiết lập.';
      });
      return;
    }

    setState(() {
      _isLoadingGemini = true;
      _geminiResponse = '';
    });

    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final txSummary = transactions.isEmpty
        ? 'Không có giao dịch nào trong tháng này.'
        : transactions.map((tx) {
            final dateStr = DateFormat('dd/MM').format(tx.date);
            final typeStr = tx.isIncome ? 'Thu' : 'Chi';
            final amountStr = currencyFormat.format(tx.amount);
            return '- $dateStr: $typeStr $amountStr cho nhóm "${tx.category}" (Ghi chú: ${tx.title.isNotEmpty ? tx.title : "Không có"})';
          }).join('\n');

    final prompt = '''
Bạn là chuyên gia phân tích tài chính cá nhân thông minh của ứng dụng "Lợn Đất". Hãy đưa ra phân tích và nhận xét sâu sắc cho tình hình tài chính tháng này của tôi.

Dữ liệu tài chính tháng này:
- Tổng thu nhập: ${currencyFormat.format(totalIncome)}
- Tổng chi tiêu: ${currencyFormat.format(totalExpense)}
- Số dư hiện tại của tất cả các ví: ${currencyFormat.format(currentTotalBalance)}

Chi tiết các giao dịch trong tháng:
$txSummary

Hãy viết một bài nhận xét chi tiết, thân thiện bằng tiếng Việt, bao gồm:
1. Đánh giá tổng quan về tỷ lệ thu chi (tôi có đang tiết kiệm tốt không).
2. Chỉ ra các nhóm chi tiêu nhiều nhất hoặc bất thường.
3. Đưa ra 3 lời khuyên tài chính cụ thể, thực tế để tối ưu hóa chi tiêu trong các ngày tới.

Yêu cầu định dạng: Viết dưới dạng Markdown rõ ràng, dễ đọc, sử dụng emoji phù hợp.
''';

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
      final response = await model.generateContent([Content.text(prompt)]);
      setState(() {
        _geminiResponse = response.text ?? 'Không có phản hồi từ AI.';
        _isLoadingGemini = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingGemini = false;
        _geminiResponse = 'Lỗi kết nối AI: $e';
      });
    }
  }

  Widget _renderMarkdown(String text) {
    final lines = text.split('\n');
    List<Widget> children = [];
    for (var line in lines) {
      if (line.trim().isEmpty) {
        children.add(const SizedBox(height: 8));
        continue;
      }
      // Check for headers (e.g., # or ##)
      if (line.startsWith('#')) {
        final depth = line.indexOf(' ');
        final cleanText = depth != -1 ? line.substring(depth + 1) : line;
        children.add(Padding(
          padding: const EdgeInsets.only(top: 12.0, bottom: 4.0),
          child: Text(
            cleanText,
            style: TextStyle(
              fontSize: depth == 1 ? 18 : (depth == 2 ? 16 : 14),
              fontWeight: FontWeight.bold,
              color: Colors.teal.shade900,
            ),
          ),
        ));
        continue;
      }
      // Check for lists
      bool isBullet = line.trim().startsWith('-') || line.trim().startsWith('*');
      String cleanLine = line.trim();
      if (isBullet) {
        cleanLine = cleanLine.substring(1).trim();
      }

      // Parse bold formatting **bold**
      List<TextSpan> spans = [];
      final regex = RegExp(r'\*\*(.*?)\*\*');
      int start = 0;
      for (var match in regex.allMatches(cleanLine)) {
        if (match.start > start) {
          spans.add(TextSpan(text: cleanLine.substring(start, match.start)));
        }
        spans.add(TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ));
        start = match.end;
      }
      if (start < cleanLine.length) {
        spans.add(TextSpan(text: cleanLine.substring(start)));
      }

      if (isBullet) {
        children.add(Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 4.0, bottom: 4.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• ', style: TextStyle(color: Colors.teal.shade700, fontWeight: FontWeight.bold, fontSize: 16)),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    children: spans,
                    style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.4),
                  ),
                ),
              ),
            ],
          ),
        ));
      } else {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: RichText(
            text: TextSpan(
              children: spans,
              style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.4),
            ),
          ),
        ));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Trợ lý AI Phân Tích'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box('transactions_box').listenable(),
        builder: (context, box, child) {
          // 1. Thu thập dữ liệu giao dịch tháng hiện tại
          final now = DateTime.now();
          final walletBox = Hive.box('wallets_box');
          List<Wallet> wallets = [];
          for (var item in walletBox.values) {
            wallets.add(Wallet.fromMap(item as Map));
          }

          List<Transaction> thisMonthTxs = [];
          for (var item in box.values) {
            final tx = Transaction.fromMap(item as Map);
            final wallet = wallets.firstWhere(
              (w) => w.id == tx.walletId,
              orElse: () => Wallet(id: '', name: '', initialAmount: 0, iconCode: 0),
            );
            if (wallet.excludeFromReport) continue;

            if (tx.date.year == now.year && tx.date.month == now.month) {
              thisMonthTxs.add(tx);
            }
          }

          double totalIncome = 0;
          double totalExpense = 0;
          Map<String, double> categoryExpenses = {};

          for (var tx in thisMonthTxs) {
            if (tx.category == 'Chuyển tiền') continue;
            if (tx.isIncome) {
              totalIncome += tx.amount;
            } else {
              totalExpense += tx.amount;
              categoryExpenses[tx.category] =
                  (categoryExpenses[tx.category] ?? 0) + tx.amount;
            }
          }

          // 2. Tính tổng số dư hiện tại của tất cả các ví hoạt động
          double currentTotalBalance = 0;
          for (var w in wallets) {
            if (!w.excludeFromReport) {
              currentTotalBalance += w.balance;
            }
          }

          // 3. Logic Heuristic Rule-based AI
          // Tính điểm sức khỏe tài chính
          int score = 100;
          String scoreLabel = 'Quản lý Rất Tốt';
          Color scoreColor = Colors.green;

          if (totalIncome == 0 && totalExpense > 0) {
            score = 30;
          } else if (totalIncome > 0) {
            double ratio = totalExpense / totalIncome;
            if (ratio > 1) {
              score = 40;
            } else {
              score = (100 - (ratio * 100)).toInt();
            }
          } else if (totalIncome == 0 && totalExpense == 0) {
            score = 0;
            scoreLabel = 'Chưa có dữ liệu';
            scoreColor = Colors.grey;
          }

          if (score <= 40 && score > 0) {
            scoreLabel = 'Báo động Đỏ';
            scoreColor = Colors.red;
          } else if (score > 40 && score <= 70) {
            scoreLabel = 'Cần Cải Thiện';
            scoreColor = Colors.orange;
          }

          // Phân tích các khoản chi bất thường (lớn hơn 40% tổng chi)
          List<String> anomalies = [];
          categoryExpenses.forEach((cat, amount) {
            if (totalExpense > 0 && (amount / totalExpense) >= 0.4) {
              anomalies.add(
                'Khoản chi cho "$cat" chiếm tận ${(amount / totalExpense * 100).toStringAsFixed(1)}% tổng chi tiêu.',
              );
            }
          });

          // Đưa ra lời khuyên dự đoán
          List<String> advices = [];
          if (now.day > 1 && totalExpense > 0) {
            double dailyAvg = totalExpense / now.day;
            int daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day;
            double projectedExpense = dailyAvg * daysLeft;

            if (currentTotalBalance < projectedExpense &&
                currentTotalBalance > 0) {
              int daysCanSurvive = (currentTotalBalance / dailyAvg).floor();
              advices.add(
                'Với tốc độ chi ${NumberFormat.currency(locale: 'vi_VN', symbol: '₫').format(dailyAvg)}/ngày, bạn sẽ cạn tiền sau $daysCanSurvive ngày nữa. Hãy cắt giảm chi tiêu ngay!',
              );
            } else if (currentTotalBalance <= 0) {
              advices.add(
                'Tài khoản của bạn đã cạn kiệt hoặc âm. Hãy nạp thêm tiền hoặc dừng các khoản chi tiêu ngay lập tức!',
              );
            } else {
              advices.add(
                'Tốc độ chi tiêu của bạn đang ở mức an toàn. Bạn đang chi trung bình ${NumberFormat.currency(locale: 'vi_VN', symbol: '₫').format(dailyAvg)}/ngày.',
              );
            }
          }
          if (totalExpense > totalIncome * 0.8 && totalIncome > 0) {
            advices.add(
              'Bạn đã tiêu hơn 80% thu nhập tháng này. Hãy cân nhắc hoãn các khoản mua sắm không cần thiết.',
            );
          }

          if (totalIncome == 0 && totalExpense == 0) {
            advices.add(
              'Hãy bắt đầu ghi chép các khoản thu chi đầu tiên của tháng để AI có thể phân tích nhé.',
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Khối 1: Điểm sức khỏe tài chính
              _buildSectionCard(
                title: 'Sức Khỏe Tài Chính',
                icon: Icons.favorite,
                color: scoreColor,
                child: Column(
                  children: [
                    Text(
                      '$score/100',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: scoreColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        scoreLabel,
                        style: TextStyle(
                          color: scoreColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Khối: Gemini AI Chuyên Sâu
              _buildSectionCard(
                title: 'Phân Tích Chuyên Sâu',
                icon: Icons.auto_awesome,
                color: Colors.purple.shade700,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isLoadingGemini) ...[
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24.0),
                          child: Column(
                            children: [
                              CircularProgressIndicator(color: Colors.purple),
                              SizedBox(height: 12),
                              Text(
                                'Trợ lý Lợn Đất đang phân tích...',
                                style: TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      )
                    ] else if (_geminiResponse.isNotEmpty) ...[
                      _renderMarkdown(_geminiResponse),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _analyzeWithGemini(
                          totalIncome: totalIncome,
                          totalExpense: totalExpense,
                          currentTotalBalance: currentTotalBalance,
                          transactions: thisMonthTxs,
                        ),
                        icon: const Icon(Icons.refresh, color: Colors.white),
                        label: const Text('Phân tích lại', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ] else ...[
                      const Text(
                        'Nhấn nút bên dưới để yêu cầu Trợ lý AI phân tích tình hình thu chi chi tiết của tháng này.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _analyzeWithGemini(
                          totalIncome: totalIncome,
                          totalExpense: totalExpense,
                          currentTotalBalance: currentTotalBalance,
                          transactions: thisMonthTxs,
                        ),
                        icon: const Icon(Icons.auto_awesome, color: Colors.white),
                        label: const Text('Phân Tích Bằng AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ]
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Khối 2: Sàng lọc & Cảnh báo
              _buildSectionCard(
                title: 'Sàng Lọc Bất Thường',
                icon: Icons.warning_amber_rounded,
                color: Colors.orange,
                child: anomalies.isEmpty
                    ? const Text(
                        'Chưa phát hiện khoản chi tiêu bất thường nào trong tháng này.',
                        style: TextStyle(color: Colors.grey),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: anomalies
                            .map(
                              (e) => Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.lens,
                                      size: 8,
                                      color: Colors.orange,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(e)),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
              ),
              const SizedBox(height: 16),

              // Khối 3: Lời khuyên AI
              _buildSectionCard(
                title: 'Lời Khuyên Từ AI',
                icon: Icons.lightbulb,
                color: Colors.blue,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: advices
                      .map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                size: 20,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  e,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}
