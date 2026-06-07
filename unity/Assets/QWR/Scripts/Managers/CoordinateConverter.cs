using UnityEngine;

public static class CoordinateConverter
{
    public static Vector3 GridToWorld(
        int x,
        int y)
    {
        float worldX = x - 10f;
        float worldZ = y - 10f;

        return new Vector3(
            worldX,
            0,
            worldZ);
    }
}