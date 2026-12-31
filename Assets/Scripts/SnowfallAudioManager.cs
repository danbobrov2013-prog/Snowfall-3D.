using UnityEngine;

[RequireComponent(typeof(AudioSource))]
public sealed class SnowfallAudioManager : MonoBehaviour
{
    private const int SampleRate = 44100;
    private AudioSource source;
    private AudioSource windSource;
    private AudioClip collectClip;
    private AudioClip completeClip;
    private bool muted;

    public bool IsMuted { get { return muted; } }

    private void Awake()
    {
        source = GetComponent<AudioSource>();
        source.playOnAwake = false;
        source.loop = false;
        source.spatialBlend = 0f;
        source.volume = 0.72f;

        windSource = gameObject.AddComponent<AudioSource>();
        windSource.playOnAwake = false;
        windSource.loop = true;
        windSource.spatialBlend = 0f;
        windSource.dopplerLevel = 0f;
        windSource.priority = 160;
        windSource.clip = CreateWindLoop();

        muted = SnowfallProgress.IsMuted;
        collectClip = CreateChime("Crystal Pickup", new[] { 880f, 1174.66f }, 0.32f);
        completeClip = CreateChime("Quest Complete", new[] { 659.25f, 830.61f, 987.77f, 1318.51f }, 0.78f);

        UpdateWindVolume(0f);
        if (!muted) windSource.Play();
    }

    public void SetMuted(bool value)
    {
        muted = value;
        SnowfallProgress.SetMuted(value);

        if (muted)
        {
            if (source != null) source.Stop();
            if (windSource != null) windSource.Stop();
        }
        else if (windSource != null && windSource.clip != null && !windSource.isPlaying)
        {
            windSource.Play();
        }

        UpdateWindVolume(0f);
    }

    public void SetWeatherIntensity(float intensity)
    {
        UpdateWindVolume(intensity);
    }

    private void UpdateWindVolume(float intensity)
    {
        if (windSource == null) return;
        float targetVolume = Mathf.Lerp(0.055f, 0.19f, Mathf.Clamp01(intensity));
        windSource.volume = muted ? 0f : targetVolume;
        windSource.pitch = Mathf.Lerp(0.92f, 1.08f, Mathf.Clamp01(intensity));
    }

    public void PlayCollect()
    {
        Play(collectClip);
    }

    public void PlayComplete()
    {
        Play(completeClip);
    }

    private void Play(AudioClip clip)
    {
        if (!muted && source != null && clip != null)
            source.PlayOneShot(clip);
    }

    private AudioClip CreateChime(string clipName, float[] frequencies, float duration)
    {
        int sampleCount = Mathf.CeilToInt(SampleRate * duration);
        float[] samples = new float[sampleCount];

        for (int i = 0; i < sampleCount; i++)
        {
            float time = i / (float)SampleRate;
            float envelope = Mathf.Exp(-time * 4.6f) * Mathf.Clamp01((duration - time) * 12f);
            float wave = 0f;
            for (int note = 0; note < frequencies.Length; note++)
            {
                float phase = time * frequencies[note] * Mathf.PI * 2f;
                wave += Mathf.Sin(phase) / (note + 1f);
                wave += Mathf.Sin(phase * 2f) * 0.18f / (note + 1f);
            }
            samples[i] = Mathf.Clamp(wave * envelope * 0.17f, -1f, 1f);
        }

        AudioClip clip = AudioClip.Create(clipName, sampleCount, 1, SampleRate, false);
        clip.SetData(samples, 0);
        return clip;
    }

    private AudioClip CreateWindLoop()
    {
        const int windSampleRate = 22050;
        const float duration = 10f;
        int sampleCount = Mathf.CeilToInt(windSampleRate * duration);
        float[] samples = new float[sampleCount];
        float filteredNoise = 0f;
        uint randomState = 0x6D2B79F5u;

        for (int i = 0; i < sampleCount; i++)
        {
            float time = i / (float)windSampleRate;

            randomState ^= randomState << 13;
            randomState ^= randomState >> 17;
            randomState ^= randomState << 5;
            float whiteNoise = (randomState / 4294967295f) * 2f - 1f;
            filteredNoise = Mathf.Lerp(filteredNoise, whiteNoise, 0.035f);

            float slowGust = 0.58f
                + 0.24f * Mathf.Sin(time * Mathf.PI * 2f * 0.13f)
                + 0.16f * Mathf.Sin(time * Mathf.PI * 2f * 0.21f + 1.7f);
            float lowRumble = 0.34f * Mathf.Sin(time * Mathf.PI * 2f * 54f)
                + 0.22f * Mathf.Sin(time * Mathf.PI * 2f * 79f + 0.8f);
            float airyWind = 0.46f * filteredNoise
                + 0.12f * Mathf.Sin(time * Mathf.PI * 2f * 190f
                    + Mathf.Sin(time * Mathf.PI * 2f * 0.17f));

            float edgeFade = Mathf.Min(time / 0.3f, (duration - time) / 0.3f);
            edgeFade = Mathf.SmoothStep(0f, 1f, Mathf.Clamp01(edgeFade));
            samples[i] = Mathf.Clamp((lowRumble + airyWind) * slowGust * edgeFade, -1f, 1f);
        }

        AudioClip clip = AudioClip.Create("Procedural Winter Wind", sampleCount, 1,
            windSampleRate, false);
        clip.SetData(samples, 0);
        return clip;
    }
}
