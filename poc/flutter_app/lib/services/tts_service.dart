import 'package:bank_parser/bank_parser.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Module D: đọc giao dịch bằng giọng nói.
/// Trên iOS, flutter_tts gọi xuống AVSpeechSynthesizer (đúng yêu cầu spec).
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  // Cài đặt người dùng.
  bool autoRead = true;
  double volume = 1.0; // 0..1
  double rate = 0.5; // 0..1 (0.5 là tốc độ tự nhiên trên iOS)
  bool speakBalance = true;
  bool speakContent = true;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    autoRead = prefs.getBool('autoRead') ?? true;
    volume = prefs.getDouble('volume') ?? 1.0;
    rate = prefs.getDouble('rate') ?? 0.5;
    speakBalance = prefs.getBool('speakBalance') ?? true;
    speakContent = prefs.getBool('speakContent') ?? true;

    await _tts.setLanguage('vi-VN'); // giọng tiếng Việt
    await _tts.setVolume(volume);
    await _tts.setSpeechRate(rate);
    await _tts.awaitSpeakCompletion(true);
    _ready = true;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('autoRead', autoRead);
    await prefs.setDouble('volume', volume);
    await prefs.setDouble('rate', rate);
    await prefs.setBool('speakBalance', speakBalance);
    await prefs.setBool('speakContent', speakContent);
    await _tts.setVolume(volume);
    await _tts.setSpeechRate(rate);
  }

  /// Đọc một giao dịch (dùng câu đọc sinh từ lõi parser).
  Future<void> speakTransaction(Transaction t) async {
    if (!_ready) await init();
    final text = buildSpeech(t,
        speakBalance: speakBalance, speakContent: speakContent);
    await speakRaw(text);
  }

  Future<void> speakRaw(String text) async {
    if (!_ready) await init();
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<List<String>> availableVietnameseVoices() async {
    final voices = await _tts.getVoices as List?;
    if (voices == null) return [];
    return voices
        .whereType<Map>()
        .where((v) => (v['locale'] ?? '').toString().startsWith('vi'))
        .map((v) => v['name'].toString())
        .toList();
  }

  Future<void> setVoice(String name, String locale) =>
      _tts.setVoice({'name': name, 'locale': locale});

  Future<void> stop() => _tts.stop();
}
