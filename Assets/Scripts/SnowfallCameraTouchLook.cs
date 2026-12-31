using UnityEngine;
using UnityEngine.EventSystems;

public sealed class SnowfallCameraTouchLook : MonoBehaviour,
    IPointerDownHandler, IDragHandler, IPointerUpHandler
{
    public SnowfallCameraFollow TargetCamera { get; set; }

    private int activePointerId = int.MinValue;

    public void OnPointerDown(PointerEventData eventData)
    {
        activePointerId = eventData.pointerId;
    }

    public void OnDrag(PointerEventData eventData)
    {
        if (eventData.pointerId != activePointerId || TargetCamera == null) return;
        TargetCamera.AddLookInput(eventData.delta);
    }

    public void OnPointerUp(PointerEventData eventData)
    {
        if (eventData.pointerId != activePointerId) return;
        activePointerId = int.MinValue;
    }

    private void OnDisable()
    {
        activePointerId = int.MinValue;
    }
}
