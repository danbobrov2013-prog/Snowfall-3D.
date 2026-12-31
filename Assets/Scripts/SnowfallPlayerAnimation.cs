using UnityEngine;

public sealed class SnowfallPlayerAnimation : MonoBehaviour
{
    [SerializeField] private float walkFrequency = 9f;
    [SerializeField] private float armSwingAngle = 28f;
    [SerializeField] private float legSwingAngle = 23f;
    [SerializeField] private float blendSpeed = 10f;

    private Transform leftArm;
    private Transform rightArm;
    private Transform leftLeg;
    private Transform rightLeg;
    private float movementAmount;

    public void Configure(Transform leftArmTransform, Transform rightArmTransform,
        Transform leftLegTransform, Transform rightLegTransform)
    {
        leftArm = leftArmTransform;
        rightArm = rightArmTransform;
        leftLeg = leftLegTransform;
        rightLeg = rightLegTransform;
    }

    public void SetMovementAmount(float amount)
    {
        movementAmount = Mathf.Clamp01(amount);
    }

    private void LateUpdate()
    {
        float blend = Mathf.Clamp01(movementAmount);
        float swing = Mathf.Sin(Time.time * walkFrequency) * blend;
        float armAngle = swing * armSwingAngle;
        float legAngle = swing * legSwingAngle;

        AnimateLimb(leftArm, armAngle, -9f);
        AnimateLimb(rightArm, -armAngle, 9f);
        AnimateLimb(leftLeg, -legAngle, 0f);
        AnimateLimb(rightLeg, legAngle, 0f);
    }

    private void AnimateLimb(Transform limb, float forwardAngle, float sideAngle)
    {
        if (limb == null) return;
        Quaternion target = Quaternion.Euler(forwardAngle, 0f, sideAngle);
        limb.localRotation = Quaternion.Slerp(limb.localRotation, target, blendSpeed * Time.deltaTime);
    }
}