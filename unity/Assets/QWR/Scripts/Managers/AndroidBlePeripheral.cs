using System.Collections;
using UnityEngine;

public class AndroidBlePeripheral : MonoBehaviour
{
    [SerializeField]
    BluetoothManager receiver;

    AndroidJavaClass peripheralClass;
    string lastStatus;
    string pendingMapJson;
    float nextStartRetryTime;
    bool advertisingStarted;

    private IEnumerator Start()
    {
#if UNITY_ANDROID && !UNITY_EDITOR
        RequestAndroidPermission("android.permission.BLUETOOTH_CONNECT");
        RequestAndroidPermission("android.permission.BLUETOOTH_ADVERTISE");
        yield return WaitForAndroidPermissions();
#else
        yield return null;
#endif
        StartPeripheral();
    }

    private void OnDestroy()
    {
#if UNITY_ANDROID && !UNITY_EDITOR
        peripheralClass?.CallStatic("stop");
        peripheralClass?.Dispose();
        peripheralClass = null;
#endif
    }

    private void Update()
    {
#if UNITY_ANDROID && !UNITY_EDITOR
        if (peripheralClass == null)
        {
            return;
        }

        string message;
        while (!string.IsNullOrEmpty(
            message = peripheralClass.CallStatic<string>("pollMessage")))
        {
            receiver.ReceiveMessage(message);
        }

        string status = peripheralClass.CallStatic<string>("getLastStatus");
        if (!string.IsNullOrEmpty(status) && status != lastStatus)
        {
            lastStatus = status;
            Debug.Log("QWR BLE: " + status);
            if (status.Contains("advertising started") ||
                status.Contains("peripheral started"))
            {
                advertisingStarted = true;
            }
            else if (status.Contains("advertising failed") ||
                status.Contains("Failed to start") ||
                status.Contains("Missing Android BLE"))
            {
                advertisingStarted = false;
            }
        }

        if (!advertisingStarted &&
            Time.realtimeSinceStartup >= nextStartRetryTime)
        {
            nextStartRetryTime = Time.realtimeSinceStartup + 1f;
            StartPeripheral();
        }
#endif
    }

    public void StartPeripheral()
    {
#if UNITY_ANDROID && !UNITY_EDITOR
        using AndroidJavaClass unityPlayer =
            new AndroidJavaClass("com.unity3d.player.UnityPlayer");
        using AndroidJavaObject activity =
            unityPlayer.GetStatic<AndroidJavaObject>("currentActivity");
        peripheralClass =
            new AndroidJavaClass("com.qwr.ble.QwrBlePeripheral");

        peripheralClass.CallStatic(
            "start",
            activity);
        if (!string.IsNullOrEmpty(pendingMapJson))
        {
            peripheralClass.CallStatic(
                "updateMap",
                pendingMapJson);
        }

        nextStartRetryTime = Time.realtimeSinceStartup + 1f;
#else
        Debug.Log("QWR BLE peripheral starts only in Android player builds.");
#endif
    }

    public void SendState(string json)
    {
#if UNITY_ANDROID && !UNITY_EDITOR
        if (peripheralClass == null || string.IsNullOrEmpty(json))
        {
            return;
        }

        peripheralClass.CallStatic(
            "updateState",
            json);
#else
        Debug.Log("QWR BLE state update: " + json);
#endif
    }

    public void SendMap(string json)
    {
        pendingMapJson = json;

#if UNITY_ANDROID && !UNITY_EDITOR
        if (peripheralClass == null || string.IsNullOrEmpty(json))
        {
            return;
        }

        peripheralClass.CallStatic(
            "updateMap",
            json);
#else
        Debug.Log("QWR BLE map update: " + json);
#endif
    }

#if UNITY_ANDROID && !UNITY_EDITOR
    static IEnumerator WaitForAndroidPermissions()
    {
        const float timeoutSeconds = 12f;
        float deadline = Time.realtimeSinceStartup + timeoutSeconds;

        while (Time.realtimeSinceStartup < deadline)
        {
            if (UnityEngine.Android.Permission.HasUserAuthorizedPermission(
                    "android.permission.BLUETOOTH_CONNECT") &&
                UnityEngine.Android.Permission.HasUserAuthorizedPermission(
                    "android.permission.BLUETOOTH_ADVERTISE"))
            {
                yield break;
            }

            yield return new WaitForSeconds(0.25f);
        }

        Debug.LogWarning("QWR BLE permissions were not granted before startup timeout.");
    }

    static void RequestAndroidPermission(string permission)
    {
        if (!UnityEngine.Android.Permission.HasUserAuthorizedPermission(permission))
        {
            UnityEngine.Android.Permission.RequestUserPermission(permission);
        }
    }
#endif
}
