using UnityEngine;

public class Node
{
    public bool IsWalkable;
    public Vector3 WorldPosition;

    public int GridX;
    public int GridY;

    public int GCost;
    public int HCost;

    public Node Parent;

    public int FCost
    {
        get { return GCost + HCost; }
    }

    public Node(bool isWalkable, Vector3 worldPosition, int gridX, int gridY)
    {
        IsWalkable = isWalkable;
        WorldPosition = worldPosition;
        GridX = gridX;
        GridY = gridY;
    }
}