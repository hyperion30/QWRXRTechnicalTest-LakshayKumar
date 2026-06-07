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
        int gridX =
            Mathf.Clamp(
                Mathf.RoundToInt(player.position.x + 10f),
                0,
                19);

        int gridY =
            Mathf.Clamp(
                Mathf.RoundToInt(player.position.z + 10f),
                0,
                19);

        string json =
            "{\"gx\":" + gridX + ",\"gy\":" + gridY + "}";

        Debug.Log(
            "STATE UPDATE: " +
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
