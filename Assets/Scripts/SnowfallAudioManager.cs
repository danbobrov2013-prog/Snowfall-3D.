using UnityEngine;

[RequireComponent(typeof(AudioSource))]
public sealed class SnowfallAudioManager : MonoBehaviour
{
    private const int SampleRate = 44100;
    private AudioSource source;
    private AudioSource windSource;
    private AudioClip collectClip;
    private AudioClip completeClip;
    private AudioClip footstepClip;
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
        footstepClip = CreateFootstepClip();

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

    public void PlayFootstep(float intensity)
    {
        Play(footstepClip, Mathf.Lerp(0.22f, 0.58f, Mathf.Clamp01(intensity)));
    }

    private void Play(AudioClip clip, float volumeScale = 1f)
    {
        if (!muted && source != null && clip != null)
            source.PlayOneShot(clip, volumeScale);
    }

    private AudioClip CreateFootstepClip()
    {
        const int footstepSampleRate = 22050;
        const float duration = 0.24f;
        int sampleCount = Mathf.CeilToInt(footstepSampleRate * duration);
        float[] samples = new float[sampleCount];
        float filteredNoise = 0f;
        uint randomState = 0xA341316Cu;

        for (int i = 0; i < sampleCount; i++)
        {
            float time = i / (float)footstepSampleRate;
            randomState ^= randomState << 13;
            randomState ^= randomState >> 17;
            randomState ^= randomState << 5;

            float noise = (randomState / 4294967295f) * 2f - 1f;
            filteredNoise = Mathf.Lerp(filteredNoise, noise, 0.16f);
            float attack = Mathf.Clamp01(time / 0.018f);
            float decay = Mathf.Exp(-time * 15f);
            float envelope = attack * decay;
            float softThump = Mathf.Sin(time * Mathf.PI * 2f * 68f)
                * Mathf.Exp(-time * 23f) * 0.24f;
            float snowCrunch = filteredNoise * 0.82f;
            samples[i] = Mathf.Clamp((snowCrunch + softThump) * envelope * 0.38f, -1f, 1f);
        }

        AudioClip clip = AudioClip.Create("Procedural Snow Footstep", sampleCount, 1,
            footstepSampleRate, false);
        clip.SetData(samples, 0);
        return clip;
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
