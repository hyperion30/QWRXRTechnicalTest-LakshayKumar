using System.Collections.Generic;
using UnityEngine;

public class BluetoothManager : MonoBehaviour
{
    [Header("References")]
    public AStarPathfinder pathfinder;

    public CharacterMover characterMover;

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

        Vector3 targetWorldPosition =
            GridToWorld(
                command.x,
                command.y);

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

    Vector3 GridToWorld(
        int x,
        int y)
    {
        return new Vector3(
            x - 10f,
            0f,
            y - 10f);
    }
}