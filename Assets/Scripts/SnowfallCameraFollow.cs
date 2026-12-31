using UnityEngine;

public sealed class SnowfallCameraFollow : MonoBehaviour
{
    public Transform Target { get; set; }
    [SerializeField] private Vector3 offset = new Vector3(0f, 6.2f, -8.5f);
    [SerializeField] private float smoothSpeed = 7f;
    [SerializeField] private float lookHeight = 1.15f;

    public void SnapImmediately()
    {
        if (Target == null) return;
        transform.position = Target.position + offset;
        transform.LookAt(Target.position + Vector3.up * lookHeight);
    }

    private void LateUpdate()
    {
        if (Target == null) return;
        Vector3 desiredPosition = Target.position + Target.rotation * offset;
        transform.position = Vector3.Lerp(transform.position, desiredPosition, smoothSpeed * Time.deltaTime);
        Vector3 lookTarget = Target.position + Vector3.up * lookHeight;
        Quaternion desiredRotation = Quaternion.LookRotation(lookTarget - transform.position, Vector3.up);
        transform.rotation = Quaternion.Slerp(transform.rotation, desiredRotation, smoothSpeed * Time.deltaTime);
    }
}