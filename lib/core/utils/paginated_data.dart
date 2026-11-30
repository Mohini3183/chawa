import 'package:cloud_firestore/cloud_firestore.dart';

class PaginatedData<T> {
  final List<T> data;
  final DocumentSnapshot? lastDoc;
  final bool hasMore;

  const PaginatedData({
    required this.data,
    this.lastDoc,
    required this.hasMore,
  });
}
