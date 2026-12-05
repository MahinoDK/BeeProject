using UnityEngine;

[DisallowMultipleComponent]
[RequireComponent(typeof(MeshRenderer), typeof(MeshFilter))]
public sealed class PotionWobble : MonoBehaviour
{
    [Range(0f, 0.8f)] public float maximumTilt = 0.35f;
    [Range(0.5f, 4f)] public float frequency = 1.5f;
    [Range(1f, 12f)] public float damping = 3.5f;
    [Min(0f)] public float sensitivity = 0.09f;

    static readonly int Axis = Shader.PropertyToID("_LevelAxis");
    static readonly int Bias = Shader.PropertyToID("_LevelBias");
    MeshRenderer liquid;
    MaterialPropertyBlock properties;
    Vector3 previousCenter, previousVelocity, previousUp;
    Vector3 tilt, tiltVelocity;

    void OnEnable()
    {
        liquid = GetComponent<MeshRenderer>();
        properties = new MaterialPropertyBlock();
        previousCenter = transform.TransformPoint(liquid.localBounds.center);
        previousUp = transform.up;
        tilt = tiltVelocity = previousVelocity = Vector3.zero;
        ApplyPlane();
    }

    void LateUpdate()
    {
        float dt = Time.deltaTime;
        if (dt <= 0f) return;
        Vector3 center = transform.TransformPoint(liquid.localBounds.center);
        Vector3 velocity = (center - previousCenter) / dt;
        Vector3 impulse = Vector3.ProjectOnPlane(
            (velocity - previousVelocity) * sensitivity + (transform.up - previousUp) * 2f,
            Vector3.up);
        tiltVelocity += Vector3.ClampMagnitude(impulse, 3f);
        previousVelocity = velocity;
        previousCenter = center;
        previousUp = transform.up;

        float remaining = Mathf.Min(dt, 0.2f);
        float omega = 2f * Mathf.PI * frequency;
        while (remaining > 0f)
        {
            float step = Mathf.Min(remaining, 1f / 120f);
            tiltVelocity -= (omega * omega * tilt + damping * tiltVelocity) * step;
            tilt = Vector3.ClampMagnitude(tilt + tiltVelocity * step, maximumTilt);
            remaining -= step;
        }
        ApplyPlane();
    }

    void ApplyPlane()
    {
        Bounds bounds = liquid.localBounds;
        Vector3 normal = (Vector3.up + tilt).normalized;
        Vector3 axis = transform.localToWorldMatrix.transpose.MultiplyVector(normal);
        Vector3 extent = bounds.extents;
        float span = 2f * (Mathf.Abs(axis.x) * extent.x + Mathf.Abs(axis.y) * extent.y
                        + Mathf.Abs(axis.z) * extent.z);
        axis /= Mathf.Max(span, 0.00001f);
        liquid.GetPropertyBlock(properties);
        properties.SetVector(Axis, axis);
        properties.SetFloat(Bias, 0.5f - Vector3.Dot(axis, bounds.center));
        liquid.SetPropertyBlock(properties);
    }
}
