import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'coin_selection_screen.dart';
import 'timeframe_screen.dart';
import 'analysis_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String selectedCoin = "BTCUSDT";
  String selectedTimeframe = "1h";

  bool _isCandleMode = true;
  bool _showIndicatorsPanel = false;
  final TextEditingController _inputController = TextEditingController(text: "30");

  String _selectedTimeUnit = "Hours";
  final List<String> _allTimeUnits = ["Secs", "Mins", "Hours", "Days", "Weeks", "Months", "Years"];

  final Map<String, bool> activeIndicators = {
    'RSI (Relative Strength Index)': true,
    'MACD (Moving Average Convergence)': true,
    'SMC (Smart Money Market Structure)': true,
    'CANDLE MATRIX (Pattern Reader)': true,
    'EMA (Exponential Moving Average)': false,
    'VWAP (Volume Weighted Average Price)': false,
    'Bollinger Bands': false,
    'Stochastic RSI': false,
    'ATR (Average True Range)': false,
    'Fibonacci Retracement Levels': false,
    'SMC & ICT Blocks (FVG, OB, Liquidity)': true,
    'Harmonic Formations (Gartley, Bat, Butterfly)': true,
    'Wyckoff Price Structure (Spring, UTAD)': false,
    'Classic Chart Shapes (H&S, Double Top/Bottom)': true,
    'Advanced Japanese Formations (Stick Sandwich)': false,
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

 Future<void> _saveOnChange() async {
  await _saveSettings();
  setState(() {});
}

  double _getMinutesPerCandle() {
    switch (selectedTimeframe) {
      case '1m': return 1.0;
      case '5m': return 5.0;
      case '15m': return 15.0;
      case '1h': return 60.0;
      case '4h': return 240.0;
      case '1D': return 1440.0;
      case '1W': return 10080.0;
      default: return 60.0;
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedCoin', selectedCoin);
    await prefs.setString('selectedTimeframe', selectedTimeframe);
    print("TIMEFRAME SAVED = $selectedTimeframe");
    await prefs.setBool('isCandleMode', _isCandleMode);
    await prefs.setString('inputValue', _inputController.text);
    await prefs.setString('timeUnit', _selectedTimeUnit);
    
    final indicatorsJson = Map<String, bool>.from(activeIndicators);
    final indicatorsString = indicatorsJson.keys.map((key) => '$key:${indicatorsJson[key]}').join(',');
    await prefs.setString('indicators', indicatorsString);
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      selectedCoin = prefs.getString('selectedCoin') ?? "BTCUSDT";
      selectedTimeframe = prefs.getString('selectedTimeframe') ?? "1h";
      print("TIMEFRAME LOADED = $selectedTimeframe");
      _isCandleMode = prefs.getBool('isCandleMode') ?? true;
      _inputController.text = prefs.getString('inputValue') ?? "30";
      _selectedTimeUnit = prefs.getString('timeUnit') ?? "Hours";
      
      String? indicatorsStr = prefs.getString('indicators');
      if (indicatorsStr != null) {
        var parts = indicatorsStr.split(',');
        for (var part in parts) {
          var kv = part.split(':');
          if (kv.length == 2) {
            String key = kv[0];
            bool value = kv[1] == 'true';
            if (activeIndicators.containsKey(key)) {
              activeIndicators[key] = value;
            }
          }
        }
      }
    });
  }

  String _getFormattedTickerStatus() {
    int inputVal = int.tryParse(_inputController.text) ?? 30;
    double minutesPerCandle = _getMinutesPerCandle();

    if (_isCandleMode) {
      double totalMinutes = inputVal * minutesPerCandle;
      Duration realDuration = Duration(minutes: totalMinutes.toInt());
      String twoDigits(int n) => n.toString().padLeft(2, "0");
      String hours = twoDigits(realDuration.inHours);
      String minutes = twoDigits(realDuration.inMinutes.remainder(60));
      String seconds = twoDigits(realDuration.inSeconds.remainder(60));
      return "📊 CANDLES: $inputVal  ➔  LOOKBACK CLOCK: $hours:$minutes:$seconds";
    } else {
      double targetMinutes = 0.0;
      if (_selectedTimeUnit == "Secs") targetMinutes = inputVal / 60.0;
      if (_selectedTimeUnit == "Mins") targetMinutes = inputVal.toDouble();
      if (_selectedTimeUnit == "Hours") targetMinutes = inputVal * 60.0;
      if (_selectedTimeUnit == "Days") targetMinutes = inputVal * 1440.0;
      if (_selectedTimeUnit == "Weeks") targetMinutes = inputVal * 10080.0;
      if (_selectedTimeUnit == "Months") targetMinutes = inputVal * 43200.0;
      if (_selectedTimeUnit == "Years") targetMinutes = inputVal * 525600.0;

      int calculatedCandles = (targetMinutes / minutesPerCandle).floor();
      if (calculatedCandles < 1) calculatedCandles = 1;

      Duration realDuration = Duration(minutes: targetMinutes.toInt());
      String twoDigits(int n) => n.toString().padLeft(2, "0");
      String hours = twoDigits(realDuration.inHours);
      String minutes = twoDigits(realDuration.inMinutes.remainder(60));
      String seconds = twoDigits(realDuration.inSeconds.remainder(60));
      return "⏳ CLOCK: $hours:$minutes:$seconds  ➔  FORMED CANDLES: $calculatedCandles";
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('QUANT ANALYSIS TERMINAL'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Market Parameters',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),

              // Asset Selection
              InkWell(
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CoinSelectionScreen()),
                  );
                  if (result != null) {
                    setState(() => selectedCoin = result);
                   await _saveOnChange();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(selectedCoin, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      const Icon(Icons.arrow_drop_down, color: AppTheme.neonBlue),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Timeframe Selection
              InkWell(
                onTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TimeframeScreen()),
                  );
                  if (result != null) {
                    setState(() => selectedTimeframe = result);
                    await _saveOnChange();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("TIMEFRAME: $selectedTimeframe", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
                      const Icon(Icons.av_timer, color: AppTheme.neonBlue),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // CANDLES COUNTER / TIME FRAME MODE toggle (with save)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('CANDLES COUNTER'),
                    selected: _isCandleMode,
                    selectedColor: AppTheme.neonBlue.withOpacity(0.2),
                    onSelected: (val) {
                      setState(() {
                        _isCandleMode = true;
                        _inputController.text = "30";
                      });
                      _saveOnChange(); // 👈 SAVE
                    },
                  ),
                  const SizedBox(width: 16),
                  ChoiceChip(
                    label: const Text('TIME FRAME MODE'),
                    selected: !_isCandleMode,
                    selectedColor: AppTheme.neonBlue.withOpacity(0.2),
                    onSelected: (val) {
                      setState(() {
                        _isCandleMode = false;
                        _inputController.text = "24";
                      });
                      _saveOnChange(); // 👈 SAVE
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Input Field (auto-save on change)
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _inputController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      onChanged: (v) {
                        setState(() {});
                        _saveOnChange(); // 👈 SAVE ON EACH KEY
                      },
                      decoration: InputDecoration(
                        labelText: _isCandleMode ? 'Past Candles Count' : 'Past Lookback Length',
                        labelStyle: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                        filled: true,
                        fillColor: AppTheme.surface,
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white10)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.neonBlue)),
                      ),
                    ),
                  ),
                  if (!_isCandleMode) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedTimeUnit,
                            dropdownColor: AppTheme.surface,
                            isExpanded: true,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                            items: _allTimeUnits.map((String unit) {
                              return DropdownMenuItem<String>(
                                value: unit,
                                child: Text(unit, style: const TextStyle(color: Colors.white)),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                _selectedTimeUnit = val ?? "Hours";
                              });
                              _saveOnChange(); // 👈 SAVE
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),

              // Scrollable counter display
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.neonBlue.withOpacity(0.2)),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Text(
                    _getFormattedTickerStatus(),
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      color: AppTheme.neonGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Indicators toggle
              InkWell(
                onTap: () {
                  setState(() {
                    _showIndicatorsPanel = !_showIndicatorsPanel;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '🔍 ALGO INDICATORS MATRIX CONFIG',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1),
                      ),
                      Icon(
                        _showIndicatorsPanel ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: AppTheme.neonBlue,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showIndicatorsPanel) ...[
                const SizedBox(height: 8),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeIndicators.keys.length,
                  itemBuilder: (context, index) {
                    String key = activeIndicators.keys.elementAt(index);
                    return CheckboxListTile(
                      title: Text(key, style: const TextStyle(fontSize: 13, color: Colors.white)),
                      value: activeIndicators[key],
                      activeColor: AppTheme.neonBlue,
                      onChanged: (bool? value) {
                        setState(() {
                          activeIndicators[key] = value ?? false;
                        });
                        _saveOnChange(); // 👈 SAVE
                      },
                    );
                  },
                ),
              ],
              const SizedBox(height: 24),

              // Start button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.neonBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    int inputVal = int.tryParse(_inputController.text) ?? 30;
                    int finalCandlesLimit = 30;

                    if (_isCandleMode) {
                      finalCandlesLimit = inputVal;
                    } else {
                      double minutesPerCandle = 60.0;
                      if (selectedTimeframe == '1m') minutesPerCandle = 1.0;
                      if (selectedTimeframe == '5m') minutesPerCandle = 5.0;
                      if (selectedTimeframe == '15m') minutesPerCandle = 15.0;
                      if (selectedTimeframe == '4h') minutesPerCandle = 240.0;
                      if (selectedTimeframe == '1D') minutesPerCandle = 1440.0;
                      if (selectedTimeframe == '1W') minutesPerCandle = 10080.0;

                      double targetMinutes = 0.0;
                      if (_selectedTimeUnit == "Secs") targetMinutes = inputVal / 60.0;
                      if (_selectedTimeUnit == "Mins") targetMinutes = inputVal.toDouble();
                      if (_selectedTimeUnit == "Hours") targetMinutes = inputVal * 60.0;
                      if (_selectedTimeUnit == "Days") targetMinutes = inputVal * 1440.0;
                      if (_selectedTimeUnit == "Weeks") targetMinutes = inputVal * 10080.0;
                      if (_selectedTimeUnit == "Months") targetMinutes = inputVal * 43200.0;
                      if (_selectedTimeUnit == "Years") targetMinutes = inputVal * 525600.0;

                      finalCandlesLimit = (targetMinutes / minutesPerCandle).floor();
                      if (finalCandlesLimit < 1) finalCandlesLimit = 1;
                      if (finalCandlesLimit > 1000) finalCandlesLimit = 1000;
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AnalysisScreen(
                          coin: selectedCoin,
                          timeframe: selectedTimeframe,
                          candlesLimit: finalCandlesLimit,
                          selectedIndicators: activeIndicators,
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'START ALGORITHMIC ANALYSIS',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1),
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