import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String productId;
  final String userId;
  final String userEmail;
  final double rating;
  final String comment;
  final Timestamp timestamp;

  Review({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userEmail,
    required this.rating,
    required this.comment,
    required this.timestamp,
  });

  // Convierte un objeto Review a un mapa para Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'userId': userId,
      'userEmail': userEmail,
      'rating': rating,
      'comment': comment,
      'timestamp': timestamp,
    };
  }

  // Crea un objeto Review desde un documento de Firestore
  factory Review.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Review(
      id: doc.id,
      productId: data['productId'] ?? '',
      userId: data['userId'] ?? '',
      userEmail: data['userEmail'] ?? 'Anónimo',
      rating: (data['rating'] ?? 0.0).toDouble(),
      comment: data['comment'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }
}