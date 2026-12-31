using UnityEngine;

[RequireComponent(typeof(Collider))]
public sealed class SnowfallCollectible : MonoBehaviour
{
    [SerializeField] private float rotationSpeed = 65f;
    [SerializeField] private float bobHeight = 0.16f;
    [SerializeField] private float bobSpeed = 2.3f;

    private Vector3 startPosition;
    private int crystalId;

    public void Initialize(int id)
    {
        crystalId = id;
    }

    private void Start()
    {
        startPosition = transform.position;
    }

    private void Update()
    {
        transform.Rotate(Vector3.up, rotationSpeed * Time.deltaTime, Space.World);
        Vector3 position = startPosition;
        position.y += Mathf.Sin(Time.time * bobSpeed + startPosition.x) * bobHeight;
        transform.position = position;
    }

    private void OnTriggerEnter(Collider other)
    {
        SnowfallPlayerController player = other.GetComponent<SnowfallPlayerController>();
        if (player == null) player = other.GetComponentInParent<SnowfallPlayerController>();
        if (player == null || SnowfallBootstrap.Instance == null) return;

        SnowfallBootstrap.Instance.CollectCrystal(crystalId);
        Destroy(gameObject);
    }
}