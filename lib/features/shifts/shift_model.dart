class ShiftModel {
  final String id;
  final String name;
  final String startTime;
  final String endTime;
  final bool isOvernight;
  final bool isActive;

  ShiftModel({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.isOvernight,
    required this.isActive,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'startTime': startTime,
      'endTime': endTime,
      'isOvernight': isOvernight,
      'isActive': isActive,
    };
  }

  factory ShiftModel.fromMap(Map<String, dynamic> map) {
    return ShiftModel(
      id: map['id'],
      name: map['name'],
      startTime: map['startTime'],
      endTime: map['endTime'],
      isOvernight: map['isOvernight'],
      isActive: map['isActive'],
    );
  }

  ShiftModel copyWith({
    String? id,
    String? name,
    String? startTime,
    String? endTime,
    bool? isOvernight,
    bool? isActive,
  }) {
    return ShiftModel(
      id: id ?? this.id,
      name: name ?? this.name,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isOvernight: isOvernight ?? this.isOvernight,
      isActive: isActive ?? this.isActive,
    );
  }
}