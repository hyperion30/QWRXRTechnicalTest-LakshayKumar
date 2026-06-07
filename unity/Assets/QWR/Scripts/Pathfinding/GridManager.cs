using System.Collections.Generic;
using UnityEngine;

public class GridManager : MonoBehaviour
{
    public LayerMask obstacleLayer;

    public List<Node> Path;

    public Vector2 gridWorldSize = new Vector2(20, 20);

    public float nodeRadius = 0.5f;

    Node[,] grid;

    float nodeDiameter;

    int gridSizeX;
    int gridSizeY;

    private void Awake()
    {
        nodeDiameter = nodeRadius * 2;

        gridSizeX = Mathf.RoundToInt(gridWorldSize.x / nodeDiameter);
        gridSizeY = Mathf.RoundToInt(gridWorldSize.y / nodeDiameter);

        CreateGrid();
    }

    public IEnumerable<Node> GetAllNodes()
    {
        foreach (Node node in grid)
        {
            yield return node;
        }
    }

    void CreateGrid()
    {
        grid = new Node[gridSizeX, gridSizeY];

        Vector3 worldBottomLeft =
            transform.position
            - Vector3.right * gridWorldSize.x / 2
            - Vector3.forward * gridWorldSize.y / 2;

        for (int x = 0; x < gridSizeX; x++)
        {
            for (int y = 0; y < gridSizeY; y++)
            {
                Vector3 worldPoint =
                    worldBottomLeft
                    + Vector3.right * (x * nodeDiameter + nodeRadius)
                    + Vector3.forward * (y * nodeDiameter + nodeRadius);

                bool walkable =
                    !Physics.CheckSphere(
                        worldPoint,
                        nodeRadius,
                        obstacleLayer);

                grid[x, y] = new Node(
                    walkable,
                    worldPoint,
                    x,
                    y);
            }
        }
    }

    public Node NodeFromWorldPoint(Vector3 worldPosition)
    {
        float percentX =
            (worldPosition.x + gridWorldSize.x / 2) /
            gridWorldSize.x;

        float percentY =
            (worldPosition.z + gridWorldSize.y / 2) /
            gridWorldSize.y;

        percentX = Mathf.Clamp01(percentX);
        percentY = Mathf.Clamp01(percentY);

        int x =
            Mathf.RoundToInt((gridSizeX - 1) * percentX);

        int y =
            Mathf.RoundToInt((gridSizeY - 1) * percentY);

        return grid[x, y];
    }

    public Node NodeFromGridPosition(int x, int y)
    {
        int clampedX =
            Mathf.Clamp(
                x,
                0,
                gridSizeX - 1);

        int clampedY =
            Mathf.Clamp(
                y,
                0,
                gridSizeY - 1);

        return grid[clampedX, clampedY];
    }

    public Vector3 WorldFromGridPosition(int x, int y)
    {
        return NodeFromGridPosition(
            x,
            y).WorldPosition;
    }

    public Vector2Int GridPositionFromWorld(Vector3 worldPosition)
    {
        Node node =
            NodeFromWorldPoint(worldPosition);

        return new Vector2Int(
            node.GridX,
            node.GridY);
    }

    public List<Node> GetNeighbours(Node node)
    {
        List<Node> neighbours = new List<Node>();

        for (int x = -1; x <= 1; x++)
        {
            for (int y = -1; y <= 1; y++)
            {
                if (x == 0 && y == 0)
                    continue;

                int checkX = node.GridX + x;
                int checkY = node.GridY + y;

                if (
                    checkX >= 0 &&
                    checkX < gridSizeX &&
                    checkY >= 0 &&
                    checkY < gridSizeY)
                {
                    neighbours.Add(
                        grid[checkX, checkY]);
                }
            }
        }

        return neighbours;
    }

    public Node[,] Grid
    {
        get { return grid; }
    }

    public int GridSizeX
    {
        get { return gridSizeX; }
    }

    public int GridSizeY
    {
        get { return gridSizeY; }
    }

    private void OnDrawGizmos()
    {
        if (grid == null)
            return;

        foreach (Node node in grid)
        {
            Gizmos.color =
                node.IsWalkable ?
                Color.white :
                Color.red;

            Gizmos.DrawCube(
                node.WorldPosition,
                Vector3.one * (nodeDiameter - .1f));

            if (Path != null)
            {
                if (Path.Contains(node))
                {
                    Gizmos.color = Color.green;

                    Gizmos.DrawCube(
                        node.WorldPosition,
                        Vector3.one * (nodeDiameter - .1f));
                }
            }
        }
    }
}
