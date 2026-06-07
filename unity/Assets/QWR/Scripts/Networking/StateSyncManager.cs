using System.Text;
using UnityEngine;

public class StateSyncManager : MonoBehaviour
{
    public Transform player;

    public AndroidBlePeripheral blePeripheral;

    public GridManager gridManager;

    private float timer;

    private void Awake()
    {
        if (blePeripheral == null)
        {
            blePeripheral = FindObjectOfType<AndroidBlePeripheral>();
        }

        if (gridManager == null)
        {
            gridManager = FindObjectOfType<GridManager>();
        }
    }

    private void Start()
    {
        SendMapState();
    }

    private void Update()
    {
        if (player == null)
        {
            return;
        }

        timer += Time.deltaTime;

        if (timer >= 1f)
        {
            timer = 0f;

            SendPlayerState();
        }
    }

    void SendPlayerState()
    {
        if (gridManager == null)
        {
            return;
        }

        Vector2Int playerCell =
            gridManager.GridPositionFromWorld(
                player.position);

        string json =
            "{\"gx\":" + playerCell.x + ",\"gy\":" + playerCell.y + "}";

        Debug.Log(
            "STATE UPDATE: " +
            json);

        if (blePeripheral != null)
        {
            blePeripheral.SendState(json);
        }
    }

    public void SendPathState(
        string status,
        System.Collections.Generic.List<Node> path)
    {
        StringBuilder builder =
            new StringBuilder();

        builder
            .Append("{\"status\":\"")
            .Append(status)
            .Append("\",\"path\":[");

        if (path != null)
        {
            for (int i = 0; i < path.Count; i++)
            {
                if (i > 0)
                {
                    builder.Append(",");
                }

                builder
                    .Append("[")
                    .Append(path[i].GridX)
                    .Append(",")
                    .Append(path[i].GridY)
                    .Append("]");
            }
        }

        builder.Append("]}");

        string json =
            builder.ToString();

        Debug.Log(
            "PATH UPDATE: " +
            json);

        if (blePeripheral != null)
        {
            blePeripheral.SendState(json);
        }
    }

    void SendMapState()
    {
        if (gridManager == null)
        {
            return;
        }

        StringBuilder builder =
            new StringBuilder();

        builder
            .Append("{\"w\":")
            .Append(gridManager.GridSizeX)
            .Append(",\"h\":")
            .Append(gridManager.GridSizeY)
            .Append(",\"o\":[");

        bool hasObstacle = false;
        foreach (Node node in gridManager.GetAllNodes())
        {
            if (node.IsWalkable)
            {
                continue;
            }

            if (hasObstacle)
            {
                builder.Append(",");
            }

            builder
                .Append("[")
                .Append(node.GridX)
                .Append(",")
                .Append(node.GridY)
                .Append("]");

            hasObstacle = true;
        }

        builder.Append("]}");

        string json =
            builder.ToString();

        Debug.Log(
            "MAP UPDATE: " +
            json);

        if (blePeripheral != null)
        {
            blePeripheral.SendMap(json);
        }
    }
}
