using UnityEngine;

[RequireComponent(typeof(AudioSource))]
public sealed class SnowfallAudioManager : MonoBehaviour
{
    private const int SampleRate = 44100;
    private AudioSource source;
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
        muted = SnowfallProgress.IsMuted;

        collectClip = CreateChime("Crystal Pickup", new[] { 880f, 1174.66f }, 0.32f);
        completeClip = CreateChime("Quest Complete", new[] { 659.25f, 830.61f, 987.77f, 1318.51f }, 0.78f);
    }

    public void SetMuted(bool value)
    {
        muted = value;
        SnowfallProgress.SetMuted(value);
        if (muted && source != null) source.Stop();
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
}