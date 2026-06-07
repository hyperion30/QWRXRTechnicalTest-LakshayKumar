class PositionData {
  final double x;
  final double y;
  final double z;
  final int? gridX;
  final int? gridY;

  PositionData({
    required this.x,
    required this.y,
    required this.z,
    this.gridX,
    this.gridY,
  });

  factory PositionData.fromJson(Map<String, dynamic> json) {
    return PositionData(
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      z: (json['z'] as num?)?.toDouble() ?? 0,
      gridX: (json['gx'] as num?)?.toInt(),
      gridY: (json['gy'] as num?)?.toInt(),
    );
  }
}
