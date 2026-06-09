import 'dart:math';
import '../models/candle_model.dart';
import '../models/news_model.dart';

class AnalysisEngine {
  
  // ========================== ORIGINAL METHODS (BILKUL WAISE HI) ==========================
  
static int calculateAdvancedConfluence({
  required double rsi,
  required Map<String, double> macd,
  required String trend,
  required String structure,
  required String liquidity,
  required String orderBlock,
  required String fvg,
}) {
  int score = 0;

  if (rsi > 55) score += 10;

  if ((macd['histogram'] ?? 0) > 0) {
    score += 10;
  }

  if (trend.contains("BULL")) {
    score += 15;
  }

  if (structure.contains("UPTREND")) {
    score += 15;
  }

  if (liquidity.contains("BULLISH")) {
    score += 15;
  }

  if (orderBlock.contains("BULLISH")) {
    score += 15;
  }

  if (fvg.contains("BULLISH")) {
    score += 10;
  }

  return score;
}

static Map<String, dynamic> detectMarketStructure(
    List<CandleModel> candles) {

  if (candles.length < 20) {
    return {
      "structure": "UNKNOWN"
    };
  }

  double lastHigh = candles[candles.length - 2].high;
  double prevHigh = candles[candles.length - 6].high;

  double lastLow = candles[candles.length - 2].low;
  double prevLow = candles[candles.length - 6].low;

  bool hh = lastHigh > prevHigh;
  bool hl = lastLow > prevLow;

  bool lh = lastHigh < prevHigh;
  bool ll = lastLow < prevLow;

  if (hh && hl) {
    return {"structure": "UPTREND_HH_HL"};
  }

  if (lh && ll) {
    return {"structure": "DOWNTREND_LH_LL"};
  }

  return {"structure": "RANGE"};
}

static String emaStackTrend(
    List<CandleModel> candles) {

  List<double> closes =
      candles.map((e) => e.close).toList();

  double ema20 =
      calculateEMA(closes, 20).last;

  double ema50 =
      calculateEMA(closes, 50).last;

  double ema200 =
      calculateEMA(closes, 200).last;

  if (ema20 > ema50 &&
      ema50 > ema200) {
    return "STRONG_BULLISH";
  }

  if (ema20 < ema50 &&
      ema50 < ema200) {
    return "STRONG_BEARISH";
  }

  return "NEUTRAL";
}


static Map<String, bool> detectEqualLevels(
    List<CandleModel> candles) {

  double tolerance = 0.001;

  double h1 =
      candles[candles.length - 2].high;

  double h2 =
      candles[candles.length - 6].high;

  double l1 =
      candles[candles.length - 2].low;

  double l2 =
      candles[candles.length - 6].low;

  return {
    "equalHigh":
        (h1 - h2).abs() / h1 < tolerance,

    "equalLow":
        (l1 - l2).abs() / l1 < tolerance,
  };
}


static String detectLiquiditySweep(
    List<CandleModel> candles) {

  if (candles.length < 20)
    return "NONE";

  double prevHigh =
      candles[candles.length - 2].high;

  double prevLow =
      candles[candles.length - 2].low;

  CandleModel current =
      candles.last;

  if (current.high > prevHigh &&
      current.close < prevHigh) {

    return "BEARISH_LIQUIDITY_SWEEP";
  }

  if (current.low < prevLow &&
      current.close > prevLow) {

    return "BULLISH_LIQUIDITY_SWEEP";
  }

  return "NONE";
}
static Map<String, dynamic> detectOrderBlock(
    List<CandleModel> candles) {

  if (candles.length < 20) {
    return {
      "type": "NONE",
      "level": 0.0
    };
  }

  for (int i = candles.length - 10;
      i < candles.length - 2;
      i++) {

    CandleModel c = candles[i];

    double body =
        (c.close - c.open).abs();

    double range =
        c.high - c.low;

    if (range == 0) continue;

    double strength = body / range;

    // Bullish OB

    if (c.close < c.open &&
        strength > 0.6) {

      if (candles[i + 1].close >
          c.high) {

        return {
          "type": "BULLISH_OB",
          "level": c.high
        };
      }
    }

    // Bearish OB

    if (c.close > c.open &&
        strength > 0.6) {

      if (candles[i + 1].close <
          c.low) {

        return {
          "type": "BEARISH_OB",
          "level": c.low
        };
      }
    }
  }

  return {
    "type": "NONE",
    "level": 0.0
  };
}

static Map<String, dynamic> detectProfessionalFVG(
    List<CandleModel> candles) {

  if (candles.length < 5) {
    return {
      "type": "NONE"
    };
  }

  for (int i = 2;
      i < candles.length;
      i++) {

    CandleModel c1 =
        candles[i - 2];

    CandleModel c2 =
        candles[i - 1];

    CandleModel c3 =
        candles[i];

    // Bullish FVG

    if (c1.high < c3.low) {

      return {
        "type": "BULLISH_FVG",
        "top": c3.low,
        "bottom": c1.high,
        "size":
            c3.low - c1.high
      };
    }

    // Bearish FVG

    if (c1.low > c3.high) {

      return {
        "type": "BEARISH_FVG",
        "top": c1.low,
        "bottom": c3.high,
        "size":
            c1.low - c3.high
      };
    }
  }

  return {
    "type": "NONE"
  };
}
  // 1. ORIGINAL RSI



  static double calculateRSI(List<CandleModel> candles, {int period = 14}) {
    if (candles.length <= period) return 50.0;
    double gains = 0, losses = 0;
    for (int i = 1; i <= period; i++) {
      double change = candles[i].close - candles[i - 1].close;
      if (change > 0) gains += change;
      else losses -= change;
    }
    double avgGain = gains / period;
    double avgLoss = losses / period;
    for (int i = period + 1; i < candles.length; i++) {
      double change = candles[i].close - candles[i - 1].close;
      double gain = change > 0 ? change : 0;
      double loss = change < 0 ? -change : 0;
      avgGain = ((avgGain * (period - 1)) + gain) / period;
      avgLoss = ((avgLoss * (period - 1)) + loss) / period;
    }
    if (avgLoss == 0) return 100.0;
    double rs = avgGain / avgLoss;
    return 100 - (100 / (1 + rs));
  }

  // 2. ORIGINAL EMA Helper
  static List<double> calculateEMA(List<double> values, int period) {
    List<double> ema = List.filled(values.length, 0.0);
    if (values.isEmpty) return ema;
    double multiplier = 2 / (period + 1);
    double sum = 0;
    int startup = values.length < period ? values.length : period;
    for (int i = 0; i < startup; i++) sum += values[i];
    double currentEma = sum / startup;
    ema[startup - 1] = currentEma;
    for (int i = startup; i < values.length; i++) {
      currentEma = ((values[i] - currentEma) * multiplier) + currentEma;
      ema[i] = currentEma;
    }
    return ema;
  }

  // 3. ORIGINAL MACD (with histogram)
  static Map<String, double> calculateMACD(List<CandleModel> candles) {
    List<double> closes = candles.map((c) => c.close).toList();
    if (closes.length < 26) return {'macdLine': 0.0, 'signalLine': 0.0, 'histogram': 0.0};
    List<double> ema12 = calculateEMA(closes, 12);
    List<double> ema26 = calculateEMA(closes, 26);
    List<double> macdLineValues = [];
    for (int i = 0; i < closes.length; i++) {
      macdLineValues.add(ema12[i] - ema26[i]);
    }
    List<double> signalLineValues = calculateEMA(macdLineValues, 9);
    return {
      'macdLine': macdLineValues.last,
      'signalLine': signalLineValues.last,
      'histogram': macdLineValues.last - signalLineValues.last,
    };
  }

  // 4. ORIGINAL Trend Detection
  static String detectTrend(List<CandleModel> candles) {
    if (candles.length < 20) return "SIDEWAYS";
    int windowSize = 14;
    double sum = 0;
    for (var c in candles.sublist(candles.length - windowSize)) sum += c.close;
    double shortTermAvg = sum / windowSize;
    double currentPrice = candles.last.close;
    double varianceThreshold = shortTermAvg * 0.0015; 
    if (currentPrice > (shortTermAvg + varianceThreshold)) return "UP";
    if (currentPrice < (shortTermAvg - varianceThreshold)) return "DOWN";
    return "SIDEWAYS";
  }

  // 5. BALANCED Probability Matrix
  static Map<String, double> calculateProbability(double rsi, Map<String, double> macd, String trend) {
    double upScore = 0, downScore = 0;
    if (rsi < 35) {
      upScore += 40;
    } else if (rsi > 65) {
      downScore += 40;
    } else if (rsi >= 45 && rsi <= 55) {
      upScore += 15; 
      downScore += 15;
    } else if (rsi > 55 && rsi <= 65) {
      upScore += 10;
      downScore += 25;
    } else if (rsi < 45 && rsi >= 35) {
      upScore += 25;
      downScore += 10;
    }
    if (macd['histogram']! > 0) {
      upScore += 30;
    } else if (macd['histogram']! < 0) {
      downScore += 30;
    }
    if (trend == "UP") upScore += 30;
    if (trend == "DOWN") downScore += 30;
    if (trend == "SIDEWAYS") { upScore += 15; downScore += 15; }
    double total = upScore + downScore;
    if (total == 0) total = 1;
    double upPct = (upScore / total) * 100;
    double downPct = (downScore / total) * 100;
    double confidence = upPct > downPct ? upPct : downPct;
    return {'up': upPct, 'down': downPct, 'confidence': confidence};
  }

  // 6. ORIGINAL Trade Levels Generator
  static Map<String, double> generateTradeLevels(List<CandleModel> candles, String trend) {
    double currentPrice = candles.last.close;
    double localHigh = candles.last.high;
    double localLow = candles.last.low;
    for (int i = candles.length - 15; i < candles.length; i++) {
      if (candles[i].high > localHigh) localHigh = candles[i].high;
      if (candles[i].low < localLow) localLow = candles[i].low;
    }
    double entryMin, entryMax, sl, tp;
    if (trend == "UP" || currentPrice > (localHigh + localLow) / 2) {
      entryMin = currentPrice * 0.998;
      entryMax = currentPrice * 1.002;
      sl = localLow * 0.995;
      tp = localHigh * 1.02;
    } else {
      entryMin = currentPrice * 0.998;
      entryMax = currentPrice * 1.002;
      sl = localHigh * 1.005;
      tp = localLow * 0.98;
    }
    return {'entryMin': entryMin, 'entryMax': entryMax, 'sl': sl, 'tp': tp};
  }

  // 7. ORIGINAL Fundamental Score
  static double calculateFundamentalScore(List<NewsModel> newsList) {
    if (newsList.isEmpty) return 50.0;
    double sentimentWeight = 50.0;
    final bullishKeywords = ['bullish', 'surge', 'breakout', 'growth', 'adopt', 'sec approval', 'pump', 'rally', 'accumulate', 'buying'];
    final bearishKeywords = ['bearish', 'dump', 'crash', 'ban', 'regulation', 'fud', 'hack', 'liquidated', 'drop', 'sell-off', 'scam'];
    for (var news in newsList) {
      String titleLower = news.title.toLowerCase();
      for (var word in bullishKeywords) if (titleLower.contains(word)) sentimentWeight += 2.0;
      for (var word in bearishKeywords) if (titleLower.contains(word)) sentimentWeight -= 2.0;
    }
    if (sentimentWeight > 100) sentimentWeight = 100;
    if (sentimentWeight < 0) sentimentWeight = 0;
    return sentimentWeight;
  }

  // 8. ORIGINAL Candlestick Pattern Detection
  static String detectPattern(List<CandleModel> candles) {
    if (candles.length < 3) return "No Pattern";
    final current = candles.last;
    final prev = candles[candles.length - 2];
    double body = (current.close - current.open).abs();
    double totalHeight = current.high - current.low;
    if (totalHeight == 0) totalHeight = 0.0001;
    double upperShadow = current.high - (current.close > current.open ? current.close : current.open);
    double lowerShadow = (current.close > current.open ? current.open : current.close) - current.low;
    if (body / totalHeight < 0.1) return "Doji ⚖";
    if (lowerShadow > (body * 2) && upperShadow < (body * 0.5)) return "Hammer 🔨 (Bullish Reversal)";
    if (current.close > current.open && prev.close < prev.open) {
      if (current.open <= prev.close && current.close >= prev.open) return "Bullish Engulfing 📈";
    }
    if (current.close < current.open && prev.close > prev.open) {
      if (current.open >= prev.close && current.close <= prev.open) return "Bearish Engulfing 📉";
    }
    return "Trending Price Action";
  }

  // ========================== NEW PHASE 1 FUNCTIONS (ADDED, NO CONFLICT) ==========================
  
  // 1. 🤖 ROBOTIC CANDLESTICK IDENTIFIER
  static Map<String, dynamic> scanCandlestickPatterns(List<CandleModel> candles) {
    if (candles.length < 5) return {'name': 'UNKNOWN', 'type': 'NEUTRAL', 'desc': 'Insufficent candle stream.'};
    final c1 = candles[candles.length - 1];
    final c2 = candles[candles.length - 2];
    double c1Body = (c1.close - c1.open).abs();
    double c1Range = c1.high - c1.low;
    bool isC1Green = c1.close > c1.open;
    double c2Body = (c2.close - c2.open).abs();
    bool isC2Green = c2.close > c2.open;
    if (!isC2Green && isC1Green && c1Body > c2Body && c1.close > c2.open && c1.open < c2.close) {
      return {'name': 'BULLISH ENGULFING', 'type': 'BULLISH', 'desc': 'Buyers completely overwhelmed the sellers.'};
    }
    if (isC2Green && !isC1Green && c1Body > c2Body && c1.close < c2.open && c1.open > c2.close) {
      return {'name': 'BEARISH ENGULFING', 'type': 'BEARISH', 'desc': 'Sellers completely swallowed previous buying body.'};
    }
    double lowerWick = isC1Green ? (c1.open - c1.low) : (c1.close - c1.low);
    double upperWick = isC1Green ? (c1.high - c1.close) : (c1.high - c1.open);
    if (lowerWick > (2 * c1Body) && upperWick < (0.3 * c1Body)) {
      return {'name': 'BULLISH HAMMER', 'type': 'BULLISH', 'desc': 'Strong bottom support verification.'};
    }
    if (upperWick > (2 * c1Body) && lowerWick < (0.3 * c1Body)) {
      return {'name': 'SHOOTING STAR', 'type': 'BEARISH', 'desc': 'Rejection from overhead resistance.'};
    }
    if (c1Body <= (c1Range * 0.1)) return {'name': 'DOJI', 'type': 'NEUTRAL', 'desc': 'Market awaiting trigger.'};
    return isC1Green 
        ? {'name': 'BULLISH MARUBOZU RHYTHM', 'type': 'BULLISH', 'desc': 'Normal buying pressure.'}
        : {'name': 'BEARISH MOMENTUM BAR', 'type': 'BEARISH', 'desc': 'Sustained selling.'};
  }

  // 2. 🤖 ADVANCED MARKET STRUCTURE
  static Map<String, dynamic> analyzeMarketStructure(List<CandleModel> candles) {
    if (candles.length < 30) return {'support': 0.0, 'resistance': 0.0, 'fvg': 'NONE', 'bos': 'NO BREAKOUT'};
    double highestHigh = 0.0;
    double lowestLow = double.infinity;
    String fvgDetected = 'NO FVG OPEN';
    String bosStatus = 'STRUCTURE INTACT';
    for (int i = candles.length - 25; i < candles.length; i++) {
      if (candles[i].high > highestHigh) highestHigh = candles[i].high;
      if (candles[i].low < lowestLow) lowestLow = candles[i].low;
    }
    for (int i = candles.length - 5; i < candles.length - 2; i++) {
      if (candles[i].high < candles[i + 2].low) {
        fvgDetected = 'BULLISH FVG OPEN (\$${candles[i].high.toStringAsFixed(2)} - \$${candles[i + 2].low.toStringAsFixed(2)})';
        break;
      }
      if (candles[i].low > candles[i + 2].high) {
        fvgDetected = 'BEARISH FVG OPEN (\$${candles[i + 2].high.toStringAsFixed(2)} - \$${candles[i].low.toStringAsFixed(2)})';
        break;
      }
    }
    double recentSwingHigh = candles[candles.length - 10].high;
    if (candles.last.close > recentSwingHigh) bosStatus = 'BULLISH BOS DETECTED (Broken High: \$${recentSwingHigh.toStringAsFixed(2)})';
    return {'support': lowestLow, 'resistance': highestHigh, 'fvg': fvgDetected, 'bos': bosStatus};
  }

  // 3. NEW V2 Probability (balanced matrix)
  static Map<String, double> calculateProbability_v2(double rsi, Map<String, dynamic> pattern, String trend) {
    double upScore = 50.0;
    double downScore = 50.0;
    if (trend == "UP") upScore += 25.0;
    if (trend == "DOWN") downScore += 25.0;
    if (trend == "SIDEWAYS") { upScore += 10.0; downScore += 10.0; }
    if (pattern['type'] == 'BULLISH') upScore += 30.0;
    if (pattern['type'] == 'BEARISH') downScore += 30.0;
    if (rsi < 30) {
      upScore += 25.0;
    } else if (rsi > 70) {
      downScore += 25.0;
    } else if (rsi > 55) {
      downScore += 10.0;
    } else if (rsi < 45) {
      upScore += 10.0;
    }
    double totalCombinedScore = upScore + downScore;
    if (totalCombinedScore == 0) totalCombinedScore = 1;
    double upPct = (upScore / totalCombinedScore) * 100;
    double downPct = (downScore / totalCombinedScore) * 100;
    upPct = upPct.clamp(8.0, 92.0);
    downPct = downPct.clamp(8.0, 92.0);
    if (upPct == 92.0) downPct = 8.0;
    if (downPct == 92.0) upPct = 8.0;
    return {
      'up': double.parse(upPct.toStringAsFixed(1)),
      'down': double.parse(downPct.toStringAsFixed(1)),
      'confidence': double.parse(max(upPct, downPct).toStringAsFixed(1))
    };
  }

  // 4. NEW V2 Trend Detector
 static String detectTrend_v2(
    List<CandleModel> candles) {

  if (candles.length < 50) {
    return "SIDEWAYS";
  }

  List<double> closes =
      candles.map((e) => e.close).toList();

  double ema20 =
      calculateEMA(closes, 20).last;

  double ema50 =
      calculateEMA(closes, 50).last;

  if (ema20 > ema50) {
    return "UP";
  }

  if (ema20 < ema50) {
    return "DOWN";
  }

  return "SIDEWAYS";
}
  // 5. NEW V2 Trade Levels
  static Map<String, double> generateTradeLevels_v2(List<CandleModel> candles, String trend, Map<String, dynamic> structuralData) {
    double currentPrice = candles.last.close;
    double support = structuralData['support'];
    double resistance = structuralData['resistance'];
    double entryMin = currentPrice - (currentPrice * 0.001);
    double entryMax = currentPrice + (currentPrice * 0.001);
    double sl, tp;
    if (trend == "DOWN") {
      sl = resistance > currentPrice ? resistance : currentPrice * 1.015;
      tp = support < currentPrice ? support : currentPrice * 0.98;
    } else {
      sl = support < currentPrice ? support : currentPrice * 0.985;
      tp = resistance > currentPrice ? resistance : currentPrice * 1.02;
    }
    return {'entryMin': entryMin, 'entryMax': entryMax, 'sl': sl, 'tp': tp};
  }

  // 6. NEW V2 RSI
  static double calculateRSI_v2(
    List<CandleModel> candles) {

  return calculateRSI(
    candles,
    period: 14,
  );
}

  // 7. NEW V2 Fundamental Score
  static double calculateFundamentalScore_v2(List<NewsModel> newsList) {
    if (newsList.isEmpty) return 52.0;
    double totalScore = 0;
    for (var article in newsList) {
      String title = article.title.toLowerCase();
      double score = 50.0;
      if (title.contains('bull') || title.contains('surge') || title.contains('pump')) score += 15;
      if (title.contains('bear') || title.contains('dump') || title.contains('drop')) score -= 15;
      totalScore += score;
    }
    return (totalScore / newsList.length).clamp(30.0, 90.0);
  }

  // 8. NEW V2 MACD (placeholder)
static Map<String, double> calculateMACD_v2(
    List<CandleModel> candles) {

  final macd = calculateMACD(candles);

  return {
    'macd': macd['macdLine'] ?? 0.0,
    'signal': macd['signalLine'] ?? 0.0,
  };
}

  // ========================== 🚀 ULTIMATE COMPREHENSIVE CONVERGENCE MATRIX (ADDED) ==========================

  // 🎯 ULTIMATE INSTITUTIONAL CONVERGENCE QUANT MATRIX (100% MATHEMATICAL VALIDATION)
  static Map<String, dynamic> comprehensiveRoboticScan({
    required List<CandleModel> candles,
    required List<NewsModel> newsList,
    required double currentRsi,
    required Map<String, double> currentMacd,
    required Map<String, bool> activeIndicators,
  }) {
    if (candles.length < 20) {
      return {
        'trend': 'SIDEWAYS',
        'pattern': 'INSUFFICIENT BUFFER FOR QUANT SCAN',
        'probability': {'up': 50.0, 'down': 50.0, 'confidence': 10.0},
        'marketStructure': {'structure': 'CHOPPY BUFFER', 'bos': 'NONE', 'choch': 'NONE'}
      };
    }

    // ─── 1. CORE MATH VARIABLES INIT ───
    double bullishScore = 0.0;
    double bearishScore = 0.0;
    int totalScannedRules = 0;

    final latest = candles.last;
    final prev = candles[candles.length - 2];
    final prev2 = candles[candles.length - 3];
    final prev3 = candles[candles.length - 4];

    // ─── 2. SMART MONEY CONCEPTS / ICT MATRIX (HIGH WEIGHTAGE: 40%)
    String structuralStatus = "CHOPPY / CONSOLIDATION";
    String detectedBOS = "NOT CONFIRMED";
    String detectedCHoCH = "STABLE INTERNAL STRUCTURE";

    // Mathematical Order Blocks & FVG Scanners
    double support =
    candles
      .sublist(
        candles.length - 30)
      .map((e) => e.low)
      .reduce(min);

double resistance =
    candles
      .sublist(
        candles.length - 30)
      .map((e) => e.high)
      .reduce(max);
    // Fair Value Gap (FVG) Check (Candle 1 High vs Candle 3 Low)
    bool bullishFVG = latest.close > prev.close && prev2.high < latest.low;
    bool bearishFVG = latest.close < prev.close && prev2.low > latest.high;

    // Market Structure Transitions (BOS / CHoCH)
    if (latest.close > prev2.high && latest.close > prev3.high) {
      structuralStatus = "STRONG BULLISH BREAKOUT";
      detectedBOS = "BULLISH BOS CONFIRMED";
      detectedCHoCH = "CHoCH EXPANSION UP";
      bullishScore += 40.0;
      totalScannedRules += 2;
    } else if (latest.close < prev2.low && latest.close < prev3.low) {
      structuralStatus = "AGGRESSIVE BEARISH DISPLACEMENT";
      detectedBOS = "BEARISH BOS CONFIRMED";
      detectedCHoCH = "CHoCH DISPLACEMENT DOWN";
      bearishScore += 40.0;
      totalScannedRules += 2;
    }

    if (bullishFVG) { bullishScore += 25.0; totalScannedRules++; }
    if (bearishFVG) { bearishScore += 25.0; totalScannedRules++; }

    // Liquidity Sweep Detections
    if (latest.low < prev2.low && latest.close > prev2.low) {
      structuralStatus = "BULLISH LIQUIDITY SWEEP (REVERSAL)";
      bullishScore += 35.0;
      totalScannedRules++;
    }
    if (latest.high > prev2.high && latest.close < prev2.high) {
      structuralStatus = "BEARISH LIQUIDITY SWEEP (REVERSAL)";
      bearishScore += 35.0;
      totalScannedRules++;
    }

    // ─── 3. ADVANCED JAPANESE CANDLESTICK MATRIX (WEIGHTAGE: 20%)
    String finalPatternName = "NO CRITICAL CANDLESTICK PATTERN MATCHED";
    
    // Single Candle Calculation Formulas
    double body = (latest.close - latest.open).abs();
    double totalRange = latest.high - latest.low;
    double upperShadow = latest.high - max(latest.close, latest.open);
    double lowerShadow = min(latest.close, latest.open) - latest.low;

    // Hammer & Shooting Star Formulas
    bool isHammer = lowerShadow > (2 * body) && upperShadow < (0.2 * totalRange) && latest.close > latest.open;
    bool isShootingStar = upperShadow > (2 * body) && lowerShadow < (0.2 * totalRange) && latest.close < latest.open;
    bool isMarubozu = body > (0.85 * totalRange);

    // Double/Triple Candlestick Formulas
    bool isBullishEngulfing = latest.close > latest.open && prev.close < prev.open && latest.close >= prev.open && latest.open <= prev.close;
    bool isBearishEngulfing = latest.close < latest.open && prev.close > prev.open && latest.close <= prev.open && latest.open >= prev.close;
    bool isMorningStar = prev2.close < prev2.open && (prev.close - prev.open).abs() < (prev2.open - prev2.close) * 0.3 && latest.close > latest.open && latest.close > (prev2.open + prev2.close)/2;

    if (isHammer) { finalPatternName = "INSTITUTIONAL HAMMER SUPPORT"; bullishScore += 20; totalScannedRules++; }
    if (isShootingStar) { finalPatternName = "REJECTION SHOOTING STAR RESISTANCE"; bearishScore += 20; totalScannedRules++; }
    if (isBullishEngulfing) { finalPatternName = "BULLISH ENGULFING MOMENTUM TRIGGER"; bullishScore += 25; totalScannedRules++; }
    if (isBearishEngulfing) { finalPatternName = "BEARISH ENGULFING LIQUIDATION WAVE"; bearishScore += 25; totalScannedRules++; }
    if (isMorningStar) { finalPatternName = "TRIPLE CLUSTER MORNING STAR TRAP"; bullishScore += 30; totalScannedRules++; }
    if (isMarubozu && latest.close > latest.open) { finalPatternName = "BULLISH MARUBOZU DISPLACEMENT"; bullishScore += 15; totalScannedRules++; }
    if (isMarubozu && latest.close < latest.open) { finalPatternName = "BEARISH MARUBOZU IMPULSE"; bearishScore += 15; totalScannedRules++; }

    // ─── 4. CLASSIC CHART PATTERNS & HARMONICS (WEIGHTAGE: 20%)
    bool isDoubleBottom = prev3.low.toStringAsFixed(2) == prev.low.toStringAsFixed(2) && latest.close > prev2.high;
    bool isDoubleTop = prev3.high.toStringAsFixed(2) == prev.high.toStringAsFixed(2) && latest.close < prev2.low;

    if (isDoubleBottom) { finalPatternName = "CHART: COMPACT DOUBLE BOTTOM"; bullishScore += 35; totalScannedRules++; }
    if (isDoubleTop) { finalPatternName = "CHART: DISTRIBUTION DOUBLE TOP"; bearishScore += 35; totalScannedRules++; }

    // ─── 5. CORE ALGORITHMIC MATH DATA CROSS-VERIFICATION (WEIGHTAGE: 20%)
    if (currentRsi < 30) { bullishScore += 30; totalScannedRules++; }
    if (currentRsi > 70) { bearishScore += 30; totalScannedRules++; }

    double macdLine = currentMacd['macd'] ?? 0.0;
    double signalLine = currentMacd['signal'] ?? 0.0;
    if (macdLine > signalLine) { bullishScore += 15; totalScannedRules++; }
    else { bearishScore += 15; totalScannedRules++; }

    // ─── 6. DYNAMIC COGNITIVE FUNDAMENTAL NEWS WEIGHT ───
    double positiveNewsWeight = 0;
    double negativeNewsWeight = 0;
    for (var article in newsList) {
      String titleUpper = article.title.toUpperCase();
      if (titleUpper.contains("BULLISH") || titleUpper.contains("PUMP") || titleUpper.contains("SURGE") || titleUpper.contains("BUY")) {
        positiveNewsWeight += 8.0;
      }
      if (titleUpper.contains("BEARISH") || titleUpper.contains("DUMP") || titleUpper.contains("CRASH") || titleUpper.contains("SELL")) {
        negativeNewsWeight += 8.0;
      }
    }
    bullishScore += positiveNewsWeight;
    bearishScore += negativeNewsWeight;

    // ─── 7. FINAL PROBABILITY ENGINE MATHEMATICS ───
    double totalWeight = bullishScore + bearishScore;
    if (totalWeight == 0) totalWeight = 1.0;

    double finalUp = (bullishScore / totalWeight) * 100;
    double finalDown = (bearishScore / totalWeight) * 100;

    if (finalUp > 98.5) { finalUp = 98.5; finalDown = 1.5; }
    if (finalDown > 98.5) { finalDown = 98.5; finalUp = 1.5; }

    double rawDifference = (finalUp - finalDown).abs();
    double computedConfidence = (rawDifference + (totalScannedRules * 2.5)).clamp(10.0, 99.9);

    String finalComputedTrend = "SIDEWAYS";
    if (finalUp > 55.0 && structuralStatus.contains("BULLISH")) finalComputedTrend = "UP";
    if (finalDown > 55.0 && structuralStatus.contains("BEARISH")) finalComputedTrend = "DOWN";

    return {
      'trend': finalComputedTrend,
      'pattern': finalPatternName,
      'probability': {
        'up': finalUp,
        'down': finalDown,
        'confidence': computedConfidence,
      },
      'marketStructure': {
        'structure': structuralStatus,
        'bos': detectedBOS,
        'choch': detectedCHoCH,
      }
    };
  }




  
}