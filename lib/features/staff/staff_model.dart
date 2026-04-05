class StaffModel {
  final String id;
  final String staffId;
  final String fullName;
  final String department;
  final String mobile;
  final bool isActive;
  final String? faceImagePath;
  final List<double>? faceEmbedding;
  final String? shiftId;
  final String? shiftName;

  StaffModel({
    required this.id,
    required this.staffId,
    required this.fullName,
    required this.department,
    required this.mobile,
    this.isActive = true,
    this.faceImagePath,
    this.faceEmbedding,
    this.shiftId,
    this.shiftName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'staffId': staffId,
      'fullName': fullName,
      'department': department,
      'mobile': mobile,
      'isActive': isActive,
      'faceImagePath': faceImagePath,
      'faceEmbedding': faceEmbedding,
      'shiftId': shiftId,
      'shiftName': shiftName,
    };
  }

  factory StaffModel.fromMap(Map<String, dynamic> map) {
    return StaffModel(
      id: map['id'] ?? '',
      staffId: map['staffId'] ?? '',
      fullName: map['fullName'] ?? '',
      department: map['department'] ?? '',
      mobile: map['mobile'] ?? '',
      isActive: map['isActive'] ?? true,
      faceImagePath: map['faceImagePath'],
      faceEmbedding: map['faceEmbedding'] != null
          ? List<double>.from(map['faceEmbedding'])
          : null,
      shiftId: map['shiftId'],
      shiftName: map['shiftName'],
    );
  }

  StaffModel copyWith({
    String? id,
    String? staffId,
    String? fullName,
    String? department,
    String? mobile,
    bool? isActive,
    String? faceImagePath,
    List<double>? faceEmbedding,
    String? shiftId,
    String? shiftName,
  }) {
    return StaffModel(
      id: id ?? this.id,
      staffId: staffId ?? this.staffId,
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      mobile: mobile ?? this.mobile,
      isActive: isActive ?? this.isActive,
      faceImagePath: faceImagePath ?? this.faceImagePath,
      faceEmbedding: faceEmbedding ?? this.faceEmbedding,
      shiftId: shiftId ?? this.shiftId,
      shiftName: shiftName ?? this.shiftName,
    );
  }
}