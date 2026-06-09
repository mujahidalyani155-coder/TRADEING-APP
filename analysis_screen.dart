import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../utils/theme.dart';
import '../services/api_service.dart';
import '../models/candle_model.dart';
import '../models/news_model.dart';
import '../services/ultimate_analysis_engine.dart';
import 'result_screen.dart';
import 'dart:math';
import '../services/analysis_engine.dart';

class AnalysisScreen extends StatefulWidget {
  final String coin;
  final String timeframe;
  final int candlesLimit;
  final Map<String, bool> selectedIndicators;

  const AnalysisScreen({
    super.key,
    required this.coin,
    required this.timeframe,
    required this.candlesLimit,
    required this.selectedIndicators,
  });

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  bool _isLoading = true;
  String _statusText = "Initializing Quant Terminal Pools...";
  String _errorMessage = '';
  double _livePrice = 0.0;
  List<CandleModel> _candles = [];
  List<NewsModel> _cryptoNews = [];

  @override
  void initState() {
    super.initState();
    _executeRoboticAnalysis();
  }

  Future<void> _executeRoboticAnalysis() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _statusText = "Establishing Secure API Handshake...";
    });

    try {
      final results = await Future.wait([
        ApiService.fetchCandles(
          symbol: widget.coin,
          timeframe: widget.timeframe,
          limit: widget.candlesLimit,
        ),
        ApiService.fetchCryptoNews()
      ]);

      _candles = results[0] as List<CandleModel>;
      _cryptoNews = results[1] as List<NewsModel>;

      if (_candles.isNotEmpty) {
        _livePrice = _candles.last.close;
      }

      setState(() {
        _isLoading = false;
        _statusText = "Quantum Buffers Fully Synchronized.";
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
        _statusText = "API Buffer Overflow / Connection Refused.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
             if (_isLoading)
  Stack(
    alignment: Alignment.center,
    children: [
      SizedBox(
        width: 90,
        height: 90,
        child: CircularProgressIndicator(
          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.neonBlue),
          strokeWidth: 3,
          backgroundColor: AppTheme.neonBlue.withOpacity(0.1),
        ),
      ),
      const Icon(Icons.psychology, color: AppTheme.neonBlue, size: 40),
    ],
  )
else
  // Jab loading complete ho jaye, koi icon ya blank space dikha sakte ho
  const SizedBox(height: 90), // ya kuch aur
              Text(
                widget.coin.toUpperCase(),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2),
              ),
              const SizedBox(height: 6),
              Text(
                "TIMEFRAME BUFFER: ${widget.timeframe.toUpperCase()}",
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, letterSpacing: 1),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white10),
                ),
                child: Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Courier', color: AppTheme.neonGreen, fontSize: 12),
                ),
              ),
              const SizedBox(height: 20),
              if (_errorMessage.isNotEmpty) ...[
                Text(
                  _errorMessage,
                  style: const TextStyle(color: AppTheme.neonRed, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _executeRoboticAnalysis,
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.neonBlue),
                  child: const Text('RETRY CONNECTION'),
                ),
              ],
              if (_isLoading) const SizedBox(height: 20),
              if (!_isLoading && _errorMessage.isEmpty) ...[
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonGreen,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
                      final ultimateResult = UltimateAnalysisEngine.getFinalSignal(
                        candles: _candles,
                        news: _cryptoNews,
                        currentTimestamp: nowSeconds,
                        selectedIndicators: widget.selectedIndicators,
                      );

                      double computedRsi = ultimateResult['rsi'];
                      Map<String, double> computedMacd = ultimateResult['macd'];
                      String finalSignal = ultimateResult['signal'];
                      double upProb = ultimateResult['upProbability'];
                      double downProb = ultimateResult['downProbability'];
                      double confidence = ultimateResult['confidence'];
                      String detectedTrend =
    AnalysisEngine.detectTrend_v2(
        _candles);
                      String candlePattern = ultimateResult['patterns']['single'];
                      if (ultimateResult['patterns']['double'] != "NO_DOUBLE_PATTERN") {
                        candlePattern += " + ${ultimateResult['patterns']['double']}";
                      }
                      if (ultimateResult['patterns']['triple'] != "NO_TRIPLE") {
                        candlePattern += " + ${ultimateResult['patterns']['triple']}";
                      }
                      if (ultimateResult['patterns']['chart'] != "NO_CHART_PATTERN") {
                        candlePattern += " / ${ultimateResult['patterns']['chart']}";
                      }
                      if (ultimateResult['patterns']['harmonic'] != "NONE") {
                        candlePattern += " / HARMONIC: ${ultimateResult['patterns']['harmonic']}";
                      }

                      double newsScore = ultimateResult['newsSentiment'];
                      Map<String, double> computedLevels = ultimateResult['tradeLevels'];

                      Map<String, dynamic> structuralMetrics = {
                        'support': _candles.map((e) => e.low).reduce(min),
                        'resistance': _candles.map((e) => e.high).reduce(max),
                        'fvg': ultimateResult['patterns']['smartMoney']['fvg'],
                        'bos': ultimateResult['patterns']['smartMoney']['bos'],
                      };

                      Map<String, double> computedProb = {
                        'up': upProb,
                        'down': downProb,
                        'confidence': confidence,
                      };

                      final historyBox = Hive.box('scan_history');
                      historyBox.add({
                        'coin': widget.coin,
                        'timeframe': widget.timeframe,
                        'price': _livePrice.toStringAsFixed(2),
                        'rsi': computedRsi.toStringAsFixed(2),
                        'trend': detectedTrend,
                        'signal': finalSignal,
                        'timestamp': DateTime.now().toString().substring(11, 16),
                      });

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ResultScreen(
                            coin: widget.coin,
                            rsi: computedRsi,
                            macd: computedMacd,
                            pattern: candlePattern,
                            trend: detectedTrend,
                            probability: computedProb,
                            levels: computedLevels,
                            fundamentalScore: newsScore,
                            newsFeeds: _cryptoNews,
                            marketStructure: structuralMetrics,
                            selectedIndicators: widget.selectedIndicators,
                          ),
                        ),
                      );
                    },
                    child: const Text(
                      'PROCEED TO ALGO INDICATORS',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black, letterSpacing: 1),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}