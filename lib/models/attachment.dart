import 'package:equatable/equatable.dart';

class Attachment extends Equatable {
  final String url;
  final String name;
  final String mimeType;

  const Attachment({required this.url, required this.name, required this.mimeType});

  Map<String, dynamic> toMap() => {
        'url': url,
        'name': name,
        'mimeType': mimeType,
      };

  factory Attachment.fromMap(Map<String, dynamic> map) => Attachment(
        url: map['url'] as String,
        name: map['name'] as String,
        mimeType: map['mimeType'] as String,
      );

  @override
  List<Object?> get props => [url, name, mimeType];
}