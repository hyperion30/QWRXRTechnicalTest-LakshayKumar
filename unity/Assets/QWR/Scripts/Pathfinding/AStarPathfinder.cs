using System.Collections.Generic;
using UnityEngine;

public class AStarPathfinder : MonoBehaviour
{
    GridManager grid;

    private void Awake()
    {
        grid = GetComponent<GridManager>();
    }

    public List<Node> FindPath(Vector3 startPos, Vector3 targetPos)
    {
        Node startNode =
            grid.NodeFromWorldPoint(startPos);

        Node targetNode =
            grid.NodeFromWorldPoint(targetPos);

        foreach (Node node in grid.GetAllNodes())
        {
            node.GCost = 0;
            node.HCost = 0;
            node.Parent = null;
        }

        List<Node> openSet =
            new List<Node>();

        HashSet<Node> closedSet =
            new HashSet<Node>();

        openSet.Add(startNode);

        while (openSet.Count > 0)
        {
            Node currentNode = openSet[0];

            for (int i = 1; i < openSet.Count; i++)
            {
                if (
                    openSet[i].FCost <
                    currentNode.FCost ||
                    (
                        openSet[i].FCost ==
                        currentNode.FCost &&
                        openSet[i].HCost <
                        currentNode.HCost
                    )
                )
                {
                    currentNode = openSet[i];
                }
            }

            openSet.Remove(currentNode);
            closedSet.Add(currentNode);

            if (currentNode == targetNode)
            {
                List<Node> finalPath =
                    RetracePath(startNode, targetNode);

                grid.Path = finalPath;

                return finalPath;
            }

            foreach (
                Node neighbour
                in grid.GetNeighbours(currentNode))
            {
                if (
                    !neighbour.IsWalkable ||
                    closedSet.Contains(neighbour))
                    continue;

                int newCost =
                    currentNode.GCost +
                    GetDistance(
                        currentNode,
                        neighbour);

                if (
                    newCost < neighbour.GCost ||
                    !openSet.Contains(neighbour))
                {
                    neighbour.GCost = newCost;

                    neighbour.HCost =
                        GetDistance(
                            neighbour,
                            targetNode);

                    neighbour.Parent =
                        currentNode;

                    if (!openSet.Contains(neighbour))
                    {
                        openSet.Add(neighbour);
                    }
                }
            }
        }

        return null;
    }

    List<Node> RetracePath(
        Node startNode,
        Node endNode)
    {
        List<Node> path =
            new List<Node>();

        Node currentNode = endNode;

        while (currentNode != startNode)
        {
            path.Add(currentNode);

            currentNode =
                currentNode.Parent;
        }

        path.Reverse();

        return path;
    }

    int GetDistance(
        Node nodeA,
        Node nodeB)
    {
        int dstX =
            Mathf.Abs(
                nodeA.GridX -
                nodeB.GridX);

        int dstY =
            Mathf.Abs(
                nodeA.GridY -
                nodeB.GridY);

        if (dstX > dstY)
        {
            return 14 * dstY +
                   10 * (dstX - dstY);
        }

        return 14 * dstX +
               10 * (dstY - dstX);
    }
}