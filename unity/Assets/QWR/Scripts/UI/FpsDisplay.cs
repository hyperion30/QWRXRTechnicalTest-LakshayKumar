using UnityEngine;

public class FpsDisplay : MonoBehaviour
{
    const float UpdateInterval = 0.5f;

    float accumulatedDeltaTime;
    int frameCount;
    float nextUpdateTime;
    float fps;

    GUIStyle labelStyle;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Create()
    {
        GameObject display =
            new GameObject("FPS Display");

        display.AddComponent<FpsDisplay>();
        DontDestroyOnLoad(display);
    }

    void Update()
    {
        accumulatedDeltaTime += Time.unscaledDeltaTime;
        frameCount++;

        if (Time.unscaledTime < nextUpdateTime)
        {
            return;
        }

        fps =
            frameCount / accumulatedDeltaTime;

        accumulatedDeltaTime = 0f;
        frameCount = 0;
        nextUpdateTime =
            Time.unscaledTime + UpdateInterval;
    }

    void OnGUI()
    {
        labelStyle ??=
            new GUIStyle(GUI.skin.label)
            {
                fontSize = Mathf.RoundToInt(22 * ScaledUi),
                fontStyle = FontStyle.Bold,
                normal =
                {
                    textColor = Color.white
                }
            };

        float padding =
            12f * ScaledUi;

        Rect backgroundRect =
            new Rect(
                padding,
                padding,
                130f * ScaledUi,
                42f * ScaledUi);

        GUI.color =
            new Color(0f, 0f, 0f, 0.65f);
        GUI.DrawTexture(
            backgroundRect,
            Texture2D.whiteTexture);

        GUI.color =
            Color.white;
        GUI.Label(
            backgroundRect,
            $"FPS: {fps:0}",
            labelStyle);
    }

    static float ScaledUi
    {
        get
        {
            return Mathf.Max(
                1f,
                Screen.dpi / 160f);
        }
    }
}
