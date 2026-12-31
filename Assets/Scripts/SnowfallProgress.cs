using UnityEngine;

public static class SnowfallProgress
{
    private const string CrystalKeyPrefix = "Snowfall3D_Crystal_";
    private const string SnowflakeKeyPrefix = "Snowfall3D_Snowflake_";
    private const string SoundKey = "Snowfall3D_Muted";
    private const string QualityKey = "Snowfall3D_Quality";

    public static bool IsCrystalCollected(int crystalId)
    {
        return PlayerPrefs.GetInt(CrystalKeyPrefix + crystalId, 0) == 1;
    }

    public static bool MarkCrystalCollected(int crystalId)
    {
        if (IsCrystalCollected(crystalId)) return false;
        PlayerPrefs.SetInt(CrystalKeyPrefix + crystalId, 1);
        PlayerPrefs.Save();
        return true;
    }

    public static int CountCollected(int total)
    {
        int count = 0;
        for (int i = 0; i < total; i++)
            if (IsCrystalCollected(i)) count++;
        return count;
    }

    public static bool IsSnowflakeCollected(int snowflakeId)
    {
        return PlayerPrefs.GetInt(SnowflakeKeyPrefix + snowflakeId, 0) == 1;
    }

    public static bool MarkSnowflakeCollected(int snowflakeId)
    {
        if (IsSnowflakeCollected(snowflakeId)) return false;
        PlayerPrefs.SetInt(SnowflakeKeyPrefix + snowflakeId, 1);
        PlayerPrefs.Save();
        return true;
    }

    public static int CountSnowflakes(int total)
    {
        int count = 0;
        for (int i = 0; i < total; i++)
            if (IsSnowflakeCollected(i)) count++;
        return count;
    }

    public static bool IsMuted
    {
        get { return PlayerPrefs.GetInt(SoundKey, 0) == 1; }
    }

    public static void SetMuted(bool muted)
    {
        PlayerPrefs.SetInt(SoundKey, muted ? 1 : 0);
        PlayerPrefs.Save();
    }

    public static int SavedQuality
    {
        get { return PlayerPrefs.GetInt(QualityKey, -1); }
    }

    public static void SaveQuality(int quality)
    {
        PlayerPrefs.SetInt(QualityKey, quality);
        PlayerPrefs.Save();
    }

    public static void ResetProgress(int total)
    {
        for (int i = 0; i < total; i++)
        {
            PlayerPrefs.DeleteKey(CrystalKeyPrefix + i);
            PlayerPrefs.DeleteKey(SnowflakeKeyPrefix + i);
        }
        PlayerPrefs.Save();
    }
}