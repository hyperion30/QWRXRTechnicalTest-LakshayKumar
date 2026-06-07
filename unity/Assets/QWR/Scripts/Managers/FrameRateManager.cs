using UnityEngine;

public class FrameRateManager : MonoBehaviour
{
    const int TargetFrameRate = 72;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
    static void ApplyFrameRate()
    {
        QualitySettings.vSyncCount = 0;
        Application.targetFrameRate = TargetFrameRate;
        Time.fixedDeltaTime = 1f / TargetFrameRate;
    }
}
