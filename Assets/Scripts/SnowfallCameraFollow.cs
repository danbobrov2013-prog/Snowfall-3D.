using UnityEngine;

public sealed class SnowfallCameraFollow : MonoBehaviour
{
    public Transform Target { get; set; }

    [SerializeField] private Vector3 offset = new Vector3(0f, 6.2f, -8.5f);
    [SerializeField] private float smoothSpeed = 7f;
    [SerializeField] private float lookHeight = 1.15f;
    [SerializeField] private float touchSensitivity = 0.12f;
    [SerializeField] private float minPitch = -8f;
    [SerializeField] private float maxPitch = 28f;

    private float yaw;
    private float pitch;

    public void AddLookInput(Vector2 pointerDelta)
    {
        yaw += pointerDelta.x * touchSensitivity;
        pitch = Mathf.Clamp(pitch - pointerDelta.y * touchSensitivity, minPitch, maxPitch);
    }

    public void SnapImmediately()
    {
        if (Target == null) return;
        transform.position = GetDesiredPosition();
        transform.LookAt(Target.position + Vector3.up * lookHeight);
    }

    private Vector3 GetDesiredPosition()
    {
        Quaternion orbit = Quaternion.Euler(pitch, yaw, 0f);
        return Target.position + orbit * offset;
    }

    private void LateUpdate()
    {
        if (Target == null) return;

        Vector3 desiredPosition = GetDesiredPosition();
        transform.position = Vector3.Lerp(transform.position, desiredPosition,
            smoothSpeed * Time.deltaTime);

        Vector3 lookTarget = Target.position + Vector3.up * lookHeight;
        Quaternion desiredRotation = Quaternion.LookRotation(
            lookTarget - transform.position, Vector3.up);
        transform.rotation = Quaternion.Slerp(transform.rotation, desiredRotation,
            smoothSpeed * Time.deltaTime);
    }
}
