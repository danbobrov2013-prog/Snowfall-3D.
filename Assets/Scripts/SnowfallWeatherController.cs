using UnityEngine;

/// <summary>
/// Drives calm snowfall and snowstorms, including changing wind ambience.
/// Weather changes stop while the game is paused and restore scene settings on teardown.
/// </summary>
public sealed class SnowfallWeatherController : MonoBehaviour
{
    [SerializeField] private float calmDuration = 55f;
    [SerializeField] private float stormDuration = 24f;
    [SerializeField] private float transitionDuration = 7f;

    private ParticleSystem snowfall;
    private Light winterSun;
    private Camera worldCamera;
    private SnowfallAudioManager audioManager;
    private bool isRunning;
    private float cycleTime;
    private float stormBlend;

    private Color clearAmbient;
    private Color stormAmbient = new Color(0.28f, 0.39f, 0.49f);
    private Color clearFog = new Color(0.64f, 0.77f, 0.86f);
    private Color stormFog = new Color(0.43f, 0.53f, 0.62f);
    private Color clearBackground;
    private Color stormBackground = new Color(0.31f, 0.43f, 0.53f);
    private float clearSunIntensity;
    private float clearFogDensity;
    private bool previousFogEnabled;
    private FogMode previousFogMode;
    private Color previousFogColor;
    private float previousFogDensity;

    public string StatusLabel
    {
        get
        {
            if (stormBlend >= 0.62f) return "МЕТЕЛЬ • СИЛЬНЫЙ ВЕТЕР";
            if (stormBlend >= 0.12f) return "ВЕТЕР УСИЛИВАЕТСЯ";
            return "ТИХИЙ СНЕГОПАД";
        }
    }

    public void Initialize(ParticleSystem snow, Light sun, Camera sceneCamera)
    {
        snowfall = snow;
        winterSun = sun;
        worldCamera = sceneCamera;
        audioManager = FindObjectOfType<SnowfallAudioManager>();

        clearAmbient = RenderSettings.ambientLight;
        clearFogDensity = 0.0025f;
        clearSunIntensity = winterSun != null ? winterSun.intensity : 1f;
        clearBackground = worldCamera != null
            ? worldCamera.backgroundColor
            : new Color(0.48f, 0.70f, 0.84f);

        previousFogEnabled = RenderSettings.fog;
        previousFogMode = RenderSettings.fogMode;
        previousFogColor = RenderSettings.fogColor;
        previousFogDensity = RenderSettings.fogDensity;

        RenderSettings.fog = true;
        RenderSettings.fogMode = FogMode.ExponentialSquared;
        RenderSettings.fogColor = clearFog;
        RenderSettings.fogDensity = clearFogDensity;

        cycleTime = transitionDuration + 1f;
        ApplyWeather(0f);
    }

    public void SetRunning(bool value)
    {
        isRunning = value;
    }

    private void Update()
    {
        if (!isRunning || snowfall == null) return;

        float period = Mathf.Max(1f, calmDuration + stormDuration);
        cycleTime += Time.deltaTime;
        float phase = cycleTime % period;
        float transition = Mathf.Max(1f, transitionDuration);

        if (phase < transition)
        {
            stormBlend = 1f - Mathf.SmoothStep(0f, 1f, phase / transition);
        }
        else if (phase < calmDuration)
        {
            stormBlend = 0f;
        }
        else if (phase < calmDuration + transition)
        {
            stormBlend = Mathf.SmoothStep(0f, 1f,
                (phase - calmDuration) / transition);
        }
        else
        {
            stormBlend = 1f;
        }

        ApplyWeather(stormBlend);
    }

    private void ApplyWeather(float intensity)
    {
        intensity = Mathf.Clamp01(intensity);

        if (snowfall != null)
        {
            ParticleSystem.EmissionModule emission = snowfall.emission;
            emission.rateOverTime = Mathf.Lerp(120f, 310f, intensity);

            ParticleSystem.VelocityOverLifetimeModule velocity = snowfall.velocityOverLifetime;
            velocity.enabled = true;
            float gust = Mathf.Sin(Time.time * 1.7f) * 0.32f * intensity;
            float wind = Mathf.Lerp(0.12f, 1.85f, intensity) + gust;
            velocity.x = new ParticleSystem.MinMaxCurve(wind - 0.24f, wind + 0.24f);
            velocity.y = new ParticleSystem.MinMaxCurve(
                Mathf.Lerp(-0.75f, -1.65f, intensity),
                Mathf.Lerp(-1.15f, -2.25f, intensity));
        }

        if (winterSun != null)
            winterSun.intensity = Mathf.Lerp(clearSunIntensity, 0.68f, intensity);

        RenderSettings.ambientLight = Color.Lerp(clearAmbient, stormAmbient, intensity);
        RenderSettings.fog = true;
        RenderSettings.fogMode = FogMode.ExponentialSquared;
        RenderSettings.fogDensity = Mathf.Lerp(clearFogDensity, 0.009f, intensity);
        RenderSettings.fogColor = Color.Lerp(clearFog, stormFog, intensity);

        if (worldCamera != null)
            worldCamera.backgroundColor = Color.Lerp(clearBackground, stormBackground, intensity);

        if (audioManager != null)
            audioManager.SetWeatherIntensity(intensity);
    }

    private void OnDestroy()
    {
        if (audioManager != null)
            audioManager.SetWeatherIntensity(0f);

        RenderSettings.ambientLight = clearAmbient;
        RenderSettings.fog = previousFogEnabled;
        RenderSettings.fogMode = previousFogMode;
        RenderSettings.fogColor = previousFogColor;
        RenderSettings.fogDensity = previousFogDensity;

        if (winterSun != null)
            winterSun.intensity = clearSunIntensity;
        if (worldCamera != null)
            worldCamera.backgroundColor = clearBackground;
    }
}
