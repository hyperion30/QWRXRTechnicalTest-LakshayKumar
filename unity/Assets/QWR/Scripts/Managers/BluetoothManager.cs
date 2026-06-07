using System.Collections.Generic;
using UnityEngine;

public class BluetoothManager : MonoBehaviour
{
    [Header("References")]
    public AStarPathfinder pathfinder;

    public CharacterMover characterMover;

    public GridManager gridManager;

    private void Awake()
    {
        if (gridManager == null)
        {
            gridManager = FindObjectOfType<GridManager>();
        }
    }

    public void ReceiveMessage(string json)
    {
        Debug.Log(
            "Received JSON: " + json);

        NavigationCommand command =
            JsonUtility.FromJson<NavigationCommand>(
                json);

        if (command == null)
        {
            Debug.LogError(
                "Failed to parse command");

            return;
        }

        if (command.type != "destination")
        {
            Debug.LogWarning(
                "Unknown command type");

            return;
        }

        if (gridManager == null)
        {
            Debug.LogError(
                "GridManager missing");

            return;
        }

        Node targetNode =
            gridManager.NodeFromGridPosition(
                command.x,
                command.y);

        if (!targetNode.IsWalkable)
        {
            Debug.LogWarning(
                $"Destination cell is blocked: " +
                $"({command.x}, {command.y})");

            return;
        }

        Vector3 targetWorldPosition =
            targetNode.WorldPosition;

        Debug.Log(
            $"Target World Position: " +
            $"{targetWorldPosition}");

        List<Node> path =
            pathfinder.FindPath(
                characterMover.transform.position,
                targetWorldPosition);

        if (
            path == null ||
            path.Count == 0)
        {
            Debug.LogWarning(
                "No path found");

            return;
        }

        characterMover.MoveAlongPath(
            path);
    }
}
