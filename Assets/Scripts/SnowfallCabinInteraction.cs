using UnityEngine;
using UnityEngine.UI;

/// <summary>
/// Adds a nearby mobile/keyboard interaction to the winter cabin.
/// The door eases open, and the lantern flickers gently while chimney smoke runs.
/// </summary>
public sealed class SnowfallCabinInteraction : MonoBehaviour
{
    [SerializeField] private float interactionDistance = 7f;
    [SerializeField] private float doorAnimationSpeed = 5.5f;

    private Transform player;
    private Transform doorPivot;
    private Light lantern;
    private Button actionButton;
    private Text actionButtonText;
    private Quaternion closedRotation;
    private Quaternion openRotation;
    private float lanternBaseIntensity = 2.2f;
    private bool doorOpen;
    private bool gameplayActive;

    public void Initialize(Transform playerTransform, Transform door,
        Light cabinLantern, Button button, Text buttonText)
    {
        player = playerTransform;
        doorPivot = door;
        lantern = cabinLantern;
        actionButton = button;
        actionButtonText = buttonText;

        if (doorPivot != null)
        {
            closedRotation = doorPivot.localRotation;
            openRotation = closedRotation * Quaternion.Euler(0f, -105f, 0f);
        }

        if (lantern != null)
            lanternBaseIntensity = lantern.intensity;

        if (actionButton != null)
        {
            actionButton.onClick.AddListener(ToggleDoor);
            actionButton.gameObject.SetActive(false);
        }

        UpdateButtonLabel();
    }

    public void SetGameplayActive(bool active)
    {
        gameplayActive = active;
        if (!active && actionButton != null)
            actionButton.gameObject.SetActive(false);
    }

    public void SetLanternBaseIntensity(float intensity)
    {
        lanternBaseIntensity = Mathf.Max(0f, intensity);
        if (lantern != null)
            lantern.intensity = lanternBaseIntensity;
    }

    private void Update()
    {
        if (lantern != null)
        {
            float flicker = Mathf.Sin(Time.unscaledTime * 6.4f) * 0.075f
                + Mathf.Sin(Time.unscaledTime * 13.7f + 1.2f) * 0.035f;
            lantern.intensity = Mathf.Max(0f, lanternBaseIntensity + flicker);
        }

        bool nearby = gameplayActive && player != null && doorPivot != null
            && Vector3.Distance(player.position, doorPivot.position) <= interactionDistance;

        if (actionButton != null && actionButton.gameObject.activeSelf != nearby)
            actionButton.gameObject.SetActive(nearby);

        if (nearby)
        {
            UpdateButtonLabel();
            if (Input.GetKeyDown(KeyCode.E))
                ToggleDoor();
        }

        if (doorPivot != null)
        {
            Quaternion target = doorOpen ? openRotation : closedRotation;
            doorPivot.localRotation = Quaternion.Slerp(doorPivot.localRotation, target,
                doorAnimationSpeed * Time.deltaTime);
        }
    }

    public void ToggleDoor()
    {
        if (!gameplayActive || player == null || doorPivot == null
            || Vector3.Distance(player.position, doorPivot.position) > interactionDistance)
            return;

        doorOpen = !doorOpen;
        UpdateButtonLabel();
    }

    private void UpdateButtonLabel()
    {
        if (actionButtonText != null)
            actionButtonText.text = doorOpen ? "ЗАКРЫТЬ ДВЕРЬ" : "ОТКРЫТЬ ДВЕРЬ";
    }
}
