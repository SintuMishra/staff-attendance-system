class AttendanceModel {
  final String id;
  final String staffId;
  final String staffName;
  final String department;
  final DateTime dateTime;
  final String attendanceType;
  final String method;
  final String reason;
  final String? shiftId;
  final String? shiftName;
  final String? shiftDate; // yyyy-MM-dd

  AttendanceModel({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.department,
    required this.dateTime,
    required this.attendanceType,
    required this.method,
    required this.reason,
    this.shiftId,
    this.shiftName,
    this.shiftDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'staffId': staffId,
      'staffName': staffName,
      'department': department,
      'dateTime': dateTime.toIso8601String(),
      'attendanceType': attendanceType,
      'method': method,
      'reason': reason,
      'shiftId': shiftId,
      'shiftName': shiftName,
      'shiftDate': shiftDate,
    };
  }

  factory AttendanceModel.fromMap(Map<String, dynamic> map) {
    return AttendanceModel(
      id: map['id'] ?? '',
      staffId: map['staffId'] ?? '',
      staffName: map['staffName'] ?? '',
      department: map['department'] ?? '',
      dateTime: DateTime.tryParse(map['dateTime'] ?? '') ?? DateTime.now(),
      attendanceType: map['attendanceType'] ?? '',
      method: map['method'] ?? '',
      reason: map['reason'] ?? '',
      shiftId: map['shiftId'],
      shiftName: map['shiftName'],
      shiftDate: map['shiftDate'],
    );
  }
}