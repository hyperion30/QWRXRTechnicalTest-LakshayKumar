import 'package:flutter/material.dart';
import '../models/obstacle_data.dart';

class MinimapWidget extends StatelessWidget {
  final int gridSize;
  final int playerX;
  final int playerY;

  final int? destinationX;
  final int? destinationY;

  final List<ObstacleData> obstacles;
  final List<ObstacleData> pathCells;

  final Function(int x, int y) onCellTapped;

  const MinimapWidget({
    super.key,
    required this.gridSize,
    required this.playerX,
    required this.playerY,
    required this.obstacles,
    required this.pathCells,
    required this.onCellTapped,
    this.destinationX,
    this.destinationY,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: gridSize,
      ),
      itemCount: gridSize * gridSize,
      itemBuilder: (context, index) {
        int x = index % gridSize;
        int y = index ~/ gridSize;

        bool isPlayer = x == playerX && y == playerY;

        bool isDestination = x == destinationX && y == destinationY;

        bool isObstacle = obstacles.any((o) => o.x == x && o.y == y);

        bool isPath = pathCells.any((cell) => cell.x == x && cell.y == y);

        Color color = Colors.white;

        if (isPath) {
          color = Colors.amber;
        }

        if (isObstacle) {
          color = Colors.red;
        }

        if (isPlayer) {
          color = Colors.blue;
        } else if (isDestination) {
          color = Colors.green;
        }

        return GestureDetector(
          onTap: () {
            onCellTapped(x, y);
          },
          child: Container(margin: const EdgeInsets.all(1), color: color),
        );
      },
    );
  }
}
