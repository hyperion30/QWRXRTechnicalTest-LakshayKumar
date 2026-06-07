class NavigationCommand {
  final int x;
  final int y;

  NavigationCommand({
    required this.x,
    required this.y,
  });

  Map<String, dynamic> toJson() {
    return {
      "type": "destination",
      "x": x,
      "y": y,
    };
  }
}