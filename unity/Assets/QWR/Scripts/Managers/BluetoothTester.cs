using UnityEngine;

public class BluetoothTester : MonoBehaviour
{
    public BluetoothManager manager;

    private void Start()
    {
        manager.ReceiveMessage(
            "{\"type\":\"destination\",\"x\":15,\"y\":5}");
    }
}