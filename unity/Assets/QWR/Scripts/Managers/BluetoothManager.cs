using System.Collections.Generic;
using UnityEngine;

public class BluetoothManager : MonoBehaviour
{
    [Header("References")]
    public AStarPathfinder pathfinder;

    public CharacterMover characterMover;

    public GridManager gridManager;

    public StateSyncManager stateSyncManager;

    private void Awake()
    {
        if (gridManager == null)
        {
            gridManager = FindObjectOfType<GridManager>();
        }

        if (stateSyncManager == null)
        {
            stateSyncManager = FindObjectOfType<StateSyncManager>();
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

            SendPathState(
                "blocked",
                null);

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

            SendPathState(
                "no_path",
                null);

            return;
        }

        SendPathState(
            "path",
            path);

        characterMover.MoveAlongPath(
            path);
    }

    void SendPathState(
        string status,
        List<Node> path)
    {
        if (stateSyncManager != null)
        {
            stateSyncManager.SendPathState(
                status,
                path);
        }
    }
}
