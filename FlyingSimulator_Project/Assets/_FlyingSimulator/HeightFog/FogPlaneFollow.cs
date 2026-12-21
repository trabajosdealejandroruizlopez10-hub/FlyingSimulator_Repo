using UnityEngine;

public class FogPlaneFollow : MonoBehaviour
{
    [Tooltip("Normalmente la camara. Si esta vacio se usa Camera.main.")]
    [SerializeField] private Transform target;
    [Tooltip("Desplazamiento en X/Z respecto al objetivo.")]
    [SerializeField] private Vector2 offset;

    private void Awake()
    {
        if (target == null && Camera.main != null)
            target = Camera.main.transform;
    }

    private void LateUpdate()
    {
        if (target == null) return;

        Vector3 p = transform.position;
        p.x = target.position.x + offset.x;
        p.z = target.position.z + offset.y;
        transform.position = p;
    }
}
