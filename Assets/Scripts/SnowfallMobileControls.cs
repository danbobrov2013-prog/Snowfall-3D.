using UnityEngine;
using UnityEngine.EventSystems;

public sealed class SnowfallMobileControls : MonoBehaviour, IPointerDownHandler, IPointerUpHandler, IDragHandler
{
    public RectTransform Handle { get; set; }
    public Vector2 Value { get; private set; }
    private RectTransform background;
    private float movementRadius;
    private int activePointerId = int.MinValue;

    private void Awake()
    {
        background = transform as RectTransform;
        movementRadius = background != null ? background.sizeDelta.x * 0.34f : 80f;
    }

    public void OnPointerDown(PointerEventData eventData)
    {
        activePointerId = eventData.pointerId;
        UpdateJoystick(eventData);
    }

    public void OnDrag(PointerEventData eventData)
    {
        if (eventData.pointerId == activePointerId) UpdateJoystick(eventData);
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        if (eventData.pointerId != activePointerId) return;
        activePointerId = int.MinValue;
        Value = Vector2.zero;
        if (Handle != null) Handle.anchoredPosition = Vector2.zero;
    }

    private void UpdateJoystick(PointerEventData eventData)
    {
        if (background == null) return;
        Vector2 localPoint;
        if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(
            background, eventData.position, eventData.pressEventCamera, out localPoint)) return;
        Value = Vector2.ClampMagnitude(localPoint / Mathf.Max(1f, movementRadius), 1f);
        if (Handle != null) Handle.anchoredPosition = Value * movementRadius;
    }

    private void OnDisable()
    {
        activePointerId = int.MinValue;
        Value = Vector2.zero;
        if (Handle != null) Handle.anchoredPosition = Vector2.zero;
    }
}