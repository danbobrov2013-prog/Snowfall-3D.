using UnityEngine;

[RequireComponent(typeof(CharacterController))]
public sealed class SnowfallPlayerController : MonoBehaviour
{
    [SerializeField] private float moveSpeed = 5.2f;
    [SerializeField] private float turnSpeed = 13f;
    [SerializeField] private float jumpHeight = 1.35f;

    private CharacterController character;
    private SnowfallMobileControls mobileControls;
    private SnowfallPlayerAnimation playerAnimation;
    private float verticalSpeed;
    private bool canMove;
    private bool jumpRequested;
    private bool sprinting;
    private SnowfallAudioManager audioManager;
    private float footstepTimer;

    private void Awake()
    {
        character = GetComponent<CharacterController>();
        playerAnimation = GetComponent<SnowfallPlayerAnimation>();
        mobileControls = FindObjectOfType<SnowfallMobileControls>();
        audioManager = FindObjectOfType<SnowfallAudioManager>();
        footstepTimer = 0.15f;
    }

    public void SetCanMove(bool value)
    {
        canMove = value;
        if (!value) verticalSpeed = 0f;
    }

    public void SetSprinting(bool value)
    {
        sprinting = value;
    }

    public void Jump()
    {
        if (canMove) jumpRequested = true;
    }

    private void Update()
    {
        if (!canMove || character == null) return;

        // The joystick is created after the player during bootstrap, so acquire it lazily.
        if (mobileControls == null) mobileControls = FindObjectOfType<SnowfallMobileControls>();

        Vector2 input = Vector2.zero;
        if (mobileControls != null) input += mobileControls.Value;
        input.x += Input.GetAxisRaw("Horizontal");
        input.y += Input.GetAxisRaw("Vertical");
        input = Vector2.ClampMagnitude(input, 1f);

        Transform cameraTransform = Camera.main != null ? Camera.main.transform : transform;
        Vector3 forward = cameraTransform.forward;
        Vector3 right = cameraTransform.right;
        forward.y = 0f;
        right.y = 0f;
        forward.Normalize();
        right.Normalize();

        Vector3 direction = forward * input.y + right * input.x;
        if (direction.sqrMagnitude > 1f) direction.Normalize();

        if (character.isGrounded && verticalSpeed < 0f) verticalSpeed = -1.8f;
        if ((jumpRequested || Input.GetKeyDown(KeyCode.Space)) && character.isGrounded)
            verticalSpeed = Mathf.Sqrt(jumpHeight * -2f * Physics.gravity.y);

        jumpRequested = false;
        verticalSpeed += Physics.gravity.y * Time.deltaTime;
        float currentSpeed = sprinting ? moveSpeed * 1.55f : moveSpeed;
        character.Move((direction * currentSpeed + Vector3.up * verticalSpeed) * Time.deltaTime);

        if (playerAnimation != null) playerAnimation.SetMovementAmount(input.magnitude);
        UpdateFootsteps(direction.sqrMagnitude > 0.015f && character.isGrounded, input.magnitude);

        if (direction.sqrMagnitude > 0.015f)
        {
            Quaternion targetRotation = Quaternion.LookRotation(direction, Vector3.up);
            transform.rotation = Quaternion.Slerp(transform.rotation, targetRotation, turnSpeed * Time.deltaTime);
        }
    }

    private void UpdateFootsteps(bool walkingOnGround, float movementAmount)
    {
        if (!walkingOnGround || movementAmount < 0.12f)
        {
            footstepTimer = 0.05f;
            return;
        }

        footstepTimer -= Time.deltaTime;
        if (footstepTimer > 0f) return;

        if (audioManager == null)
            audioManager = FindObjectOfType<SnowfallAudioManager>();

        if (audioManager != null)
            audioManager.PlayFootstep(sprinting ? 1f : Mathf.Clamp01(movementAmount));

        footstepTimer = sprinting ? 0.34f : 0.50f;
    }
}