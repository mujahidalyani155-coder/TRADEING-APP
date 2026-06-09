import 'package:flutter/material.dart';
import '../utils/theme.dart';
import '../models/news_model.dart';
import 'home_screen.dart';

class ResultScreen extends StatelessWidget {
  final String coin;
  final double rsi;
  final Map<String, double> macd;
  final String pattern;
  final String trend;
  final Map<String, double> probability;
  final Map<String, double> levels;
  final double fundamentalScore;
  final List<NewsModel> newsFeeds;
  final Map<String, dynamic> marketStructure; 
  final Map<String, bool> selectedIndicators;

  const ResultScreen({
    super.key,
    required this.coin,
    required this.rsi,
    required this.macd,
    required this.pattern,
    required this.trend,
    required this.probability,
  loop, required this.levels,
    required this.fundamentalScore,
    required this.newsFeeds,
    required this.marketStructure,
    this.selectedIndicators = const {},
  });

 @override
Widget build(BuildContext context) {
  // 🔥 SYNCHRONIZED SIGNAL LOGIC (Connects Top Header directly to Probability Matrix)
  double upProbability = probability['up'] ?? 50.0;
  double downProbability = probability['down'] ?? 50.0;
  double confidenceScore = probability['confidence'] ?? 50.0;

  // Wait if scores are dead equal or confidence is too low for a safe trade
bool isWaitSignal = trend == "SIDEWAYS" || (upProbability - downProbability).abs() < 10;
  
  // Buy only when Up Probability dominates and Trend supports/validates it
  bool isBuySignal = !isWaitSignal && (upProbability > downProbability);
  
  // Sell when Down Probability dominates
  bool isSellSignal = !isWaitSignal && (downProbability > upProbability);

  // ... baaki jitna bhi widget tree aur UI design code hai, bilkul waise ka waisa hi rahega ...
    return Scaffold(
      appBar: AppBar(
        title: Text('${coin.toUpperCase()} QUANT RESULT'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              // 🤖 SECTION 1: MASTER SIGNAL CONSOLE
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isWaitSignal 
                      ? Colors.orange.withOpacity(0.12) 
                      : isBuySignal 
                          ? AppTheme.neonGreen.withOpacity(0.12) 
                          : AppTheme.neonRed.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isWaitSignal ? Colors.orange : isBuySignal ? AppTheme.neonGreen : AppTheme.neonRed, 
                    width: 2
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      isWaitSignal 
                          ? '⚠️ WAIT SIGNAL' 
                          : isBuySignal 
                              ? '📈 BUY SIGNAL (LONG)' 
                              : '📉 SELL SIGNAL (SHORT)',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isWaitSignal ? Colors.orange : isBuySignal ? AppTheme.neonGreen : AppTheme.neonRed,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isWaitSignal 
                          ? 'Reason: Low trade volume consolidation / Undecided indicators.' 
                          : 'Trend Vector: Robot matching structure with automated $trend market cycles.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 🤖 SECTION 2: LIVE SMART MONEY CONCEPTS (SCROLLABLE TEXT ROWS FIXED)
              const Text('SMART MONEY MARKET STRUCTURE', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.neonBlue, letterSpacing: 1)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildScrollableStructureRow('STRUCTURE STATUS', marketStructure['bos'].toString(), AppTheme.textPrimary),
                    const Divider(color: Colors.white10, height: 24),
                    _buildScrollableStructureRow('IMBALANCE (FVG)', marketStructure['fvg'].toString(), Colors.amberAccent),
                    const Divider(color: Colors.white10, height: 24),
                    _buildScrollableStructureRow('STRONG RESISTANCE', '\$${marketStructure['resistance'].toStringAsFixed(2)}', AppTheme.neonRed),
                    const Divider(color: Colors.white10, height: 24),
                    _buildScrollableStructureRow('STRONG SUPPORT', '\$${marketStructure['support'].toStringAsFixed(2)}', AppTheme.neonGreen),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 🤖 SECTION 3: ROBOT CANDLESTICK READING
              const Text('CANDLESTICK STRUCTURE MATRIX', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.neonBlue, letterSpacing: 1)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Icon(Icons.analytics, color: isWaitSignal ? Colors.orange : isBuySignal ? AppTheme.neonGreen : AppTheme.neonRed, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pattern, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary)),
                          const SizedBox(height: 4),
                          const Text('Psychology: Analyzed across multi-period historical lookback frames.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 🤖 SECTION 4: MATHEMATICAL TARGET CHANNELS
              const Text('MATHEMATICAL TARGET CHANNELS', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.neonBlue, letterSpacing: 1)),
              const SizedBox(height: 10),
              isWaitSignal 
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.withOpacity(0.15)),
                      ),
                      child: const Center(
                        child: Text(
                          '🚫 TARGET MODULE INACTIVE\nTrading setups are hidden during high-risk sideways consolidation blocks.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.5),
                        ),
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        children: [
                          _buildTradeRow('ENTRY ZONE', '\$${levels['entryMin']!.toStringAsFixed(2)} - \$${levels['entryMax']!.toStringAsFixed(2)}', AppTheme.textPrimary),
                          const Divider(color: Colors.white10, height: 20),
                          _buildTradeRow('STOP LOSS (SL)', '\$${levels['sl']!.toStringAsFixed(2)}', AppTheme.neonRed),
                          const Divider(color: Colors.white10, height: 20),
                          _buildTradeRow('TARGET PROFIT (TP)', '\$${levels['tp']!.toStringAsFixed(2)}', AppTheme.neonGreen),
                        ],
                      ),
                    ),
              const SizedBox(height: 20),

              // 🤖 SECTION 5: PROBABILITY & METRICS DASHBOARD
              Row(
                children: [
                  Expanded(child: _buildMetricCard('RSI (14)', rsi.toStringAsFixed(2), rsi > 60 ? AppTheme.neonRed : rsi < 40 ? AppTheme.neonGreen : AppTheme.textPrimary)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildMetricCard('HISTOGRAM', macd['histogram']!.toStringAsFixed(4), macd['histogram']! > 0 ? AppTheme.neonGreen : AppTheme.neonRed)),
                ],
              ),
              const SizedBox(height: 12),

              // ✅ LIVE ALGO BREAKDOWN ACCURATE VALUE PANEL
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ALGO PROBABILITY BREAKDOWN', 
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('🚀 BULLISH BIAS', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                            const SizedBox(height: 4),
                            Text(
                              '${probability['up']!.toStringAsFixed(1)}% UP', 
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.neonGreen, fontFamily: 'Courier')
                            ),
                          ],
                        ),
                        Text(
                          'VS', 
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white.withOpacity(0.15), fontFamily: 'Courier')
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('🚨 BEARISH BIAS', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                            const SizedBox(height: 4),
                            Text(
                              '${probability['down']!.toStringAsFixed(1)}% DOWN', 
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.neonRed, fontFamily: 'Courier')
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (probability['up'] ?? 50.0) / 100,
                        minHeight: 6,
                        backgroundColor: AppTheme.neonRed, 
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.neonGreen), 
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(child: _buildMetricCard('CONFIDENCE INDEX', '${probability['confidence']!.toStringAsFixed(1)}%', AppTheme.neonBlue)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildMetricCard('AI SENTIMENT', '${fundamentalScore.toStringAsFixed(1)}%', AppTheme.neonGreen)),
                ],
              ),
              const SizedBox(height: 24),

              // 🤖 SECTION 6: GLOBAL NEWS FEED
             // 📄 result_screen.dart -> Inside main Column -> News Container Section replace karein:
const Text(
  '📢 LIVE FUNDAMENTAL HEADLINES (3 LATEST)', 
  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.neonBlue, letterSpacing: 1)
),
const SizedBox(height: 10),
Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: AppTheme.surface, 
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: Colors.white10),
  ),
  child: newsFeeds.isEmpty
      ? const Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(
            child: Text(
              'No active global news headlines stream inside buffer.', 
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)
            )
          ),
        )
      : ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(), // Main parent single scroll handle karega
          itemCount: newsFeeds.length > 3 ? 3 : newsFeeds.length, // Strictly takes Top 3 Fast News
          separatorBuilder: (context, index) => const Divider(color: Colors.white10, height: 20),
          itemBuilder: (context, index) {
            final article = newsFeeds[index];
            
            // Generate time label for (Now, 2 Before, 3 Before) style representation
            String orderLabel = "NOW";
            if (index == 1) orderLabel = "2 BEFORE";
            if (index == 2) orderLabel = "3 BEFORE";

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Premium Tag Indicator Box
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: index == 0 ? AppTheme.neonGreen.withOpacity(0.15) : Colors.white10,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: index == 0 ? AppTheme.neonGreen : Colors.white24, width: 0.5),
                    ),
                    child: Text(
                      orderLabel,
                      style: TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: index == 0 ? AppTheme.neonGreen : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Title and source structure text block
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          article.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary, fontWeight: FontWeight.w500, height: 1.3),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "SOURCE: ${article.source.toUpperCase()}", 
                          style: const TextStyle(color: AppTheme.neonBlue, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
),

              // ✅ ADDED BUTTON (RE-SCAN ANOTHER CRYPTO ASSET) - exactly as you provided
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.neonBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    // Directly go to HomeScreen – clear all previous screens
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const HomeScreen()),
                      (route) => false,
                    );
                  },
                  child: const Text(
                    'RE-SCAN ANOTHER CRYPTO ASSET',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: valueColor)),
        ],
      ),
    );
  }

  Widget _buildTradeRow(String label, String value, Color valColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold)),
        Text(value, style: TextStyle(color: valColor, fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'Courier')),
      ],
    );
  }

  // ✅ SCROLLABLE TEXT ROW COMPONENT (Never Overflows, Highly Clean Layout)
  Widget _buildScrollableStructureRow(String label, String value, Color valColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
        const SizedBox(width: 10),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true, // Auto scrolls towards end if content is too long
            child: Text(
              value, 
              style: TextStyle(color: valColor, fontWeight: FontWeight.bold, fontSize: 12, fontFamily: 'Courier'),
            ),
          ),
        ),
      ],
    );
  }
}