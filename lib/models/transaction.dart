import 'package:hive/hive.dart';

part 'transaction.g.dart'; // Fichier généré par build_runner

@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String type; // 'income' ou 'expense'

  @HiveField(2)
  String category;

  @HiveField(3)
  String? customCategory; // Pour l'option "Autre"

  @HiveField(4)
  int amount;

  @HiveField(5)
  String method;

  @HiveField(6)
  String date; // Format YYYY-MM-DD

  @HiveField(7)
  String time; // Format HH:mm

  @HiveField(8)
  String? desc;

  Transaction({
    required this.id,
    required this.type,
    required this.category,
    this.customCategory,
    required this.amount,
    required this.method,
    required this.date,
    required this.time,
    this.desc,
  });

  String get displayCategory => customCategory ?? category;
  
  bool get isIncome => type == 'income';
}