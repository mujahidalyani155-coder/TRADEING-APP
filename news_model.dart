class NewsModel {
  final String title;
  final String source;
  final String url;
  final int publishedAt;

  NewsModel({
    required this.title,
    required this.source,
    required this.url,
    required this.publishedAt,
  });

  factory NewsModel.fromJson(Map<String, dynamic> json) {
    // Safe Extraction with Fallbacks
    String sourceName = 'Crypto News';
    if (json['source_info'] != null && json['source_info'] is Map) {
      sourceName = json['source_info']['name'] ?? 'Crypto News';
    } else if (json['source'] != null) {
      sourceName = json['source'].toString();
    }

    return NewsModel(
      title: json['title']?.toString() ?? 'No Title Available',
      source: sourceName,
      url: json['url']?.toString() ?? '',
      publishedAt: json['published_on'] is int ? json['published_on'] as int : (DateTime.now().millisecondsSinceEpoch ~/ 1000),
    );
  }
}