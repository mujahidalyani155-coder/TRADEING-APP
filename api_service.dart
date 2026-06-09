import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/candle_model.dart';
import '../models/news_model.dart';
// 📄 api_service.dart ke bilkul top par yeh line add karo:
import 'package:flutter/material.dart';

class ApiService {
  static const String _baseUrl = 'https://api.binance.com/api/v3';

  // 1. Live Price Fetch Karne Ka Function (Jo Missing Tha)
  static Future<double> fetchLivePrice(String symbol) async {
    final url = Uri.parse('$_baseUrl/ticker/price?symbol=${symbol.toUpperCase()}');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return double.parse(data['price'].toString());
      }
      return 0.0;
    } catch (_) {
      return 0.0;
    }
  }

  // 2. Historical Candles Fetch Karne Ka Function
  static Future<List<CandleModel>> fetchCandles({
    required String symbol, 
    required String timeframe, 
  int limit = 200,
  }) async {
    final formattedSymbol = symbol.toUpperCase();
    final url = Uri.parse('$_baseUrl/klines?symbol=$formattedSymbol&interval=$timeframe&limit=$limit');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        return data.map((candle) => CandleModel.fromBinanceList(candle)).toList();
      } else {
        throw Exception('Failed to load market data from Binance');
      }
    } catch (e) {
      throw Exception('Network Error: $e');
    }
  }

  // 3. Real-time Crypto News Fetch Karne Ka Function
 // 📄 api_service.dart -> fetchCryptoNews function ko is tarah replace karein:
static Future<List<NewsModel>> fetchCryptoNews() async {
  try {
    final url = Uri.parse('https://min-api.cryptocompare.com/data/v2/news/?lang=EN');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final Map<String, dynamic> decodedData = json.decode(response.body);
      
      if (decodedData.containsKey('Data') && decodedData['Data'] is List) {
        final List<dynamic> newsList = decodedData['Data'];
        // Strict limit to 3 latest raw news items (Now, 2 Before, 3 Before)
       return newsList
    .take(3)
    .map((item) => NewsModel.fromJson(item))
    .toList();
      }
    }
    return [];
  } catch (e) {
    debugPrint("News Sync Error: $e");
    return [];
  }
}
}