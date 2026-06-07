using UnityEngine;

public class StateSyncManager : MonoBehaviour
{
    public Transform player;

    private float timer;

    private void Update()
    {
        timer += Time.deltaTime;

        if (timer >= 1f)
        {
            timer = 0f;

            SendPlayerState();
        }
    }

    void SendPlayerState()
    {
        PlayerState state =
            new PlayerState
            {
                x = player.position.x,
                y = player.position.y,
                z = player.position.z
            };

        string json =
            JsonUtility.ToJson(state);

        Debug.Log(
            "STATE UPDATE: " +
            json);
    }
}