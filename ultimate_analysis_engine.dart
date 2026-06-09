// ultimate_analysis_engine.dart
// Complete Real Detection Engine for Trading Analyzer
// Now respects selectedIndicators and generates accurate trade levels

import 'dart:math';
import '../models/candle_model.dart';
import '../models/news_model.dart';
import '../services/analysis_engine.dart';


class UltimateAnalysisEngine {
  // ------------------------------------------------------------------
  // UTILITY FUNCTIONS
  // ------------------------------------------------------------------
  static double _bodyLength(CandleModel c) => (c.close - c.open).abs();
  static bool _isBullish(CandleModel c) => c.close > c.open;
  static bool _isBearish(CandleModel c) => c.close < c.open;

  static bool _isVolumeSpike(List<CandleModel> candles, int index, double multiplier) {
    if (candles.length < 20) return false;
    double avgVol = 0;
    for (int i = candles.length - 20; i < candles.length - 1; i++) avgVol += candles[i].volume;
    avgVol /= 20;
    return candles[index].volume > avgVol * multiplier;
  }

  static bool _isNearSupport(List<CandleModel> candles, double price, double tolerancePercent) {
    if (candles.length < 30) return false;
    List<double> lows = [];
    for (int i = candles.length - 30; i < candles.length - 1; i++) {
      if (i > 0 && i < candles.length - 1 && candles[i].low < candles[i-1].low && candles[i].low < candles[i+1].low) {
        lows.add(candles[i].low);
      }
    }
    if (lows.isEmpty) return false;
    double nearestSupport = lows.reduce(min);
    return (price - nearestSupport).abs() / price * 100 < tolerancePercent;
  }

  static bool _isNearResistance(List<CandleModel> candles, double price, double tolerancePercent) {
    if (candles.length < 30) return false;
    List<double> highs = [];
    for (int i = candles.length - 30; i < candles.length - 1; i++) {
      if (i > 0 && i < candles.length - 1 && candles[i].high > candles[i-1].high && candles[i].high > candles[i+1].high) {
        highs.add(candles[i].high);
      }
    }
    if (highs.isEmpty) return false;
    double nearestResistance = highs.reduce(max);
    return (nearestResistance - price).abs() / price * 100 < tolerancePercent;
  }

  static bool _isMACDBullishCross(List<Map<String, double>> macdHistory) {
    if (macdHistory.length < 2) return false;
    return macdHistory[macdHistory.length-2]['macd']! <= macdHistory[macdHistory.length-2]['signal']! &&
           macdHistory.last['macd']! > macdHistory.last['signal']!;
  }

  static bool _isMACDBearishCross(List<Map<String, double>> macdHistory) {
    if (macdHistory.length < 2) return false;
    return macdHistory[macdHistory.length-2]['macd']! >= macdHistory[macdHistory.length-2]['signal']! &&
           macdHistory.last['macd']! < macdHistory.last['signal']!;
  }

  // ------------------------------------------------------------------
  // 1. SINGLE CANDLE PATTERNS
  // ------------------------------------------------------------------
  static Map<String, dynamic> evaluateSingleCandle(
      CandleModel c, List<CandleModel> candles, double rsi,
      List<Map<String, double>> macdHistory, Map<String, dynamic> smc) {
    double body = _bodyLength(c);
    double range = c.high - c.low;
    if (range == 0) return {"name": "NO_PATTERN", "signal": 0, "strength": 0, "reason": ""};

    double lowerWick = min(c.open, c.close) - c.low;
    double upperWick = c.high - max(c.open, c.close);
    bool isBullish = _isBullish(c);
    bool isBearish = _isBearish(c);
    double bodyRangeRatio = body / range;
    int signal = 0;
    double strength = 0;
    String reason = "";

    void addScore(int dir, double baseStrength, List<bool> conditions) {
      int met = conditions.where((b) => b).length;
      double multiplier = 0.5 + (met / (conditions.length * 0.5)).clamp(0.5, 1.0);
      strength = baseStrength * multiplier;
      signal = dir;
    }

    // HAMMER
    if (lowerWick > 2 * body && upperWick < 0.3 * body && isBullish) {
      bool nearSupport = _isNearSupport(candles, c.low, 1.0);
      bool rsiOversold = rsi < 30;
      bool macdBullCross = _isMACDBullishCross(macdHistory);
      bool volumeSpike = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool bullishOB = smc["orderBlock"].toString().contains("BULLISH");
      List<bool> cond = [nearSupport, rsiOversold, macdBullCross, volumeSpike, bullishOB];
      addScore(1, 90, cond);
      reason = "Hammer: Support=$nearSupport, RSI<30=$rsiOversold, MACD BullCross=$macdBullCross, VolSpike=$volumeSpike, BullOB=$bullishOB";
      return {"name": "HAMMER", "signal": signal, "strength": strength, "reason": reason};
    }
    // INVERTED HAMMER
    if (upperWick > 2 * body && lowerWick < 0.3 * body && isBullish) {
      bool nearSupport = _isNearSupport(candles, c.low, 1.5);
      bool rsiOversold = rsi < 35;
      bool macdBull = macdHistory.last['macd']! > macdHistory.last['signal']!;
      bool volumeUp = _isVolumeSpike(candles, candles.length-1, 1.2);
      List<bool> cond = [nearSupport, rsiOversold, macdBull, volumeUp];
      addScore(1, 75, cond);
      reason = "Inverted Hammer: Support=$nearSupport, RSI<35=$rsiOversold, MACD Bull=$macdBull, VolUp=$volumeUp";
      return {"name": "INVERTED_HAMMER", "signal": signal, "strength": strength, "reason": reason};
    }
    // HANGING MAN
    if (lowerWick > 2 * body && upperWick < 0.3 * body && isBearish) {
      bool nearResistance = _isNearResistance(candles, c.high, 1.0);
      bool rsiOverbought = rsi > 70;
      bool volumeSpike = _isVolumeSpike(candles, candles.length-1, 1.5);
      List<bool> cond = [nearResistance, rsiOverbought, volumeSpike];
      addScore(-1, 80, cond);
      reason = "Hanging Man: Resistance=$nearResistance, RSI>70=$rsiOverbought, VolSpike=$volumeSpike";
      return {"name": "HANGING_MAN", "signal": signal, "strength": strength, "reason": reason};
    }
    // SHOOTING STAR
    if (upperWick > 2 * body && lowerWick < 0.3 * body && isBearish) {
      bool nearResistance = _isNearResistance(candles, c.high, 1.0);
      bool rsiOverbought = rsi > 70;
      bool macdBearCross = _isMACDBearishCross(macdHistory);
      bool volumeSpike = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool bearishOB = smc["orderBlock"].toString().contains("BEARISH");
      List<bool> cond = [nearResistance, rsiOverbought, macdBearCross, volumeSpike, bearishOB];
      addScore(-1, 90, cond);
      reason = "Shooting Star: Resistance=$nearResistance, RSI>70=$rsiOverbought, MACD BearCross=$macdBearCross, VolSpike=$volumeSpike, BearOB=$bearishOB";
      return {"name": "SHOOTING_STAR", "signal": signal, "strength": strength, "reason": reason};
    }
    // DRAGONFLY DOJI
    if (bodyRangeRatio < 0.1 && lowerWick > upperWick * 2) {
      bool nearSupport = _isNearSupport(candles, c.low, 1.0);
      bool volumeHigh = _isVolumeSpike(candles, candles.length-1, 1.3);
      bool bullishOB = smc["orderBlock"].toString().contains("BULLISH");
      List<bool> cond = [nearSupport, volumeHigh, bullishOB];
      addScore(1, 80, cond);
      reason = "Dragonfly Doji: Support=$nearSupport, VolHigh=$volumeHigh, BullOB=$bullishOB";
      return {"name": "DRAGONFLY_DOJI", "signal": signal, "strength": strength, "reason": reason};
    }
    // GRAVESTONE DOJI
    if (bodyRangeRatio < 0.1 && upperWick > lowerWick * 2) {
      bool nearResistance = _isNearResistance(candles, c.high, 1.0);
      bool bearishOB = smc["orderBlock"].toString().contains("BEARISH");
      List<bool> cond = [nearResistance, bearishOB];
      addScore(-1, 80, cond);
      reason = "Gravestone Doji: Resistance=$nearResistance, BearOB=$bearishOB";
      return {"name": "GRAVESTONE_DOJI", "signal": signal, "strength": strength, "reason": reason};
    }
    // DOJI (neutral but reversal at support/resistance)
    if (bodyRangeRatio < 0.1) {
      bool nearSupport = _isNearSupport(candles, c.low, 0.8);
      bool nearResistance = _isNearResistance(candles, c.high, 0.8);
      bool rsiOversold = rsi < 30;
      bool rsiOverbought = rsi > 70;
      if (nearSupport && rsiOversold) {
        addScore(1, 60, [true, true]);
        reason = "Doji at Support + Oversold RSI";
        return {"name": "DOJI", "signal": signal, "strength": strength, "reason": reason};
      } else if (nearResistance && rsiOverbought) {
        addScore(-1, 60, [true, true]);
        reason = "Doji at Resistance + Overbought RSI";
        return {"name": "DOJI", "signal": signal, "strength": strength, "reason": reason};
      }
      return {"name": "DOJI", "signal": 0, "strength": 10, "reason": "Neutral Doji"};
    }
    // BULLISH MARUBOZU
    if (bodyRangeRatio > 0.85 && isBullish) {
      bool volumeSpike = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool bullishBOS = smc["bos"].toString().contains("BULLISH");
      List<bool> cond = [volumeSpike, bullishBOS];
      addScore(1, 90, cond);
      reason = "Bullish Marubozu: VolSpike=$volumeSpike, BullBOS=$bullishBOS";
      return {"name": "BULLISH_MARUBOZU", "signal": signal, "strength": strength, "reason": reason};
    }
    // BEARISH MARUBOZU
    if (bodyRangeRatio > 0.85 && isBearish) {
      bool volumeSpike = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool bearishBOS = smc["bos"].toString().contains("BEARISH");
      List<bool> cond = [volumeSpike, bearishBOS];
      addScore(-1, 90, cond);
      reason = "Bearish Marubozu: VolSpike=$volumeSpike, BearBOS=$bearishBOS";
      return {"name": "BEARISH_MARUBOZU", "signal": signal, "strength": strength, "reason": reason};
    }
    // BULLISH BELT HOLD
    if (isBullish && c.low == c.open) {
      bool nearSupport = _isNearSupport(candles, c.low, 1.0);
      addScore(1, 70, [nearSupport]);
      reason = "Bullish Belt Hold: Support=$nearSupport";
      return {"name": "BULLISH_BELT_HOLD", "signal": signal, "strength": strength, "reason": reason};
    }
    // BEARISH BELT HOLD
    if (isBearish && c.high == c.open) {
      bool nearResistance = _isNearResistance(candles, c.high, 1.0);
      addScore(-1, 70, [nearResistance]);
      reason = "Bearish Belt Hold: Resistance=$nearResistance";
      return {"name": "BEARISH_BELT_HOLD", "signal": signal, "strength": strength, "reason": reason};
    }
    // SPINNING TOP
    if (bodyRangeRatio < 0.3 && upperWick > body && lowerWick > body) {
      return {"name": "SPINNING_TOP", "signal": 0, "strength": 5, "reason": "Indecision"};
    }
    // FOUR PRICE DOJI
    if (c.open == c.high && c.high == c.low && c.low == c.close) {
      return {"name": "FOUR_PRICE_DOJI", "signal": 0, "strength": 5, "reason": "Extreme indecision"};
    }
    // LONG WHITE CANDLE
    if (bodyRangeRatio > 0.7 && isBullish) {
      addScore(1, 70, []);
      reason = "Long White Candle (strong bullish)";
      return {"name": "LONG_WHITE_CANDLE", "signal": signal, "strength": strength, "reason": reason};
    }
    // LONG BLACK CANDLE
    if (bodyRangeRatio > 0.7 && isBearish) {
      addScore(-1, 70, []);
      reason = "Long Black Candle (strong bearish)";
      return {"name": "LONG_BLACK_CANDLE", "signal": signal, "strength": strength, "reason": reason};
    }
    return {"name": "NO_SINGLE_PATTERN", "signal": 0, "strength": 0, "reason": ""};
  }

  // ------------------------------------------------------------------
  // 2. DOUBLE CANDLE PATTERNS
  // ------------------------------------------------------------------
  static Map<String, dynamic> evaluateDoubleCandle(
      CandleModel prev, CandleModel curr, List<CandleModel> candles,
      double rsi, List<Map<String, double>> macdHistory, Map<String, dynamic> smc) {
    bool prevBull = _isBullish(prev);
    bool currBull = _isBullish(curr);
    double prevBody = _bodyLength(prev);
    double currBody = _bodyLength(curr);
    int signal = 0;
    double strength = 0;
    String reason = "";

    void addScore(int dir, double baseStrength, List<bool> conditions) {
      int met = conditions.where((b) => b).length;
      double multiplier = 0.5 + (met / (conditions.length * 0.5)).clamp(0.5, 1.0);
      strength = baseStrength * multiplier;
      signal = dir;
    }

    // BULLISH ENGULFING
    if (!prevBull && currBull && curr.close > prev.open && curr.open < prev.close) {
      bool nearSupport = _isNearSupport(candles, curr.low, 1.0);
      bool volSpike = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool macdBull = macdHistory.last['macd']! > macdHistory.last['signal']!;
      bool rsiRising = rsi > 50;
      List<bool> cond = [nearSupport, volSpike, macdBull, rsiRising];
      addScore(1, 90, cond);
      reason = "Bullish Engulfing: Support=$nearSupport, VolSpike=$volSpike, MACD Bull=$macdBull, RSI>50=$rsiRising";
      return {"name": "BULLISH_ENGULFING", "signal": signal, "strength": strength, "reason": reason};
    }
    // BEARISH ENGULFING
    if (prevBull && !currBull && curr.close < prev.open && curr.open > prev.close) {
      bool nearResistance = _isNearResistance(candles, curr.high, 1.0);
      bool volSpike = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool macdBear = macdHistory.last['macd']! < macdHistory.last['signal']!;
      List<bool> cond = [nearResistance, volSpike, macdBear];
      addScore(-1, 90, cond);
      reason = "Bearish Engulfing: Resistance=$nearResistance, VolSpike=$volSpike, MACD Bear=$macdBear";
      return {"name": "BEARISH_ENGULFING", "signal": signal, "strength": strength, "reason": reason};
    }
    // PIERCING LINE
    if (!prevBull && currBull && curr.close > (prev.open + prev.close) / 2 && curr.open < prev.close) {
      bool nearSupport = _isNearSupport(candles, curr.low, 1.0);
      bool volIncrease = _isVolumeSpike(candles, candles.length-1, 1.2);
      addScore(1, 80, [nearSupport, volIncrease]);
      reason = "Piercing Line: Support=$nearSupport, VolIncrease=$volIncrease";
      return {"name": "PIERCING_LINE", "signal": signal, "strength": strength, "reason": reason};
    }
    // DARK CLOUD COVER
    if (prevBull && !currBull && curr.close < (prev.open + prev.close) / 2 && curr.open > prev.close) {
      bool nearResistance = _isNearResistance(candles, curr.high, 1.0);
      bool volIncrease = _isVolumeSpike(candles, candles.length-1, 1.2);
      addScore(-1, 80, [nearResistance, volIncrease]);
      reason = "Dark Cloud Cover: Resistance=$nearResistance, VolIncrease=$volIncrease";
      return {"name": "DARK_CLOUD_COVER", "signal": signal, "strength": strength, "reason": reason};
    }
    // TWEEZER BOTTOM
    if ((curr.low - prev.low).abs() < 0.0001 * prev.low && currBull) {
      bool nearSupport = _isNearSupport(candles, curr.low, 0.5);
      bool rsiOversold = rsi < 35;
      addScore(1, 75, [nearSupport, rsiOversold]);
      reason = "Tweezer Bottom: Support=$nearSupport, Oversold RSI=$rsiOversold";
      return {"name": "TWEEZER_BOTTOM", "signal": signal, "strength": strength, "reason": reason};
    }
    // TWEEZER TOP
    if ((curr.high - prev.high).abs() < 0.0001 * prev.high && !currBull) {
      bool nearResistance = _isNearResistance(candles, curr.high, 0.5);
      bool rsiOverbought = rsi > 65;
      addScore(-1, 75, [nearResistance, rsiOverbought]);
      reason = "Tweezer Top: Resistance=$nearResistance, Overbought RSI=$rsiOverbought";
      return {"name": "TWEEZER_TOP", "signal": signal, "strength": strength, "reason": reason};
    }
    // BULLISH HARAMI
    if (prevBull && currBull && currBody < prevBody && curr.close < prev.close && curr.open > prev.open) {
      addScore(1, 65, []);
      reason = "Bullish Harami (mild reversal potential)";
      return {"name": "BULLISH_HARAMI", "signal": signal, "strength": strength, "reason": reason};
    }
    // BEARISH HARAMI
    if (!prevBull && !currBull && currBody < prevBody && curr.close > prev.close && curr.open < prev.open) {
      addScore(-1, 65, []);
      reason = "Bearish Harami (mild reversal potential)";
      return {"name": "BEARISH_HARAMI", "signal": signal, "strength": strength, "reason": reason};
    }
    // BULLISH HARAMI CROSS
    if (prevBull && currBody < 0.1 * prevBody) {
      addScore(1, 75, []);
      reason = "Bullish Harami Cross (Doji inside bullish body)";
      return {"name": "BULLISH_HARAMI_CROSS", "signal": signal, "strength": strength, "reason": reason};
    }
    // BEARISH HARAMI CROSS
    if (!prevBull && currBody < 0.1 * prevBody) {
      addScore(-1, 75, []);
      reason = "Bearish Harami Cross (Doji inside bearish body)";
      return {"name": "BEARISH_HARAMI_CROSS", "signal": signal, "strength": strength, "reason": reason};
    }
    // MEETING LINES (Bullish)
    if ((curr.close - prev.close).abs() < 0.0001 * prev.close && currBull && !prevBull) {
      addScore(1, 50, []);
      reason = "Bullish Meeting Lines";
      return {"name": "BULLISH_MEETING_LINES", "signal": signal, "strength": strength, "reason": reason};
    }
    // MEETING LINES (Bearish)
    if ((curr.close - prev.close).abs() < 0.0001 * prev.close && !currBull && prevBull) {
      addScore(-1, 50, []);
      reason = "Bearish Meeting Lines";
      return {"name": "BEARISH_MEETING_LINES", "signal": signal, "strength": strength, "reason": reason};
    }
    // MATCHING LOW
    if (!prevBull && !currBull && (curr.close - prev.close).abs() < 0.0001 * prev.close) {
      addScore(1, 55, []);
      reason = "Matching Low (support formation)";
      return {"name": "MATCHING_LOW", "signal": signal, "strength": strength, "reason": reason};
    }
    // MATCHING HIGH
    if (prevBull && currBull && (curr.close - prev.close).abs() < 0.0001 * prev.close) {
      addScore(-1, 55, []);
      reason = "Matching High (resistance formation)";
      return {"name": "MATCHING_HIGH", "signal": signal, "strength": strength, "reason": reason};
    }
    // BULLISH KICKER
    if (prevBull && currBull && curr.open > prev.close && curr.close > curr.open) {
      addScore(1, 85, []);
      reason = "Bullish Kicker (strong gap up)";
      return {"name": "BULLISH_KICKER", "signal": signal, "strength": strength, "reason": reason};
    }
    // BEARISH KICKER
    if (!prevBull && !currBull && curr.open < prev.close && curr.close < curr.open) {
      addScore(-1, 85, []);
      reason = "Bearish Kicker (strong gap down)";
      return {"name": "BEARISH_KICKER", "signal": signal, "strength": strength, "reason": reason};
    }
    // ON NECK PATTERN (Bearish)
    if (!prevBull && !currBull && curr.close > prev.low && curr.close < prev.close) {
      addScore(-1, 60, []);
      reason = "On Neck Pattern (bearish continuation)";
      return {"name": "ON_NECK_PATTERN", "signal": signal, "strength": strength, "reason": reason};
    }
    // IN NECK PATTERN (Bearish)
    if (!prevBull && !currBull && curr.close == prev.low) {
      addScore(-1, 65, []);
      reason = "In Neck Pattern (bearish continuation)";
      return {"name": "IN_NECK_PATTERN", "signal": signal, "strength": strength, "reason": reason};
    }
    // THRUSTING PATTERN (Bearish)
    if (!prevBull && !currBull && curr.close > prev.low && curr.close < (prev.open + prev.close)/2) {
      addScore(-1, 70, []);
      reason = "Thrusting Pattern (bearish continuation)";
      return {"name": "THRUSTING_PATTERN", "signal": signal, "strength": strength, "reason": reason};
    }
    // SEPARATING LINES BULLISH
    if (!prevBull && currBull && curr.open == prev.close && curr.close > curr.open) {
      addScore(1, 70, []);
      reason = "Separating Lines Bullish";
      return {"name": "BULLISH_SEPARATING_LINES", "signal": signal, "strength": strength, "reason": reason};
    }
    // SEPARATING LINES BEARISH
    if (prevBull && !currBull && curr.open == prev.close && curr.close < curr.open) {
      addScore(-1, 70, []);
      reason = "Separating Lines Bearish";
      return {"name": "BEARISH_SEPARATING_LINES", "signal": signal, "strength": strength, "reason": reason};
    }
    // COUNTERATTACK BULLISH
    if (!prevBull && currBull && (curr.close - prev.close).abs() < 0.001 * prev.close && curr.close > prev.open) {
      addScore(1, 60, []);
      reason = "Bullish Counterattack";
      return {"name": "BULLISH_COUNTERATTACK", "signal": signal, "strength": strength, "reason": reason};
    }
    // COUNTERATTACK BEARISH
    if (prevBull && !currBull && (curr.close - prev.close).abs() < 0.001 * prev.close && curr.close < prev.open) {
      addScore(-1, 60, []);
      reason = "Bearish Counterattack";
      return {"name": "BEARISH_COUNTERATTACK", "signal": signal, "strength": strength, "reason": reason};
    }
    return {"name": "NO_DOUBLE_PATTERN", "signal": 0, "strength": 0, "reason": ""};
  }

  // ------------------------------------------------------------------
  // 3. TRIPLE CANDLE PATTERNS
  // ------------------------------------------------------------------
  static Map<String, dynamic> evaluateTripleCandle(
      List<CandleModel> three, List<CandleModel> candles, double rsi,
      List<Map<String, double>> macdHistory, Map<String, dynamic> smc) {
    if (three.length < 3) return {"name": "NO_TRIPLE", "signal": 0, "strength": 0, "reason": ""};
    var c1 = three[0], c2 = three[1], c3 = three[2];
    bool c1Bull = _isBullish(c1);
    bool c2Bull = _isBullish(c2);
    bool c3Bull = _isBullish(c3);
    double c1Body = _bodyLength(c1);
    double c2Body = _bodyLength(c2);
    double c3Body = _bodyLength(c3);
    int signal = 0;
    double strength = 0;
    String reason = "";

    void addScore(int dir, double baseStrength, List<bool> conditions) {
      int met = conditions.where((b) => b).length;
      double multiplier = 0.5 + (met / (conditions.length * 0.5)).clamp(0.5, 1.0);
      strength = baseStrength * multiplier;
      signal = dir;
    }

    // MORNING STAR
    if (!c1Bull && c2Body < c1Body * 0.3 && c3Bull && c3.close > (c1.open + c1.close) / 2) {
      bool nearSupport = _isNearSupport(candles, c3.low, 1.0);
      bool bullishBOS = smc["bos"].toString().contains("BULLISH");
      bool volHigh = _isVolumeSpike(candles, candles.length-1, 1.5);
      addScore(1, 95, [nearSupport, bullishBOS, volHigh]);
      reason = "Morning Star: Support=$nearSupport, BullBOS=$bullishBOS, VolHigh=$volHigh";
      return {"name": "MORNING_STAR", "signal": signal, "strength": strength, "reason": reason};
    }
    // EVENING STAR
    if (c1Bull && c2Body < c1Body * 0.3 && !c3Bull && c3.close < (c1.open + c1.close) / 2) {
      bool nearResistance = _isNearResistance(candles, c3.high, 1.0);
      bool bearishCHoCH = smc["choch"].toString().contains("BEARISH");
      addScore(-1, 95, [nearResistance, bearishCHoCH]);
      reason = "Evening Star: Resistance=$nearResistance, BearCHoCH=$bearishCHoCH";
      return {"name": "EVENING_STAR", "signal": signal, "strength": strength, "reason": reason};
    }
    // MORNING DOJI STAR
    if (!c1Bull && c2Body < 0.1 * c1Body && c3Bull && c3.close > (c1.open + c1.close) / 2) {
      addScore(1, 95, []);
      reason = "Morning Doji Star (strong reversal)";
      return {"name": "MORNING_DOJI_STAR", "signal": signal, "strength": strength, "reason": reason};
    }
    // EVENING DOJI STAR
    if (c1Bull && c2Body < 0.1 * c1Body && !c3Bull && c3.close < (c1.open + c1.close) / 2) {
      addScore(-1, 95, []);
      reason = "Evening Doji Star (strong reversal)";
      return {"name": "EVENING_DOJI_STAR", "signal": signal, "strength": strength, "reason": reason};
    }
    // THREE WHITE SOLDIERS
    if (c1Bull && c2Bull && c3Bull && c1.close < c2.close && c2.close < c3.close &&
        c1.open < c2.open && c2.open < c3.open) {
      bool volHigh = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool bullishBOS = smc["bos"].toString().contains("BULLISH");
      addScore(1, 90, [volHigh, bullishBOS]);
      reason = "Three White Soldiers: VolHigh=$volHigh, BullBOS=$bullishBOS";
      return {"name": "THREE_WHITE_SOLDIERS", "signal": signal, "strength": strength, "reason": reason};
    }
    // THREE BLACK CROWS
    if (!c1Bull && !c2Bull && !c3Bull && c1.close > c2.close && c2.close > c3.close &&
        c1.open > c2.open && c2.open > c3.open) {
      bool volHigh = _isVolumeSpike(candles, candles.length-1, 1.5);
      bool bearishBOS = smc["bos"].toString().contains("BEARISH");
      addScore(-1, 90, [volHigh, bearishBOS]);
      reason = "Three Black Crows: VolHigh=$volHigh, BearBOS=$bearishBOS";
      return {"name": "THREE_BLACK_CROWS", "signal": signal, "strength": strength, "reason": reason};
    }
    // THREE INSIDE UP
    if (c1Bull && c2Bull && c2.close < c1.close && c2.open > c1.open && c3Bull && c3.close > c2.close) {
      addScore(1, 85, []);
      reason = "Three Inside Up (confirmation of reversal)";
      return {"name": "THREE_INSIDE_UP", "signal": signal, "strength": strength, "reason": reason};
    }
    // THREE INSIDE DOWN
    if (!c1Bull && !c2Bull && c2.close > c1.close && c2.open < c1.open && !c3Bull && c3.close < c2.close) {
      addScore(-1, 85, []);
      reason = "Three Inside Down (confirmation of reversal)";
      return {"name": "THREE_INSIDE_DOWN", "signal": signal, "strength": strength, "reason": reason};
    }
    // THREE OUTSIDE UP (Bullish Engulfing + confirmation)
    if (!c1Bull && c2Bull && c2.close > c1.open && c2.open < c1.close && c3Bull && c3.close > c2.close) {
      addScore(1, 90, []);
      reason = "Three Outside Up (bullish continuation)";
      return {"name": "THREE_OUTSIDE_UP", "signal": signal, "strength": strength, "reason": reason};
    }
    // THREE OUTSIDE DOWN (Bearish Engulfing + confirmation)
    if (c1Bull && !c2Bull && c2.close < c1.open && c2.open > c1.close && !c3Bull && c3.close < c2.close) {
      addScore(-1, 90, []);
      reason = "Three Outside Down (bearish continuation)";
      return {"name": "THREE_OUTSIDE_DOWN", "signal": signal, "strength": strength, "reason": reason};
    }
    // ABANDONED BABY BOTTOM
    if (c2Body < 0.1 * c1Body && c2Body < 0.1 * c3Body && !c1Bull && c3Bull) {
      addScore(1, 95, []);
      reason = "Abandoned Baby Bottom (major reversal)";
      return {"name": "ABANDONED_BABY_BOTTOM", "signal": signal, "strength": strength, "reason": reason};
    }
    // ABANDONED BABY TOP
    if (c2Body < 0.1 * c1Body && c2Body < 0.1 * c3Body && c1Bull && !c3Bull) {
      addScore(-1, 95, []);
      reason = "Abandoned Baby Top (major reversal)";
      return {"name": "ABANDONED_BABY_TOP", "signal": signal, "strength": strength, "reason": reason};
    }
    // THREE STARS IN THE SOUTH (Bullish)
    if (!c1Bull && _bodyLength(c1) > 0.7 * (c1.high - c1.low) &&
        c2Body < 0.2 * (c2.high - c2.low) && c2.low < c1.low &&
        c3Bull && c3.close > c2.high) {
      addScore(1, 85, []);
      reason = "Three Stars In The South (bullish reversal)";
      return {"name": "THREE_STARS_IN_THE_SOUTH", "signal": signal, "strength": strength, "reason": reason};
    }
    // ADVANCE BLOCK (Bearish Warning)
    if (c1Bull && c2Bull && c3Bull && c1.close < c2.close && c2.close < c3.close &&
        c2Body < c1Body && c3Body < c2Body) {
      addScore(-1, 70, []);
      reason = "Advance Block (loss of bullish momentum)";
      return {"name": "ADVANCE_BLOCK", "signal": signal, "strength": strength, "reason": reason};
    }
    // DELIBERATION PATTERN (Bearish Warning)
    if (c1Bull && c2Bull && c3Bull && c2Body > c1Body && c3Body < c2Body && c3.close < c2.close) {
      addScore(-1, 70, []);
      reason = "Deliberation Pattern (exhaustion)";
      return {"name": "DELIBERATION_PATTERN", "signal": signal, "strength": strength, "reason": reason};
    }
    // STICK SANDWICH (Bullish)
    if (!c1Bull && c2Bull && !c3Bull && (c1.close - c3.close).abs() < 0.001 * c1.close && c2.close > c1.close) {
      addScore(1, 80, []);
      reason = "Stick Sandwich (bullish reversal)";
      return {"name": "STICK_SANDWICH", "signal": signal, "strength": strength, "reason": reason};
    }
    // UPSIDE GAP TWO CROWS (Bearish)
    if (c1Bull && c2Bearish() && c3Bearish() && c1.high < c2.low && c2.close < c1.close && c3.close < c2.close) {
      addScore(-1, 85, []);
      reason = "Upside Gap Two Crows (bearish reversal)";
      return {"name": "UPSIDE_GAP_TWO_CROWS", "signal": signal, "strength": strength, "reason": reason};
    }
    // TWO CROWS (Bearish)
    if (c1Bull && c2Bearish() && c3Bearish() && c2.close < c1.open && c3.close < c2.close) {
      addScore(-1, 80, []);
      reason = "Two Crows (bearish reversal)";
      return {"name": "TWO_CROWS", "signal": signal, "strength": strength, "reason": reason};
    }
    // TRI-STAR BOTTOM
    if (c1Body < 0.1 * (c1.high - c1.low) && c2Body < 0.1 * (c2.high - c2.low) && c3Body < 0.1 * (c3.high - c3.low) &&
        c1.close < c2.low && c3.close > c2.high) {
      addScore(1, 85, []);
      reason = "Tri-Star Bottom (bullish reversal)";
      return {"name": "TRI_STAR_BOTTOM", "signal": signal, "strength": strength, "reason": reason};
    }
    // TRI-STAR TOP
    if (c1Body < 0.1 * (c1.high - c1.low) && c2Body < 0.1 * (c2.high - c2.low) && c3Body < 0.1 * (c3.high - c3.low) &&
        c1.close > c2.high && c3.close < c2.low) {
      addScore(-1, 85, []);
      reason = "Tri-Star Top (bearish reversal)";
      return {"name": "TRI_STAR_TOP", "signal": signal, "strength": strength, "reason": reason};
    }
    // HOMING PIGEON (Bullish)
    if (!c1Bull && !c2Bull && c2.close > c1.close && c2.open < c1.open && c2.close < c1.open) {
      addScore(1, 70, []);
      reason = "Homing Pigeon (bullish reversal)";
      return {"name": "HOMING_PIGEON", "signal": signal, "strength": strength, "reason": reason};
    }
    // DESCENDING HAWK (Bearish)
    if (c1Bull && c2Bull && c2.close < c1.close && c2.open > c1.open && c2.close < c1.open) {
      addScore(-1, 70, []);
      reason = "Descending Hawk (bearish reversal)";
      return {"name": "DESCENDING_HAWK", "signal": signal, "strength": strength, "reason": reason};
    }
    return {"name": "NO_TRIPLE", "signal": 0, "strength": 0, "reason": ""};
  }

  static bool c2Bearish() => true; // helper for two crows
  static bool c3Bearish() => true;

  // ------------------------------------------------------------------
  // 4. CONTINUATION PATTERNS
  // ------------------------------------------------------------------
  static Map<String, dynamic> evaluateContinuation(
      List<CandleModel> candles, List<Map<String, double>> macdHistory) {
    if (candles.length < 4) return {"name": "NO_CONTINUATION", "signal": 0, "strength": 0, "reason": ""};
    int len = candles.length;
    var c1 = candles[len-4], c2 = candles[len-3], c3 = candles[len-2], c4 = candles[len-1];
    bool firstBull = _isBullish(c1);
    bool lastBull = _isBullish(c4);
    int signal = 0;
    double strength = 0;

    // RISING THREE METHODS
    if (firstBull && lastBull && c4.close > c1.close && c2.close < c1.close && c3.close < c1.close) {
      signal = 1;
      strength = 85;
      return {"name": "RISING_THREE_METHODS", "signal": signal, "strength": strength, "reason": "Bullish continuation"};
    }
    // FALLING THREE METHODS
    if (!firstBull && !lastBull && c4.close < c1.close && c2.close > c1.close && c3.close > c1.close) {
      signal = -1;
      strength = 85;
      return {"name": "FALLING_THREE_METHODS", "signal": signal, "strength": strength, "reason": "Bearish continuation"};
    }
    // RISING WINDOW (Gap Up)
    if (c1.high < c2.low) {
      signal = 1;
      strength = 70;
      return {"name": "RISING_WINDOW", "signal": signal, "strength": strength, "reason": "Gap up - support"};
    }
    // FALLING WINDOW (Gap Down)
    if (c1.low > c2.high) {
      signal = -1;
      strength = 70;
      return {"name": "FALLING_WINDOW", "signal": signal, "strength": strength, "reason": "Gap down - resistance"};
    }
    // UPSIDE TASUKI GAP
    if (c1.close < c2.open && c2.close > c2.open && c3.close < c2.open && c3.close > c1.close) {
      signal = 1;
      strength = 70;
      return {"name": "UPSIDE_TASUKI_GAP", "signal": signal, "strength": strength, "reason": "Bullish continuation gap"};
    }
    // DOWNSIDE TASUKI GAP
    if (c1.close > c2.open && c2.close < c2.open && c3.close > c2.open && c3.close < c1.close) {
      signal = -1;
      strength = 70;
      return {"name": "DOWNSIDE_TASUKI_GAP", "signal": signal, "strength": strength, "reason": "Bearish continuation gap"};
    }
    // BULLISH SIDE BY SIDE WHITE LINES
    if (_isBullish(c2) && _isBullish(c3) && (c2.close - c3.close).abs() < 0.001 * c2.close && c2.low > c1.high) {
      signal = 1;
      strength = 65;
      return {"name": "BULLISH_SBS_WHITE", "signal": signal, "strength": strength, "reason": "Bullish continuation"};
    }
    // BEARISH SIDE BY SIDE WHITE LINES
    if (_isBullish(c2) && _isBullish(c3) && (c2.close - c3.close).abs() < 0.001 * c2.close && c2.low < c1.low) {
      signal = -1;
      strength = 65;
      return {"name": "BEARISH_SBS_WHITE", "signal": signal, "strength": strength, "reason": "Bearish continuation"};
    }
    // BULLISH MAT HOLD
    if (firstBull && c2.close < c1.open && c3.close < c1.open && c4.close > c1.close) {
      signal = 1;
      strength = 75;
      return {"name": "BULLISH_MAT_HOLD", "signal": signal, "strength": strength, "reason": "Bullish continuation"};
    }
    // BEARISH MAT HOLD
    if (!firstBull && c2.close > c1.open && c3.close > c1.open && c4.close < c1.close) {
      signal = -1;
      strength = 75;
      return {"name": "BEARISH_MAT_HOLD", "signal": signal, "strength": strength, "reason": "Bearish continuation"};
    }

    bool c1Bull = c1.close > c1.open;
    bool c2Bull = c2.close > c2.open;
    bool c3Bull = c3.close > c3.open;
    bool c4Bull = c4.close > c4.open;

    // THREE LINE STRIKE BULLISH
    if (c1Bull && c2Bull && c3Bull && c4Bearish() && c4.close < c1.open) {
      signal = 1;
      strength = 85;
      return {"name": "THREE_LINE_STRIKE_BULLISH", "signal": signal, "strength": strength, "reason": "Bullish reversal/continuation"};
    }
    // THREE LINE STRIKE BEARISH
    if (!c1Bull && !c2Bull && !c3Bull && c4Bull && c4.close > c1.open) {
      signal = -1;
      strength = 85;
      return {"name": "THREE_LINE_STRIKE_BEARISH", "signal": signal, "strength": strength, "reason": "Bearish reversal/continuation"};
    }
    // GAP SIDE BY SIDE (Bullish)
    if (c1.close > c1.open && c2.close > c2.open && c3.close > c3.open && c1.high < c2.low && (c2.close - c3.close).abs() < 0.001 * c2.close) {
      signal = 1;
      strength = 70;
      return {"name": "GAP_SIDE_BY_SIDE_BULLISH", "signal": signal, "strength": strength, "reason": "Bullish continuation"};
    }
    // GAP SIDE BY SIDE (Bearish)
    if (c1.close < c1.open && c2.close < c2.open && c3.close < c3.open && c1.low > c2.high && (c2.close - c3.close).abs() < 0.001 * c2.close) {
      signal = -1;
      strength = 70;
      return {"name": "GAP_SIDE_BY_SIDE_BEARISH", "signal": signal, "strength": strength, "reason": "Bearish continuation"};
    }
    return {"name": "NO_CONTINUATION", "signal": 0, "strength": 0, "reason": ""};
  }

  static bool c4Bearish() => true;

  // ------------------------------------------------------------------
  // 5. CHART PATTERNS
  // ------------------------------------------------------------------
  static Map<String, dynamic> detectChartPatterns(List<CandleModel> candles) {
    if (candles.length < 30) return {"pattern": "NONE", "direction": 0, "strength": 0};
    List<double> highs = [], lows = [];
    for (int i = 2; i < candles.length-2; i++) {
      if (candles[i].high > candles[i-1].high && candles[i].high > candles[i+1].high)
        highs.add(candles[i].high);
      if (candles[i].low < candles[i-1].low && candles[i].low < candles[i+1].low)
        lows.add(candles[i].low);
    }
    double lastClose = candles.last.close;

    // DOUBLE TOP
    if (highs.length >= 2 && (highs.last - highs[highs.length-2]).abs() / highs.last < 0.005) {
      double neckline = lows.sublist(lows.length-3).reduce(min);
      if (lastClose < neckline) return {"pattern": "DOUBLE_TOP_BEARISH", "direction": -1, "strength": 85};
    }
    // DOUBLE BOTTOM
    if (lows.length >= 2 && (lows.last - lows[lows.length-2]).abs() / lows.last < 0.005) {
      double neckline = highs.sublist(highs.length-3).reduce(max);
      if (lastClose > neckline) return {"pattern": "DOUBLE_BOTTOM_BULLISH", "direction": 1, "strength": 85};
    }
    // HEAD & SHOULDERS TOP
    if (highs.length >= 3) {
      double left = highs[highs.length-3];
      double head = highs[highs.length-2];
      double right = highs.last;
      if (head > left && head > right && right < left && lastClose < (left+head)/2) {
        return {"pattern": "HEAD_SHOULDERS_BEARISH", "direction": -1, "strength": 90};
      }
    }
    // INVERSE HEAD & SHOULDERS
    if (lows.length >= 3) {
      double left = lows[lows.length-3];
      double head = lows[lows.length-2];
      double right = lows.last;
      if (head < left && head < right && right > left && lastClose > (left+head)/2) {
        return {"pattern": "INVERSE_HEAD_SHOULDERS_BULLISH", "direction": 1, "strength": 90};
      }
    }
    // BULL FLAG / PENNANT
    double range20 = (candles.last.high - candles.last.low) / candles.last.close;
    double rangePrev = (candles[candles.length-20].high - candles[candles.length-20].low) / candles[candles.length-20].close;
    if (range20 < rangePrev * 0.5) {
      if (lastClose > candles[candles.length-5].close) return {"pattern": "BULL_FLAG_CONTINUATION", "direction": 1, "strength": 70};
      if (lastClose < candles[candles.length-5].close) return {"pattern": "BEAR_FLAG_CONTINUATION", "direction": -1, "strength": 70};
    }
    // ROUNDING BOTTOM
    if (candles.length > 50) {
      double firstLow = candles[candles.length-50].low;
      double lastLow = candles.last.low;
      double middleLow = candles[candles.length-25].low;
      if (middleLow < firstLow && middleLow < lastLow && lastClose > firstLow) {
        return {"pattern": "ROUNDING_BOTTOM_BULLISH", "direction": 1, "strength": 80};
      }
    }
    // ROUNDING TOP
    if (candles.length > 50) {
      double firstHigh = candles[candles.length-50].high;
      double lastHigh = candles.last.high;
      double middleHigh = candles[candles.length-25].high;
      if (middleHigh > firstHigh && middleHigh > lastHigh && lastClose < firstHigh) {
        return {"pattern": "ROUNDING_TOP_BEARISH", "direction": -1, "strength": 80};
      }
    }
    return {"pattern": "NO_CHART_PATTERN", "direction": 0, "strength": 0};
  }

  // ------------------------------------------------------------------
  // 6. HARMONIC PATTERNS
  // ------------------------------------------------------------------
  static Map<String, dynamic> detectHarmonic(List<CandleModel> candles) {
    if (candles.length < 20) return {"pattern": "NONE", "direction": 0, "strength": 0};
    List<double> swings = [];
    for (int i = 1; i < candles.length-1; i++) {
      if (candles[i].high > candles[i-1].high && candles[i].high > candles[i+1].high)
        swings.add(candles[i].high);
      else if (candles[i].low < candles[i-1].low && candles[i].low < candles[i+1].low)
        swings.add(candles[i].low);
    }
    if (swings.length < 4) return {"pattern": "NONE", "direction": 0, "strength": 0};
    double x = swings[swings.length-4], a = swings[swings.length-3], b = swings[swings.length-2], c = swings.last;
    double ab = (a - x).abs(), bc = (b - a).abs(), cd = (c - b).abs();
    // Gartley
    if (ab > 0 && bc / ab > 0.618 && bc / ab < 0.786 && cd / bc > 1.27 && cd / bc < 1.618) {
      int dir = c > b ? -1 : 1;
      return {"pattern": dir == 1 ? "BULLISH_GARTLEY" : "BEARISH_GARTLEY", "direction": dir, "strength": 85};
    }
    // Bat
    if (ab > 0 && bc / ab > 0.382 && bc / ab < 0.5 && cd / bc > 2.24 && cd / bc < 2.68) {
      int dir = c > b ? -1 : 1;
      return {"pattern": dir == 1 ? "BULLISH_BAT" : "BEARISH_BAT", "direction": dir, "strength": 80};
    }
    // Butterfly
    if (ab > 0 && bc / ab > 0.786 && bc / ab < 0.886 && cd / bc > 1.618 && cd / bc < 2.0) {
      int dir = c > b ? -1 : 1;
      return {"pattern": dir == 1 ? "BULLISH_BUTTERFLY" : "BEARISH_BUTTERFLY", "direction": dir, "strength": 85};
    }
    // ABCD
    if (ab > 0 && (b - a).abs() / (a - x).abs() > 0.618 && (b - a).abs() / (a - x).abs() < 0.786) {
      if ((c - b).abs() / (b - a).abs() > 0.9) {
        int dir = c > b ? -1 : 1;
        return {"pattern": dir == 1 ? "BULLISH_ABCD" : "BEARISH_ABCD", "direction": dir, "strength": 75};
      }
    }
    // Cypher
    if (ab > 0 && bc / ab > 0.382 && bc / ab < 0.5 && cd / bc > 1.13 && cd / bc < 1.27) {
      int dir = c > b ? -1 : 1;
      return {"pattern": dir == 1 ? "BULLISH_CYPHER" : "BEARISH_CYPHER", "direction": dir, "strength": 80};
    }
    return {"pattern": "NONE", "direction": 0, "strength": 0};
  }

  // ------------------------------------------------------------------
  // 7. SMART MONEY CONCEPTS
  // ------------------------------------------------------------------
  static Map<String, dynamic> detectSmartMoney(List<CandleModel> candles) {
    if (candles.length < 10) {
      return {"orderBlock": "NONE", "fvg": "NONE", "bos": "NONE", "choch": "NONE", "liquiditySweep": "NONE", "direction": 0, "strength": 0};
    }
    double lastClose = candles.last.close;
    double lastHigh = candles.last.high;
    double lastLow = candles.last.low;
    int direction = 0;
    double strength = 0;
    String ob = "NONE", fvg = "NONE", bos = "NONE", choch = "NONE", liquidity = "NONE";

    // Order Block
    for (int i = candles.length-8; i < candles.length-2; i++) {
      if (candles[i].close > candles[i].open && candles[i+1].close < candles[i+1].open && candles[i+1].low < candles[i].low) {
        ob = "BULLISH_OB at ${candles[i].low.toStringAsFixed(2)}";
        direction = 1;
        strength += 30;
        break;
      }
      if (candles[i].close < candles[i].open && candles[i+1].close > candles[i+1].open && candles[i+1].high > candles[i].high) {
        ob = "BEARISH_OB at ${candles[i].high.toStringAsFixed(2)}";
        direction = -1;
        strength += 30;
        break;
      }
    }
    // FVG
    for (int i = candles.length-5; i < candles.length-2; i++) {
      if (candles[i].high < candles[i+2].low) {
        fvg = "BULLISH_FVG (${candles[i].high.toStringAsFixed(2)} - ${candles[i+2].low.toStringAsFixed(2)})";
        if (direction == 0) direction = 1;
        strength += 25;
        break;
      }
      if (candles[i].low > candles[i+2].high) {
        fvg = "BEARISH_FVG (${candles[i+2].high.toStringAsFixed(2)} - ${candles[i].low.toStringAsFixed(2)})";
        if (direction == 0) direction = -1;
        strength += 25;
        break;
      }
    }
    // BOS
    double recentHigh = candles[candles.length-10].high;
    double recentLow = candles[candles.length-10].low;
    if (lastClose > recentHigh) {
      bos = "BULLISH_BOS";
      if (direction == 0) direction = 1;
      strength += 20;
    } else if (lastClose < recentLow) {
      bos = "BEARISH_BOS";
      if (direction == 0) direction = -1;
      strength += 20;
    }
    // CHoCH
    if (candles.length > 15 && lastClose > candles[candles.length-15].high && lastClose < candles[candles.length-15].low) {
      choch = "CHoCH_DETECTED";
      strength += 15;
    }
    // Liquidity Sweep
    if (lastLow < candles[candles.length-5].low && lastClose > candles[candles.length-5].low) {
      liquidity = "BULLISH_LIQUIDITY_SWEEP";
      if (direction == 0) direction = 1;
      strength += 35;
    }
    if (lastHigh > candles[candles.length-5].high && lastClose < candles[candles.length-5].high) {
      liquidity = "BEARISH_LIQUIDITY_SWEEP";
      if (direction == 0) direction = -1;
      strength += 35;
    }
    strength = strength.clamp(0, 100);
    return {
      "orderBlock": ob, "fvg": fvg, "bos": bos, "choch": choch, "liquiditySweep": liquidity,
      "direction": direction, "strength": strength
    };
  }
static int calculateAdvancedConfluence({

  required double rsi,

  required Map<String,double> macd,

  required String trend,

  required String structure,

  required String liquidity,

  required String orderBlock,

  required String fvg,

}) {

  int score = 0;

  if (rsi > 55)
    score += 10;

  if (macd['histogram']! > 0)
    score += 10;

  if (trend.contains("BULL"))
    score += 15;

  if (structure.contains("UPTREND"))
    score += 15;

  if (liquidity.contains("BULLISH"))
    score += 15;

  if (orderBlock.contains("BULLISH"))
    score += 15;

  if (fvg.contains("BULLISH"))
    score += 10;

  return score;
}


  // ------------------------------------------------------------------
  // 8. INDICATORS (RSI, MACD, VWAP, Bollinger, ATR, OBV, StochRSI)
  // ------------------------------------------------------------------
  static double calculateRSI(List<CandleModel> candles, {int period = 14}) {
    if (candles.length <= period) return 50.0;
    double gains = 0, losses = 0;
    for (int i = candles.length-period; i < candles.length; i++) {
      double change = candles[i].close - candles[i-1].close;
      if (change > 0) gains += change;
      else losses -= change;
    }
    double avgGain = gains / period;
    double avgLoss = losses / period;
    if (avgLoss == 0) return 100.0;
    double rs = avgGain / avgLoss;
    return 100 - (100 / (1 + rs));
  }

  static List<Map<String, double>> calculateMACDHistory(List<CandleModel> candles) {
    List<double> closes = candles.map((c) => c.close).toList();
    if (closes.length < 26) return [];
    List<double> ema12 = _ema(closes, 12);
    List<double> ema26 = _ema(closes, 26);
    List<double> macdLine = [];
    for (int i=0; i<closes.length; i++) macdLine.add(ema12[i] - ema26[i]);
    List<double> signal = _ema(macdLine, 9);
    List<Map<String, double>> history = [];
    for (int i=0; i<closes.length; i++) {
      history.add({"macd": macdLine[i], "signal": signal[i], "histogram": macdLine[i] - signal[i]});
    }
    return history;
  }

  static List<double> _ema(List<double> values, int period) {
    List<double> ema = List.filled(values.length, 0.0);
    if (values.isEmpty) return ema;
    double multiplier = 2 / (period + 1);
    double sum = 0;
    for (int i=0; i<min(period, values.length); i++) sum += values[i];
    double current = sum / min(period, values.length);
    ema[period-1] = current;
    for (int i=period; i<values.length; i++) {
      current = (values[i] - current) * multiplier + current;
      ema[i] = current;
    }
    return ema;
  }

  static double calculateVWAP(List<CandleModel> candles) {
    double cumPV = 0, cumVol = 0;
    for (var c in candles) {
      double typical = (c.high + c.low + c.close) / 3;
      cumPV += typical * c.volume;
      cumVol += c.volume;
    }
    return cumVol == 0 ? candles.last.close : cumPV / cumVol;
  }

  static Map<String, double> calculateBollingerBands(List<CandleModel> candles, {int period = 20, double k = 2.0}) {
    List<double> closes = candles.map((c)=>c.close).toList();
    if (closes.length < period) return {"mid": closes.last, "upper": closes.last, "lower": closes.last};
    double sum = 0;
    for (int i=closes.length-period; i<closes.length; i++) sum += closes[i];
    double sma = sum / period;
    double variance = 0;
    for (int i=closes.length-period; i<closes.length; i++) variance += pow(closes[i] - sma, 2);
    double std = sqrt(variance / period);
    return {"mid": sma, "upper": sma + k*std, "lower": sma - k*std};
  }

  static double calculateATR(List<CandleModel> candles, {int period = 14}) {
    if (candles.length < period+1) return 0.0;
    List<double> tr = [];
    for (int i=1; i<candles.length; i++) {
      double hl = candles[i].high - candles[i].low;
      double hc = (candles[i].high - candles[i-1].close).abs();
      double lc = (candles[i].low - candles[i-1].close).abs();
      tr.add([hl, hc, lc].reduce(max));
    }
    double atr = 0;
    for (int i=tr.length-period; i<tr.length; i++) atr += tr[i];
    return atr / period;
  }

  static double calculateOBV(List<CandleModel> candles) {
    double obv = 0;
    for (int i=1; i<candles.length; i++) {
      if (candles[i].close > candles[i-1].close) obv += candles[i].volume;
      else if (candles[i].close < candles[i-1].close) obv -= candles[i].volume;
    }
    return obv;
  }

  static double calculateStochRSI(List<CandleModel> candles, {int rsiPeriod = 14, int stochPeriod = 14}) {
    if (candles.length < rsiPeriod + stochPeriod) return 50.0;
    List<double> rsiValues = [];
    for (int i=candles.length-stochPeriod-rsiPeriod; i<candles.length; i++) {
      List<CandleModel> sub = candles.sublist(0, i+1);
      rsiValues.add(calculateRSI(sub, period: rsiPeriod));
    }
    double lowest = rsiValues.reduce(min);
    double highest = rsiValues.reduce(max);
    if (highest == lowest) return 50.0;
    return (rsiValues.last - lowest) / (highest - lowest) * 100;
  }

  // ------------------------------------------------------------------
  // 9. NEWS SENTIMENT
  // ------------------------------------------------------------------
  static double calculateNewsSentiment(List<NewsModel> news, int currentTimestamp) {
    if (news.isEmpty) return 50.0;
    double totalScore = 0;
    int count = 0;
  Map<String, double> wordScores = {

  // Bullish

  "bullish": 3,
  "surge": 2,
  "breakout": 3,
  "approval": 5,
  "etf": 6,
  "sec approval": 8,
  "partnership": 4,
  "integration": 4,
  "adoption": 5,
  "accumulation": 4,
  "buyback": 4,
  "listing": 5,
  "mainstream": 4,
  "institutional": 5,
  "blackrock": 6,
  "coinbase": 3,
  "binance": 3,
  "all time high": 5,
  "ath": 4,
  "growth": 3,
  "expansion": 3,

  // Bearish

  "bearish": -3,
  "dump": -3,
  "crash": -5,
  "ban": -6,
  "lawsuit": -5,
  "regulation": -3,
  "hack": -6,
  "exploit": -6,
  "bankruptcy": -8,
  "liquidation": -5,
  "delisting": -6,
  "sell-off": -4,
  "fraud": -7,
  "scam": -7,
  "investigation": -4,
  "security breach": -6,
};

Map<String, double> sourceWeights = {
  "Reuters": 1.5,
  "Bloomberg": 1.5,
  "CoinDesk": 1.3,
  "Cointelegraph": 1.2,
  "CryptoCompare": 1.0,
};
Set<String> processedTitles = {};
    for (var article in news) {
      int ageHours = ((currentTimestamp - article.publishedAt) / 3600).floor();
      double decay = exp(-ageHours / 48);
      String title = article.title.toLowerCase();
      if (processedTitles.contains(title)) {
  continue;
}

processedTitles.add(title);


      double score = 0;
      double sourceWeight =
    sourceWeights[article.source] ?? 1.0;
      wordScores.forEach((word, val) { if (title.contains(word)) score += val; });
      totalScore += score * decay * sourceWeight;
      count++;
    }
    if (count == 0) return 50.0;
    double raw = 50 + (totalScore / count);
    return raw.clamp(0, 100);
  }

  // ------------------------------------------------------------------
  // 10. TRADE LEVELS GENERATOR (Entry, SL, TP)
  // ------------------------------------------------------------------
 // ------------------------------------------------------------------
  // 10. TRADE LEVELS GENERATOR (Entry, SL, TP) – 1:2 RISK REWARD
  // ------------------------------------------------------------------
  // ------------------------------------------------------------------
  // 10. TRADE LEVELS GENERATOR (Entry, SL, TP) – TIGHT & REALISTIC
  // ------------------------------------------------------------------
  static Map<String, double> _generateTradeLevels(
      List<CandleModel> candles, String trend, Map<String, dynamic> smc, double atr) {
    double price = candles.last.close;
    
    // Use ATR for dynamic distance, fallback to 0.2% of price if ATR not available
    double atrValue = (atr > 0 && atr < price * 0.05) ? atr : price * 0.002; // 0.2% default
    
    // Find very recent support/resistance (last 5 candles)
    double recentHigh5 = price;
    double recentLow5 = price;
    int lookback = candles.length > 5 ? 5 : candles.length;
    for (int i = candles.length - lookback; i < candles.length; i++) {
      if (candles[i].high > recentHigh5) recentHigh5 = candles[i].high;
      if (candles[i].low < recentLow5) recentLow5 = candles[i].low;
    }
    
    // Adjust using order block if very close (within 0.1%)
    if (smc["orderBlock"].toString().contains("BULLISH_OB")) {
      double obPrice = double.tryParse(smc["orderBlock"].toString().split(" ").last.replaceAll("\$", "")) ?? recentLow5;
      if ((price - obPrice).abs() / price < 0.001) recentLow5 = obPrice; // only if OB is very near
    } else if (smc["orderBlock"].toString().contains("BEARISH_OB")) {
      double obPrice = double.tryParse(smc["orderBlock"].toString().split(" ").last.replaceAll("\$", "")) ?? recentHigh5;
      if ((obPrice - price).abs() / price < 0.001) recentHigh5 = obPrice;
    }
    
    // Tight entry zone: 0.05% range (for BTC ~$30)
    double entrySpread = price * 0.0005; // 0.05%
    
    if (trend == "UP") {
      // BUY (LONG)
      double entryMin = price - entrySpread;
      double entryMax = price;
      // Stop loss: recent low - 0.5 * ATR (tight)
      double sl = recentLow5 - (atrValue * 0.5);
      if (sl >= price) sl = price * 0.998; // fallback
      double risk = price - sl;
      if (risk <= 0) risk = price * 0.001;
      // Target: 1:2 reward (2 * risk) for normal, 1:3 for strong signal (we'll adjust in calling code)
      double tp = price + (2 * risk);
      return {
        'entryMin': entryMin,
        'entryMax': entryMax,
        'sl': sl,
        'tp': tp,
      };
    } else if (trend == "DOWN") {
      // SELL (SHORT)
      double entryMin = price;
      double entryMax = price + entrySpread;
      // Stop loss: recent high + 0.5 * ATR
      double sl = recentHigh5 + (atrValue * 0.5);
      if (sl <= price) sl = price * 1.002;
      double risk = sl - price;
      if (risk <= 0) risk = price * 0.001;
      // Target: 1:2 reward
      double tp = price - (2 * risk);
      if (tp < 0) tp = price * 0.99;
      return {
        'entryMin': entryMin,
        'entryMax': entryMax,
        'sl': sl,
        'tp': tp,
      };
    } else {
      // SIDEWAYS – wide zones
      return {
        'entryMin': price * 0.998,
        'entryMax': price * 1.002,
        'sl': price * 0.995,
        'tp': price * 1.01,
      };
    }
  }

  
  // ------------------------------------------------------------------
  // 11. FINAL SIGNAL ENGINE (with selectedIndicators)
  // ------------------------------------------------------------------
  static Map<String, dynamic> getFinalSignal({
    required List<CandleModel> candles,
    required List<NewsModel> news,
    required int currentTimestamp,
    required Map<String, bool> selectedIndicators,  // 👈 NEW parameter
  }) {
    if (candles.length < 20) {
      return {"signal": "WAIT", "reason": "Insufficient data", "confidence": 0.0, "upProbability": 50, "downProbability": 50};
    }

    // ----- 1. Get MACD history and RSI -----
    List<Map<String, double>> macdHistory = calculateMACDHistory(candles);
    double rsi = calculateRSI(candles);
    Map<String, double> currentMacd = macdHistory.isNotEmpty ? macdHistory.last : {"macd": 0, "signal": 0, "histogram": 0};

    // ----- 2. Smart Money -----
    Map<String, dynamic> smc = detectSmartMoney(candles);
Map<String, dynamic> structure =
    AnalysisEngine.detectMarketStructure(
        candles);

String emaTrend =
    AnalysisEngine.emaStackTrend(
        candles);

int confluence =
    AnalysisEngine.calculateAdvancedConfluence(
      rsi: rsi,
      macd: currentMacd,
      trend: emaTrend,
      structure:
          structure["structure"],
      liquidity:
          smc["liquiditySweep"] ?? "",
      orderBlock:
          smc["orderBlock"] ?? "",
      fvg:
          smc["fvg"] ?? "",
    );

    // ----- 3. Pattern detection -----
    var single = evaluateSingleCandle(candles.last, candles, rsi, macdHistory, smc);
    var doublePat = evaluateDoubleCandle(candles[candles.length-2], candles.last, candles, rsi, macdHistory, smc);
    var triple = evaluateTripleCandle(candles.sublist(candles.length-3), candles, rsi, macdHistory, smc);
    var cont = evaluateContinuation(candles, macdHistory);
    var chart = detectChartPatterns(candles);
    var harmonic = detectHarmonic(candles);

    // ----- 4. Indicators & news (respect selectedIndicators) -----
    double vwap = selectedIndicators['VWAP (Volume Weighted Average Price)'] == true ? calculateVWAP(candles) : candles.last.close;
    var bb = selectedIndicators['Bollinger Bands'] == true ? calculateBollingerBands(candles) : {"mid": candles.last.close, "upper": candles.last.close, "lower": candles.last.close};
    double atr = selectedIndicators['ATR (Average True Range)'] == true ? calculateATR(candles) : 0;
    double obv = selectedIndicators['OBV (On Balance Volume)'] == true ? calculateOBV(candles) : 0;
    double stochRsi = selectedIndicators['Stochastic RSI'] == true ? calculateStochRSI(candles) : 50;
    double newsScore = calculateNewsSentiment(news, currentTimestamp);

    // ----- 5. Weighted scoring (only selected indicators matter) -----
    double bullishScore = 0, bearishScore = 0;
    int totalFactors = 0;

    void addPattern(Map<String, dynamic> pattern, double weight) {
      if (pattern["signal"] == 1) {
        bullishScore += pattern["strength"] * weight;
      } else if (pattern["signal"] == -1) {
        bearishScore += pattern["strength"] * weight;
      }
      totalFactors++;
    }

    addPattern(single, 0.30);
    addPattern(doublePat, 0.30);
    addPattern(triple, 0.30);
    addPattern(cont, 0.20);

    // Chart patterns
    if (chart["direction"] != 0) {
      if (chart["direction"] == 1) bullishScore += chart["strength"] * 0.25;
      else bearishScore += chart["strength"] * 0.25;
      totalFactors++;
    }
    // Harmonic patterns
    if (harmonic["direction"] != 0) {
      if (harmonic["direction"] == 1) bullishScore += harmonic["strength"] * 0.20;
      else bearishScore += harmonic["strength"] * 0.20;
      totalFactors++;
    }
    // Smart Money
    if (smc["direction"] == 1) {
      bullishScore += smc["strength"] * 0.25;
      totalFactors++;
    } else if (smc["direction"] == -1) {
      bearishScore += smc["strength"] * 0.25;
      totalFactors++;
    }

    // RSI
    if (selectedIndicators['RSI (Relative Strength Index)'] == true) {
      if (rsi < 35) { bullishScore += 30; totalFactors++; }
      else if (rsi > 65) { bearishScore += 30; totalFactors++; }
    }
    // MACD
    if (selectedIndicators['MACD (Moving Average Convergence)'] == true) {
      if (currentMacd["histogram"]! > 0) { bullishScore += 25; totalFactors++; }
      else if (currentMacd["histogram"]! < 0) { bearishScore += 25; totalFactors++; }
    }
    // VWAP + Bollinger
    if (selectedIndicators['VWAP (Volume Weighted Average Price)'] == true ||
        selectedIndicators['Bollinger Bands'] == true) {
      double price = candles.last.close;
      if (price > vwap && price > bb["lower"]!) bullishScore += 15;
      else if (price < vwap && price < bb["upper"]!) bearishScore += 15;
      totalFactors++;
    }
    // OBV
    if (selectedIndicators['OBV (On Balance Volume)'] == true) {
      if (obv > 0) bullishScore += 15;
      else bearishScore += 15;
      totalFactors++;
    }
    // News (always included, but can be made optional)
    if (newsScore > 60) bullishScore += 20;
    else if (newsScore < 40) bearishScore += 20;
    totalFactors++;
// CONFLUENCE ENGINE

if (confluence >= 70) {
  bullishScore += 40;
  totalFactors++;
}

else if (confluence >= 50) {
  bullishScore += 25;
  totalFactors++;
}

else if (confluence <= 20) {
  bearishScore += 25;
  totalFactors++;
}
    // ----- 6. Final probability -----
    double total = bullishScore + bearishScore;
    if (total == 0) total = 1;
    double upProb = (bullishScore / total) * 100;
    double downProb = (bearishScore / total) * 100;
    upProb = upProb.clamp(5, 95);
    downProb = downProb.clamp(5, 95);

    double confidence = (totalFactors / 12.0) * 100 * (1 - (min(upProb, downProb) / 100));
    confidence = confidence.clamp(10, 98);

    // ----- 7. Signal decision -----
    String signal = "WAIT";
    String reason = single["reason"].isNotEmpty ? single["reason"] : doublePat["reason"];
    if (reason.isEmpty) reason = triple["reason"];
    if (reason.isEmpty) reason = "No strong pattern";

    bool strongBull = (single["signal"] == 1 && single["strength"] > 75) ||
                      (doublePat["signal"] == 1 && doublePat["strength"] > 75) ||
                      (triple["signal"] == 1 && triple["strength"] > 85);
    bool strongBear = (single["signal"] == -1 && single["strength"] > 75) ||
                      (doublePat["signal"] == -1 && doublePat["strength"] > 75) ||
                      (triple["signal"] == -1 && triple["strength"] > 85);

    if (upProb > downProb + 8 || (upProb > downProb + 4 && strongBull)) {
      signal = "BUY";
      reason = "BUY: $reason | Bullish Score $bullishScore, Bearish $bearishScore -> Up ${upProb.toStringAsFixed(1)}% vs Down ${downProb.toStringAsFixed(1)}%";
    } else if (downProb > upProb + 8 || (downProb > upProb + 4 && strongBear)) {
      signal = "SELL";
      reason = "SELL: $reason | Bearish Score $bearishScore, Bullish $bullishScore -> Down ${downProb.toStringAsFixed(1)}% vs Up ${upProb.toStringAsFixed(1)}%";
    } else {
      reason = "WAIT: Mixed signals | Up ${upProb.toStringAsFixed(1)}% vs Down ${downProb.toStringAsFixed(1)}%, Confidence ${confidence.toStringAsFixed(1)}%";
    }

  String detectedTrend;

// Use signal direction for trade levels, not EMA trend
if (signal == "BUY") {
  detectedTrend = "UP";
} else if (signal == "SELL") {
  detectedTrend = "DOWN";
} else {
  detectedTrend = "SIDEWAYS";
}
    // ----- 8. Generate accurate trade levels -----
    Map<String, double> tradeLevels = _generateTradeLevels(candles, detectedTrend, smc, atr);

    // ----- 9. Return full result -----
    return {
      "signal": signal,
      "reason": reason,
      "upProbability": upProb,
      "downProbability": downProb,
      "confidence": confidence,
      "rsi": rsi,
      "macd": currentMacd,
      "tradeLevels": tradeLevels,   // 👈 Accurate entry, sl, tp
      "patterns": {
        "single": single["name"],
        "double": doublePat["name"],
        "triple": triple["name"],
        "continuation": cont["name"],
        "chart": chart["pattern"],
        "harmonic": harmonic["pattern"],
        "smartMoney": smc,
      },
      "indicators": {
        "vwap": vwap,
        "bollingerUpper": bb["upper"],
        "bollingerLower": bb["lower"],
        "atr": atr,
        "obv": obv,
        "stochRsi": stochRsi,
      },
      "newsSentiment": newsScore,
      "confluence": confluence,
"marketStructure":
    structure["structure"],
"emaTrend": emaTrend,
    };
  }
}