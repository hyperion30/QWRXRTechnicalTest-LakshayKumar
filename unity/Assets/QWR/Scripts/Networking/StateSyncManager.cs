using UnityEngine;

public class StateSyncManager : MonoBehaviour
{
    public Transform player;

    public AndroidBlePeripheral blePeripheral;

    private float timer;

    private void Awake()
    {
        if (blePeripheral == null)
        {
            blePeripheral = FindObjectOfType<AndroidBlePeripheral>();
        }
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
}
