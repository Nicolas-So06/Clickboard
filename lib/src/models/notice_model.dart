import 'package:cloud_firestore/cloud_firestore.dart';

class Notice {
  final String id;
  final String name;

  /// Texto do aviso. Avisos antigos (só com PDF) não têm mensagem.
  final String message;

  /// URL pública do anexo, quando houver.
  final String downloadUrl;

  /// Caminho do anexo no storage, usado para apagá-lo ao retirar o aviso.
  final String storagePath;
  final DateTime? timeCreated;

  Notice({
    this.id = '',
    required this.name,
    this.message = '',
    this.downloadUrl = '',
    this.storagePath = '',
    this.timeCreated,
  });

  bool get hasAttachment => downloadUrl.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'title': name,
        'message': message,
        'url': downloadUrl,
        'storagePath': storagePath,
        'createdAt': timeCreated != null
            ? Timestamp.fromDate(timeCreated!)
            : FieldValue.serverTimestamp(),
      };

  factory Notice.fromSnapshot(
      DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? const {};
    return Notice(
      id: snapshot.id,
      name: (data['title'] ?? '') as String,
      message: (data['message'] ?? '') as String,
      downloadUrl: (data['url'] ?? '') as String,
      storagePath: (data['storagePath'] ?? '') as String,
      timeCreated: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
