using UnityEngine;

[RequireComponent(typeof(SphereCollider), typeof(Rigidbody))]
public sealed class SnowfallBonusSnowflake : MonoBehaviour
{
    [SerializeField] private float rotationSpeed = 38f;
    [SerializeField] private float bobHeight = 0.18f;
    [SerializeField] private float bobSpeed = 2.1f;

    private Vector3 startPosition;
    private int snowflakeId;

    public void Initialize(int id)
    {
        snowflakeId = id;
    }

    private void Start()
    {
        startPosition = transform.position;
    }

    private void Update()
    {
        transform.Rotate(Vector3.up, rotationSpeed * Time.deltaTime, Space.World);
        Vector3 position = startPosition;
        position.y += Mathf.Sin(Time.time * bobSpeed + startPosition.x * 0.2f) * bobHeight;
        transform.position = position;
    }

    private void OnTriggerEnter(Collider other)
    {
        SnowfallPlayerController player = other.GetComponent<SnowfallPlayerController>();
        if (player == null)
            player = other.GetComponentInParent<SnowfallPlayerController>();
        if (player == null || SnowfallBootstrap.Instance == null) return;

        SnowfallBootstrap.Instance.CollectBonusSnowflake(snowflakeId);
        Destroy(gameObject);
    }
}
